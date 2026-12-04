# Chapter 5 · From Story to Spec

*Flow: **feature, part 1**: requirement → spec ⛔ → plan ⛔ → impl-plan ⛔ · Roles: business analyst,
product owner, developer, tech lead, a new joiner · Work item: DD-101 · Also: the out-of-phase rule, an
approval by pull request comment*

---

### Wednesday 13 January 2027, 10:00 am · Neha's desk · The requirement

DD-101 was imported from Jira yesterday as a **feature**:

```
Created docs/work/DD-101/work.md · tier: feature · phases: requirement → spec⛔ → plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro
Next: requirement (skill oomm-requirement). Fill in the Handoff section before you stop.
```

**Neha** (in Kiro): "Write the requirement for DD-101."

The assistant reads `ticket.md` and then DD-100, the parent: the PRD and the approved plan. It writes a short
requirement that points to the PRD instead of copying it:

> **requirement.md (DD-101)**
> - **Request:** an admin creates one team order per day; employees choose from the day's menu; the admin
>   confirms before the kitchen's cut-off.
> - **Goal:** admin time per day from about 45 min to ≤ 5 min (PRD success metric 3).
> - **Covers:** PRD FR-1 to FR-9 (team order, choices, co-admin, cut-off). **Doesn't cover:** invoicing
>   (DD-102), dashboard (DD-103), top-ups (DD-105).
> - **Budget rule (from PRD FR-6):** a **per-person cap** set by the admin (Parijat: ₹250).

```
DD-101 moved to 'spec'. Remaining: spec⛔ → plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-spec.
```

Neha is the usual owner of the spec too, so there's no STOP. She carries on.

### Thursday 14 January 2027, 11:00 am · The spec

The spec says exactly how the feature behaves, in a form QA can test later. It's deep work. Neha answers
the assistant's questions, and the `author` subagent drafts the document:

> **spec.md (DD-101), extract**
>
> **AC-3: Budget cap.**
> *Given* the team order has a per-person cap of ₹250,
> *when* an employee picks a thali costing ₹320,
> *then* the app shows "This is over your team's limit of ₹250" and doesn't add it.
>
> **AC-5: Cut-off.**
> *Given* the Noida kitchen's cut-off is 10:15,
> *when* the admin confirms at 10:16,
> *then* the order is refused with the next available date suggested, and nothing reaches the kitchen.
>
> **AC-7: Co-admin.**
> *Given* the admin has named a co-admin and is on leave,
> *when* the co-admin confirms the team order,
> *then* it is accepted, and the log shows who confirmed it.
>
> **Non-functional targets:** choosing a dish takes under 1 s (p95) at 2,000 concurrent users; an admin
> sees only their own company's orders; every amount is stored in paise (integers).

**Neha:** "AC-7 is the jar question, finally answered properly."

The spec is a gate ⛔. A product owner or business analyst may approve it. Neha could approve her own spec,
but the team wants the product owner to approve each spec. So she presents it, and the assistant records that
the item is waiting on Kavita:

```bash
bash .oomm/oomm.sh wait DD-101 "product-owner: approve spec"
```

```
DD-101: waiting on product-owner: approve spec.
```

### 6:40 pm · Ananya is keen · The out-of-phase rule

Ananya has read the spec on its branch, `feature/DD-101`, and has the screens in her head already. She opens
Cursor:

**Ananya:** "Let's implement the group order screen."

Cursor doesn't get per-prompt context from the hooks, so her assistant first runs the route command, as
`AGENTS.md` tells it to:

```
[oomm] At the keyboard: Ananya Mishra <ananya@dabbadost.example>; roles: developer.
[oomm] The prompt may be about work item DD-101 "Group order for a team": feature, phase spec, owner Neha Agarwal, waiting on product-owner: approve spec, on this branch. Confirm with the user if unsure; details: .oomm/oomm.sh status DD-101
[oomm] Looks like a request to build or continue (or to do a phase's work: spec, plan, tasks, retro). Run the matched item's CURRENT phase skill. If approvals before implement are missing, do that phase first (the edit hooks will block code). No item yet: oomm-intake.
```

