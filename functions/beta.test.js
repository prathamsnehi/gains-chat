const test = require("node:test");
const assert = require("node:assert/strict");
const { validBetaToken } = require("./beta");

test("only the registered beta iOS app can use beta chat", async () => {
  const valid = async () => ({ appId: "1:27482538556:ios:babb594d8ccf4ec2c17939" });
  assert.equal(await validBetaToken("", valid), false);
  assert.equal(await validBetaToken("invalid", async () => { throw Error(); }), false);
  assert.equal(await validBetaToken("wrong", async () => ({ appId: "other" })), false);
  assert.equal(await validBetaToken("token", valid), true);
});
