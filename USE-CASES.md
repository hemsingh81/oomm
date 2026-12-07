# Use cases: which projects Oomm fits

Oomm doesn't depend on a language or framework. It's a process layer added to a git repository, so it works
for any software kept in git. What changes from one domain to another is how naturally its stages fit, which
preset suits it, and whether Oomm finds the build and test commands on its own or you enter them once in
`oomm-init`.

## At a glance

| Domain | Fit | Preset | Why |
|--------|-----|--------|-----|
| [Web apps and SaaS](#web-apps-and-saas) | ⭐⭐⭐ Best | Standard | Every stage maps directly onto how web teams ship |
| [Ecommerce](#ecommerce) | ⭐⭐⭐ | Standard; Strict for checkout and payments | Hotfixes, monitoring and security review where money moves |
| [Banking, fintech and insurance](#banking-fintech-and-insurance) | ⭐⭐⭐ | **Strict** | Approvals in the approver's own words, a separate approver, an audit trail |
| [Healthcare, government and other regulated work](#healthcare-government-and-other-regulated-work) | ⭐⭐⭐ | Strict | Traceability from requirement to release |
| [Back-end APIs and microservices](#back-end-apis-and-microservices) | ⭐⭐⭐ | Standard | API docs, drift detection, runbooks |
| [Internal tools and admin panels](#internal-tools-and-admin-panels) | ⭐⭐⭐ | Lightweight | Low overhead |
| [Mobile apps](#mobile-apps) | ⭐⭐ | Standard, release train | Works well once releases follow the app stores' pace |
| [Desktop apps](#desktop-apps) | ⭐⭐ | Lightweight or Standard | Manual or scheduled releases |
| [Data and ML pipelines](#data-and-ml-pipelines) | ⭐⭐ | Lightweight | Pipeline code fits; experiments less so |
| [Games](#games) | ⭐ Partial | Lightweight | Covers the code, not the art, levels or playtesting |
| [Embedded, IoT and firmware](#embedded-iot-and-firmware) | ⭐ Partial | Strict for safety-critical | The process fits; hardware testing isn't automated |
| [Open-source libraries](#open-source-libraries) | ⭐ Partial | Lightweight | Approvals only count from the maintainers on the team list |
| [Static sites and marketing pages](#static-sites-and-marketing-pages) | Usually more than needed | Lightweight | Mostly the trivial tier |
| [No-code and low-code](#no-code-and-low-code) | ✗ Doesn't fit | – | Nothing is kept in git |

## The pieces that change between domains

- **Presets** (`.oomm/presets/`):
  - **Lightweight**: for small teams and early products. Only the spec, plan and release are approved.
  - **Standard**: the full lifecycle.
  - **Strict**: for regulated or high-risk systems. It adds a QA sign-off gate and security review on every
    change. Approvals must come from pull request comments, and from someone who didn't write the document.
- **Release model** (`oomm-init`): continuous (every merge deploys), a release train every N weeks, or manual
  releases. Environments can be anything: `dev → staging → prod`, store tracks, device fleets.
- **Commands found automatically** (`oomm.sh detect`):
  - JavaScript and TypeScript (npm, pnpm, yarn, bun)
  - Python (pip, Poetry, uv, ruff)
  - Go and Rust
  - Java and Kotlin (Maven, Gradle)
  - .NET (`.sln`, `.csproj`)
  - Flutter and Dart, Swift packages and Xcode projects
  - C and C++ with CMake
  - any project with a Makefile
  - the Semgrep and Gitleaks scanners

  For any other stack, enter the commands once in `oomm-init commands`.
- **Kinds of work (tiers)**: these are the same in every domain:
  - **initiative**: a large business idea or epic
  - **feature**
  - **bug**
  - **tech**: refactors, upgrades, infrastructure
  - **hotfix**: production is broken now
  - **spike**: answer a question first
  - **test**: automated tests only
  - **trivial**: no behaviour change

## Strong fits

### Web apps and SaaS
This is the setting Oomm was designed around. Changes deploy on every merge through `dev → staging → prod`.
The monitor stage watches errors, latency and the success metric through a feature-flag ramp, and the outcome
stage checks whether a release achieved its goal. Front-end and back-end stacks are detected automatically.

### Ecommerce
- **Outages:** "checkout is down" becomes a hotfix. An approver can expedite it, so work starts before the plan
  is approved, and a postmortem follows.
- **Monitoring:** the monitor stage tracks conversion and error rates after each release.
- **Payments and personal data:** the security stage reviews every change that touches them. Use Strict for
  the checkout and payments code.
- **Larger efforts:** seasonal campaigns and marketplace launches fit the initiative tier, which breaks them
  into features.

### Banking, fintech and insurance
Use **Strict**. Every approval is recorded in the approver's own words. The approver must be on the team list
with the right role, and with Strict must be someone other than the author, giving the approval in a pull
request comment. Pull requests can't merge without an approved release, or if code changed after that
approval. Decisions (ADRs), postmortems and the history of each work item stay in the repository.

Add GitHub branch protection, make the Oomm check required and turn on CODEOWNERS for `docs/work/`. A typed
git name or email proves nothing, so approvals should come either from pull request comments (Strict) or
from commits each approver signs with their own key (`process.require_signed_approvals`). For an audit,
`oomm.sh audit --since <date> --csv` exports every approval with who gave it, when, in what words and who
recorded it. Oomm gives you an audit trail; it isn't a compliance certification such as SOX or PCI DSS.

### Healthcare, government and other regulated work
These use Strict for the same reasons as banking. Requirement, spec, plan, review and QA evidence are linked
in one work item. That gives traceability from a requirement to the release that shipped it, and
`oomm.sh audit` exports the approvals behind it.

### Back-end APIs and microservices
- **Knowledge base:** API pages under `docs/api/`, and runbooks for alerts.
- **Drift detection:** a page goes stale when the code it describes changes without it.
- **Repository layout:** one repository per service is cleanest. Oomm has one configuration and one team list
  per repository.

### Internal tools and admin panels
Lightweight keeps the overhead low, and the trivial tier handles small changes.

## Good fits with some setup

### Mobile apps
This covers iOS, Android, Flutter and React Native.
- **Releases:** use the release-train or manual model, not continuous, because app store review doesn't fit
  "every merge deploys".
- **Environments:** use the store tracks, for example TestFlight → App Store, or Play internal → production.
- **Monitoring:** watch crash and ANR rates.
- **Commands:** Gradle, JavaScript, Flutter, Swift packages and Xcode projects are detected. For Xcode, check
  the guessed scheme and add `-destination` for iOS.

### Desktop apps
This covers Electron, .NET, Qt and native macOS or Windows apps. Use manual or release-train releases. The
deploy stage means the installer is published or an auto-update is rolled out. Electron, .NET, Swift
and C++ with CMake are detected; Qt projects built with qmake need their commands entered.

### Data and ML pipelines
Pipeline code, transformations and model serving fit the feature, bug and tech tiers, and spike covers
research questions. Experiment tracking and notebooks aren't a natural fit.

## Partial fits

### Games
Oomm works well for engine and gameplay code, game servers, live-ops services and tooling. It's weaker for the
rest:
- **Assets:** art, levels and audio are large binary files, kept in Git LFS or in Perforce. Oomm needs git.
- **Testing:** playtesting and judging whether something is fun don't fit a QA stage that checks acceptance
  criteria with evidence.
- **Commands:** Unity and Unreal builds aren't detected; enter the commands.

### Embedded, IoT and firmware
The process, approvals and audit trail are useful, and Strict suits safety-critical work. Testing on real
hardware and flashing devices aren't automated, and cross-compiling toolchains need entering by hand (plain CMake projects are detected).

### Open-source libraries
Outside contributors aren't on the team list, so only the maintainers' approvals count. It's useful for the
maintainers' own work; contributors' pull requests still get the Oomm check.

## Weak fits

### Static sites and marketing pages
Oomm works for these, but the approval gates add little. Most changes are the trivial tier.

### No-code and low-code
This means tools such as Webflow, Bubble, or configuration done by clicking in Salesforce. There is nothing in
git for Oomm to work with or enforce.

## Starting points

- **No AI framework yet:** install into any git repository (`npx oomm-ai-kit`). At a terminal it offers to
  set up the process there and then (`oomm.sh init`); or type `oomm-init` in your AI tool, or just start
  working. Even without an AI assistant, the `oomm.sh` commands, the git pre-commit hook and the
  pull request check apply the same rules.
- **Already using Spec Kit, Kiro, BMAD or rule files** (Cursor, Windsurf, Cline, Aider): `oomm.sh migrate`
  turns their specs into work items and keeps their rules. See
  [Coming from another framework](SETUP.md#coming-from-another-framework).

## Team size and AI tools

Oomm fits a team of about 2 to 30 people best, with one repository per product or service. Everyone can use
a different AI assistant: Claude Code, GitHub Copilot, Cursor, OpenAI Codex, Gemini, Antigravity,
Devin/Windsurf, Kiro and others. [template/.oomm/TOOLS.md](template/.oomm/TOOLS.md) shows what works in each
one. For setting up a project, see [SETUP.md](SETUP.md).

For a team, the [dashboard](SETUP.md#the-team-dashboard) and the [Slack or Teams
messages](SETUP.md#slack-and-teams-messages) keep people who never open an AI tool (product owners,
managers) up to date, and [`oomm.sh metrics`](SETUP.md#delivery-metrics) shows where work waits.
