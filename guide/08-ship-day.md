# Chapter 8 · Ship Day

*Flow: **release ⛔ → deploy**, with the Definition of Done, docs promoted, approval by pull request comment,
the code freeze, merge, and dev → staging → prod · Roles: tech lead, product owner, developer, DevOps ·
Work item: DD-101 · Milestone M1: pilot with Parijat*

---

### Thursday 4 February 2027, 10:00 am · "Is it ready to ship?"

**Vikram** (in Claude Code): "Is DD-101 ready to ship?"

```
[oomm] Looks like a release request: oomm-release for the item (Definition of Done, PR, release notes, the release approval). If the item isn't at release yet, say what's left before it (out-of-phase rule).
```

The item is at `release`, so the release skill runs its checklist. Nothing is taken on trust:

1. **Definition of Done**, from `docs/engineering/standards.md`, checked against the documents and the code:
   - acceptance criteria all tested ✅
   - coverage 91.6% (minimum 85) ✅
   - lint, typecheck ✅
   - no open blocking review findings ✅
   - no open high security findings ✅
   - QA evidence pasted ✅
   - feature flag in place ✅
   - migrations additive and reversible ✅
2. **Knowledge base.** Every page in the plan's *Knowledge base impact* is updated, and `oomm.sh drift` is
   clean. Then lasting knowledge is **promoted** from the work item into the living docs. Work items are
   history; living pages are the current truth. Two of Neha's spec decisions that are true for good (the
   team budget rule and the co-admin rule) move into `docs/product/features/team-lunch.md`.
3. **Pull request and changelog.** The assistant writes the pull request description: what changed, why,
   links to the spec and plan, screenshots, how to test, and the rollout. It also writes the `CHANGELOG.md`
   entry. Rohit bumps the version to **2.14.0**, because the team agreed in `oomm-init` that the developer
   bumps the version.
4. **CI.** The checks on pull request #57 are pasted: build ✅, tests ✅, Oomm process check ✅.
5. **Rollout and rollback:**
   > - Deploy with the flag `team_lunch` **off** for everyone.
   > - Turn it on for **Parijat only** at 9:00 am, before their ordering window opens at 9:30.
   > - Watch until 2 pm (lunch delivered), then for the 24-hour watch window.
   > - **Rollback:** turn the flag off (seconds). The new tables stay; nothing reads them with the flag off.
   >   A code rollback is only needed if the deploy itself fails.
   > - **Post-release checks:** team orders created / confirmed / refused at the cut-off; p95 of
   >   `PUT …/lines/me` under 1 s; error rate no higher than baseline; Parijat's order reaches the Noida
   >   kitchen as one batch.

Kavita writes the customer note herself, in her chat assistant, from an `oomm.sh pack DD-101 --phase
release` brief. Two paragraphs for Rakesh, in English and Hindi. The pack gave her the spec in plain words,
so she didn't have to ask anyone what the feature does.

### 12:30 pm · The gate

Release is a gate ⛔. A tech lead or a product owner may approve it. Vikram is a release approver himself,
but this release is a promise to a customer, so he wants Kavita's words on it:

```bash
bash .oomm/oomm.sh wait DD-101 "product-owner: approve release"
```

Kavita reads the release document on the pull request and comments:

> **kavita-dd** commented:
> ```
> /oomm approve release
> Ship it for Parijat tomorrow morning, flag on for them only. Everyone else waits for the dashboard.
> ```

> **github-actions** commented:
> Oomm ✅ Approved 'release' for DD-101 (Kavita Sharma <kavita@dabbadost.example>).
> DD-101 moved to 'deploy'. Remaining: deploy → monitor → retro. Next skill: oomm-deploy.
> STOP: 'deploy' is usually done by devops (Arjun Chauhan). Update the Handoff, tell the user who to notify, and continue only if the user says they will do it themselves.

### 4:30 pm · The code freeze

Ananya, testing the build on her own cracked phone, notices the **Confirm** button is two pixels lower than
the **Edit** button beside it at 320 px width. She asks Cursor to fix it.

```
Blocked: app/screens/TeamOrderConfirm.tsx can't be changed yet on branch 'feature/DD-101'.
- docs/work/DD-101: the release was approved, so the code is frozen. To change it: .oomm/oomm.sh reset DD-101 implement "<reason>", tell the user why, and go back through review.
```

**Ananya:** "It's two pixels!"

**Vikram:** "And Kavita approved *this* build, not one with two pixels moved. Any change, even a small one,
means a reset to implement, review and QA again, and a new approval. So, is it worth delaying the pilot?"

**Ananya** (after a pause): "...No. It's two pixels."

**Vikram:** "Then it's a follow-up, not a reason to reopen this." The assistant logs it in
`docs/improvements/2027-02-04-confirm-button-alignment-320px.md`. Ananya fixes it two weeks later as a
`trivial` item, and nobody at Parijat ever notices.

**Vikram:** "The freeze isn't there to stop you fixing things. It makes sure the code we ship is the code
we approved."

### 5:15 pm · The merge

Every check on pull request #57 is green. The Oomm status comment now reads:

> ### Oomm
> | Item | Tier | Phase | Approvals | Waiting on |
> |------|------|-------|-----------|------------|
> | DD-101: Group order for a team | feature | deploy | spec ✅ plan ✅ impl-plan ✅ release ✅ | devops |
>
> ✅ Process check passed.

