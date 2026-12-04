# Chapter 4 · Two Wallets, One Lunch

*Flow: a **spike**, requirement → spike · Roles: developer (owner), tech lead, product owner · Work item:
DD-104 · Time box: two days*

---

### Wednesday 13 January 2027, 9:30 am · Rohit's desk · Asking the right question

A spike answers a question **before** anyone commits to building something. Its first document is the
question itself, and how long they're allowed to spend on it. Rohit writes it with his assistant.
Requirement is a stage the business analyst usually owns, but Neha is busy with DD-101 and a spike's
question is technical.

**Rohit:** "Write the requirement for the wallet spike. Two days max."

> **requirement.md (DD-104)**
> - **Question:** Can a company hold a prepaid balance with us, topped up by UPI, and can team orders be
>   paid from it automatically?
> - **Why it matters:** the Team Lunch plan (DD-100) left the wallet design open until this is answered.
> - **Time box:** Wed 13 Jan 9:30 am – Thu 14 Jan 5:00 pm.
> - **Exit criteria:**
>   1. A UPI top-up arrives in a sandbox and is matched to the right company.
>   2. A team order is paid from the balance without the employee seeing a payment screen.
>   3. We know of any rule that stops us holding a company's money.
> - **Out of scope:** refunds, statements, the admin screens.

```bash
bash .oomm/oomm.sh advance DD-104 "Question, time box and exit criteria agreed"
```

```
DD-104 moved to 'spike'. Remaining: spike. Next skill: oomm-spike.
```

### 10:15 am · Code that's allowed to be ugly

In most items, the hooks block code changes until the approvals are recorded. A spike is the exception:
**it may change code, because the code is thrown away**. The prototype stays on `spike/DD-104` and is never
merged.

Rohit builds the smallest thing that answers the question:
- a `/topup` endpoint that creates a UPI collect request in the payment gateway's sandbox;
- a webhook that credits a `ledger` table;
- a script that "pays" a fake team order from the balance.

His assistant records the evidence in the item folder as he goes, pasting the real output, never a
summary.

```
$ node spike/topup.js --company PARIJAT --amount 25000
collect request created: upi_req_8f2c… status=PENDING
webhook received: status=SUCCESS amount=25000.00 ref=PARIJAT-TOPUP-0001
ledger: credit 25000.00 → balance 25000.00

$ node spike/pay-team-order.js --company PARIJAT --order T-0001 --amount 11780.50
ledger: debit 11780.50 → balance 13219.50
order T-0001: PAID (from company balance)
```

Exit criteria 1 and 2 are met by lunchtime. Rohit is pleased with himself and orders an extra roti.

### 3:00 pm · The phone call that changes the design

The third exit criterion asks whether any rule stops them holding a company's money. Rohit checks it with
DabbaDost's finance adviser, then pulls Vikram and Kavita into a meeting room.

**Rohit:** "Good news and bad news. Technically it works. But our adviser says that if we call it a *wallet*
and let companies keep money with us to spend, it can start to look like a prepaid payment instrument, and that's
a regulated business we don't want to be in. What's completely ordinary is **an advance payment against
invoices**: the company pays us in advance, we hold it as a credit on their account, and each invoice uses it
up. Same ledger, same top-up by UPI or bank transfer. Different words, different rules."

**Kavita:** "Does the admin care what it's called?"

**Rohit:** "Not at all. They see 'Prepaid credit: ₹13,219.50' instead of 'Wallet balance'. Finance gets
receipts for advances, which Sunita ji will actually prefer."

**Vikram:** "Then the design is *company credit*, not *wallet*. That's an architecture decision, so it's an
ADR."

**Rohit:** "We are not lawyers. Can we write that down too?"

**Vikram:** "We'll write down exactly what the adviser told us and that finance signs it off before launch.
A risk we've written down is better than one we haven't noticed."

---

### Thursday 14 January 2027, 2:30 pm · Writing down what they learned

The spike's output is **knowledge, not code**. Rohit's assistant has the `author` subagent draft `spike.md`
from the evidence in the folder, checks it against the spike skill, and shows it to him:

