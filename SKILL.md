---
name: agentic-email-helper
description: Email the user a task-completion or blocker notification via the agentic-email CLI, using the SMTP2GO setup they installed.
argument-hint: "[subject] [body]"
allowed-tools: [Bash(agentic-email *)]
effort: low
---

# Agentic email helper

Use this skill to notify the user by email when a long task finishes or needs
input. The CLI sends through SMTP2GO using the sender, recipient, and API key
the user configured with `install.sh`.

## Before sending

- Check the command is available: `command -v agentic-email`. If missing, tell
  the user to run the repo's `install.sh` themselves. Never invoke `install.sh`
  from this skill: it prompts on `/dev/tty` for the SMTP2GO API key and is the
  only place the raw key passes through the terminal.
- Do not read, print, pass, or export the API key. `agentic-email` retrieves it
  at send time from the macOS Keychain via `security` on macOS, from the OS
  keyring via `secret-tool` on Linux, or from the chmod 600 fallback file
  `~/.config/agentic-email-helper/api_key`. The config at
  `~/.config/agentic-email-helper/config` holds only sender/recipient addresses.
- If the CLI reports missing config or key, tell the user to run `install.sh`;
  do not try to repair credentials yourself.

## Send

```bash
agentic-email "Subject line" "Body text"
```

- Pass subject and body as two positional arguments, quoted. Keep the subject
  concrete and short; say what finished or what blocks it.
- Body: concise outcome, next action, and any link or path the user needs. Do
  not include secrets.
- Optional debug: append `--debug`, or set `AGENTIC_EMAIL_DEBUG=1` for stderr
  or `AGENTIC_EMAIL_DEBUG=file` to log to
  `~/.local/state/agentic-email-helper/debug.log`. Debug output redacts the key.
- Success prints `agentic-email: sent`; failure exits non-zero with
  `agentic-email: send failed: ...` on stderr. Report failures plainly; do not
  retry blindly. Use `--debug` when diagnosing a failed send.

## Boundaries

- This skill only sends notification email; it does not draft prose (use
  `myemailvoice`) or install credentials.
- Do not call `install.sh` for the user, and never put the API key in a command,
  env var, file in this repo, or chat message.
