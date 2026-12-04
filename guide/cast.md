# The cast

One name, one role, in every chapter. If you forget who someone is, come back here.

## The company

**DabbaDost** ("lunch-box friend") delivers home-style vegetarian lunches in steel tiffins to offices in
Lucknow and Noida.
- **Headquarters:** a converted bungalow in Gomti Nagar, Lucknow. The team argues there daily over whether the kitchen's rajma
beats the one at the corner dhaba.
- **Kitchens:** one in Lucknow, one in Noida Sector 63.
- **Customers:** about 2,000 orders a weekday, roughly 60% from people at corporate offices.

The product is a web app and a mobile app on one backend. The code is in one GitHub repository, `dabbadost`,
and the tickets are in Jira, project **DD**.

## The team (in Oomm's roster)

| Character | Role in Oomm | Job title | AI assistant | Approves | Usually owns |
|-----------|--------------|-----------|--------------|----------|--------------|
| **Kavita Sharma** | `product-owner` | Head of Product | None in the repo. She approves in meetings, in chat and by commenting on pull requests, and drafts in a chat assistant from an `oomm.sh pack` brief | discovery, spec, breakdown, release | discovery, breakdown, delivery, outcome |
| **Neha Agarwal** | `business-analyst` | Business Analyst | Kiro | spec | requirement, spec |
| **Vikram Malhotra** | `tech-lead` | Tech Lead | Claude Code | plan, breakdown, impl-plan, release | plan, release, retro |
| **Rohit Verma** | `developer` | Senior Developer (backend) | Claude Code | impl-plan | impl-plan, implement, spike, review, security |
| **Ananya Mishra** | `developer` | Developer (web and mobile) | Cursor | impl-plan | implement |
| **Siddharth Tiwari** | `developer` | Developer (joins in Chapter 5) | GitHub Copilot in VS Code | impl-plan | implement |
| **Pooja Saxena** | `qa` | QA Engineer | OpenAI Codex CLI | (QA isn't a gate in the Standard preset) | qa |
| **Arjun Chauhan** | `devops` | DevOps / Site Reliability | Gemini CLI | none | deploy, monitor |

What each person may approve comes from `team.approvers` in `.oomm/config.json`, and who usually does each
stage from `team.phase_owners`. Both are set in Chapter 2. A developer may approve an implementation plan,
but this team agreed in Chapter 2 that Vikram approves them. The engine would accept Rohit's own approval,
but the team doesn't use it.

### What they're like

- **Kavita Sharma (Product Owner).** She grew up in Kanpur and spent six years in a bank's product team.
  She speaks in customer stories and asks "how will we know it worked?" in every meeting. She has never opened
  a terminal and doesn't intend to start. She approves in the same words every time, from "Theek hai, go
  ahead" to "Not yet", and the engine records exactly what she said.
- **Neha Agarwal (Business Analyst).** From Allahabad. She writes acceptance criteria the way other people
  write shopping lists, and keeps a printed glossary pinned above her desk. Her catchphrase is "What happens if
  the admin is on leave?" She asks it so often that the team has a jar for it.
- **Vikram Malhotra (Tech Lead).** A Delhi boy who moved to Lucknow "for the kebabs, stayed for the
  people". He draws architecture on the glass wall with a dry-erase marker. He is calm in incidents and
  impatient with undocumented decisions, and has said "Write it down or it didn't happen" so often that it's
  the team's unofficial motto.
- **Rohit Verma (Senior Developer).** From Meerut. He writes tests before code, even when nobody's looking,
  and drinks four cups of cutting chai a day. He is the one who reads stack traces aloud as if they were
  poetry.
- **Ananya Mishra (Developer).** From Varanasi. She does the web and mobile screens and cares about pixel
  alignment, accessibility and whether the "Order" button looks good at 9:58 am on a cracked phone screen.
  She works in Cursor and goes home at 7 pm sharp.
- **Siddharth Tiwari (Developer).** Joins in January, fresh from a college in Gorakhpur. He's eager and
  quick, and sometimes too quick: he finds out, cheerfully, what the hooks are for. By March he's the one
  explaining them to others.
- **Pooja Saxena (QA Engineer).** From Bareilly. Polite, and never satisfied. Her favourite sentence is
  "Works on my machine is not evidence." She tests with real paise, not round numbers.
- **Arjun Chauhan (DevOps).** From Dehradun. He runs the pipelines, the dashboards and the on-call phone. He
  keeps a spare charger in every bag. He speaks in percentiles and dislikes surprises, especially on
  Fridays.

## Outside the roster

These people appear in the story but aren't in Oomm's roster, so they can't approve anything. Their words
reach the work through the team.

| Character | Who | Appears in |
|-----------|-----|------------|
| **Suresh Bansal** | Founder and CEO of DabbaDost. Started with four tiffins on a scooter in 2019. Business sponsor of Team Lunch | 1, 3, 14 |
| **Shalini Gupta** | Customer Support Lead. Hears every complaint first | 10, 11, 13, 14 |
| **Rakesh Srivastava** | Office admin at Parijat Technologies, a 300-person IT services firm in Noida, DabbaDost's biggest customer | 1, 6, 8, 12, 14 |
| **Mrs. Sunita Rastogi** | Finance manager at Parijat Technologies. Wants one invoice, not three hundred | 1, 10 |

## Who uses which AI tool, and why it doesn't matter

Every person's assistant reads the same `AGENTS.md`, the same skills in `.agents/skills/` and the same
`.oomm/config.json`. The engine `.oomm/oomm.sh` makes every state change, so the rules are identical
whichever tool asks. Here is the main difference between their tools:

| Tool | Who | How Oomm reaches it |
|------|-----|---------------------|
| Claude Code | Vikram, Rohit | Prompt hook adds `[oomm]` context to every message; edit, shell and stop hooks enforce the rules |
| Cursor | Ananya | Hooks enforce edits and stops; `AGENTS.md` makes the assistant run `oomm.sh route` before each request |
| GitHub Copilot | Siddharth | As Cursor; the cloud agent uses `.github/hooks/` |
| OpenAI Codex CLI | Pooja | Prompt hook and enforcement through `.codex/hooks.json` |
| Gemini CLI | Arjun | Prompt hook and enforcement through `.gemini/settings.json` |
| Kiro | Neha | Prompt hook and enforcement through `.kiro/hooks/` |
| No tool (chat and GitHub) | Kavita | `/oomm approve` comments on pull requests; approvals relayed with her words; `oomm.sh pack` briefs for her chat assistant |

Whatever tool someone uses, two checks still apply: the git pre-commit hook, which every clone gets from
`oomm.sh setup`, and the pull request check on GitHub.

## The work items you'll meet

| Id | Tier | Title | Chapters |
|----|------|-------|----------|
| DD-100 | initiative | Team Lunch: group ordering for offices | 3, 14 |
| DD-101 | feature | Group order for a team | 5 – 9 |
| DD-102 | feature | One monthly GST invoice per company | 3, 7, 10, 14 |
| DD-103 | feature | Admin dashboard for team orders | 3, 12, 13, 14 |
| DD-104 | spike | Can a company wallet be topped up by UPI? | 4 |
| DD-105 | feature | Top-ups and credit statements (added by the spike) | 4, 14 |
| DD-107 | feature | Recurring weekly team orders | 12, 14 |
| DD-118 | test | Regression tests for budget maths | 7 |
| DD-130 | bug | Team order summary total off by ₹1 | 10 |
| DD-131 | hotfix | Checkout hangs: payments timing out at lunch peak | 11 |
| DD-132 | bug | Idempotency keys on refunds and prepaid top-ups (postmortem action) | 11 |
| DD-133 | tech | Circuit breaker around the payment gateway client (postmortem action) | 11 |
| DD-140 | tech | Upgrade the backend runtime to the current LTS | 13 |
| DD-141 | trivial | Typo on the delivery button: "Recieve" | 13 |
