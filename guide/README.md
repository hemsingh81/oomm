# The PG Story: a team, its AI assistants and one shared process

A guide to working with Oomm as a team, told as a story.

PG is a small lunch-delivery company, based in Bangalore, with kitchens in Lucknow and Noida. Its people get a business problem and build a
solution, from the first conversation to the results 90 days later. Along the way they meet every kind of
work Oomm handles:

- a business initiative
- a discovery, and a spike
- features, a bug and a production incident
- a technical upgrade and a trivial fix
- tests, reviews, a security review, QA, a release, deployments and monitoring
- the knowledge base, a retrospective
- the awkward moments when the process says "not yet"

Each person plays one role, the same one in every chapter. Everyone who codes, writes or tests works in
VS Code with Claude Code; the product owner approves from GitHub and chat.

> **New here?** Read [the cast](cast.md) first (two minutes), then start at Chapter 1. Each chapter ends
> with a **Behind the scenes** section: the flow, who did what, the commands and the files. If you only want
> the reference, jump to [the role playbooks](role-playbooks.md) and [the flow cheat sheet](flow-cheatsheet.md).

## The problem the story starts with

> *Office admins at PG's corporate customers spend 45 minutes every morning collecting lunch orders on
> WhatsApp, typing them into a spreadsheet and chasing people for money. Orders go wrong, budgets overrun,
> and finance gets 300 small bills a month instead of one invoice. Two large customers have said they will
> leave unless ordering for a team gets easier.*

The answer the team builds is **Team Lunch**: one group order per team per day, a team budget, payment
from a company wallet, and one GST invoice a month.

## Chapters

| # | Chapter | When (2027, IST) | Flows you'll see |
|---|---------|------------------|------------------|
| 1 | [The WhatsApp Problem](01-the-whatsapp-problem.md) | Mon 4 Jan | Business requirement, problem statement, success metrics |
| 2 | [Setting the Table](02-setting-the-table.md) | Tue 5 Jan | Installing Oomm, `oomm-init`, roles and approvers, tracker, Claude Code in VS Code |
| 3 | [Is It Worth Cooking?](03-is-it-worth-cooking.md) | Wed 6 – Tue 12 Jan | **Initiative:** discovery ⛔, PRD, target architecture ⛔, breakdown ⛔ into child items |
| 4 | [Two Wallets, One Lunch](04-two-wallets-one-lunch.md) | Wed 13 – Thu 14 Jan | **Spike:** time box, throwaway prototype, ADR, recommendation |
| 5 | [From Story to Spec](05-from-story-to-spec.md) | Wed 13 – Tue 19 Jan | **Feature, part 1:** ticket import, requirement, spec ⛔, plan ⛔, implementation plan ⛔, the out-of-phase rule, a new joiner |
| 6 | [Building Together](06-building-together.md) | Wed 20 – Thu 28 Jan | **Feature, part 2:** test-first coding by several people on one branch, handoffs, docs updated with code, a change of mind (`reset`) |
| 7 | [Many Eyes](07-many-eyes.md) | Fri 29 Jan – Wed 3 Feb | **Review, security, QA:** independent reviewers, a security finding, a QA defect sent back, a `test` item, ad-hoc QA |
| 8 | [Ship Day](08-ship-day.md) | Thu 4 – Fri 5 Feb | **Release ⛔ and deploy:** Definition of Done, docs drift, approval by pull request comment, code freeze, dev → staging → prod |
| 9 | [The Watch](09-the-watch.md) | Fri 5 – Mon 8 Feb | **Monitor:** watch window, feature-flag ramp, keep or roll back |
| 10 | [The ₹1 Mystery](10-the-one-rupee-mystery.md) | Tue 16 – Fri 19 Feb | **Bug:** report from support, reproduction, root cause by the investigator, fix, known issue |
| 11 | [Friday, 12:47 pm](11-friday-1247.md) | Fri 26 Feb – Wed 3 Mar | **Hotfix and exception handling:** production down, expedite, timeouts and retries, runbook, postmortem, confirm after the fact |
| 12 | [When the Process Says "Not Yet"](12-when-the-process-says-not-yet.md) | Mon 8 – Mon 15 Mar | **Process exceptions:** blocked edits, `--no-verify`, a forged approval, an approver on leave, the tracker down, a forgotten handoff, duplicate work |
| 13 | [Small Things and Housekeeping](13-small-things-and-housekeeping.md) | Thu 18 – Mon 22 Mar | **Trivial, tech, knowledge base:** a typo fix, a runtime upgrade, questions answered from the docs, `oomm-sync` |
| 14 | [Did Lunch Get Better?](14-did-lunch-get-better.md) | Mon 26 Apr – Tue 11 May | **Outcome and retro:** metrics against targets, iterate or stop, process changes |

Reference:

- [The cast](cast.md): who's who, their role, how they work and what they may approve.
- [Role playbooks](role-playbooks.md): one page per role: what you own, what you approve, what you say.
- [Flow cheat sheet](flow-cheatsheet.md): every kind of work as a diagram, plus every exception and the
  command behind each scene.

## The process on one page

```
 DISCOVER       DEFINE             DESIGN                         BUILD       VERIFY                SHIP               OPERATE   LEARN
 discovery ⛔ → requirement →      plan ⛔ → breakdown ⛔ →        implement → review → security →   release ⛔ → deploy → monitor → outcome → retro
 spike          spec ⛔                     impl-plan ⛔                       qa
                                                                     ⛔ = waits for approval · every stage can be switched on or off
```

The story uses Oomm's **Standard** preset, unchanged:

| Kind of work (tier) | Stages | Chapter |
|---------------------|--------|---------|
| initiative | discovery ⛔ → requirement → plan ⛔ → breakdown ⛔ → delivery → outcome → retro | 3, 14 |
| feature | requirement → spec ⛔ → plan ⛔ → impl-plan ⛔ → implement → review → security → qa → release ⛔ → deploy → monitor → retro | 5 – 9 |
| bug | as feature, without spec | 10 |
| tech | as feature, without spec | 13 |
| hotfix | requirement → plan ⛔ → implement → review → security → qa → release ⛔ → deploy → monitor → retro (postmortem) | 11 |
| spike | requirement → spike | 4 |
| test | requirement → implement → review → qa (test files only) | 7 |
| trivial | implement → review → release ⛔ | 13 |

## A note on what's real

PG, its people and its customers are invented. Any resemblance to a real company is a coincidence.

Oomm is real, and so is what it does in the story:

- the stages and who may approve each
- the hooks that block code and the git and pull request checks
- the handoffs and the board
- the tracker comments, and `/oomm approve` on a pull request

Lines shown in terminal blocks are what the engine prints, with the story's names and ids. The AI assistants'
replies are paraphrased: real ones vary in wording, but not in what they're allowed to do.
