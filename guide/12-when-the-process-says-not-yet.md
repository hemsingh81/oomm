# Chapter 12 · When the Process Says "Not Yet"

*Flow: **process exceptions**, the moments when a rule stops someone, and what to do instead · Roles: everyone ·
Work items: PG-103 (admin dashboard), PG-107 (recurring orders), and a deliberately forged approval*

Every scene in this chapter happens in March 2027. Each one ends with **what the process did** and **what
to do instead**. Together they cover the questions every team asks in its first month with Oomm.

---

## Scene 1 · "I'll just commit it from the terminal"

### Monday 8 March 2027, 10:10 am

PG-103, the admin dashboard, is at **plan**: Vikram is still writing the technical design. Its milestone,
M2 (everyone gets Team Lunch), has slipped from 1 March to **5 April**. The hotfix week and the top-up slice,
PG-105, came first. Kavita approved the slip as a scope change on PG-100's breakdown, just as she said in
January: "If we slip, we slip the dashboard, not the invoice". Siddharth has a
clear idea of the dashboard's chart and wants to get started.

Claude Code won't edit `app/screens/AdminDashboard.tsx`:

```
Blocked: app/screens/AdminDashboard.tsx can't be changed yet on branch 'feature/PG-103'.
- docs/work/PG-103 (tier feature, phase plan) still needs approval for: plan_approved impl_plan_approved. Finish that document, present it, and record the approval with oomm.sh approve (or oomm.sh expedite for an emergency hotfix).
```

So Siddharth writes the file himself in VS Code and commits from its terminal. The git pre-commit hook
checks every commit, whether Claude Code or a person made it:

```
oomm: commit blocked by the development process (branch 'feature/PG-103').
Code changed without the approvals it needs (1 file(s)):
  - app/screens/AdminDashboard.tsx: - docs/work/PG-103 (tier feature, phase plan) still needs approval for: plan_approved impl_plan_approved. Finish that document, present it, and record the approval with oomm.sh approve (or oomm.sh expedite for an emergency hotfix).
Ask your AI assistant to continue the work item (it knows the next step), or run: bash .oomm/oomm.sh status
Emergency? 'git commit --no-verify' skips this check, but the pull request check will still flag it.
```

He reads the last line, types `git commit --no-verify`, and pushes. Within a minute, the pull request
check on the draft pull request turns red:

> #### ❌ Code changed without the approvals the process needs (1 file(s))
> - `app/screens/AdminDashboard.tsx`: docs/work/PG-103 (tier feature, phase plan) still needs approval for:
>   plan_approved impl_plan_approved. …

Vikram comes over with two cups of chai, which is how everyone knows it's a talk and not a telling-off.

**Vikram:** "The local hooks are guard rails. `--no-verify` exists for real emergencies, like when the hook
itself is broken. The pull request check can't be skipped, and `main` is protected, so nothing merges red.
What were you actually trying to do?"

**Siddharth:** "Try the chart idea before the plan's done."

**Vikram:** "That's a spike, or an ad-hoc sketch in the plan. Not a commit on the feature branch."

Siddharth moves his commit to a throwaway branch, `spike/dashboard-chart`, and shows Vikram the chart that
afternoon. Vikram likes it and puts it in the plan.

**What the process did:** the tool hook blocked the edit; the git hook blocked the commit; the pull request
check caught the commit that skipped the git hook. Three layers, so one bypass isn't enough.
**What to do instead:** finish the current stage, or try the idea in a spike.

---

## Scene 2 · "Could someone type Kavita's name?"

### Monday 8 March 2027, 3:00 pm · A planned drill

In Chapter 2, Kavita asked what would happen if someone typed her name on an approval she never gave. Arjun
asks Vikram if he can try it for real on a throwaway branch, and Vikram agrees. They call it a **drill**.

**Attempt 1:** Arjun asks his assistant to set `plan_approved: true` in PG-103's `work.md`. The edit hook
refuses:

