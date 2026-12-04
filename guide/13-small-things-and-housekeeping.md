# Chapter 13 · Small Things and Housekeeping

*Flow: a **trivial** change, a **tech** item (runtime upgrade), **questions answered from the knowledge
base**, knowledge-base updates without a work item, and **`oomm-sync`** · Roles: developer, DevOps,
support, product owner, tech lead · Work items: DD-141 (trivial), DD-140 (tech)*

---

### Thursday 18 March 2027, 10:30 am · "Recieve"

Shalini forwards a screenshot from a customer with no comment except a red circle. The button on the
delivery screen says **"Recieve your dabba"**.

**Siddharth** (in Copilot): "Fix the typo on the delivery button: 'Recieve' should be 'Receive'."

Copilot runs the route command first, as `AGENTS.md` asks. The intake skill searches for existing work
(none), then picks the tier:

> **Assistant:** No behaviour changes, only copy, so this is **trivial**: implement → review → release ⛔.
> Shalini has already filed it in Jira as DD-141, so I'll import that.

```
Created docs/work/DD-141/work.md · tier: trivial · phases: implement → review → release⛔
Next: implement (skill oomm-implement). Fill in the Handoff section before you stop.
```

A trivial item has no approvals before implement, so the edit hook lets the change through at once. The
assistant also searches for the same typo everywhere: it's in two more places, the order-history screen and
a push notification. All three are fixed, and so is the Hindi string, which said "प्राप्त करे" where it
should say "प्राप्त करें".

Review still happens, because even trivial code gets a second pair of eyes. The `reviewer` subagent checks
that nothing else changed and that the snapshot tests were updated. Release is still a gate:

> **vikram-dd** commented on pull request #91:
> ```
> /oomm approve release
> Approved. Spelling is a feature.
> ```

> **github-actions** commented:
> Oomm ✅ Approved 'release' for DD-141 (Vikram Malhotra <vikram@dabbadost.example>).
> DD-141 is done.

Total time: 35 minutes, of which 20 were spent arguing about whether "dabba" should be capitalised. The
glossary settles it: lower case.

**What to notice:** trivial isn't "no process", it's a short one. Implement, review and a release approval,
because "it's only a typo" is also what people say just before a typo changes a price.

---

### Thursday 18 March 2027, 2:00 pm · The runtime upgrade

**Arjun** (in Gemini CLI): "Our backend runtime is past end of life and the security scanner keeps
complaining. Upgrade it to the current LTS."

Upgrades, refactors and infrastructure work are the **tech** tier. The stages are the same as a feature's,
without a spec, because the behaviour isn't supposed to change. Proving that it hasn't changed is the whole
job.

| Stage | Who | What happened |
|-------|-----|---------------|
| requirement | Arjun | Why: end of life since last year, no security patches, the dependency audit flags 3 high. Goal: current LTS with no behaviour change |
| plan ⛔ | Rohit drafts; Vikram approves on the pull request | Breaking changes in the release notes checked one by one; 2 dependencies need major upgrades; the test suite runs on both versions in CI during the change; rollout as a **canary** (10% of pods for an hour) |
| impl-plan ⛔ | Rohit; Vikram approves | 6 tasks; the first adds the new version to the CI matrix so both run side by side |
| implement | Rohit and Arjun | 212 tests pass on both versions; one date-formatting difference found by the existing tests and fixed |
| review / security | subagents | Dependency audit: 0 high after the upgrade; no secrets; lockfile reviewed |
| qa | Pooja | Full regression on staging, plus the slow-gateway cases from Chapter 11. Memory and latency compared with the baseline |
| release ⛔ | Vikram approves | Rollback: redeploy the previous image (5 minutes) |
| deploy | Arjun | Canary at 10% for an hour, error rate and p95 equal to the baseline, then 100% |
| monitor | Arjun | 24 h: memory 8% lower; p95 unchanged; **keep** |
| retro | Vikram | One line in LEARNINGS: *"Put the new version in the CI matrix before changing anything else."* |

**What to notice:** "no behaviour change" is a claim, and the tech tier makes the team prove it with the same
review, QA and monitoring as a feature.

---

### Friday 19 March 2027, 11:00 am · Questions that don't need a work item

Shalini has a customer on hold.

