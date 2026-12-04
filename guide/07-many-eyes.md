# Chapter 7 · Many Eyes

*Flow: **review → security → qa**, with a security finding sent back through review, a QA defect sent back
to implement, an ad-hoc test of unfinished work, and a `test` item · Roles: developer, tech lead, QA · Work
items: PG-101, PG-102, PG-118*

---

### Friday 29 January 2027, 10:00 am · The review nobody can bias

**Rohit:** "Review PG-101."

The review skill runs the `reviewer` subagent in a fresh context, on the strongest model. It gives the
subagent exactly two things: the work item's folder and the base branch, `main`. It doesn't pass on a summary,
or Rohit's opinion, or "it's mostly fine, just check the tests". The reviewer reads the spec, the plan, the
implementation plan and the diff, and judges the work only from those.

> **review.md (PG-101), round 1**
> - **Verdict:** changes requested.
> - **Blocking:** none.
> - **Should fix:**
>   1. `docs/api/team-orders.md` doesn't document the 409 response for "over today's budget". The plan's
>      *Knowledge base impact* lists this page.
>   2. The refusal log line in `choose()` has the reason but not `team_order_id`, so on-call can't trace a
>      refusal back to its order (plan: Observability).
> - **Good:** concurrency handled atomically with a failing-first test (T2b); company scoping tested on all
>   three planned endpoints; amounts in paise throughout.

Rohit fixes both in twenty minutes and re-runs the tests. The reviewer is launched again **on the fixes**,
and its second round is recorded under *Re-review*: approved.

Vikram also reads the pull request as a human reviewer, because the process adds independent eyes, it
doesn't replace human ones. Siddharth reads it too, to learn, and leaves one comment: *"Why is the cut-off
check in the service and again in the handler?"* Rohit replies with the plan's line about defence in
depth. Siddharth reacts with 🙏.

```
PG-101 moved to 'security'. Remaining: security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-security.
```

---

### Monday 1 February 2027, 10:00 am · The finding nobody wanted

**Rohit:** "Run the security review for PG-101."

The `security-reviewer` subagent works the same way: a fresh context, only the folder and the base branch. It
runs the scans configured in `config.json`:
- dependency audit: 0 high;
- secrets scan: clean;
- static analysis: 2 informational.

Then it checks the plan's **threat model** against the code, point by point.

At 10:40 it reports:

> **security.md (PG-101)**
> - **HIGH: Information disclosure (I in the threat model).** `GET /team-orders/:id/lines` loads lines
>   by team order id **without** the session's company. An admin of any company can list another company's
>   employees and their choices by guessing ids. The endpoint isn't in the plan's API list. It was added on
>   21 January for the choose screen, so the "other company → 404" tests don't cover it.
> - **MEDIUM: No rate limit** on `PUT …/lines/me`. A script could change choices thousands of times a
>   minute.
> - **Scans:** clean (output pasted).

Ananya goes pale.

**Ananya:** "That's mine. I needed the list for the screen and added the route in five minutes."

**Vikram:** "And the plan didn't know about it, so the tests didn't either. This is exactly why the security
review reads the code and not our intentions. Nobody's in trouble. Let's fix it properly."

The security skill is strict about severity:
- **critical and high** are fixed now, test first, and the fix goes **back through review**;
- **medium and low** may be accepted only by a person, explicitly, with who and why recorded.

**Ananya** writes the test first, and Siddharth suggests making it general so that it can't happen again:

```ts
// Every team-order route must hide other companies' data.
for (const route of listRoutes("/team-orders")) {
  it(`${route.method} ${route.path} returns 404 for another company`, async () => {
    const theirs = await createTeamOrder({ company: OTHER_CO });
    const res = await asAdminOf(ASP)[route.method](route.path.replace(":id", theirs.id));
    expect(res.status).toBe(404);
  });
}
```

It fails for exactly one route. Ananya adds the company filter, and it passes. Because code changed after
review, the item goes back:

```bash
bash .oomm/oomm.sh reset PG-101 review "Security fix: company scoping on GET /team-orders/:id/lines"
```

