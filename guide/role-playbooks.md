# Role playbooks

One section per role: what you own, what you approve, what you say to your assistant, and what a normal day
looks like. Each section names the character who plays that role in the story and the chapters to reread.

What you may approve comes from `team.approvers`, and the stages you usually own from `team.phase_owners`,
both in `.oomm/config.json`. The tables below are the Standard defaults; your team may have changed them with
`oomm-init team`. A person can hold several roles. `bash .oomm/oomm.sh process` prints your team's actual
setup, with names.

---

## Product owner · *Kavita Sharma*

| | |
|---|---|
| **You own** | discovery, breakdown, delivery, outcome |
| **You approve** | discovery ⛔, spec ⛔, breakdown ⛔, release ⛔ |
| **You don't need** | an AI tool, a terminal, or to learn any command |

**What you say** (to an assistant, or to a teammate who records it):
- "We want office admins to order lunch for their whole team."
- "Approve the spec for PG-101: …", always with your reasons. Your words are recorded exactly.
- "What needs me?" · "Where is PG-103?" · "Did Team Lunch hit its goals?"
- "How long do approvals take?" · "Who approved what this quarter?" (delivery metrics and the approvals
  audit). Without an assistant: the team dashboard page and the Slack or Teams messages, if your team set
  them up.
- "Add the top-up slice; it goes after PG-101." (A scope change to an initiative.)

**Your week**
- Read the daily GitHub issue *Oomm: work needing attention*: anything waiting on you shows up there.
- Approve on the pull request: comment `/oomm approve <phase>`, with your reasons on the next lines.
- Draft discovery or release notes in Claude on claude.ai from an `oomm.sh pack <id> --phase <phase>`
  brief that a teammate generates for you.

**Watch out for**
- Approving without reading. Your approval is attached to a specific document and build. If it changes
  afterwards, it comes back to you (`reset`).
- Changing your mind silently. Changing your mind is fine; say it, so the item is reset and the change is
  visible.
- Going on leave without delegating. Name another allowed approver, and write the delegation down.

**Reread:** Chapters 1, 3, 5 (spec in standup), 6 (change of mind), 8 (release), 12 (scene 3), 14.

---

## Business analyst · *Neha Agarwal*

| | |
|---|---|
| **You own** | requirement (including the PRD for an initiative), spec |
| **You approve** | spec ⛔ (with the product owner) |
| **Your assistant does** | reads the ticket, the parent initiative and the knowledge base before it drafts; asks you what it can't know; records decisions in *Context and decisions* |

**What you say**
- "Write the requirement for PG-130." · "Write the PRD for PG-100." · "Reproduce the issue Sunita reported."
- "What does the refund flow do today?" (a question: no work item)
- "Add 'co-admin' to the glossary." · "Log a known issue: …" (knowledge: no work item)

**Your week**
- Turn requests into requirements, and requirements into testable acceptance criteria (Given / When / Then),
  with non-functional targets and screens.
- Present specs for approval; run `wait` so that the board shows who the item is waiting on.
- Record what was decided in meetings and chats, with what, who, when and the source.

**Watch out for**
- Copying the PRD into every child item. Point to it instead.
- Answering "what happens if the admin is on leave?" in a meeting and not writing it down.

**Reread:** Chapters 3 (PRD), 5 (requirement and spec), 6 (spec change), 10 (bug reproduction), 12
(scenes 3 and 6).

---

## Tech lead · *Vikram Malhotra*

| | |
|---|---|
| **You own** | plan (technical design, target architecture, root cause), release, retro |
| **You approve** | plan ⛔, breakdown ⛔, impl-plan ⛔, release ⛔; an **expedite** in an emergency; **confirm-expedite** after it |
| **You set up** | the process (`oomm-init`, or `oomm.sh init` in a terminal), the roster, the GitHub workflow, protected branches, CODEOWNERS if needed; optionally the dashboard on GitHub Pages and the Slack or Teams webhook secret |

