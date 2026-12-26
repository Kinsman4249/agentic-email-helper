# AGENTS.md

agentic-email-helper is an existing own repo and a custom skill. Source:
existing, no upstream provenance found.
Layout: repo root (`SKILL.md`, CLI, installer, docs).

Link into the active harness:
  DSH: ~/.dsh/skills/agentic-email-helper -> ~/github/agentic-email-helper
  Claude: ~/.claude/skills/agentic-email-helper -> ~/github/agentic-email-helper
  Kilo: ~/.config/kilo/skills/agentic-email-helper -> ~/github/agentic-email-helper

Dependencies: none beyond bash, curl, and the SMTP2GO CLI setup.
Commands:
  ./install.sh
  agentic-email "Subject" "Body"

Boundaries:
- Edit here, not in the symlinked harness root.
- Do not duplicate this skill in harness-bootstrapping.