```
PG-101 reopened at 'review'. Approvals from 'review' onward were cleared. Remaining: review → security → qa → release⛔ → deploy → monitor → retro.
```

The reviewer reviews the fix and approves it, and the security reviewer re-checks it under *Re-check*: no
high findings open. For the medium finding, Rohit asks Vikram:

**Vikram:** "Rate limiting isn't a blocker for a pilot with one friendly customer. Accept it for the pilot
and do it before we open to everyone."

The assistant records exactly that in `security.md`:

> *MEDIUM (rate limit) accepted for the pilot by Vikram Malhotra, 1 Feb: "Not a blocker for a pilot with one
> friendly customer; do it before general availability."*

It also creates `docs/improvements/2027-02-01-rate-limit-team-order-choices.md` and links it to milestone M2.

```
PG-101 moved to 'qa'. Remaining: qa → release⛔ → deploy → monitor → retro. Next skill: oomm-qa.
STOP: 'qa' is usually done by qa (Pooja Saxena). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

---

### Tuesday 2 February 2027, 9:30 am · Pooja tests with real paise

**Pooja** (in Claude Code): "Let's test the group order."

```
[oomm] At the keyboard: Pooja Saxena <pooja@pg.example>; roles: qa.
[oomm] The prompt may be about work item PG-101 "Group order for a team": feature, phase qa, owner Rohit Verma, waiting on qa, on branch 'feature/PG-101' (git switch feature/PG-101 before changing its records). Confirm with the user if unsure; details: .oomm/oomm.sh status PG-101
[oomm] Looks like a request to test. If the item is in qa: run oomm-qa. …
```

The item is in `qa`, so this is **phase mode**. The `qa` subagent:
- checks every acceptance criterion and every non-functional target;
- runs the whole suite, including the end-to-end tests;
- probes nearby features (normal individual orders, the existing receipts) for regressions.

Pooja adds her own cases on the staging environment, with ASP's real menu and odd amounts: ₹119.50,
₹0.01 left in the budget, a co-admin confirming while the admin is also editing.

`test-cases.md` ends up with 34 rows. Every acceptance criterion is covered at least once, each row records
the build and the environment, and the evidence is pasted, never paraphrased. Then, at 11:20, row 17:

| # | Case | Expected | Actual | Result |
|---|------|----------|--------|--------|
| 17 | AC-5: confirm at **10:00 IST**, Noida kitchen (cut-off 10:15) | accepted | **refused: "past today's cut-off"** | ❌ |

**Pooja:** "Works on Rohit's machine, I'm sure. Staging disagrees."

It takes the `investigator` subagent eight minutes. The unit tests froze the clock at 10:00 *Asia/Kolkata*,
but staging runs in UTC, and `isBeforeCutoff()` compared the server's local hour with 10:15. At 10:00 IST it
is 04:30 UTC. The comparison accepted orders at 10:16 IST and refused some before 10:15, depending on the
minute. Production also runs in UTC.

The QA skill is clear about what happens next: log the defect, send the item back to implement, fix it test
first, and go through review again.

```bash
bash .oomm/oomm.sh reset PG-101 implement "QA: AC-5 fails on staging; cut-off compares server UTC time with IST cut-off"
```

```
PG-101 reopened at 'implement'. Approvals from 'implement' onward were cleared. Remaining: implement → review → security → qa → release⛔ → deploy → monitor → retro.
```

Rohit writes the failing test first: run the cut-off tests with `TZ=UTC` as well as `TZ=Asia/Kolkata`, and
compare times in the kitchen's own timezone. Then he fixes the code. By 2:00 pm:
- the reviewer has approved the change;
- the security reviewer has re-checked it, with *no security impact* recorded under *Re-check*;
- the item is back at `qa`.

**Rohit:** "Every test I write from now on runs in two timezones."

**Pooja:** "Write it on the wall."

He writes it in `docs/engineering/standards.md` instead, which is where it'll actually be read.

### 4:00 pm · "Let's test the invoice" · Testing unfinished work

PG-102, the monthly GST invoice, was started last week and is at **plan**. Pooja wants a head start.

**Pooja:** "Let's test the invoice."

The prompt hook matches PG-102 and sees it's nowhere near QA. The **out-of-phase rule** again: no refusing, no
skipping.

> **Assistant:** PG-102 is at **plan**, waiting on Vikram. There's no invoice code to test yet. I can:
> 1. Run an **ad-hoc test** of what exists now: today's per-order receipts and their GST maths, which the
>    monthly invoice will build on. I'll write a report and change no product code. (Recommended)
> 2. Start a **`test` work item** to add automated tests for the existing receipts.

Pooja picks option 1. The report goes into `docs/work/PG-102/test-report-2027-02-02.md`. It finds no
defect, but it has one observation:

> *Receipts compute 5% GST on each line and round each line to the paisa. A monthly invoice that sums 2,000
> lines will differ by up to ₹1 or so from 5% of the total. PG-102 should decide which one is the legal
> figure before building.*

The assistant adds a row to PG-102's *Context and decisions* and a note in its Handoff for Vikram. *(Nobody
thinks about this row again for two weeks. Keep it in mind.)*

---

### Wednesday 3 February 2027, 10:00 am · QA passes, and a `test` item

The qa subagent re-runs the full suite and Pooja's 34 cases on the fixed build: all pass. QA isn't a gate in
the Standard preset, so `advance` moves the item straight on:

```bash
bash .oomm/oomm.sh advance PG-101 "34/34 cases pass on staging, including AC-5 in UTC and IST; no open defects"
```

```
PG-101 moved to 'release'. Remaining: release⛔ → deploy → monitor → retro. Next skill: oomm-release.
STOP: 'release' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

