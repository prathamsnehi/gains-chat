const assert = require("node:assert/strict");
const test = require("node:test");
const fs = require("node:fs");
const path = require("node:path");
const {
  TOKENROUTER_URL,
  chatOptions,
  buildMessages,
  handleChat,
} = require("./chatCore");

function response() {
  return {
    statusCode: 0,
    body: undefined,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  };
}

test("a question reaches TokenRouter without an App Check token", async () => {
  assert.equal(chatOptions.enforceAppCheck, false);
  let called = false;
  const res = response();
  await handleChat(
    { method: "POST", body: { text: "what did I bench", lifts: [] }, headers: {} },
    res,
    {
      apiKey: "secret",
      model: "openai/gpt-5-mini",
      fetch: async () => {
        called = true;
        return { ok: true, json: async () => ({ choices: [{ message: { content: "No matching lifts." } }] }) };
      },
    },
  );
  assert.equal(called, true);
  assert.equal(res.statusCode, 200);
});

test("a question is sent to TokenRouter with only the supplied lifts", async () => {
  let sent;
  const res = response();
  await handleChat(
    {
      method: "POST",
      headers: { "x-firebase-appcheck": "token" },
      body: {
        text: "what was the last weight I did on the bench press",
        lifts: [
          {
            exerciseName: "Barbell Bench Press",
            weight: 165,
            reps: 5,
            unit: "lb",
            performedAt: "2024-05-01T12:00:00Z",
          },
          { exerciseName: "", weight: 1, reps: 1 },
        ],
      },
    },
    res,
    {
      apiKey: "secret",
      model: "openai/gpt-5-mini",
      fetch: async (url, options) => {
        sent = { url, options };
        return {
          ok: true,
          json: async () => ({
            choices: [{ message: { content: "It was 165 lb for 5 reps." } }],
          }),
        };
      },
    },
  );
  assert.equal(sent.url, TOKENROUTER_URL);
  const body = JSON.parse(sent.options.body);
  assert.equal(body.model, "openai/gpt-5-mini");
  assert.equal(sent.options.headers.Authorization, "Bearer secret");
  assert.match(body.messages[0].content, /Barbell Bench Press, 165 lb × 5/);
  assert.match(body.messages[0].content, /2024-05-01: Barbell Bench Press/);
  assert.match(body.messages[0].content, /Never invent lifts/);
  assert.equal(res.statusCode, 200);
  assert.equal(res.body.message, "It was 165 lb for 5 reps.");
});

test("the prompt refuses to treat missing records as another exercise", () => {
  const messages = buildMessages("what did I curl", []);
  assert.match(messages[0].content, /No matching records/);
  assert.match(messages[0].content, /Never claim you logged a set/);
});

test("the preserved privacy policy is what Hosting will serve", () => {
  const policy = fs.readFileSync(
    path.join(__dirname, "../hosting/public/privacy-policy.html"),
    "utf8",
  );
  const firebase = JSON.parse(
    fs.readFileSync(path.join(__dirname, "../firebase.json"), "utf8"),
  );
  assert.match(policy, /Privacy Policy for Gains Chat/);
  assert.equal(firebase.functions[0].source, "functions");
  assert.equal(firebase.hosting.public, "hosting/public");
  assert.equal(firebase.hosting.cleanUrls, true);
  assert.deepEqual(firebase.hosting.rewrites, [
    { source: "/chat", function: { functionId: "chat", region: "us-central1" } },
  ]);
});
