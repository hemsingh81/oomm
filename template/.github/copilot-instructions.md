<!-- oomm:start -->
# Development process: read AGENTS.md first

This repository uses the **Oomm** development process. Its instructions are in `AGENTS.md` at the repository
root: **read it and follow it for every request**, whether or not the person mentions a process.

If you can't read files (some chat views), the essentials:
- `oomm-init`, `oomm-status` and `oomm-sync` at the start of a message are reserved commands: run the skill of
  the same name (`.agents/skills/<name>/SKILL.md`).
- Every request: if you can run commands, first run `bash .oomm/oomm.sh route "<the request>"` and do what
  it says. It names the work item, its phase and the skill to use.
- Code changes need a work item whose approvals are recorded (`docs/work/<id>/work.md`); move work along
  only with `bash .oomm/oomm.sh` (never edit phases or approvals by hand). Before finishing, run
  `bash .oomm/oomm.sh check`.
<!-- oomm:end -->
