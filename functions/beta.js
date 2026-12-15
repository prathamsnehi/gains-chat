const betaApp = "1:27482538556:ios:babb594d8ccf4ec2c17939";

function isBeta(env) {
  const project = env.GCLOUD_PROJECT || env.GOOGLE_CLOUD_PROJECT;
  if (env.BETA_REVISION && project && project !== "gains-chat-beta") {
    throw Error("Refusing beta configuration outside the beta project");
  }
  return project === "gains-chat-beta" || Boolean(env.BETA_REVISION);
}

// Only beta requires App Check. Older production clients still use the original contract.
async function validBetaToken(token, verify) {
  if (!token) return false;
  try {
    return (await verify(token)).appId === betaApp;
  } catch {
    return false;
  }
}

module.exports = { isBeta, validBetaToken };