```
Blocked: docs/work/PG-103/work.md would change a phase, approval or expedite record by hand:
…
These change only through .oomm/oomm.sh (advance, approve --quote, reset, expedite, confirm-expedite),
which check the order of phases and the approver's role. Edit the other parts of work.md freely.
```

**Attempt 2:** he opens `work.md` in a plain text editor, writes `plan_approved: true` and
`plan_approved_by: Arjun Chauhan <arjun@pg.example>`, commits and pushes. The pull request check
compares the new approval with the roster **on `main`**:

> #### ❌ Approvals that can't be accepted
> - PG-103, plan: Arjun Chauhan <arjun@pg.example> (roles: devops) can't approve 'plan'. Allowed
>   roles: tech-lead. People who can: Vikram Malhotra.

**Attempt 3:** he changes the name to **Vikram's**, someone who *is* allowed to approve plans.

> ✅ Process check passed.

The room goes quiet.

**Arjun:** "So the check knows *who* may approve, but not whether they actually did."

**Vikram:** "Which is exactly what our setup says: *approvals recorded in a clone are as trustworthy as git
authorship*. In a team that trusts each other, that's usually enough. Our biggest customer's invoices now
depend on this, so it isn't any more."

He runs `oomm-init`, turns on **approvals only from pull request comments**
(`process.approvals_via_pr`), and turns on **CODEOWNERS for `docs/work/`**, so changes there need his
review. The change is logged in `docs/process-changes.md` with the date and the reason: *"Drill on 8 Mar
showed a hand-written approval naming a real approver passes the roster check."*

**Attempt 4**, the same forged line naming Vikram, re-run after the change:

> #### ❌ Approvals that can't be accepted
> - PG-103, plan: 'Vikram Malhotra <vikram@pg.example>' hasn't commented `/oomm approve plan` on
>   this pull request (this project requires that).

Even setting the commit's author to `oomm[bot]` doesn't help. The check no longer looks at who made the
commit. It looks for the approver's own comment on the pull request.

There's a trade-off. Neha can no longer record Kavita's standup approvals from her own keyboard:

```
oomm: this project records approvals only from pull request comments: the approver comments '/oomm approve spec' on the pull request (push the branch and open one first).
```

**Kavita:** "So I have to comment myself. Fine. It's thirty seconds on my phone, and nobody can ever say
I approved something I didn't."

**What the process did:** the edit hook refused the hand edit; the pull request check rejected an approver
without the role; once the stricter setting was on, it rejected an approval without the approver's own
comment.
**What to do instead:** approve through `oomm.sh approve` or `/oomm approve`, never by editing `work.md`. If
approvals have to be provable, switch on `approvals_via_pr` and CODEOWNERS.

---

## Scene 3 · The approver is at a wedding

### Wednesday 10 March 2027

Kavita is in Varanasi for her cousin's wedding from Wednesday to Friday, with no laptop and a strict
instruction from her mother about phones at the mandap. PG-103's spec is waiting for her.

On Thursday morning, the daily GitHub issue *Oomm: work needing attention* lists it, from
`oomm.sh status --due`: PG-103 has been waiting on *product-owner: approve spec* for two days.

**Neha:** "What happens if the approver is on leave?"

She puts a coin in the jar before anyone else can.

The roster has the answer. A spec may be approved by a **product owner or a business analyst**. The team's
convention is that Kavita approves specs, so Neha messages her, and Kavita replies between ceremonies:

> **Kavita (WhatsApp, 11:12 am):** Neha, approve the PG-103 spec for me this week, you know it better than me
> anyway. Back Monday.

Neha records the delegation in PG-103's *Context and decisions* with the date, Kavita's words and the
source, then approves with her **own** words on the pull request, since approvals now come only from comments:

> **neha-pg** commented:
> ```
> /oomm approve spec
> Approving for Kavita (on leave, delegated by WhatsApp 11:12 am). Dashboard shows today's and this week's orders, spend against budget, and who hasn't chosen yet.
> ```

