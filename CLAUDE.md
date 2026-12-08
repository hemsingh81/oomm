<!-- oomm:start -->
@AGENTS.md

Claude Code reads the project instructions through the import above. Put Claude-only notes after the
end marker; this block is rewritten by `oomm.sh tools sync`.
<!-- oomm:end -->

## Working on Oomm itself
Claude Code also loads skills from nested `.claude/skills/` folders, so each Oomm skill is listed twice:
`oomm-plan` (the root copy, which governs work on this repository) and `template:oomm-plan` (the product
being built, under `template/`). Use the root skills for the process here; edit `template/` to change
the product. Moving `template/.claude` would break the installer, so the duplicates stay.
