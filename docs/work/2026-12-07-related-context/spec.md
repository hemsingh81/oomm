# Spec: Related context for a work item

## Summary
`oomm.sh related <id>` lists the knowledge-base pages and past work items that share code with work
item `<id>`, most overlap first, so the assistant reads only those. The phase skills call it.

## Scope
**In:**
- The command, its output (text and `--json`), and options `--files <path>...` and `--limit N`.
- Calling it from the intake, plan, implement and review skills, and listing it in `AGENTS.md` and SETUP.

**Out:** semantic or text similarity search; embeddings; an MCP server; changing any file.

## Behaviour
1. **The item's files** are, together:
   - files changed on the item's branch against the default branch (committed, staged, unstaged and
     untracked), when run on that branch;
   - otherwise the files changed by commits that touched `docs/work/<id>/`;
   - repository paths named in back-ticks in its `plan.md` and `implementation-plan.md` that exist;
   - any `--files` given (then the above are still added).
   Files under `docs/` are ignored (the item's own documents are not code).
2. **Knowledge-base pages:** every page with `sources:` (same pages as `drift`) whose source path
   equals or is a folder prefix of one of the item's files. Shown with its kind (folder: `adr`,
   `known-issues`, `improvements`, `architecture`, ...), title, status if it has one, and the shared
   files.
3. **Past work items:** all other items whose code changes share files with the item, with their tier, phase, title, and which of
   `retro.md` / `plan.md` exist, so the assistant can open the lesson rather than the whole item.
4. **Ranking:** most shared files first, then most recent. Default limit 5 per group; `--limit N`.
5. **Nothing found:** says so in one line and suggests `--files`. Unknown id: error, exit 1.
6. Output is short: one line per entry, at most 2 shared files shown per entry, plus "+N more".

## Acceptance criteria
| ID | Given | When | Then |
|----|-------|------|------|
| AC-1 | an ADR with `sources: src/billing/` and an item whose branch changes `src/billing/tax.js` | `related <id>` | the ADR is listed with kind adr and shared file src/billing/tax.js |
| AC-2 | a known issue whose sources don't overlap | `related <id>` | it is not listed |
| AC-3 | a finished item whose commit changed `src/billing/tax.js` and has `retro.md` | `related <id>` | it is listed with its title and "retro" |
| AC-4 | two pages, one sharing 2 files and one sharing 1 | `related <id>` | the one sharing 2 comes first |
| AC-5 | more matches than the limit | `related <id> --limit 1` | one entry per group and "+N more" |
| AC-6 | not on the item's branch, item merged earlier | `related <id>` | files come from the commits that touched docs/work/<id>/ |
| AC-7 | a plan.md naming `` `src/api/x.js` `` (exists) | `related <id>` before any code change | pages for src/api/x.js are listed |
| AC-8 | `--files src/other.js` | `related <id> --files src/other.js` | matches for that file are included |
| AC-9 | `--json` | `related <id> --json` | valid JSON with `files`, `pages`, `items` |
| AC-10 | nothing overlaps | `related <id>` | one "nothing related" line, exit 0 |
| AC-11 | unknown id | `related nope` | error, exit 1 |
| AC-12 | skills | after the change | intake, plan, implement and review skills tell the assistant to run it; AGENTS.md lists it |

## Non-functional requirements
| Area | Target |
|------|--------|
| Performance (latency, throughput) | under 2 s with 200 work items and 100 pages (measured in tests on a generated repo) |
| Scalability / capacity | linear in items and pages |
| Availability / reliability | read-only; never fails a phase: errors are messages |
| Security and privacy | n/a (reads the local repository) |
| Accessibility | n/a |
| Compatibility (browsers, devices, API versions) | bash 3.2 (macOS) and 5; BSD and GNU tools |
| Localisation | n/a |
| Observability (what must be visible) | n/a |
| Compliance / audit | n/a |

## Success metric
During dogfooding and the pilot, the assistant's phase notes cite related pages found by the command,
and the review of AGENTS.md size can drop "skim the knowledge base" wording.

## Approval
Recorded by `oomm.sh approve`, not here: who and when in `work.md`, their words in `log.md`.
