# Chapter 6 · Building Together

*Flow: **feature, part 2**: implement, with a change of mind (`reset` back to spec) · Roles: three developers in
three different AI tools, product owner, business analyst, tech lead · Work item: DD-101*

---

### Wednesday 20 January 2027, 9:30 am · Test first

**Rohit** (in Claude Code): "Implement DD-101, starting with T1 to T3."

The assistant reads the implementation plan and starts where the plan says: **with the test**.

```ts
// src/team-orders/service.test.ts
it("refuses a dish over the per-person cap (AC-3)", async () => {
  const order = await createTeamOrder({ company: PARIJAT, capPaise: 25_000 });
  await expect(choose(order.id, EMPLOYEE_1, THALI_SPECIAL /* ₹320 */))
    .rejects.toThrow(OverTeamLimit);
});

it("accepts a dish exactly at the cap", async () => {
  const order = await createTeamOrder({ company: PARIJAT, capPaise: 25_000 });
  await expect(choose(order.id, EMPLOYEE_1, THALI_STANDARD /* ₹250.00 */)).resolves.toBeDefined();
});
```

It runs the tests through the `runner` subagent, which works on a light model, reads the long output and
reports only what matters. Both tests fail, as they should, because the service doesn't exist yet. Then it
writes the code. Rohit reads every line and the tests pass:

```
PASS  src/team-orders/service.test.ts
  ✓ refuses a dish over the per-person cap (AC-3) (12 ms)
  ✓ accepts a dish exactly at the cap (4 ms)
  ✓ creates a team order for today before the cut-off (7 ms)
Tests: 3 passed, 3 total
```

**Evidence, not claims.** The assistant pastes the real output into the conversation. It never says
"tests pass" for a run nobody saw.

DabbaDost's config says `ai_may_commit: false`, so the assistant tells Rohit what to commit together and he
commits it himself. The git pre-commit hook checks that this branch's work item has every approval needed
before implement. It does, so the commit goes through.

### 2:00 pm · Pairing on the part that matters most

Siddharth and Rohit pair on T4, the API handlers, on Siddharth's laptop with GitHub Copilot.

**Siddharth:** "Write the handler for confirming a team order."

His assistant's first draft reads the company id from the request body. Rohit doesn't need to say anything.
He points at the plan on the second monitor:

> *Every handler loads the team order **by id and the session's company**.*

**Siddharth:** "Oh. So anyone could send another company's id."

**Rohit:** "And see Parijat's lunch orders. Some people at Parijat are very private about their paneer."

They write the test first, the one Vikram asked for in his approval:

```ts
it("returns 404 for another company's team order (plan: company scoping)", async () => {
  const theirs = await createTeamOrder({ company: OTHER_CO });
  const res = await asAdminOf(PARIJAT).post(`/team-orders/${theirs.id}/confirm`);
  expect(res.status).toBe(404);   // not 403: don't even confirm it exists
});
```

**Siddharth:** "Why 404 and not 403?"

**Rohit:** "A 403 tells an attacker the order exists. A 404 tells them nothing." Siddharth writes that down,
in the code as a one-line comment and in his notebook.

### Thursday 21 January 2027 · Three people, one branch, no merge fights

Ananya builds the screens (T6) in Cursor on the same branch. Three people now commit to `feature/DD-101`,
from three AI tools: Claude Code, Copilot and Cursor. Every tool:
- reads the same `AGENTS.md` and the same skills;
- runs every state change through the same `.oomm/oomm.sh`;
- is checked by the same git hook.

When two of them add rows to `log.md` on the same afternoon, git merges both rows without a conflict: the
file uses git's *union* merge driver, set in `.gitattributes`.

Ananya also updates the docs **in the same change as the code**, as the plan's *Knowledge base impact* says:
- the new feature page `docs/product/features/team-lunch.md`, with screenshots;
- Rohit adds a Mermaid sequence diagram to `docs/architecture/flows/team-order.md`:

```mermaid
sequenceDiagram
  actor Admin
  actor Employee
  participant API
  participant Kitchen
  Admin->>API: POST /team-orders (date, kitchen, limit)
  Employee->>API: PUT /team-orders/:id/lines/me (dish)
  API-->>Employee: added · or "over your team's limit"
  Admin->>API: POST /team-orders/:id/confirm (before cut-off)
  API->>Kitchen: one batch, N lunches
```

