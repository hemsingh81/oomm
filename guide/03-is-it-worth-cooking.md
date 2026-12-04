# Chapter 3 · Is It Worth Cooking?

*Flow: an **initiative**, discovery ⛔ → requirement (PRD) → plan ⛔ → breakdown ⛔ → delivery · Roles:
product owner, business analyst, tech lead, developer, CEO · Work item: DD-100*

---

### Wednesday 6 January 2027, 10:00 am · Neha's desk

Kavita has already created an epic in Jira, **DD-100 "Team Lunch"**, with Monday's problem statement pasted
into it. She pulls a chair up to Neha's desk, because Neha has an AI assistant open and Kavita doesn't.

**Neha** (typing in Kiro): "We want office admins to be able to order lunch for their whole team. It's
the Team Lunch epic, DD-100."

The prompt hook adds what it knows before the assistant reads her message:

```
[oomm] At the keyboard: Neha Agarwal <neha@dabbadost.example>; roles: business-analyst.
[oomm] Looks like a work request: continue the matched item, or start one with oomm-intake (it searches for existing items first).
```

The assistant runs the intake skill. It always searches before it creates anything:

```bash
bash .oomm/oomm.sh find team lunch
```

It finds nothing on any branch. The ticket exists, so it imports it instead of starting from scratch.

> **Assistant:** DD-100 is a Jira **Epic**, so I'll make it an **initiative**: it's a business goal that
> will need several features. Its stages are discovery ⛔ → requirement → plan ⛔ → breakdown ⛔ → delivery →
> outcome → retro. You can change the tier if you disagree.

```
Created docs/work/DD-100/work.md · tier: initiative · phases: discovery⛔ → requirement → plan⛔ → breakdown⛔ → delivery → outcome → retro
Next: discovery (skill oomm-discovery). Fill in the Handoff section before you stop.
```

