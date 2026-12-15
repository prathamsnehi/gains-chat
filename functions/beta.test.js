const test = require("node:test");
const assert = require("node:assert/strict");
const { isBeta, validBetaToken } = require("./beta");

test("only the registered beta iOS app can use beta chat", async () => {
  const valid = async () => ({ appId: "1:27482538556:ios:babb594d8ccf4ec2c17939" });
  assert.equal(await validBetaToken("", valid), false);
  assert.equal(await validBetaToken("invalid", async () => { throw Error(); }), false);
  assert.equal(await validBetaToken("wrong", async () => ({ appId: "other" })), false);
  assert.equal(await validBetaToken("token", valid), true);
});

test("beta and production have separate runtime configuration", () => {
  assert.equal(isBeta({GCLOUD_PROJECT: "gains-chat"}), false);
  assert.equal(isBeta({GOOGLE_CLOUD_PROJECT: "gains-chat-beta"}), true);
  assert.equal(isBeta({BETA_REVISION: "abc"}), true);
  assert.throws(() => isBeta({GCLOUD_PROJECT: "gains-chat", BETA_REVISION: "abc"}));
});