The assistant doesn't refuse, and it doesn't skip stages. It follows the **out-of-phase rule**: say where the
item is, what's left before the step being asked for, and what can be done now.

> **Assistant:** DD-101 is at **spec**, waiting for Kavita's approval. Before coding there's still the
> technical plan (Vikram) and the implementation plan, each approved. Here's what I can do now:
> 1. Add a **UI section** to the spec (screens, states, empty and error messages) so Kavita approves the
>    behaviour *and* the screens. (Recommended)
> 2. Make a throwaway clickable mock-up in a spike, if you want to test the flow with Rakesh.
> 3. Leave it until the plans are approved.

Ananya is curious, so she asks it to create `app/screens/TeamOrder.tsx` "just to start".

```
Blocked: app/screens/TeamOrder.tsx can't be changed yet on branch 'feature/DD-101'.
- docs/work/DD-101 (tier feature, phase spec) still needs approval for: spec_approved plan_approved impl_plan_approved. Finish that document, present it, and record the approval with oomm.sh approve (or oomm.sh expedite for an emergency hotfix).
```

**Ananya:** "Fair. Option 1, then."

She spends forty minutes describing four screens, each with its empty state, its error states, and the
exact copy for "over your limit" in Hindi and English. Documents are always editable. She leaves at 7:20,
twenty minutes late, which for Ananya is a scandal.

---

### Friday 15 January 2027, 11:00 am · Standup · An approval in a meeting

Kavita has read the spec, including Ananya's screens, on her phone in an auto-rickshaw.

**Kavita:** "Spec for the group order: approved. I like that the error message says 'your team's limit'
and not 'insufficient budget'. Nobody at Parijat says 'insufficient'."

Neha records it straight away, with who, where and the exact words:

```bash
bash .oomm/oomm.sh approve DD-101 spec \
  --by "Kavita Sharma <kavita@dabbadost.example>" --via "standup" \
  --quote "Spec for the group order: approved. I like that the error message says 'your team's limit' and not 'insufficient budget'."
```