Each living page lists the code it describes in its front matter (`sources`). `oomm.sh drift` compares the
branch with `main` and flags any page whose sources changed while the page didn't. At 5 pm it reports two
pages. By 5:30, after Rohit updates the data-model page and the API page, it reports none.

---

### Friday 22 January 2027, 12:30 pm · Kavita's phone call

Rakesh from Parijat calls Kavita to ask how it's going. She shows him Ananya's screens over a video call.

**Rakesh:** "Very nice. One problem. A per-person limit of ₹250 doesn't work for us. Half my team eats a
₹120 salad, and the other half wants the ₹320 special thali on Fridays. Finance doesn't care who eats
what. Finance cares about the total. Give me a **team budget for the day**, maybe with a maximum per
person, and I'm happy."

Kavita puts the phone down and walks to the developers' corner. They know the walk.

**Kavita:** "How bad is it if the budget is per team instead of per person?"

**Rohit:** "The code isn't the hard part. What's hard is that the spec, the plan and the task list all say 'per
person'. Those were approved."

**Vikram:** "Then we do it properly. Something approved has to change, so we reset to the spec. It reopens
the item there and clears the approvals from the spec onwards. The code doesn't disappear. We just can't
change it until the new spec, plan and tasks are approved."

**Ananya:** "So we stop coding."

**Vikram:** "For a few hours. Building the wrong thing quickly is slower than waiting a few hours."

**Rohit** (in Claude Code): "Kavita wants a per-team daily budget instead of a per-person cap, with an
optional per-person maximum. Reset DD-101 to spec."

```bash
bash .oomm/oomm.sh reset DD-101 spec "Customer feedback: per-team daily budget with optional per-person maximum, instead of per-person cap"
```

```
DD-101 reopened at 'spec'. Approvals from 'spec' onward were cleared. Remaining: spec⛔ → plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro.
```

Two things change at once:
- the Jira ticket gets a comment explaining the reset and its reason;
- Ananya's assistant, mid-edit on `TeamOrderChoose.tsx`, is blocked by the edit hook, because the item no
  longer has its approvals.

She saves her notes to the work item's folder instead, which is always allowed, and goes for lunch. It is a
₹120 salad, out of solidarity with Parijat.

Kavita's call goes into *Context and decisions* so that nobody has to remember it:

| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2027-01-22 | Budget becomes **per team per day**, with an optional per-person maximum. Reason: employees' choices vary from ₹120 to ₹320; finance cares about the total | Kavita Sharma, after a call with Rakesh Srivastava (Parijat) | phone call 12:30 pm |

### 3:00 pm · Changing three documents

- **Neha** rewrites AC-3 in the spec:
  > **AC-3: Team budget.**
  > *Given* the team order has a daily budget of ₹28,000 and ₹27,800 is already chosen,
  > *when* an employee picks a ₹320 thali,
  > *then* the app shows "This would take your team over today's budget (₹200 left)" and doesn't add it.
  >
  > **AC-3b: Optional per-person maximum.**
  > If the admin set one, no single choice may exceed it.
- **Vikram** updates the plan, and finds something the old design didn't have to worry about:
  > **Concurrency.** With a shared budget, two employees can choose at the same instant and both see
  > "₹200 left". The check and the update must be **one atomic operation** on the team order row. Test:
  > 50 parallel choices against a budget for 40.
- **Rohit** updates T2 in the implementation plan and adds T2b, the concurrency test, written before the fix.

At 6:50 pm Rohit stops for the week. The stop hook won't let his session end while the Handoff says
`<fill in before stopping>`, so he writes it:

> **Handoff**
> - **State:** reset to spec on 22 Jan (team budget). Spec, plan and implementation plan updated and
>   waiting for approval. Code from T1–T6 is on the branch; T2 changes when approved.
> - **Next step:** Kavita approves the spec; Vikram approves the plan and the implementation plan; then T2/T2b.
> - **Open questions:** should the per-person maximum be on by default? (Neha: no; Kavita to confirm.)
> - **Watch out for:** the concurrency test T2b must fail before the fix.

---

### Monday 25 January 2027, 9:10 am · Three approvals before breakfast

Kavita opens pull request #57 on her phone and comments:

> **kavita-dd** commented:
> ```
> /oomm approve spec
> Team budget per day, per-person maximum off by default. This is what Rakesh asked for.
> ```

