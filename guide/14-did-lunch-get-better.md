# Chapter 14 · Did Lunch Get Better?

*Flow: the **initiative's end**: delivery done → outcome (metrics against targets) → retro, with a process
change · Roles: product owner, CEO, everyone · Work item: PG-100*

---

### Monday 26 April 2027 · The last slice

PG-100's `breakdown.md` has been the initiative's to-do list since January. Every time someone mentioned the
initiative, the delivery skill ran `oomm.sh status --fetch` and updated the *Status* column from each
child's phase. On 26 April, the last row turns green:

| Child | Tier | Shipped | Notes |
|-------|------|---------|-------|
| PG-104 | spike | 14 Jan | Prepaid credit, not a wallet (ADR) |
| PG-101 | feature | 5 Feb | Pilot with ASP (Chapters 5–9) |
| PG-105 | feature | 24 Feb | Top-ups and credit statements (added by the spike) |
| PG-102 | feature | 25 Feb | First monthly GST invoice sent 1 March, with one rounding function (Chapter 10) |
| PG-103 | feature | 5 Apr | Admin dashboard; flag on for everyone (**M2**, moved from 1 Mar with Kavita's approval) |
| PG-107 | feature | 26 Apr | Recurring weekly team orders (added 16 Mar; approved by Kavita as a scope change) |

*Scope changes* in the same file records two additions and one slipped milestone. Each has who approved it
and their words.

```bash
bash .oomm/oomm.sh advance PG-100 "All slices shipped; M2 on 5 Apr"
```

```
PG-100 moved to 'outcome'. Remaining: outcome → retro. Next skill: oomm-outcome.
```

The outcome skill checks one thing before anything else: **can the success metrics be measured yet?**
Discovery said "90 days after launch". Launch was 5 February. So it says so, records when it can be
measured, and **stops**. The daily issue brings it back on 10 May.

---

### Monday 10 May 2027, 11:00 am · The founder's cabin

The same cabin, the same glass wall, and the same plate of samosas, now from a better shop. Suresh, Kavita,
Vikram and Neha. The rest of the team joins on a call.

**Kavita** (reading from Neha's screen, because she still doesn't open terminals): "Measure the outcome of
Team Lunch."

The outcome skill reads the success metrics in `discovery.md`, then asks where each actual number comes
from. **It never estimates a number and presents it as measured.** Each source is recorded:

| Success metric (discovery, 6 Jan) | Baseline | Target | Actual (90 days) | Source | |
|-----------------------------------|----------|--------|------------------|--------|---|
| Corporate accounts using Team Lunch | 0 | 40 | **46** | production query, pasted by Arjun | ✅ |
| Weekday orders placed as team orders | 0% | 25% | **22%** (31% in the last 2 weeks) | analytics dashboard, Arjun | ⚠️ |
| Admin time a day on lunch | ~45 min | ≤ 5 min | **4 min median** (31 admins) | survey by Shalini's team + create-to-confirm times | ✅ |
| Orders accepted after the cut-off | 31 in Dec | 0 | **0** since 5 Feb | production query | ✅ |
| Revenue at risk (2 accounts) | 15% | kept | **both kept**; ASP's spend +18% | finance, Kavita | ✅ |

The skill also asks for **other explanations**, so that the team doesn't take credit for luck:

> - A competitor in Sector 18 raised prices in March. Some of the 46 accounts may have come partly for
>   price.
> - Team orders were only open to everyone from 5 April (M2), so the 25% target had 5 weeks, not 13. The
>   last two weeks are at 31%.
> - A festival week in April lowered all orders, team and individual, by about a fifth.

And it compares **cost with the estimate**: 8 weeks estimated, **13 weeks** actual. That's five weeks over:
the reset in Chapter 6 (½ week), the prepaid credit slice (2 weeks), the hotfix week (1 week) and the
dashboard slip (1½ weeks). The plan said 8; reality said 13. Writing that down is how the next estimate gets
better.

### 11:40 am · Persevere, iterate, pivot or stop?

> **Assistant:** Recommendation: **iterate**. Four of five targets met; the fifth (22% against 25%) is below
> target over the full period but at 31% since everyone got access. Next work items, from customer feedback
> and the registers:
> 1. Monthly per-employee allowance (Rakesh and 9 other admins asked).
> 2. Refunds of unused prepaid credit (7 companies have asked; `docs/improvements/…-refunds-…`).
> 3. A reminder to employees who haven't chosen by 9:45 (31% of the admin time left is spent chasing them).

**Suresh:** "In January I asked whether it was worth building. Was it?"

**Kavita:** "Forty-six accounts, both big customers kept, and admins spend four minutes instead of
forty-five. Yes. And we know the 22% is really 31% and rising. We iterate."

**Suresh:** "Then iterate."

The decision is recorded in `outcome.md` with who made it: *"Iterate: Kavita Sharma (product owner),
agreed by Suresh Bansal (CEO), 10 May, outcome review."* The product overview in
`docs/product/overview.md` gets a new section on Team Lunch, because the product's capabilities changed.
The three follow-ups become Jira tickets. Each will start as its own work item when someone picks it up.

```
PG-100 moved to 'retro'. Remaining: retro. Next skill: oomm-retro.
STOP: 'retro' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

---

### Monday 10 May 2027, 3:00 pm · The last retro

Vikram runs the retro for the whole initiative. The retro skill reads **everything**: `log.md` (412 rows),
the decision tables of all six children, the retros of PG-101 and PG-130 and the PG-131 postmortem, and
`docs/process-changes.md`.
Before asking the team anything, it runs `bash .oomm/oomm.sh metrics --since 2027-01-05` and puts the
rework line on the screen:

```
- Reopened: 1 of 10 item(s) (10%): PG-101; at implement 1, review 1, spec 1
```

"All three were PG-101," says Vikram. "A customer changing their mind, a security finding, a QA failure.
Each one was the process working." The table above it, *Waiting for approval*, shows release approvals
waiting longest. Kavita looks at it and says nothing, which everyone understands.

Then it asks the team.

**What went well**
- **Starting from the problem, with numbers.** Every argument for four months ended with "what does the
  discovery say?"
- **The spike.** Two days in January avoided building on the wrong design, and on 26 February Team Lunch
  orders kept working while every other payment failed.
- **Anyone could approve from anywhere:** a standup, an auto-rickshaw, Varanasi, seat 14C.
- **Siddharth.** Four months ago he triggered every hook in the building. Last week he explained them to the
  two new joiners.

**What didn't**
- A risk noted in one item that was really about another (the ₹1 bug).
- An estimate that didn't include "we'll learn something that changes the design".
- Pooja found the timezone bug and the rounding risk, but QA wasn't a gate. A fast advance at QA would have
  gone through without her sign-off.

**What changes:**

| Change | How | Logged |
|--------|-----|--------|
| Findings about existing behaviour → a known issue the same day | Already in `docs/quality/test-strategy.md` (Chapter 10) | ✅ |
| **QA becomes a gate** for this team: QA signs off before release | `oomm-init stages`, which adds `qa` to the gates; approvers: `qa` (Pooja) | `docs/process-changes.md`, 10 May |
| Estimates include a "learning buffer" of 20% for initiatives with a spike | Team agreement in `docs/engineering/standards.md` | ✅ |
| The jar is retired | ₹415 collected; spent on jalebis for the whole office | Not logged in `process-changes.md`; it's in everyone's memory |

**Pooja:** "A gate for QA. Finally."

**Neha:** "What happens if Pooja is on leave?"

There's a long silence.

**Vikram:** "...Add a second QA approver to the roster."

Neha takes the jar back out of retirement. She wants one last coin.

The retro skill makes sure that what the team learned outlives the work item:
- the lessons go into `docs/work/LEARNINGS.md`;
- the outcome numbers are linked from the product overview;
- the retro is recorded on a short post-merge branch, `oomm/PG-100-retro`.

```bash
bash .oomm/oomm.sh advance PG-100 "Retro written: QA gate, estimate buffer, findings → known issues"
```

```
PG-100 is done.
```

The Jira epic moves to **Done**.

---

### Tuesday 11 May 2027, 9:40 am · ASP Technologies, Noida, India

Rakesh Srivastava's WhatsApp group has a new name:

> **"LUNCH 🍱 (app only — no orders here please 🙏)"**

The last message in it is from a new employee:

> *Rakesh ji how do I order lunch?*

Before Rakesh can answer, four colleagues reply with the same link.

In finance, Mrs. Sunita Rastogi opens April's invoice from PG: one PDF, one GST number, 2,412 lines,
and a total that equals the sum of the lines. She adds it up anyway, out of habit. It's right.

She files it in under a minute, and moves on to the electricity bill, which is still on paper.

---

## Behind the scenes

```mermaid
flowchart LR
  BR["breakdown ⛔ (Jan)<br/>slices · order · milestones"] --> DL["delivery<br/>tracks children · scope changes approved"]
  DL --> OC["outcome<br/>baseline · target · actual · sources<br/>other explanations · cost"]
  OC --> DEC{"persevere · iterate<br/>pivot · stop"}
  DEC --> RT["retro<br/>process changes via oomm-init<br/>logged in process-changes.md"]
  RT --> DONE([done])
  DEC -.follow-ups.-> NEXT["new work items<br/>(each starts at intake)"]
```

| Moment | Rule |
|--------|------|
| Delivery | Children tracked from their phases (`status --fetch`); scope changes approved by breakdown approvers, recorded with their words |
| Too early to measure | The outcome skill records when it can be measured and stops; `status --due` brings it back |
| Every number has a source | Never estimated and presented as measured |
| Other explanations, cost against estimate | Part of `outcome.md`, so success isn't over-claimed and estimates improve |
| Decision with a name on it | Persevere, iterate, pivot or stop; who decided, when, where |
| Process changes | Through `oomm-init`; logged in `docs/process-changes.md`; the whole team gets the same process with the next pull |

**Lesson of the story:** the process doesn't do the work. People do, with AI assistants doing a lot of the
typing. What the process does is make sure that the problem is stated, decisions are written down, the
right person approves the right thing, the work can be picked up by anyone, and four months later someone can
answer the founder's question with a table instead of a feeling.

---

*Back to the [chapter list](README.md) · [The cast](cast.md) · [Role playbooks](role-playbooks.md) ·
[Flow cheat sheet](flow-cheatsheet.md)*