```
Approved 'spec' for DD-101 (Kavita Sharma <kavita@dabbadost.example>).
DD-101 moved to 'plan'. Remaining: plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-plan.
STOP: 'plan' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

The Jira ticket gets a comment: *Spec approved by Kavita Sharma via standup: "Spec for the group order:
approved…"*. Neha rewrites the Handoff, sets *waiting on* to the tech lead, and pushes.

---

### Monday 18 January 2027, 9:30 am · Siddharth's first day

Siddharth Tiwari arrives at 9:05 with a new laptop bag and an old-fashioned tiffin from his mother, which
the whole office inspects professionally.

His setup takes four minutes: clone, `bash .oomm/oomm.sh setup`, and open VS Code with GitHub Copilot.
Vikram adds him to the roster with `oomm-init team` (name, email, GitHub handle `siddharth-dd`, role
`developer`) and merges that small change to `main`. Approvals are always checked against the roster on
`main`.
Vikram asks him to find his own way in.

**Siddharth** (in Copilot chat): "I'm new. What is Team Lunch, and where are we?"

His assistant runs `oomm.sh route`, which says the message looks like a question and a status request. So
it answers from the knowledge base and the board, not from guesses:
- it reads the discovery summary of DD-100, the PRD, the ADR about prepaid credit, the glossary;
- it reads `oomm-status`.

> **Assistant:** Team Lunch (DD-100) lets office admins order for a whole team, with a budget, prepaid
> credit and one monthly invoice. It's an initiative in *delivery* with these slices: the spike DD-104 (done:
> prepaid credit, not a wallet; see the ADR), DD-101 (group order, now at **plan**, waiting on Vikram),
> DD-105, DD-102 and DD-103 (not started). Pilot with Parijat Technologies on 5 February. Good first reads:
> `docs/product/overview.md`, `docs/glossary.md`, `docs/work/DD-100/plan.md`.

**Siddharth:** "It knows more than my onboarding email."

**Vikram:** "Because we wrote it down. Come and watch a plan being made. You'll write one next month."

### 10:30 am · The technical plan

Vikram and Siddharth sit at the glass wall while the `author` subagent drafts DD-101's plan from their
conversation:

> **plan.md (DD-101), extract**
> - **Data:**
>   - New tables `team_orders` (company, date, kitchen, cap in paise, status, confirmed_by) and
>     `team_order_lines` (one per employee, linking to the existing `orders`).
>   - The migration is additive only, with no locks on `orders`.
> - **API:** `POST /team-orders`, `PUT /team-orders/:id/lines/me`, `POST /team-orders/:id/confirm`.
>   Every handler loads the team order **by id and the session's company**.
> - **Threat model:**
>   - S, someone impersonating the admin: confirm needs the admin or co-admin role.
>   - T, tampering with the price: the price comes from the menu, never from the request.
>   - I, another company's data: company scoping in every query; a test for each endpoint.
> - **Observability:** metrics `team_order.created`, `team_order.confirmed`, `team_order.cutoff_rejected`;
>   a log line on every refusal with its reason.
> - **Rollout:** flag `team_lunch` per company, Parijat first. Rollback: flag off; the tables stay.
> - **Knowledge base impact:** `docs/product/features/team-lunch.md` (new),
>   `docs/architecture/flows/team-order.md` (new, Mermaid sequence diagram),
>   `docs/architecture/data-model.md`, `docs/api/team-orders.md` (new), glossary.

**Siddharth:** "Why does the plan say which docs will change?"

**Vikram:** "Because then the reviewer can check they did change, and the release can't happen until they
have. Docs that are 'to be updated later' never are."

Vikram approves his own plan, as the only tech lead. He reads the whole thing aloud to Rohit first.

**Vikram:** "Approve the plan for DD-101: 'Approved. Company scoping is non-negotiable: a test per
endpoint.'"

```
Approved 'plan' for DD-101 (Vikram Malhotra <vikram@dabbadost.example>).
DD-101 moved to 'impl-plan'. Remaining: impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-impl-plan.
STOP: 'impl-plan' is usually done by developer (Rohit Verma, Ananya Mishra, Siddharth Tiwari). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.
```

---

### Tuesday 19 January 2027, 10:00 am · The implementation plan

**Rohit** (in Claude Code): "Pick up DD-101."

```
[oomm] At the keyboard: Rohit Verma <rohit@dabbadost.example>; roles: developer.
[oomm] The prompt may be about work item DD-101 "Group order for a team": feature, phase impl-plan, owner Neha Agarwal, waiting on developer, on branch 'feature/DD-101' (git switch feature/DD-101 before changing its records). Confirm with the user if unsure; details: .oomm/oomm.sh status DD-101
```

The assistant switches to the branch, runs `oomm.sh take DD-101` to make Rohit the owner, and reads the
*Handoff* and *Context and decisions* before anything else.

The implementation plan breaks the approved design into ordered tasks at the level of individual files.
Each task has its test, and every acceptance criterion maps to a test:

| # | Task | Files | Test first | Who |
|---|------|-------|------------|-----|
| T1 | Migration: `team_orders`, `team_order_lines` | `db/migrations/…` | migration up/down test | Rohit |
| T2 | Team order service: create, choose, cap check (paise) | `src/team-orders/service.ts` | unit: AC-3 cap, exact limit, ₹0 cap | Rohit |
| T3 | Cut-off per kitchen | `src/kitchens/cutoff.ts` | unit: AC-5 at 10:14:59 / 10:15:00 / 10:16 | Rohit |
| T4 | API handlers with company scoping | `src/api/team-orders.ts` | integration: AC-1..7; **other company → 404** per endpoint | Siddharth (pairing with Rohit) |
| T5 | Co-admin role | `src/companies/roles.ts` | unit + integration: AC-7 | Siddharth |
| T6 | Screens: create, choose, confirm, over-limit | `app/screens/TeamOrder*.tsx` | component tests, accessibility check | Ananya |
| T7 | Metrics and refusal logs | `src/team-orders/metrics.ts` | unit: counters increment | Rohit |
| T8 | Docs: the five pages in *Knowledge base impact* | `docs/…` | `oomm.sh drift` clean | everyone, with their code |

The **Definition of Ready** is checked: dependencies known, test data agreed (Parijat's real menu prices,
anonymised), flag created, no open questions.

**Rohit:** "Developers can approve this, but Vikram asked to see the first ones. I'll push and open a draft
pull request."

He pushes `feature/DD-101` and opens **draft pull request #57**. Within a minute the Oomm workflow posts its
status comment:

> ### Oomm
> | Item | Tier | Phase | Approvals | Waiting on |
> |------|------|-------|-----------|------------|
> | DD-101: Group order for a team | feature | impl-plan | spec ✅ plan ✅ impl-plan ⏳ release ⏳ | tech-lead: approve impl-plan |
>
> ✅ Process check passed.
>
> <sub>Approve from here: comment `/oomm approve <phase> [<item>]` (the rest of your comment is recorded as your words).</sub>

### 4:15 pm · Approval by pull request comment

Vikram reads the plan on GitHub between two meetings and comments:

> **vikram-dd** commented:
> ```
> /oomm approve impl-plan
> Good split. Siddharth pairs with Rohit on T4: company scoping is the part I care about most.
> ```

The workflow matches `vikram-dd` to Vikram Malhotra in the roster **on `main`**, checks that a tech lead may
approve an implementation plan, records the approval with the comment's second line as his words, pushes the
record to the branch, and replies:

> **github-actions** commented:
> Oomm ✅ Approved 'impl-plan' for DD-101 (Vikram Malhotra <vikram@dabbadost.example>).
> DD-101 moved to 'implement'. Remaining: implement → review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-implement.
> STOP: 'implement' is usually done by developer (Rohit Verma, Ananya Mishra, Siddharth Tiwari). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.

The phase `implement` is mapped to *In Progress* in the tracker settings, so the Jira ticket moves to **In
Progress** by itself.

**Siddharth** (reading over Rohit's shoulder): "So now we can write code?"

**Rohit:** "Now we can write *tests*. Code comes second."

---

## Behind the scenes

```mermaid
flowchart LR
  R["requirement<br/>Neha"] --> S["spec ⛔<br/>Neha writes · Kavita approves (standup)"]
  S --> P["plan ⛔<br/>Vikram writes and approves"]
  P --> I["impl-plan ⛔<br/>Rohit writes · Vikram approves (PR comment)"]
  I --> C["implement<br/>Chapter 6"]
