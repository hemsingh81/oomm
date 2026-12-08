# Requirement: oomm.sh new takes an option as the title

## Bug
`oomm.sh new <id> <tier> --parent <id>` (title forgotten) creates an item titled "--parent".

**Reproduce:** `oomm.sh new X-2 bug --parent` → `title: --parent` in `docs/work/X-2/work.md`.
**Expected:** refused with a message saying it looks like an option; nothing created.
**Found by:** QA of docs/work/2026-12-08-dogfooding-fixes/ (logged in docs/improvements/engine-flags-as-notes.md).
