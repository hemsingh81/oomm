# Security

Oomm runs hooks in developers' AI tools, a git hook, and GitHub Actions workflows that can comment on pull
requests and record approvals. A flaw in any of these could let someone skip an approval, forge one, or run
code they shouldn't.

## Reporting a problem

Please report it privately: on GitHub, open the repository's **Security** tab and choose **Report a
vulnerability**. Don't open a public issue.

Include what you did, what happened, and the Oomm version (`bash .oomm/oomm.sh version`). You'll get a
reply within a week. Once a fix is released, the changelog credits you, unless you'd rather it didn't.

## Supported versions

Fixes go into the latest release. To get them, upgrade with `bash .oomm/oomm.sh upgrade`.
