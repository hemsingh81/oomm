# Chapter 10 · The ₹1 Mystery

*Flow: a **bug**, requirement (reproduction) → plan ⛔ (root cause) → impl-plan ⛔ → implement → review →
security → qa → release ⛔ → deploy → monitor → retro · Roles: support (outside the roster), business
analyst, developer, QA, tech lead, product owner · Work item: DD-130*

---

### Tuesday 16 February 2027, 11:20 am · A phone call to support

Shalini Gupta, Customer Support Lead, takes a call from Mrs. Sunita Rastogi, finance manager at Parijat.

**Sunita:** "Shalini ji, I love the team order. Truly. But yesterday's summary email says the total is
₹27,712. I added up the lines myself. They come to ₹27,711. Which one do I pay?"

**Shalini:** "Ma'am, it's one rupee—"

**Sunita:** "Shalini ji. I am a finance manager. It is never 'one rupee'."

Shalini doesn't have an AI tool or a clone of the repository, and doesn't need either. She walks over to
Neha with a printout.

### 11:35 am · Is this new work, or old work?

**Neha** (in Kiro): "Parijat's daily team order summary shows a total ₹1 more than the sum of the lines.
Sunita from their finance team spotted it."

```
[oomm] At the keyboard: Neha Agarwal <neha@dabbadost.example>; roles: business-analyst.
[oomm] The prompt may be about work item DD-102 "One monthly GST invoice per company": feature, phase implement, owner Siddharth Tiwari, on branch 'feature/DD-102' (git switch feature/DD-102 before changing its records). Confirm with the user if unsure; details: .oomm/oomm.sh status DD-102
[oomm] Looks like a defect: continue the matched item, or oomm-intake (tier bug, or hotfix if production is broken now). If the cause isn't clear after a first look, use the investigator subagent.
```

The hook *guessed* DD-102 because of the word "total", and said only that the prompt **may** be about it. The
assistant checks before acting:

> **Assistant:** The hook matched DD-102 (monthly invoice), but that isn't live yet: it's in implement. The
> daily summary email comes from **DD-101**, which is done and in production. So this is a defect in
> shipped behaviour, a new **bug** item. It isn't a hotfix, because nothing is broken for customers right
> now: orders and payments work. Stages: requirement (reproduce it) → plan ⛔ (prove the root cause) →
> impl-plan ⛔ → implement → review → security → qa → release ⛔ → deploy → monitor → retro. OK?

**Neha:** "OK. I've made a Jira bug: DD-130."

```bash
bash .oomm/oomm.sh import DD-130
```

```
Created docs/work/DD-130/work.md · tier: bug · phases: requirement → plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro
Next: requirement (skill oomm-requirement). Fill in the Handoff section before you stop.
```

A Jira **Bug** becomes a **bug** item, on branch `fix/DD-130`.

### 12:00 pm · Reproduce it, or it isn't a bug yet

For a bug, the requirement stage is a **reproduction**: the steps, expected and actual results, and evidence.
Neha brings in Pooja, who never trusts round numbers.

> **requirement.md (DD-130)**
> - **Steps:** replay Parijat's team order T-0212 (15 Feb, 112 lines) through the summary job on staging.
> - **Expected:** the total equals the sum of the lines shown.
> - **Actual:** lines sum to ₹27,711; total says ₹27,712.
> - **Evidence:**
>   ```
>   $ node scripts/replay-summary.js --order T-0212
>   lines shown (rounded to ₹): 112, sum = 27711
>   total shown: 27712
>   total (exact): 27711.62   sum of lines (exact): 27711.06
>   ```
> - **Frequency:** Pooja replays all 9 team orders since launch: **4 of 9** show a difference of ₹1.
> - **Impact:** finance at our largest customer can't reconcile; trust.