Several things happened at once:
- A branch, `initiative/DD-100`.
- A folder, `docs/work/DD-100/`, containing `work.md` (the item's state) and `log.md` (its history).
- `ticket.md`, a copy of the Jira epic, so the next stages can read it without Jira.
- A comment on the Jira ticket, saying that work has started.

**Neha:** "Push the branch so everyone can see it on the board."

### 10:20 am · Discovery, in Kavita's own words

Discovery belongs to the product owner, and Kavita prefers her own chat assistant to someone else's
keyboard. Neha asks her assistant for a brief Kavita can paste into it:

```bash
bash .oomm/oomm.sh pack DD-100 --phase discovery
```

The brief contains the ticket, the problem statement, what a discovery document must contain, and the
questions to answer. Kavita pastes it into her chat assistant on her laptop, and for forty minutes it
interviews her:
- "Who exactly loses time today?"
- "What would you do if you didn't build this?"
- "Which of these numbers can we measure today?"

Her answers become the discovery document:

> **discovery.md (summary)**
> - **Problem:** admins spend about 45 min a day collecting orders; budgets are enforced by hand; 2,240
>   receipts a month for one customer; late orders overload kitchens.
> - **Users:** office admin (orders), employee (chooses), finance manager (pays, needs one invoice).
> - **Value:** keeps 15% of revenue (Parijat plus one other account) that is at risk; estimated +20% corporate
>   orders.
> - **Options:**
>   - A, a WhatsApp ordering bot: quick, but doesn't fix invoicing and is hard to control.
>   - B, Team Lunch in our app: group order, team budget, company wallet, monthly invoice.
>   - C, partner with an expense-management tool: slow, and we'd depend on them.
> - **Recommendation:** **B, go.** Start with one pilot customer (Parijat).
> - **Success metrics:** 40 accounts, 25% of weekday orders, ≤ 5 min of admin time a day, zero orders after the
>   cut-off, all within 90 days of launch. Baselines: 0 accounts, 0%, 45 min, 31 late orders last month.
> - **Risks:** payments (we've never held money for a company), GST invoicing rules.

Kavita sends the text to Neha. Neha saves it as `docs/work/DD-100/discovery.md` and asks Kavita, across the
desk, the only question the gate needs:

**Neha:** "Do you approve the discovery?"

**Kavita:** "Haan. Go with option B, pilot with Parijat. Approved."

Discovery is a gate ⛔, and only a product owner may approve it. Kavita has no tool open, so Neha records it
with Kavita's exact words, and with who said it and where:

```bash
bash .oomm/oomm.sh approve DD-100 discovery \
  --by "Kavita Sharma <kavita@dabbadost.example>" --via "discovery review at Neha's desk" \
  --quote "Haan. Go with option B, pilot with Parijat. Approved."
```

```
Approved 'discovery' for DD-100 (Kavita Sharma <kavita@dabbadost.example>).
DD-100 moved to 'requirement'. Remaining: requirement → plan⛔ → breakdown⛔ → delivery → outcome → retro. Next skill: oomm-requirement.
```

The engine checked Kavita's role against the roster (product owner, allowed). It recorded who approved,
how, when and her words in `work.md` and `log.md`, and moved the item on. A comment with her words appears on
the Jira epic.

---

### Friday 8 January 2027, 3:00 pm · The PRD

For an initiative, the requirement stage produces a **product requirements document** (PRD). Neha owns it.

**Neha** (in Kiro): "Write the PRD for DD-100."

Before writing anything, the assistant reads `discovery.md`, `ticket.md` and the knowledge base: the
existing pages on checkout and payments, and the glossary. Then it asks her about the things it can't
know:

> **Assistant:** Three questions before I draft:
> 1. Can an employee order outside the team order on the same day? (Recommended: yes, but paid personally.)
> 2. Who can place the team order if the admin is away? (Recommended: a **co-admin** chosen by the admin.)
> 3. Do we enforce the 10:30 cut-off in the app? (Recommended: yes, using each kitchen's own cut-off time.)

**Neha:** "Yes, yes and yes. And question two is going in the jar."

The PRD covers:
- **Personas:** admin, co-admin, employee, finance.
- **User journeys:** create the team order; employees choose; the admin confirms; delivery; the monthly
  invoice.
- **Functional requirements**, numbered.
- **Non-functional requirements:** 2,000 orders in the 9:30–10:30 rush, choices saved in under 1 s, invoices
  correct to the paisa.
- **Constraints:** GST, a company's data visible only to that company.
- **Release plan:** a pilot with Parijat, then everyone.

Each decision Neha made in the conversation goes into the *Context and decisions* table in `work.md`, with
the date, who and the source.

| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2027-01-08 | Admin can name a co-admin, who can place and confirm team orders | Neha Agarwal | PRD session |
| 2027-01-08 | Cut-off enforced per kitchen (Lucknow 10:30, Noida 10:15) | Neha Agarwal, confirmed by Kavita in chat | chat, 3:40 pm |

**Neha:** "The PRD's ready. Move it on."

```
DD-100 moved to 'plan'. Remaining: plan⛔ → breakdown⛔ → delivery → outcome → retro. Next skill: oomm-plan.
STOP: 'plan' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

**STOP** doesn't mean anything is wrong. It means the next stage belongs to someone else. Before the session
can end, the assistant rewrites the *Handoff* in `work.md`. The stop hook won't let it finish while that
section still says `<fill in before stopping>`.

> **Handoff**
> - **State:** PRD written (`requirement.md`); discovery approved by Kavita on 6 Jan.
> - **Next step:** Vikram writes the target architecture (plan) for Team Lunch.
> - **Open questions:** can a company wallet be topped up by UPI, or do we need bank transfer? It decides
>   the payment design.
> - **Watch out for:** GST invoice rules (FR-14 to FR-19); tenant isolation (NFR-6).

The assistant sets *waiting on*, tells Neha to message Vikram, and stops.

---

### Monday 11 January 2027, 11:00 am · The glass wall · Target architecture

Vikram reads the Handoff over his first chai and starts in Claude Code.

**Vikram:** "Pick up DD-100, the plan."

Plans are **deep** work. Vikram does the conversation himself: the trade-offs, the decisions, what the team
already has. Then the assistant hands the drafting to the `author` subagent, which runs on the strongest
model, giving it only the work item's folder and the stage. The draft comes back as:

> **plan.md (summary)**
> - **Domain:**
>   - New `Company` and `Membership` (admin, co-admin, employee).
>   - A `TeamOrder` is a parent order with one child line per employee.
>   - `CompanyWallet` with a double-entry **ledger** table.
>   - `MonthlyInvoice` generated by a scheduled job on the 1st of each month.
> - **Decisions (ADRs):**
>   - Team orders reuse the existing order pipeline as child lines (no second kitchen flow).
>   - Money is held in a ledger, never as a single balance column.
> - **Tenant isolation:** every company-scoped query filters by `company_id` from the session, never from the
>   request. *(The threat model lists "admin of company A reads company B's orders" as the top risk.)*
> - **Rollout:** behind a feature flag `team_lunch`, per company.
> - **Knowledge base impact:** new feature page *Team Lunch*, new flow *Team order*, data-model changes, new API
>   pages, glossary terms *team order*, *co-admin*, *company wallet*.
> - **Open question:** wallet top-up by UPI: unknown. **Needs a spike** before the wallet design is final.

Rohit has joined him at the glass wall.

**Rohit:** "Ledger, yes. Child lines, yes. But I don't want to design the wallet before we know if the
payment gateway can do UPI collect requests into a company account. That's the spike."

**Vikram:** "Agreed. The plan says so." He turns to the team. "I'm the only tech lead, so the plan is mine
to approve. Rohit is my second pair of eyes. If he isn't happy, I don't approve."

**Rohit:** "I'm happy. Ledger tables make me happy."

**Vikram:** "Approve the plan for DD-100. 'Approved. The wallet design waits for the spike; everything
else is go.'"

The assistant records it. Vikram is at the keyboard and holds the tech-lead role, so no `--by` is needed.

---

### Tuesday 12 January 2027, 10:00 am · Sprint planning · Breakdown

The breakdown stage slices the initiative into **child work items**. Each one can be delivered
independently, and each gets its own order, dependencies and milestones. Kavita owns it. Her own assistant
drafted it from a pack brief; the team edits it on the screen.

| Child | Tier | Title | Depends on | Milestone |
|-------|------|-------|------------|-----------|
| DD-104 | spike | Can a company wallet be topped up by UPI? | none | Week 1 |
| DD-101 | feature | Group order for a team | none (wallet stubbed until DD-104 answers) | **M1 pilot with Parijat, Fri 5 Feb** |
| DD-102 | feature | One monthly GST invoice per company | DD-101 | M1 (invoice for the pilot's first month) |
| DD-103 | feature | Admin dashboard for team orders | DD-101 | **M2 everyone, Mon 1 Mar** |

**Neha:** "What happens if the admin is on leave during the pilot?"

**Everyone:** "*Co-admin.*"

Neha puts a coin in the jar anyway, on principle.

Breakdown is a gate ⛔, and Kavita or Vikram may approve it. Kavita does:

**Kavita:** "Approved. Pilot on the 5th of February. If we slip, we slip the dashboard, not the invoice:
Sunita ji has been waiting three months."

Neha records it with `--by`, `--via "sprint planning"` and `--quote`. The initiative moves on to
**delivery**. From here it doesn't produce code (initiatives never change code). It tracks its children until
they've all shipped. Its records go to `main` in a small pull request that contains only `docs/work/DD-100/`,
so that every child branch can read the PRD and the plan.

The children aren't created all at once. **Each one is created when someone starts it**, on its own branch,
pointing to its parent. The riskiest assumption goes first, which is why the spike is at the top of the
table. Rohit starts it straight after the meeting:

**Rohit** (in Claude Code): "Start the wallet spike, DD-104. It's part of Team Lunch."

```bash
bash .oomm/oomm.sh import DD-104 --parent DD-100
```

Neha starts the first feature a few minutes later in Kiro, the same way (`import DD-101 --parent DD-100`).
A Jira **Spike** becomes a **spike** item, and a **Story** becomes a **feature**. Each assistant says which
tier it chose and why. DD-102 and DD-103 stay as rows in `breakdown.md` until someone picks them up. Anyone can pick the next slice
from that table through `oomm-status`.

### 11:30 am · The board

**Kavita:** "So where is everything?"

Neha types the reserved word: `oomm-status`.

```
## Work items

| ID     | Tier       | Phase       | Waiting on        | Owner           | Branch              | Updated    | Title                                     |
|--------|------------|-------------|-------------------|-----------------|---------------------|------------|-------------------------------------------|
| DD-100 | initiative | delivery    |                   | Neha Agarwal    | main                | 2027-01-12 | Team Lunch: group ordering for offices    |
| DD-101 | feature    | requirement | business-analyst  | Neha Agarwal    | feature/DD-101      | 2027-01-12 | Group order for a team                    |
| DD-104 | spike      | requirement | business-analyst  | Rohit Verma     | spike/DD-104        | 2027-01-12 | Can a company wallet be topped up by UPI? |
```

**Kavita:** "And if I don't want to ask Neha every time?"

**Vikram:** "Every weekday morning GitHub opens an issue called *Oomm: work needing attention*. It lists
anything waiting too long, deployments nobody confirmed and watch windows that ended. You'll get it in your
notifications."

**Suresh** (passing the door with a box of laddoos): "Is it worth building?"

**Kavita:** "Discovery says yes, approved, and here's why." She points at the screen. "And in ninety days
we'll know if I was right."

---

## Behind the scenes

```mermaid
flowchart LR
  A[discovery ⛔<br/>Kavita approves] --> B[requirement<br/>PRD by Neha]
  B --> C[plan ⛔<br/>Vikram: target architecture]
  C --> D[breakdown ⛔<br/>Kavita approves slices]
  D --> E[delivery<br/>track children]
  E --> F[outcome<br/>Chapter 14]
  F --> G[retro]
  D -.creates.-> K1[DD-101 feature]
  D -.creates.-> K2[DD-102 feature]
  D -.creates.-> K3[DD-103 feature]
  D -.creates.-> K4[DD-104 spike]
```

| Stage | Owner | Approver | Output | Command behind it |
|-------|-------|----------|--------|-------------------|
| intake | Neha | none | `work.md`, `log.md`, `ticket.md`, branch | `find`, `import DD-100` |
| discovery ⛔ | Kavita (via a chat assistant) | Kavita | `discovery.md` | `pack DD-100 --phase discovery`, `approve … --by --via --quote` |
| requirement | Neha | none | `requirement.md` (PRD) | `advance DD-100 "<note>"` |
| plan ⛔ | Vikram (+ `author` subagent) | Vikram | `plan.md`, ADRs | `approve DD-100 plan --quote` |
| breakdown ⛔ | Kavita | Kavita or Vikram | `breakdown.md` (slices, order, milestones) | `approve`; each child later with `import <key> --parent DD-100` |
| delivery | Kavita | none | progress of the children | records on `main` through small docs-only pull requests |

**Things worth knowing**
- **Intake searches first.** If someone had already started "team ordering" on a branch, the assistant would
  have continued that item instead of creating a duplicate (Chapter 12 shows this).
- **An approval needs a person's words.** `approve` refuses without `--quote`. With `--by` and `--via`, a
  teammate can record an approval given in a meeting or chat, and the engine still checks the approver's role.
- **STOP means "someone else's turn".** Write the Handoff, tell that person, stop.
- **Chat assistants without the repository** get a self-contained brief from `oomm.sh pack`. What they write
  is saved in the repository, where the rules apply.
- **Decisions made in conversation go into *Context and decisions*.** If they aren't written there or in a
  document, the rest of the team doesn't know them.

Next: [Chapter 4 · Two Wallets, One Lunch](04-two-wallets-one-lunch.md)
