const betaApp = "1:27482538556:ios:babb594d8ccf4ec2c17939";

// Only beta requires App Check. Older production clients still use the original contract.
async function validBetaToken(token, verify) {
  if (!token) return false;
  try {
    return (await verify(token)).appId === betaApp;
  } catch {
    return false;
  }
}

module.exports = { validBetaToken };