> **github-actions** commented:
> Oomm ✅ Approved 'spec' for DD-101 (Kavita Sharma <kavita@dabbadost.example>).
> DD-101 moved to 'plan'. Remaining: plan⛔ → impl-plan⛔ → implement → review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-plan.
> STOP: 'plan' is usually done by tech-lead (Vikram Malhotra). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.

Vikram follows at 9:40 with `/oomm approve plan` ("Atomic budget check is the whole point; T2b must fail
first.") and at 9:45 with `/oomm approve impl-plan` ("Go."). After each approval, the bot re-runs the pull
request check. Since Friday it has been red, because the branch had code without the approvals it needs.
After the third approval it turns green. Jira goes back to **In Progress**.

The reset cost them one Friday afternoon. Nobody had to rewrite screens, because Ananya had only built the
layout, not the budget logic.

### 11:00 am · The test that has to fail first

```ts
it("never exceeds the team budget under concurrent choices (T2b)", async () => {
  const order = await createTeamOrder({ company: PARIJAT, budgetPaise: 40 * 25_000 });
  const results = await Promise.allSettled(
    range(50).map((i) => choose(order.id, employee(i), THALI_STANDARD)));
  expect(results.filter((r) => r.status === "fulfilled")).toHaveLength(40);
  expect(await spentPaise(order.id)).toBe(40 * 25_000);
});
```

Against the old read-then-write code, it fails as expected:

```
✕ never exceeds the team budget under concurrent choices (T2b)
  Expected length: 40
  Received length: 46
```

Forty-six lunches for a budget of forty: six free thalis, if this reached production. Rohit's fix makes the
check and the update a single statement:

```sql
UPDATE team_orders
   SET spent_paise = spent_paise + $1
 WHERE id = $2 AND company_id = $3
   AND spent_paise + $1 <= budget_paise
RETURNING spent_paise;
```

If no row comes back, the choice is refused with a clear error, *"This would take your team over today's
budget"*, never a crash. The test now passes. So do all the others.

### Thursday 28 January 2027, 5:00 pm · Implement is done

The assistant goes through the implement skill's checklist before it says "done":

```
Tests: 212 passed, 212 total
Coverage: statements 91.4% (minimum 85)
Lint: 0 problems · Typecheck: OK
$ bash .oomm/oomm.sh drift main
No documentation drift against main.
```

Every acceptance criterion maps to a passing test. The five pages in *Knowledge base impact* are updated.
The Handoff is written.

```bash
bash .oomm/oomm.sh advance DD-101 "All tasks done; 212 tests pass; coverage 91.4%; docs updated"
```

```
DD-101 moved to 'review'. Remaining: review → security → qa → release⛔ → deploy → monitor → retro. Next skill: oomm-review.
```

**Siddharth:** "Can I review it? I know the code now."

**Rohit:** "You know it too well. You wrote some of it. That's why the first review is done by someone who
didn't."

---

## Behind the scenes

| Moment | What made it work |
|--------|-------------------|
| Tests before code | The implement skill writes the failing test first. The `runner` subagent runs it on a light model and reports only what matters |
| `ai_may_commit: false` | The assistant proposes the commit; the person makes it. The pre-commit hook checks approvals for every commit, from any tool |
| Three tools, one branch | Same `AGENTS.md`, same engine, same hooks. `log.md` merges without conflicts (union driver) |
| Docs in the same change | The plan named the pages; `oomm.sh drift` checked them; the reviewer checks again |
| Customer changes their mind | `reset DD-101 spec "<reason>"` clears the approvals from spec on and blocks code edits until they're approved again |
| Decision from a phone call | A row in *Context and decisions*: what, who, when, source |
| Friday evening | The stop hook refused to end the session until the Handoff was rewritten |
| Re-approval on a phone | `/oomm approve` comments on the pull request. The bot re-runs the check after each one |
| A concurrency bug that never shipped | The plan update named the risk; the implementation plan put its test first |

**Lessons of the chapter**
- **Changing your mind is normal; changing it silently isn't.** `reset` makes the change visible to Jira,
  the board and the history, and makes sure the new behaviour is approved before it's built.
- **Approved documents are a contract** between the people who asked and the people who build. When the
  contract changes, both sides sign again.
- **Error handling is part of the behaviour.** "Over today's budget" is an expected outcome with friendly
  copy, not an exception that becomes a 500.

Next: [Chapter 7 · Many Eyes](07-many-eyes.md)