```

| Moment | Rule or command |
|--------|-----------------|
| Requirement points to the PRD rather than copying it | One place for each piece of knowledge |
| `wait DD-101 "product-owner: approve spec"` | The board shows who the item is waiting on |
| Ananya asks to implement during spec | **Out-of-phase rule:** say where it is, what's left, offer what can be done now. The edit hook blocks code |
| Kavita approves in standup | `approve --by --via standup --quote`: her words, checked against her role |
| Siddharth onboards by asking | Questions are answered from `docs/` and the board. No work item |
| Plan lists *Knowledge base impact* | Review and release check those pages changed (Chapters 7 and 8) |
| `take DD-101` | Rohit becomes the owner; read Handoff and *Context and decisions* first |
| `/oomm approve impl-plan` on pull request #57 | Approval without an AI tool; roster read from `main`; Jira moves to In Progress |

**Things worth knowing**
- **Gates protect the expensive part.** Changing a spec costs minutes; changing shipped code costs days.
- **Approvals aren't a rubber stamp.** Kavita's comment ("say 'your team's limit'") is now in the history
  next to her approval, and it shapes the screen copy.
- **A new joiner learns from the repository, not from someone's memory.** The same works for a new AI session.

Next: [Chapter 6 · Building Together](06-building-together.md)