Vikram merges it. The AI assistants never merge: merging is one of the irreversible steps that need a
person's yes at the time.

---

### Friday 5 February 2027, 7:00 am · Deploying on a Friday

**Arjun:** "For the record, I object to deploying on Fridays."

**Kavita:** "For the record, I promised Rakesh."

**Arjun:** "Then we deploy at seven with the flag off, and I watch until lunch is delivered. Deal?"

**Kavita:** "Deal. I'll bring chai."

`release.deployed_by` in the config says the CI/CD pipeline deploys. `release.ai_may_deploy` is empty, so
no assistant may deploy anything itself. Arjun starts the pipeline. His assistant, Gemini CLI, records and
checks each environment against the release plan.

**Arjun:** "DD-101 is merged. Deploying 2.14.0 to dev and staging."

The deploy skill follows the item through each environment and records evidence, not impressions:

| Environment | Version | Migrations | Smoke test | Health | Time |
|-------------|---------|------------|------------|--------|------|
| dev | 2.14.0 (`a41f9c2`) | ✅ `team_orders`, `team_order_lines` created | ✅ team order for *DabbaDost Test Co* | ✅ | 7:06 |
| staging | 2.14.0 (`a41f9c2`) | ✅ | ✅ (Pooja's 5-case smoke set) | ✅ | 7:21 |
| prod | 2.14.0 (`a41f9c2`) | ✅ (additive, 0.4 s, no locks) | ✅ internal test company only; flag off for customers | ✅ error rate 0.11% (baseline 0.12%) | 7:43 |

DD-101's branch is merged, so the post-merge records go on a short branch from `main`, `oomm/DD-101-deploy`,
with a small pull request containing only `docs/work/DD-101/`. That's how this team set it up in `oomm-init`:
`main` is protected, so records don't go there directly.

### 9:00 am · The flag

Turning the flag on changes what real customers see, so the assistant asks for a yes at the time, even though
the release plan already says 9:00 am.

> **Assistant (Arjun's Gemini CLI):** The release plan says: flag `team_lunch` on for **Parijat only** at
> 9:00. Prod is healthy (error rate 0.11% against a baseline of 0.12%; p95 latency normal). Turn it on now?

**Arjun** looks at Kavita. Kavita nods.

**Arjun:** "Yes. Parijat only."

### 9:31 am · Parijat Technologies, Sector 62, Noida

Rakesh Srivastava opens DabbaDost, taps **Team order for today**, sets the budget to ₹28,000, and posts one
link in the WhatsApp group:

> *From today, choose your lunch here. Budget is for the whole team. No more messages to me please 🙏*

By 10:02, 109 of 112 people have chosen. Three have chosen nothing, as usual. Rakesh confirms at 10:04,
eleven minutes before the Noida cut-off. The kitchen receives **one batch of 109 lunches** instead of 109
separate orders, with the dal makhani count already summed.

At 10:06 Rakesh sends Kavita a WhatsApp voice note. It's 14 seconds long. Most of it is laughter. The words
she can make out are *"Kavita ji, forty-five minutes became six."*

Kavita plays it on speaker. Neha puts a coin in the jar, for no reason at all.

### 2:10 pm · Lunch delivered

**Arjun:** "Lunch delivered, no errors, Parijat's flag on. Moving DD-101 to monitor."

```bash
bash .oomm/oomm.sh advance DD-101 "2.14.0 on dev, staging, prod; flag on for Parijat 9:00; first team order of 109 confirmed 10:04; no errors"
```

```
DD-101 moved to 'monitor'. Remaining: monitor → retro. Next skill: oomm-monitor.
```

---

## Behind the scenes

```mermaid
flowchart LR
  RL["release ⛔<br/>DoD · docs promoted · PR · changelog · rollout and rollback"] --> AP["/oomm approve release<br/>(Kavita, PR comment)"]
  AP --> FR["code frozen<br/>(change = reset to implement)"]
  FR --> M["merge<br/>(a person, never the AI)"]
  M --> D1[dev] --> D2[staging] --> D3[prod]
  D3 --> FL["flag on for Parijat<br/>(yes at the time)"]
  FL --> MO[monitor]
```

| Moment | Rule or setting |
|--------|-----------------|
| Release checklist | Definition of Done; *Knowledge base impact* done; drift clean; knowledge promoted from the item to living pages; CI pasted |
| Kavita approves on GitHub | `/oomm approve release`; her words recorded; roster read from `main` |
| Ananya's two pixels | After release approval code is frozen; changing it means `reset … implement` and going through review again |
| Merge and deploy | Merge, deploy, migrations on shared environments and flag changes are irreversible steps that need a person's yes at the time, and only where `config.json` allows (`ai_may_deploy` is empty) |
| Deploy records after merge | On `oomm/DD-101-deploy` with a docs-only pull request (`records_direct_to_default: false`) |
| Per-environment evidence | Version, migrations, smoke test, health: each one pasted, never assumed |

**Lessons of the chapter**
- **"Ready" is a checklist, not a feeling.** The release skill turned "I think it's ready" into eight
  checks with evidence.
- **Decouple deploying from releasing.** The code went live at 7:43; customers saw it at 9:00, for one
  company. If anything had gone wrong, turning a flag off takes seconds and redeploying takes much longer.
- **The approver approves a specific build.** That is why there's a freeze, and why "it's only two pixels"
  still needs a decision.

Next: [Chapter 9 · The Watch](09-the-watch.md)
