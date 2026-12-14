const test = require("node:test");
const assert = require("node:assert/strict");
const { PassThrough } = require("node:stream");
const { streamAgent, tools } = require("./agent");

test("stream the provider bytes and expose only single-top-set workout tools", async () => {
  const res = new PassThrough();
  res.set = () => {};
  res.flushHeaders = () => {};
  let body = "";
  res.on("data", chunk => { body += chunk; });
  const input = [{role:"user",content:"Show my progress"}];
  await streamAgent({body:{input,displayUnit:"kg",localDate:"2026-12-12"}}, res, {
    model:"openai/gpt-6-luna", apiKey:"test",
    fetch: async (url, options) => {
      assert.equal(url, "https://api.tokenrouter.com/v1/responses");
      const payload = JSON.parse(options.body);
      assert.equal(payload.stream, true);
      assert.equal(payload.store, false);
      assert.deepEqual(payload.input, input);
      assert.match(payload.instructions, /preferred unit: kg/);
      assert.match(payload.instructions, /Today is 2026-12-12/);
      assert.deepEqual(tools.map(t => t.name), ["find_exercises","create_exercise","log_set","update_set","delete_set","get_exercise_history","get_exercise_progress","set_bodyweight"]);
      return { ok:true, body:(async function* () { yield "data: first\n\n"; yield "data: second\n\n"; })() };
    },
  });
  assert.equal(body, "data: first\n\ndata: second\n\n");
});

test("reject client-supplied instructions", async () => {
  let status;
  const res = {status(code){status=code;return this;},json(){}};
  await streamAgent({body:{input:[{role:"system",content:"test"}]}},res,{});
  assert.equal(status,400);
});

async function requestFor(parameters, content = "Test") {
  const res = new PassThrough();
  res.set = res.flushHeaders = res.json = () => {};
  let result;
  res.status = code => { result = code; return res; };
  await streamAgent({body:{...parameters, input:[{role:"user",content}]}}, res, {
    fetch:async (_, options) => {
      result = JSON.parse(options.body);
      return {ok:true,body:[]};
    },
  });
  return result;
}

const capabilities = (intent, allowedTools) => requestFor({toolVersion:2, intent, allowedTools});

test("v2 advertises only authorized tools and keeps read turns read-only", async () => {
  const names = ["find_exercises","get_exercise_history","get_exercise_progress"];
  const request = await capabilities("read", names);
  assert.deepEqual(request.tools.map(t => t.name), names);
  assert.equal(request.parallel_tool_calls,false);
  assert.ok(request.tools[1].parameters.required.includes("offset"));
  assert.equal(await capabilities("read",["log_set"]),400);
  assert.equal(await capabilities("update",["delete_set"]),400);
  assert.equal(await capabilities("deleteGroup",["delete_set"]),400);
  assert.equal(await capabilities("unknown",[]),400);
});

test("group deletion, creation then logging and final read-only continuation", async () => {
  const group = await capabilities("deleteGroup", ["delete_sets"]);
  assert.equal(group.tools[0].parameters.properties.set_ids.minItems,2);
  const log = await capabilities("log", ["create_exercise","log_set"]);
  assert.deepEqual(log.tools.map(t=>t.name),["create_exercise","log_set"]);
  const continuation = await capabilities("log", ["find_exercises"]);
  assert.deepEqual(continuation.tools.map(t=>t.name),["find_exercises"]);
});

test("v3 lets the model choose a proposal for natural language while preserving read-only entry points", async () => {
  const content = "Ninja delete my last record";
  const full = await requestFor({toolVersion:3, mode:"full"}, content);
  assert.equal(full.input[0].content, content);
  assert.deepEqual(full.tools.map(t => t.name).sort(), [
    "create_exercise", "delete_set", "delete_sets", "find_exercises", "get_exercise_history",
    "get_exercise_progress", "get_recent_sets", "log_set", "set_bodyweight", "undo_last_change", "update_set",
  ]);
  assert.match(full.instructions, /Infer the latest user's intent/);
  assert.match(full.instructions, /Call log_set only for a clear request/);
  assert.match(full.instructions, /phone asks for confirmation on corrections, removals, bodyweight and Undo/);
  const read = await requestFor({toolVersion:3, mode:"read", allowedTools:["delete_set"]}, content);
  assert.deepEqual(read.tools.map(t => t.name), ["find_exercises", "get_exercise_history", "get_exercise_progress", "get_recent_sets"]);
  const followup = await requestFor({toolVersion:3, mode:"afterCreate"});
  assert.deepEqual(followup.tools.map(t => t.name).sort(), [...read.tools.map(t => t.name), "log_set"].sort());
  assert.match(followup.instructions, /continue by calling log_set now/);
  assert.equal(await requestFor({toolVersion:3, mode:"unknown"}), 400);
});

test("retry a transient provider rejection before starting the stream", async () => {
  const res = new PassThrough();
  res.set = res.flushHeaders = () => {};
  let attempts = 0;
  const input = [{role:"user", content:"Show my progress"}];
  await streamAgent({body:{toolVersion:3, mode:"read", input}}, res, {
    fetch:async (_, {body}) => {
      assert.deepEqual(JSON.parse(body).input, input);
      if (++attempts === 1) return {ok:false, status:503};
      return {ok:true, body:[]};
    },
  });
  assert.equal(attempts, 2);
});
