# Log: 2026-12-09-guard-cd-paths

Appended by `.oomm/oomm.sh`, never edited by hand. Git merges this file with the `union`
driver (see `.gitattributes`), so rows added on different branches never conflict. Times are UTC.

| When (UTC) | Phase | Note | Who |
|------------|-------|------|-----|
| 2026-12-09T12:05Z | requirement | Work item created (bug). | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T12:06Z | requirement | Requirement written: cd ignored when resolving write targets (wrong allows and wrong blocks). Next: plan. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T12:06Z | plan | Waiting on: tech-lead: approve plan | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T12:27Z | plan | Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the plan". Next: implement. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T12:27Z | implement | Plan approved. Next: review. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T12:27Z | implement | Reopened at 'implement': Advanced to review by mistake right after the plan approval, before any code was written. Approvals from here on were cleared. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T12:42Z | implement | Implemented; all suites pass (e2e 226, tools 120, ci 106, install 62, init 42, reports 43, related 37, tracker 89, demo 14, evals 165x2); e2e 226/0 on /bin/bash 3.2. Next: review. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T14:46Z | plan | Reopened at 'plan': Approach changed after four review rounds: never follow cd (Hem chose 'Never follow cd'); following cd kept opening new bypasses. Approvals from here on were cleared. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T14:46Z | plan | Waiting on: tech-lead: approve plan (revision 2) | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T14:54Z | plan | Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the plan". Next: implement. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T15:11Z | implement | Plan revision 2 implemented; all suites pass (e2e 244 on bash 5 and 3.2, tools 120, ci 106, install 62, init 42, reports 43, related 37, tracker 89, demo 14, evals). Next: review. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T17:20Z | plan | Reopened at 'plan': Plan changed after its approval: block message and documented limits added (items 8-9); the round 7 exception was dropped after round 8 showed it bypassable (Hem chose 'Drop the exception'). Approvals from here on were cleared. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T17:20Z | plan | Waiting on: tech-lead: approve plan (revision 2, items 1-9) | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T18:16Z | plan | Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the plan". Next: implement. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T18:16Z | implement | Code matches plan revision 2 (items 1-9): exception dropped, attack cases tested; e2e 265/0 on bash 5 and 3.2. Next: review. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T18:52Z | review | Review approved in round 12 (rounds 1-12 in review.md); e2e 275/0 on bash 3.2. Next: qa. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T19:02Z | qa | QA passed (qa.md): e2e 275/0, all suites pass on bash 3.2; no defects. Next: release. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T19:03Z | release | Waiting on: tech-lead: approve release | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-09T19:08Z | release | Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the release". Next: done. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T04:52Z | implement | Reopened at 'implement': Ubuntu CI: the guard skips any /tmp path as a temp file before checking it's inside the repository (on main too). Hem chose 'Fix the guard (Recommended)'.. Approvals from here on were cleared. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T04:56Z | implement | Temp-folder skip removed (outside-repository check covers temp files); repository under /tmp tested; e2e 277/0 on bash 3.2. Next: review. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T05:01Z | review | Round 13 approved the CI fix; docs-only follow-ups (known issue item 8, CHANGELOG). Next: qa. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T05:11Z | qa | QA re-run passed after the CI fix: e2e 277/0, all suites pass on bash 3.2. Next: release. | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T05:11Z | release | Waiting on: tech-lead: approve release | Hem Singh <hemsingh81@gmail.com> |
| 2026-12-10T05:45Z | release | Approved by Hem Singh <hemsingh81@gmail.com>: "Approve the release". Next: done. | Hem Singh <hemsingh81@gmail.com> |