**What the process did:** the overdue item surfaced on its own, and the roster allowed a second approver.
**What to do instead of waiting:** check who else may approve that gate (`team.approvers`), record any
delegation in *Context and decisions*, and approve in your own name.

---

## Scene 4 · Jira is down

### Wednesday 10 March 2027, 2:00 pm

Jira is unreachable for an hour (planned maintenance that nobody read the email about). Rohit advances PG-103
to implement, and the engine prints a one-line `tracker:` warning that the ticket couldn't be updated,
**and moves the item anyway**.

**Rohit:** "Do I wait for Jira?"

**Vikram:** "Never. The work item is the record. Jira is where the rest of the company looks. When it's
back, sync it."

At 3:10 pm:

```bash
bash .oomm/oomm.sh tracker sync PG-103
```

The ticket gets the comment and the status it missed.

**What the process did:** the tracker is best effort. A slow or unreachable tracker is skipped after one
failure (15-second limit) and never blocks the work.
**What to do instead:** carry on, then run `tracker sync <id>`. `OOMM_TRACKER=off` turns the tracker off
for one shell when you're offline.

---

## Scene 5 · 6:55 pm on a Friday

### Friday 12 March 2027, 6:55 pm

Ananya has five minutes before her 7:00 pm departure. That time is sacred, and the office knows not to
schedule anything near it. She's halfway through the dashboard's budget chart and tells Claude Code "that's all
for today".

The stop hook won't let the session end:

```
Oomm records are inconsistent:
- docs/work/PG-103: its Handoff still says '<fill in before stopping>'. Rewrite State and Next step (and open questions, if any) so the next person or session can continue.

Write the missing documents, or move the item back with .oomm/oomm.sh reset, before finishing.
```

She dictates it in ninety seconds, and the assistant writes it:

> **Handoff**
> - **State:** T4 (budget chart) half done: the data query and its test are done, the chart renders, but the
>   colours aren't yet accessible.
> - **Next step:** use the palette from `docs/engineering/standards.md#charts`; add the empty state "No team
>   orders this week".
> - **Open questions:** should the week start on Monday or Sunday? (Neha says Monday; not confirmed with
>   Kavita.)
> - **Watch out for:** the test company's data has a ₹0 budget day, which divides by zero if you're not
>   careful.

She leaves at 7:01, which counts.

### Monday 15 March 2027, 9:40 am

Ananya is off sick. Siddharth picks the item up:

**Siddharth** (in Claude Code): "Pick up PG-103."

His assistant switches to the branch, runs `oomm.sh take PG-103`, and reads the Handoff before anything else.
It starts at exactly the right place, including the ₹0 budget day. Siddharth hasn't spoken to Ananya at all.

**What the process did:** the stop hook (it runs `oomm.sh check`) refuses to finish
while the Handoff is a placeholder.
**What to do:** rewrite the Handoff each time you stop: state, next step, open questions, watch-outs. It
takes about a minute and saves someone else an hour.

---

## Scene 6 · "Can we add a 'repeat last week' button?"

### Monday 15 March 2027, 11:00 am · Standup

**Kavita** (back from Varanasi, with sweets): "Rakesh asked for a button to repeat last week's team
order. Can we add it?"

**Neha** (in Claude Code): "We want admins to repeat last week's team order with one tap."

The intake skill **searches first**:

```bash
bash .oomm/oomm.sh find repeat team order weekly
```

It finds **PG-107, "Recurring weekly team orders"**, a feature item that Ananya created last Tuesday on
`feature/PG-107` and pushed, at *requirement*.

> **Assistant:** This looks like PG-107 (recurring weekly team orders, at requirement, owner Ananya). It's
> on another branch. Shall I add "repeat last week with one tap" to that requirement rather than create
> a new item?

**Kavita:** "Yes, same thing. I didn't know it existed."