**Shalini** (at Siddharth's desk): "A company wants to leave and asks for its unused prepaid credit back.
How does that work?"

**Siddharth** (in Copilot): "How does a refund of unused prepaid credit work?"

```
[oomm] Looks like a question: answer from docs/ (oomm-knowledge) and the code. No work item needed.
```

The assistant answers from the knowledge base, and **checks the code** before trusting the page:

> **Assistant:**
> - **There's no automated refund of unused prepaid credit yet.** The spike DD-104 left it open
>   (`docs/improvements/2027-01-14-refunds-of-unused-prepaid-credit.md`), and DD-105 (top-ups and
>   statements) didn't build it. I checked `src/credit/`: there is no refund path.
> - **Today:** finance refunds by bank transfer and records a manual debit in the ledger. The steps are
>   in `docs/runbooks/manual-credit-refund.md`, written by Arjun on 2 March.
> - **Who to ask:** finance (Sunita at Parijat would get her statement from Shalini's team).

**Shalini:** "Perfect. That's what I needed."

**Kavita** (overhearing, because she always does): "And that's the third company to ask. Log it as an
improvement with that number, so I can prioritise it."

**Siddharth:** "Add to the improvement for refunds of unused prepaid credit: three companies have asked as
of 19 March."

```
[oomm] Looks like a knowledge-base update (known issue, improvement, ADR or decision, glossary, runbook): oomm-knowledge. No work item needed.
```

The improvement page is updated. Nobody had to open a ticket, a branch or a work item to answer a question
or add a fact. Knowledge has its own path, `oomm-knowledge`.

---

### Monday 22 March 2027, 10:00 am · `oomm-sync`

Every few weeks, Vikram does what he calls *dusting the shelves*.

**Vikram:** `oomm-sync`

The skill starts with two engine commands:
- `oomm.sh stale` finds living pages whose `sources` changed since their `last_reviewed` date;
- `oomm.sh drift` finds pages whose code changed on a branch while the page didn't.

```
$ bash .oomm/oomm.sh stale
- docs/architecture/flows/checkout.md: its code changed on 2027-02-26, after the last review (2027-01-05). Owner: tech-lead.
- docs/runbooks/team-order-confirm-failures.md: its code changed on 2027-03-12, after the last review (2027-02-08). Owner: devops.
```

The first one is the hotfix. DD-131 changed how checkout handles a slow gateway (timeouts, pending state,
reconciliation), but the hotfix's plan was deliberately minimal and didn't list the flow page. The
assistant reads the code, then updates the page:
- the Mermaid sequence diagram gets the `PAYMENT_PENDING` branch;
- a new section says what happens on a timeout, on a 5xx and on a 4xx (the table from Chapter 11);
- the page links to the runbook and the ADR on money.

`last_reviewed` is set to today. The second page needs one line: the error message changed in DD-101's
security fix.

Then the housekeeping that keeps the registers tidy:

```bash
bash .oomm/oomm.sh index     # rebuilds the index tables of ADRs, known issues and improvements
```

Each register entry is its own file, named `YYYY-MM-DD-slug.md`. That's why seven people added entries in
three months without a single merge conflict. The index tables are generated, never edited by hand.

The sync also suggests one cleanup. The known issue *"choosing a dish is slow before the cut-off"*
(Chapter 9) was fixed by the index Rohit added in DD-103. Vikram confirms, and the page is marked
**resolved**, with the date and the item that fixed it, instead of being deleted. Its history stays.

**Vikram:** "The docs are only useful if they're true. This takes half an hour once a month."

**Siddharth:** "Can I do it next month?"

**Vikram:** "You can do it next month."

---

## Behind the scenes

| Kind of work | Stages | When to use it |
|--------------|--------|----------------|
| **trivial** | implement → review → release ⛔ | No behaviour change: copy, formatting, a config value someone gave you |
| **tech** | requirement → plan ⛔ → impl-plan ⛔ → implement → review → security → qa → release ⛔ → deploy → monitor → retro | Refactors, upgrades, performance, infrastructure: "no behaviour change" that has to be proven |
| **question** | none (no work item) | "How does…?", "why did we…?", "is X a known issue?": answered from `docs/` and checked against the code |
| **knowledge update** | none (no work item) | Known issue, improvement, ADR, glossary term, runbook: `oomm-knowledge` / `oomm.sh kb new …` |
| **`oomm-sync`** | none | Docs back in line with the code: `stale`, `drift`, update pages, `index`. `oomm-sync bootstrap` documents an existing system (Chapter 2) |

**Lessons of the chapter**
- **Small work gets a small process, never no process.** Trivial still gets a review and a release approval.
- **Questions shouldn't need a ticket.** The knowledge base answers them, and checks itself against the code
  before it answers.
- **Docs rot unless something tells you they're rotting.** `sources` and `last_reviewed` make rot visible.
  `oomm-sync` makes fixing it a routine.

Next: [Chapter 14 · Did Lunch Get Better?](14-did-lunch-get-better.md)
