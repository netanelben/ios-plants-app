/**
 * Test a Google AI Studio Gemini key (AQ. or AIza).
 *
 *   node scripts/test-gemini.mjs
 *
 * Reads GEMINI_API_KEY from the environment, or the first CLI arg.
 * Lists models, then tries generateContent on a few Flash IDs.
 */

const KEY = process.env.GEMINI_API_KEY || process.argv[2] || "";
if (!KEY) {
  console.error("Usage: GEMINI_API_KEY=... node scripts/test-gemini.mjs");
  process.exit(1);
}

const BASE = "https://generativelanguage.googleapis.com/v1beta";
const MODELS = [
  "gemini-3.8-flash",
  "gemini-3.7-flash",
  "gemini-3.6-flash",
  "gemini-3.5-flash",
  "gemini-flash-latest",
  "gemini-2.5-flash",
];

async function gemini(path, { method = "GET", body } = {}) {
  const url = `${BASE}${path}`;
  const res = await fetch(url, {
    method,
    headers: {
      "Content-Type": "application/json",
      "x-goog-api-key": KEY,
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json;
  try {
    json = JSON.parse(text);
  } catch {
    json = text;
  }
  return { status: res.status, json };
}

async function main() {
  console.log("Key prefix:", KEY.slice(0, 6) + "…");
  console.log("\n1) GET /models");
  const listed = await gemini("/models");
  console.log("   HTTP", listed.status);
  if (listed.status !== 200) {
    console.log(JSON.stringify(listed.json, null, 2));
    process.exit(1);
  }

  const names = (listed.json.models || [])
    .map((m) => m.name?.replace(/^models\//, ""))
    .filter(Boolean);
  console.log("   flash models:", names.filter((n) => n.includes("flash")).slice(0, 20).join(", ") || "(none)");

  const payload = {
    contents: [{ parts: [{ text: "Reply with the single word: ok" }] }],
  };

  console.log("\n2) POST generateContent");
  for (const model of MODELS) {
    const result = await gemini(`/models/${model}:generateContent`, {
      method: "POST",
      body: payload,
    });
    const snippet =
      result.json?.candidates?.[0]?.content?.parts?.[0]?.text ||
      result.json?.error?.message ||
      JSON.stringify(result.json).slice(0, 180);
    console.log(`   ${model.padEnd(22)} HTTP ${result.status}  ${snippet}`);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