**Neha:** "Nobody knew it existed. That's the point of pushing your branch."

**What the process did:** intake always searches every pushed branch before creating anything; the prompt
hook also suggests items by id or title words.
**What to do:** push your branch as soon as the work item exists, so the board and the search can see it.

---

## Scene 7 · "It's only a small change"

### Monday 15 March 2027, 2:30 pm

**Rohit:** "Small change: let co-admins edit the team budget too. Trivial."

> **Assistant:** This changes behaviour (who may change money settings), so I'd make it a **feature**,
> not trivial. Trivial is for changes with no behaviour change, such as copy, formatting or a config value.
> When I'm unsure between two tiers, I pick the higher one. You can override this.

**Rohit:** "...You're right. It's a permission change on money. Feature."

The spec turns out to be four lines long and is approved in ten minutes. The security review catches that
the audit log didn't record *which* co-admin changed the budget. That's worth ten minutes.

**What the process did:** the intake skill states the tier and the reason, and picks the higher tier when
unsure.
**What to do:** let it, or override it, but say why. The tier decides which stages protect the change.

---

## Scene 8 · Editing a generated file

### Monday 15 March 2027, 4:45 pm

Siddharth notices that the implement skill in `.claude/skills/oomm-implement/SKILL.md` lacks a line about the
new timeout standard, and adds it by hand. The pull request check fails:

> #### ❌ AI tool files are out of date or were edited by hand
> - .claude/skills/oomm-implement/SKILL.md
>
> Edit the sources (`AGENTS.md`, `.agents/skills/`, `.oomm/agents/`), then run
> `bash .oomm/oomm.sh tools sync`.

**Vikram:** "The files in `.claude/` are generated from the sources, so the next sync would wipe your line.
Team rules go in `AGENTS.md`, outside Oomm's markers, which is the project's own part. Then sync."

Siddharth does. `tools sync` puts the skill back as it was, and the rule reaches every Claude Code session
through `AGENTS.md`, which `CLAUDE.md` imports.

**What the process did:** the pull request check verifies that the generated files match their sources
(`.oomm/generated.txt` lists them).
**What to do:** edit the source, then `tools sync`.

---

## Behind the scenes: the exceptions at a glance

| Situation | What stops you | What to do instead |
|-----------|----------------|--------------------|
| Code before approvals | Edit hook · git pre-commit hook · pull request check | Finish the current stage; try ideas in a spike |
| `git commit --no-verify` | Pull request check (can't be skipped); protected `main` | Use it only when a hook is genuinely broken, and say so |
| Hand-edited approval | Edit hook · pull request roster check · with `approvals_via_pr`, the approver's own comment | `oomm.sh approve --quote` or `/oomm approve` |
| Approver unavailable | `status --due` and the daily issue surface it | Another allowed approver (`team.approvers`); record any delegation |
| Tracker down | Nothing stops you: a `tracker:` warning | Carry on; `tracker sync <id>` later |
| Leaving without a handoff | Stop hook · `oomm.sh check` | Rewrite *Handoff* (state, next step, questions, watch-outs) |
| Duplicate request | Intake searches every pushed branch first | Push branches early; continue the existing item |
| Tier too low | Intake states tier and reason; picks higher when unsure | Accept, or override with a reason |
| Generated tool file edited | Pull request check | Edit `AGENTS.md` / skills / agents, then `tools sync` |
| Code change after release approval | Edit hook (code frozen) | `reset <id> implement "<reason>"` and go through review again |
| Production emergency | Approvals before implement | `expedite` with an approver's words (Chapter 11) |

**Lesson of the chapter:** every "no" from the process comes with a "here's what you can do instead". None of
these rules is there to slow you down. Each one makes sure that what reaches customers is what someone
approved, and that the next person can always pick up where you stopped.

Next: [Chapter 13 · Small Things and Housekeeping](13-small-things-and-housekeeping.md)
