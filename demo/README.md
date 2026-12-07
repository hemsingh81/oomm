# The Oomm demo

`make-demo.sh` builds a small to-do API whose fictional four-person team works with Oomm:

| Person | Role |
|--------|------|
| Asha Rao | product owner |
| Ben Okafor | tech lead |
| Chen Wei | developer |
| Dana Silva | QA |

Each step is made with `oomm.sh` and committed by whoever did it, so the history, documents and
approvals are the ones a real team would have. The script leaves work at these stages:

| Branch | Work item | Where it is |
|--------|-----------|-------------|
| `main` | TRIV-1, a trivial README fix | done and merged |
| `feature/due-dates` | DUE-1, a feature | spec, plan and implementation plan approved; code and tests written; waiting for review |
| `bug/blank-titles` | BUG-2, a bug | fixed, reviewed and security-checked; in QA |
| `initiative/shared-lists` | SHARE-1, an initiative | discovery written; waiting for the go / no-go |

## Build it

```bash
bash demo/make-demo.sh ../oomm-demo --approver <your-github-handle>
```

`--approver` adds you to the team as product owner and tech lead, so you can approve its pull requests
with `/oomm approve` comments. It needs bash, git, jq and perl; node 18 or newer runs the app's tests
(`npm test`). The script also writes `dashboard.html`, the team dashboard; open it in a browser.

Then, in the demo, try the reports: `bash .oomm/oomm.sh metrics` (delivery metrics), `bash .oomm/oomm.sh audit`
(every approval, with who gave it and their words) and `bash .oomm/oomm.sh notify digest --dry-run` (the
Slack or Teams message, printed instead of posted).

## Put it on GitHub

1. Create an empty repository, then push every branch:
   `git remote add origin <url> && git push --all origin`.
2. Open pull requests for `feature/due-dates` and `bug/blank-titles`. Oomm's check comments on each one
   with its stage and what's missing: neither can merge until its release is approved.
3. For the dashboard: Settings, Pages, Source: **GitHub Actions**, then run the *oomm* workflow from the
   Actions tab (or wait for the weekday run).

`tests/demo.sh` builds the demo and runs Oomm's pull request check on each branch, so the demo keeps
working as Oomm changes.
