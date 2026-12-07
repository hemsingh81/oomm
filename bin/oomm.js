#!/usr/bin/env node
// npx oomm-ai-kit [<path-to-repo>] [--tools <list>|all] [--upgrade] [--init|--no-init]
// Runs the installer shipped in this package with bash. Without a path, installs into the current folder.
"use strict";
const { spawnSync } = require("node:child_process");
const path = require("node:path");

const installer = path.join(__dirname, "..", "install.sh");
let args = process.argv.slice(2);
const wantsHelp = args.some((a) => a === "-h" || a === "--help");
if (!wantsHelp && (args.length === 0 || args[0].startsWith("-"))) args = [".", ...args];

const run = spawnSync("bash", [installer, ...args], { stdio: "inherit" });
if (run.error) {
  console.error(
    run.error.code === "ENOENT"
      ? "oomm: bash is required. On Windows, run this from Git Bash or WSL."
      : `oomm: ${run.error.message}`
  );
  process.exit(1);
}
process.exit(run.status === null ? 1 : run.status);
