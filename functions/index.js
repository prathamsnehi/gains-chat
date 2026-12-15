const { onRequest } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const { chatOptions, handleChat } = require("./chatCore");
const { streamAgent } = require("./agent");

const { validBetaToken } = require("./beta");
const { initializeApp } = require("firebase-admin/app");
const { getAppCheck } = require("firebase-admin/app-check");
const beta = Boolean(process.env.BETA_REVISION) || process.env.GCLOUD_PROJECT === "gains-chat-beta";
if (beta) initializeApp();

const key = defineSecret("TOKENROUTER_API_KEY");

exports.chat = onRequest({
  region: chatOptions.region,
  timeoutSeconds: 60,
  secrets: [key],
  // The internal beta serves a single tester. Keep production scaling unchanged.
  ...(beta ? {minInstances: 0, maxInstances: 1, concurrency: 2} : {}),
}, async (req,res) => {
  if (beta) {
    // A content fingerprint lets the release job skip unchanged deployments.
    res.set("X-Beta-Revision", process.env.BETA_REVISION || "unknown");
    const valid = await validBetaToken(req.get("X-Firebase-AppCheck"),
      token => getAppCheck().verifyToken(token));
    if (!valid) return res.status(401).json({error:"App Check required."});
  }
  if (req.method !== "POST") return res.status(405).json({error:"POST only."});
  const deps = {apiKey:key.value(), model:"openai/gpt-6-luna", fetch:global.fetch};
  try {
    if (req.body?.input) await streamAgent(req,res,deps);
    else await handleChat(req,res,deps);
  } catch {
    if (!res.headersSent) res.status(502).json({error:"Assistant unavailable."});
    else res.end();
  }
});