```
DD-130 moved to 'plan'. Remaining: plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-plan.
STOP: 'plan' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

---

### Wednesday 17 February 2027, 10:00 am · The investigator

For a bug, the plan is the **proven root cause**, not a guess. Vikram hands it to Rohit, and Rohit's assistant
gives the `investigator` subagent the symptom, the evidence and what's been tried. It runs on the deep model
and comes back 14 minutes later:

> **Root cause (proven).** Two different places do the rounding:
> 1. Each line's GST (5%) is computed and **rounded to the paisa per line**
>    (`src/orders/receipt.ts:41`, written in 2021 for single orders).
> 2. The summary total recomputes GST **once on the subtotal** (`src/team-orders/summary.ts:88`), then
>    rounds.
>
> For 112 lines, the per-line roundings add up to a few paise of difference: ₹27,711.06 against ₹27,711.62.
> The email then displays both in **whole rupees**, and 27,711.06 → 27,711 while 27,711.62 → 27,712.
> Reproduced with a unit test: `summary total != sum(lines)` for 4 of 9 real orders and for 38% of 10,000
> random orders.

**Rohit:** "Two kinds of rounding, one email. Classic."

**Pooja** (reading over his shoulder): "I wrote this down. Second of February. In DD-102's *Context and
decisions*, after my ad-hoc test of the receipts."

Everyone turns to look at the row she means:

> *Receipts compute 5% GST on each line and round each line to the paisa. A monthly invoice that sums 2,000
> lines will differ by up to ₹1 or so from 5% of the total. DD-102 should decide which one is the legal
> figure before building.*

**Vikram:** "We had the answer two weeks before the bug. We wrote it in the item that wasn't live yet, and
the shipped item had the same problem. That's going in the retro."

### 11:30 am · Which number is right?

It's a business decision, not a technical one. Kavita checks with DabbaDost's finance adviser and calls
Sunita at Parijat:

**Kavita** (in the team chat, 12:40 pm): "Decision: GST is computed and rounded **per line**, and every total
is the **sum of the lines**, never recomputed. Show paise in emails. Sunita ji agrees; it's how her other
vendors do it."

That becomes a row in DD-130's *Context and decisions*, and an ADR, because it's a rule about money for the
whole codebase:

```bash
bash .oomm/oomm.sh kb new adr "Money: totals are sums of rounded lines; one rounding function"
```

The plan, which is the root cause and the fix design:
- one function, `src/money/gst.ts`, used by receipts, team-order summaries **and** the monthly invoice
  (DD-102);
- totals always sum the lines;
- emails show paise;
- a property test that **any** list of lines gives `total == sum(lines)`.

Vikram approves it: "Approved. One rounding function, everywhere."

Because DD-102 is being built **right now** on another branch, the fix must reach it too. The assistant adds
a row to DD-102's *Context and decisions* on DD-102's own branch: a work item's records are only changed on
that item's branch. The row says: *"Use `src/money/gst.ts` from DD-130; never compute GST on the total. See
ADR."* Siddharth, who owns DD-102, acknowledges it in the Handoff.

### 3:00 pm · What about the summaries already sent?

**Neha:** "Four summaries went out with the wrong total. Do we resend them?"

**Kavita:** "No. Sunita gets a corrected statement from Shalini today, and the monthly invoice (DD-102) will
be right. But write it down."

```bash
bash .oomm/oomm.sh kb new known-issue "Team order summaries sent 5–16 Feb may show a total ₹1 off the sum of the lines"
```

The known issue records severity *low*, a workaround (*"the monthly invoice is authoritative; corrected
statement sent to Parijat on 17 Feb"*) and a link to DD-130. When Shalini gets the next call about it,
`oomm-knowledge` will find this page in seconds.

---

### Thursday 18 February 2027 · The usual way through

The rest of the bug follows the same stages as a feature, only smaller:

| Stage | Who | What happened |
|-------|-----|---------------|
| impl-plan ⛔ | Rohit (Vikram approves on the pull request) | 4 tasks; the property test first; the shared function; summary and email; delete the second rounding |
| implement | Rohit | The property test fails on the old code (38% of random orders), then passes; Pooja's DD-118 tests extended. The same test is merged into DD-102's branch the next day |
| review | `reviewer` subagent | One should-fix: an old `Math.round` in the CSV export. Fixed, re-reviewed |
| security | `security-reviewer` subagent | No security impact; scans clean |
| qa | Pooja | The reproduction now passes for all 9 real orders; 10,000 random orders; regression on receipts |
| release ⛔ | Vikram approves | "Approved. Deploy before Monday's orders." |

### Friday 19 February 2027, 7:30 am · Deploy and watch

Arjun deploys 2.14.3 to dev, staging and prod, with the smoke tests and the evidence recorded per
environment, the same as in Chapter 8. For monitoring, Pooja's replay script runs against every summary
sent since the deploy:

```
summaries checked: 14   total != sum(lines): 0
```

After the 24-hour window, the decision is **keep**. The retro is short and pointed:

> **retro.md (DD-130)**
> - **What happened:** a rounding inconsistency shipped in DD-101; the risk had been noted on 2 Feb, but in
>   DD-102's records, not anywhere the shipped feature would see it.
> - **Change:** when a finding about **existing** behaviour appears in any work item, it becomes a known issue
>   (`kb new known-issue`) the same day, not only a row in that item's notes. Added to the QA ad-hoc
>   checklist in `docs/quality/test-strategy.md`.
> - **Kept:** ADR on money; one rounding function; property test.

Sunita Rastogi emails Shalini on Monday: *"Totals add up. Thank you. Please thank the young man who
explained paise to me on the phone."* Siddharth, who explained it on the phone, prints the email.

---

## Behind the scenes

```mermaid
flowchart LR
  S["support call<br/>(Shalini, no tool)"] --> I["intake<br/>matched DD-102? confirm → new bug DD-130"]
  I --> R["requirement<br/>reproduction with evidence"]
  R --> P["plan ⛔<br/>root cause by investigator · decision · ADR"]
  P --> IP[impl-plan ⛔] --> IM["implement<br/>property test first"] --> RV[review] --> SE[security] --> Q[qa] --> RL[release ⛔] --> D[deploy] --> M[monitor] --> RT[retro]
  P -. "known issue for summaries already sent" .-> KI[(docs/known-issues)]
  P -. "decision added to DD-102 on its branch" .-> D102[DD-102]
```

| Moment | Rule |
|--------|------|
| Hook "may be about" DD-102 | Matching is by words and only a suggestion; the assistant confirms when unsure |
| Bug or hotfix? | Hotfix = production broken **now**; wrong behaviour that customers can live with = bug |
| Reproduction first | A bug's requirement is a reproduction with evidence and frequency |
| Root cause, proven | The bug's plan names the cause and proves it with a failing test. The `investigator` subagent runs on the deep model |
| Business decision | Made by the product owner with the customer; recorded in *Context and decisions*; an ADR because it's a codebase-wide rule |
| Fix once, in the shared code | One function used by every caller, including the feature being built on another branch |
| Defect not fixed retroactively | `kb new known-issue` with severity and workaround |

**Lessons of the chapter**
- **Most bugs come from two places doing the same thing slightly differently.** Fix the duplication, not
  the symptom.
- **Writing a risk down isn't enough. It has to be written where the right people will see it.** The team's
  process now turns findings about existing behaviour into known issues on the same day.
- **Anyone can start a bug.** Shalini has no AI tool and doesn't need one. The process starts with whoever
  is at a keyboard.

Next: [Chapter 11 · Friday, 12:47 pm](11-friday-1247.md)
