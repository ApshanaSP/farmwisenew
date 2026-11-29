/**
 * Used by start-fast.bat (double-click start) before anything else, so a fresh download of the repo starts too.
 * Plain Node with no packages, so it runs before `npm install`.
 *
 *  1. Node.js must be 22.13 or newer (the AWS store uses node:sqlite).
 *  2. .env: when there is none, .env.aws.example is copied to .env and the window asks for the two team secrets.
 *     With DATA_BACKEND=aws (the quick start) REFRESH_API_KEY must be filled in, or the site cannot load any data.
 *  3. The AI search model: a clone without Git LFS holds a small text placeholder instead of the 280 MB model, and the
 *     model then fails to load. The placeholder folder is removed, and the model downloads itself on first use.
 *  4. Says whether `npm install` is needed: no node_modules yet, or package-lock.json changed since the last install.
 *
 * Exit codes (read by start-fast.bat): 0 ready, 1 run npm install first, 2 stop (the message says why),
 * 3 stop and open .env in Notepad.
 */
const fs = require("fs");
const path = require("path");

const app = path.join(__dirname, "..");
const at = (...p) => path.join(app, ...p);

function stop(code, lines) {
  console.log("");
  for (const l of lines) console.log("  " + l);
  console.log("");
  process.exit(code);
}

// 1. Node.js version
const [major, minor] = process.versions.node.split(".").map(Number);
if (major < 22 || (major === 22 && minor < 13)) {
  stop(2, [
    `Node.js ${process.versions.node} is too old: District IQ needs Node.js 22 (22.13 or newer).`,
    "Install the 22.x LTS from https://nodejs.org, close this window, then double-click start-fast.bat again.",
  ]);
}

// 2. .env
const envFile = at(".env");
if (!fs.existsSync(envFile)) {
  const example = at(".env.aws.example");
  if (!fs.existsSync(example)) stop(2, [".env is missing and there is no .env.aws.example to start it from."]);
  fs.copyFileSync(example, envFile);
  stop(3, [
    "First start: created chennai-grievance-portal-main\\.env from .env.aws.example.",
    "Notepad opens it now. Fill in the two team secrets (ask the project owner):",
    "    REFRESH_API_KEY=...",
    "    AADHAAR_ENCRYPTION_KEY=...",
    "Save the file, close Notepad, then double-click start-fast.bat again.",
  ]);
}
const env = {};
for (const line of fs.readFileSync(envFile, "utf8").split(/\r?\n/)) {
  const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/);
  if (m) env[m[1]] = m[2].replace(/^(["'])(.*)\1$/, "$2");
}
if ((env.DATA_BACKEND || "mysql").toLowerCase() === "aws" && !env.REFRESH_API_KEY) {
  stop(3, [
    "REFRESH_API_KEY is empty in chennai-grievance-portal-main\\.env, so the site cannot download the team's AWS data.",
    "Notepad opens it now. Fill in REFRESH_API_KEY and AADHAAR_ENCRYPTION_KEY (ask the project owner),",
    "save, close Notepad, then double-click start-fast.bat again.",
  ]);
}

// 3. Git LFS placeholder instead of the AI search model
const model = at(".cache", "models", "Xenova", "multilingual-e5-base", "onnx", "model_quantized.onnx");
try {
  if (fs.statSync(model).size < 10_000 && fs.readFileSync(model, "utf8").startsWith("version https://git-lfs")) {
    fs.rmSync(at(".cache"), { recursive: true, force: true });
    console.log("Removed the AI model placeholder (.cache): the model downloads itself, about 280 MB, the first time it is used.");
  }
} catch { /* no model file: nothing to do */ }

// 4. npm install needed?
const installed = at("node_modules", ".package-lock.json");
if (!fs.existsSync(at("node_modules", "next", "package.json")) || !fs.existsSync(installed)) process.exit(1);
if (fs.statSync(at("package-lock.json")).mtimeMs > fs.statSync(installed).mtimeMs + 1000) {
  console.log("package-lock.json changed since the last install (a git pull?): installing the packages again.");
  process.exit(1);
}
process.exit(0);