**What you say**
- `oomm-init` (or `oomm-init team`, `oomm-init stages`, …) to set up or change the process.
- "Pick up PG-101, the plan." · "Approve the plan for PG-101: …"
- "Review PR 42." (an ad-hoc review if it's not at review)
- "Is PG-101 ready to ship?" · "Run the retro for PG-101."
- "Where does our work wait?" (`oomm.sh metrics`) · "Export the approvals for the auditors"
  (`oomm.sh audit --csv`).
- `oomm-sync` once a month.

**Your week**
- Design with the `author` subagent on the deep model: you have the conversation, it drafts. Put
  significant decisions in ADRs.
- In every plan, list the knowledge-base pages that will change (*Knowledge base impact*).
- Approve implementation plans, or let developers approve them once the team is ready.
- In an incident: decide on expedite quickly, in words that can be recorded.
- After an incident: insist on a blameless postmortem with action items tracked as work items.

**Watch out for**
- Approving your own plan with nobody else reading it. If you're the only tech lead, get a second pair of
  eyes, and record their points.
- Letting `--no-verify` or hand-edited approvals become normal. If approvals must be provable, turn on
  `approvals_via_pr` and CODEOWNERS (Chapter 12).

**Reread:** Chapters 2, 3 (target architecture), 4 (whether to reset), 5 (plan), 8 (release), 11 (expedite
and postmortem), 12, 13 (`oomm-sync`), 14.

---

## Developer · *Rohit Verma, Ananya Mishra, Siddharth Tiwari (and Pooja, as a second role)*

| | |
|---|---|
| **You own** | impl-plan, implement, spike, review, security (each run with independent subagents) |
| **You approve** | impl-plan ⛔ (if your team allows it) |
| **You can't** | change code before the approvals before implement are recorded (except in a spike); change code after the release is approved (without `reset`); edit approval lines by hand |

**What you say**
- "Let's implement the payment reminders." · "Continue PG-101." · "Pick up PG-103."
- "Fix the login timeout." (intake picks bug or hotfix)
- "Can we pay with a company wallet?" (intake picks spike)
- "Review PG-101." · "Run the security review for PG-101."
- "We decided to use a ledger table; record it." (an ADR)

**Your day**
1. "Pick up <id>": the assistant switches branch, runs `take`, reads *Handoff* and *Context and decisions*.
2. Test first. The `runner` subagent runs the suites and reports only what matters; paste real output.
3. Update the docs named in the plan **in the same change** as the code; check with `oomm.sh drift`.
4. Commit when `ai_may_commit` allows the assistant to, or commit yourself what it proposes. Push early;
   open a draft pull request.
5. Before you stop: rewrite the Handoff. The stop hook won't let you leave the placeholder.

**Watch out for**
- "It's only a small change." Let intake pick the tier; when unsure, it picks the higher one.
- Adding something the plan doesn't know about, such as a route, a table or a call. Tests and reviewers
  follow the plan (Chapter 7).
- Retrying operations that move money. Timeouts always; retries only when the operation is idempotent;
  idempotency keys (Chapter 11).
- Editing a generated tool file. Edit `AGENTS.md`, skills or agents, then `tools sync`.

**Reread:** Chapters 4 (spike), 5 (impl-plan), 6 (implement), 7 (review and security), 10 (root cause), 11
(exception handling), 12 (every scene), 13 (trivial and tech).

---

## QA · *Pooja Saxena*

| | |
|---|---|
| **You own** | qa (with the `qa` subagent); `test` items (automated tests only) |
| **You approve** | qa, **if** your team makes it a gate (PG did in Chapter 14) |
| **A second role?** | If you write automated tests yourself, ask for the `developer` role too, as Pooja has: then a `test` item doesn't hand implement over to a developer |
| **You can** | test anything at any time in **ad-hoc mode** (a report, no phase change, no product code) |

**What you say**
- "Let's test the group order." (phase mode if it's in qa; ad-hoc otherwise)
- "Write regression tests for the budget maths." (a `test` item: test files only)
- "Log a known issue: export times out over 5,000 rows." (knowledge: no work item)

**Your week**
- In phase mode: `test-cases.md` with every acceptance criterion covered at least once, the build and the
  environment recorded, evidence pasted. Real data: odd paise, edge times, two timezones.
- On a failure: the item goes back with `reset <id> implement "<defect>"`; it comes back to you through
  review.
- Out-of-scope defects become known issues **the same day**, with severity and workaround.

**Watch out for**
- "Works on my machine." It's not evidence until it's pasted from the environment that matters.
- Notes about **existing** behaviour left in the wrong item (Chapter 10). Make them known issues.

**Reread:** Chapters 7 (QA, ad-hoc, `test` item), 10 (reproduction), 11 (focused regression under
pressure), 14 (QA gate).

---

## DevOps · *Arjun Chauhan*

| | |
|---|---|
| **You own** | deploy, monitor; incidents start with you |
| **You approve** | nothing by default (deploys follow the release approval) |
| **You decide, with the product owner** | keep, ramp, flag off or roll back |

**What you say**
- "PG-101 is merged; deploying to staging." · "PG-101 is live in prod."
- "How is the team order doing in production?" · "Can we ramp the flag?"
- "Prod is down: checkout hangs since 12:38." (intake → hotfix)
- "Write a runbook for the gateway-latency alert."

**Your week**
- Deploy through the pipeline, recording each environment: version, migrations, smoke test, health.
  Assistants never deploy unless `release.ai_may_deploy` allows it, and even then only with a yes at the
  time.
- Monitor through the watch window against baselines; never accept "looks fine"; never invent a number.
- Make sure every alert has a runbook.
- Post-merge records (deploy, monitor) go on `oomm/<id>-<phase>` branches with docs-only pull requests (or
  straight to `main` if your team set that).

**Watch out for**
- Deploying on Friday afternoon. Decouple deploy from release with flags; turn flags on with a yes at the
  time.
- Running `expedite` without an approver's words. Expedite records their words, and someone must confirm
  afterwards.

**Reread:** Chapters 2 (doctor), 8 (deploy), 9 (monitor), 11 (incident), 13 (tech upgrade).

---

## People outside the roster · *Suresh Bansal (CEO), Shalini Gupta (Support)*

You're not in `team.members`, so you can't approve anything. Everything you say still reaches the work:
- **Report a problem** to anyone with an assistant: it becomes a bug or a hotfix (Chapters 10, 11).
- **Ask a question:** it's answered from the knowledge base, checked against the code (Chapter 13).
- **Make a decision** (as Suresh did on 10 May): the person recording it writes your name, your words and
  where you said it in *Context and decisions* or the outcome.

If you start approving things regularly, ask the tech lead to add you to the roster with the right role.

---

## Everyone

| Habit | Why |
|-------|-----|
| Say what you want in plain words | The prompt hook and the skills work out the rest |
| Push your branch as soon as the work item exists | `oomm-status` and `find` see pushed branches; unpushed work is invisible |
| Write decisions down where they belong | *Context and decisions*, an ADR, a known issue, an improvement. If it isn't written, the team doesn't know it |
| Rewrite the Handoff when you stop | The next person, or the next AI session, starts from it |
| Never work around a hook | Each "no" says what to do instead (Chapter 12) |
| Use the three reserved words | `oomm-init`, `oomm-status`, `oomm-sync` |