> **spike.md (summary)**
> - **Answer:** Yes, with one change. A company can hold a **prepaid credit** (an advance against invoices)
>   topped up by UPI collect or bank transfer, and team orders can be paid from it automatically. Calling it a
>   "wallet" that companies spend from freely raises a regulatory question we should avoid.
> - **Evidence:** sandbox top-up and debit logs (above), the webhook signature check, and a note of the
>   adviser's guidance (to be confirmed by finance).
> - **Options compared:**
>   - (A) a wallet with a stored balance: rejected, because of the regulatory risk;
>   - (B) prepaid credit as an advance against invoices: **recommended**;
>   - (C) pay per order by UPI: rejected, because admins approve every payment, which is the problem we're
>     solving.
> - **Recommendation:**
>   - DD-101 uses prepaid credit (stub it until the ledger is built).
>   - A new slice for top-ups and credit statements joins the breakdown.
>   - Finance confirms the wording before launch.
> - **Not known yet:** how refunds of unused credit work; whether to send low-balance reminders.

The assistant also keeps the knowledge where it'll be found later, not only in this item:

```bash
bash .oomm/oomm.sh kb new adr "Company prepaid credit instead of a wallet"
```

That creates one file, `docs/adr/2027-01-14-company-prepaid-credit-instead-of-a-wallet.md`, which holds the
context, the decision, the alternatives and the consequences. The glossary gets a new term, **prepaid
credit**. *Refunds of unused credit* goes into `docs/improvements/` as a question for later, and a line goes
into `docs/work/LEARNINGS.md`, the team's running list of lessons.

```bash
bash .oomm/oomm.sh advance DD-104 "Yes: prepaid credit (advance against invoices), not a wallet; see ADR"
```

```
DD-104 is done.
```

> **Assistant:** The spike is done. Two next steps:
> - The breakdown for DD-100 needs a new slice, *top-ups and credit statements*. Adding scope needs
>   approval from a breakdown approver (Kavita or Vikram). Shall I draft the change?
> - Open a small pull request with only `docs/work/DD-104/`, the ADR, the glossary and the improvement. The
>   prototype code stays on `spike/DD-104`, and you can delete that branch once the findings are merged.

### 4:10 pm · Scope change on the initiative

Kavita approves the extra slice in the team chat:

> **Kavita:** Add the top-up slice. It goes after DD-101 and before the invoice. Approved.

Vikram's assistant updates the *Scope changes* section of DD-100's `breakdown.md` on a short branch,
`oomm/DD-100-delivery`. It records Kavita's words and the link to her message, and adds a row to the
initiative's *Context and decisions*:

| Date | Decision or context | Who | Source |
|------|---------------------|-----|--------|
| 2027-01-14 | Wallet becomes **prepaid credit** (advance against invoices); new slice DD-105 *Top-ups and credit statements* added after DD-101 | Kavita Sharma (scope), Vikram Malhotra (design, ADR) | team chat 4:02 pm; spike DD-104 |

**Vikram:** "Do we need to reopen the plan for DD-100?"

He reads his own approval quote in `log.md`: *"Approved. The wallet design waits for the spike;
everything else is go."*

**Vikram:** "No. The plan said explicitly that the wallet waits for this. The ADR settles it, and the
decision table records it. If the spike had changed something we'd approved, I'd run `reset`."

**Rohit** deletes the prototype branch on Friday morning, after the findings are merged. It's a little sad,
and nobody misses it.

---

## Behind the scenes

```mermaid
flowchart LR
  Q["requirement<br/>question · time box · exit criteria"] --> S["spike<br/>prototype on spike/DD-104 (never merged)"]
  S --> A["spike.md<br/>answer · evidence · options · recommendation"]
  A --> K["knowledge kept<br/>ADR · glossary · improvement · LEARNINGS"]
  A --> N["next work<br/>new slice DD-105 · DD-101 uses prepaid credit"]
```

| Moment | What Oomm did |
|--------|---------------|
| Writing code on the spike branch | Allowed: spikes are the only items whose code may change without approvals, because the code is thrown away |
| Pasting real output | The spike skill (and every skill) requires evidence, never "it worked" |
| The design changed | An ADR via `kb new adr`; glossary updated; the scope change approved by a breakdown approver and logged in DD-100's *Scope changes* |
| Deciding whether to reopen the plan | `reset` is for when something **approved** has to change. Here the approved plan had explicitly deferred the decision, so the decision table was enough |
| After the spike | Findings merged in a docs-only pull request; the prototype branch deleted |

**Lessons of the chapter**
- **Time-box the question**, not the code. When the time box runs out, the spike stops and records what's
  known and what isn't.
- **A spike's value is what you learn, not the code.** If the answer only exists in Rohit's head, the
  spike failed, however good the prototype was.
- **Spikes are cheap; finding out late is expensive.** Two days here saved DD-101 from being built around
  the wrong design.

Next: [Chapter 5 · From Story to Spec](05-from-story-to-spec.md)
