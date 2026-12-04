# Chapter 9 · The Watch

*Flow: **monitor → retro** for a feature, with the watch window, baselines, a non-functional target missed at
peak, keep or roll back, and a short retrospective · Roles: DevOps, product owner, developer, tech lead ·
Work item: DD-101*

---

### Friday 5 February 2027, 2:15 pm · What "fine" means

**Arjun** (in Gemini CLI): "How is the team order doing in production?"

```
[oomm] Looks like a deployment update or a question about production: oomm-deploy for deploys and rollbacks, oomm-monitor for how it's doing (errors, metrics, feature-flag ramp). Records go on the default branch after merge; see AGENTS.md.
```

The monitor skill doesn't accept "looks fine" as an answer. It reads three things:
- the *Post-release checks* in `release.md`;
- the success metric in the spec;
- `observability` and `release.watch_window` (24 hours) in the config.

Then it compares each number with its **pre-release baseline**. If it can't reach a dashboard, it asks Arjun
to paste the numbers. **It never invents a number.**

| Signal | Baseline (last 4 Fridays) | Today, 9:00 am – 2:00 pm | Verdict |
|--------|---------------------------|--------------------------|---------|
| Error rate (all API) | 0.12% | 0.11% | ✅ |
| p95 `PUT /team-orders/:id/lines/me` | new endpoint | **1.31 s at 9:58–10:02**, 0.34 s otherwise | ⚠️ target is < 1 s |
| Team orders created / confirmed / refused at the cut-off | none | 1 / 1 / 0 | ✅ |
| New error types | none | 0 | ✅ |
| Kitchen batches for Parijat | 109 single orders on a normal day | 1 batch of 109 | ✅ |
| Success metric: admin minutes a day | 45 (Rakesh, 4 Jan) | 6 (Rakesh's voice note; confirmed by email) | ✅ well on the way to ≤ 5 |

### 2:40 pm · The yellow line

**Arjun:** "One yellow line. Between 9:58 and 10:02, everybody at Parijat changed their minds at once, and
choosing a dish took 1.3 seconds at p95. The target is under one."

**Rohit** looks at the query plan. "No index on `team_order_lines(team_order_id)`. With one company it
doesn't hurt. With forty it will."

**Arjun:** "Is it a rollback?"

The monitor skill puts the decision in plain terms: **keep** (and ramp the flag), or **roll back / flag off**.
Rolling back would mean Rakesh goes back to WhatsApp for a problem that costs a third of a second, for four
minutes a day. Nobody wants that.

**Kavita:** "Keep. But it's fixed before anybody else gets the flag."

The monitor skill files a known problem that's accepted for now where everyone will find it:

```bash
bash .oomm/oomm.sh kb new known-issue "Choosing a dish is slow (p95 1.3 s) in the last minutes before the cut-off"
```

> **docs/known-issues/2027-02-05-choosing-a-dish-is-slow-before-the-cut-off.md**
> - **Severity:** low for the pilot (one company), high for general availability.
> - **Cause:** missing index on `team_order_lines(team_order_id)`.
> - **Workaround:** none needed for the pilot.
> - **Accepted by:** Kavita Sharma, 5 Feb: "Keep. But it's fixed before anybody else gets the flag."
> - **Fix:** required before milestone M2; tracked with DD-103.

### Saturday 6 – Sunday 7 February · The quiet

Nobody orders lunch at an office on a weekend, so the 24-hour watch window covers Friday and then very
little. The on-call phone stays silent, and Arjun sleeps until nine for the first time since November.

### Monday 8 February 2027, 9:00 am · The board remembers

Every weekday morning GitHub opens or updates an issue, *Oomm: work needing attention*. It's built from
`oomm.sh status --due`. This Monday it says DD-101's watch window has ended and the item is still in
`monitor`. Nobody has to remember to close it, because the board remembers.

Monday's numbers (Parijat's second team order: 114 lunches) match Friday's, including the yellow line at
9:59. Arjun records the decision in `monitor.md`, on the post-merge branch `oomm/DD-101-monitor`:

> **monitor.md (DD-101), decision**
> - **Keep.** No errors above baseline; success metric on track; known issue (p95 at peak) accepted for the
>   pilot and required before M2.
> - **Flag:** on for Parijat only, as planned. Ramp to other companies at M2 (with DD-103).
> - **Operability:**
>   - Alert *team order confirm failures > 2% for 5 min* exists, with a runbook,
>     `docs/runbooks/team-order-confirm-failures.md`.
>   - The on-call rota knows about the alert.
> - **Follow-up:** `docs/improvements/…-remove-team-lunch-flag.md` (remove the flag once every company is on
>   it).

```bash
bash .oomm/oomm.sh advance DD-101 "Keep: no regressions; admin time 6 min; p95 at peak accepted for pilot (known issue)"
```

```
DD-101 moved to 'retro'. Remaining: retro. Next skill: oomm-retro.
STOP: 'retro' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

### 4:00 pm · Thirty minutes of looking back

Vikram runs the retro with everyone who touched DD-101: all eight of them around the glass wall, and one box of
peda that Siddharth's mother sent "for the launch".

**Vikram:** "Run the retro for DD-101."

The retro skill gathers the facts first, from `log.md` and the documents: two resets, one high security
finding, one QA defect, one known issue, and 20 days from implementation plan to production. Then it asks the
team three questions:

| Went well | Didn't go well | Change |
|-----------|----------------|--------|
| The spike saved us from building a wallet | A route was added outside the plan, so no tests covered it | **Standard:** any new route gets the generated cross-company test (done in Chapter 7) |
| Customer feedback during implement was absorbed in an afternoon (`reset`) | Timezone assumption in the tests | **Standard:** time-dependent tests run in UTC and IST (done) |
| Ananya's UI section made the spec approval faster and better | The UI section isn't in the spec template, so the next spec might skip it | **Process:** add a *Screens and states* section to `docs/work/_templates/spec.md` |
| Approving on the pull request from a phone | The Friday deploy made Arjun unhappy | **Team rule:** no customer-facing flag changes after 3 pm on Fridays |

The retro skill also checks for knowledge that should outlive the work item. Anything still true is
**promoted** into the living docs, not left in the item's history. The co-admin rule, for example, is already
on the feature page. The two lessons go into `docs/work/LEARNINGS.md`.

The template change and the Friday rule are **process changes**, so Vikram makes them through `oomm-init`.
Each one gets a dated row in `docs/process-changes.md`, with the reason, so in six months someone can see
when and why the team's way of working changed.

```bash
bash .oomm/oomm.sh advance DD-101 "Retro done: 2 standards, 1 template change, 1 team rule"
```

```
DD-101 is done.
```

The Jira ticket moves to **Done**, because `done` is mapped in `tracker.statuses`. On the board, DD-100's
delivery table shows its first slice shipped.

**Siddharth:** "That's it? We just… finish?"

**Vikram:** "We finish, we write down what we learned, and tomorrow we start the invoice. Sunita ji has been
waiting three months."

---

## Behind the scenes

| Moment | Rule |
|--------|------|
| Every number has a baseline | Monitor compares with the pre-release baseline; it never invents a number; it asks for numbers it can't reach |
| p95 over target at peak | Keep or roll back is **decided with the user**; an accepted problem goes into `docs/known-issues/` with who accepted it and why |
| Watch window ended over the weekend | `status --due` and the daily GitHub issue list it; nobody has to remember |
| Monitor records after merge | On `oomm/DD-101-monitor` with a docs-only pull request |
| Alerts have runbooks | Part of the monitor skill's operability check |
| Retro | Facts from `log.md` first; changes to standards, templates and team rules; process changes through `oomm-init`, logged in `docs/process-changes.md` |
| Done | Jira moves to *Done* through `tracker.statuses`; the parent initiative's delivery table updates |

**Lessons of the chapter**
- **Shipping isn't the finish line; the watch window is.** "It deployed" and "it works for customers" are
  different facts, collected at different times.
- **A missed target isn't always a rollback.** It's a decision, made by the right person, written down, and
  tied to a milestone so that it can't be forgotten.
- **Retros change things.** If a retro produces only feelings, it was a meeting. This one changed two
  standards, one template and one team rule, and each change is written down where the next person will
  find it.

Next: [Chapter 10 · The ₹1 Mystery](10-the-one-rupee-mystery.md)