The phase `qa` is mapped to *In QA* in the tracker, so the Jira ticket moved there when PG-101 entered QA.
It will move to *Done* only when the item is finished.

Pooja wants the budget maths protected for good, beyond this feature:

**Pooja:** "Write regression tests for the budget maths: odd paise, zero budget, exact limit, concurrency."

The intake skill doesn't treat this as a feature: it's a **`test`** item. Tests only, **test files only**.

```
Created docs/work/PG-118/work.md · tier: test · phases: requirement → implement → review → qa
```

Implement is a developer's stage, but there's no handoff: Pooja has the `developer` role as well as `qa`
(Chapter 2), so she writes the tests herself.

Halfway through, her assistant wants to add a small helper to `src/team-orders/money.ts` to make the tests
easier to write. The edit hook blocks it, because a `test` item may change only test files. The assistant
puts the helper in `test/helpers/money.ts` instead. Pooja approves of a tool that tells off developers and
AI assistants alike.

---

## Behind the scenes

```mermaid
flowchart LR
  I[implement] --> R[review<br/>reviewer subagent]
  R --> S[security<br/>security-reviewer subagent]
  S -- "HIGH finding:<br/>reset to review" --> R
  S --> Q[qa<br/>qa subagent + Pooja]
  Q -- "defect:<br/>reset to implement" --> I
  Q --> RL[release ⛔]
```

| Moment | Rule |
|--------|------|
| Reviewer gets only the folder and the base branch | Independence: it judges the work, not the author's summary |
| Should-fix findings fixed, reviewer launched again | Recorded under *Re-review*, until no blocking finding is open |
| HIGH security finding | Fixed test first; `reset <id> review "security fix"`, because any code change after review goes back through review |
| MEDIUM finding accepted | Only a person can accept it, explicitly; recorded who and why; tracked in `docs/improvements/` |
| QA defect | `reset <id> implement "<defect>"`; fix test first; review and security again |
| Testing something not at QA yet | Out-of-phase rule: an ad-hoc test report, no phase change, no product code changed |
| New automated tests only | A `test` item: test files only, enforced by the edit hook |

**Lessons of the chapter**
- **Independent reviewers catch what authors can't see.** The IDOR was in a route that the plan, and
  therefore every test, didn't know about.
- **Turn a finding into a rule.** "One test per planned endpoint" became "one test per route, generated".
  "Mock the clock" became "run the tests in two timezones". Both rules are now in the repository, not in
  someone's head.
- **Going backwards is part of the process.** Two resets in one week aren't a failure. They're the process
  doing its job before the customer has to.

Next: [Chapter 8 · Ship Day](08-ship-day.md)
