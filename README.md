# agentic-email-helper

A tiny command-line mailer for AI coding agents (Claude Code, Roo, etc.) to
notify you by email instead of a desktop notification, using
[SMTP2GO](https://www.smtp2go.com/)'s HTTP API.

The problem this solves: agents that finish a long task or hit a blocker
usually can only nudge you with a desktop notification, which is easy to
miss if you're away from the machine. This gives them a single, safe
command - `agentic-email "Subject" "Body"` - that sends you an email
instead, without ever exposing your SMTP2GO API key to the agent, your
shell history, or `ps`.

## How it works

- `install.sh` is a one-time, user-run setup script. It is never installed
  anywhere and agents should never invoke it - it's the only place your raw
  API key passes through a terminal.
- It installs a small script, `agentic-email`, to `~/.local/bin`. This is
  the file an agent actually reads and calls, so it's kept short and
  dependency-light on purpose - less context for the agent to spend
  understanding it.
- Your API key is stored in secure storage: on macOS the built-in `security`
  command writes it to the login Keychain; on Linux `secret-tool` (part of
  `libsecret`, standard on GNOME and KDE) stores it in the OS keyring when
  available. Either falls back to a `chmod 600` file under
  `~/.config/agentic-email-helper` when no keyring tool is present. The CLI
  reads it at send time, so the key never appears as a CLI argument or
  environment variable that a supervising agent process could read.
- Your sender/recipient addresses (not secret) live in a plain config file
  at `~/.config/agentic-email-helper/config`.

Everything installs into user space (`~/.local/bin`, `~/.config`,
`~/.local/state`) with no `sudo` and no writes outside your home directory,
so it works on immutable-OS hosts (Fedora Silverblue/Kinoite, Bazzite,
etc.) where you can't write to the system tree.

## Requirements

- `bash`, `curl`
- A [SMTP2GO](https://www.smtp2go.com/) account with a verified sender
  address, and an API key with the "Send Email" permission
- Secure key storage: macOS uses the built-in `security` command and login
  Keychain. On Linux, `secret-tool` is recommended (Fedora: `dnf install
  libsecret`, Debian/Ubuntu: `apt install libsecret-tools`) for keyring
  storage instead of a plaintext file

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/Kinsman4249/agentic-email-helper/main/install.sh | bash
```

If you'd rather read the script before running it (always a reasonable
instinct for a `curl | bash` one-liner), clone it instead:

```bash
git clone https://github.com/Kinsman4249/agentic-email-helper.git
cd agentic-email-helper
./install.sh
```

Either way you'll be prompted for:

- Your verified SMTP2GO sender email and display name
- The recipient email address (where notifications get sent - defaults to
  your git `user.email` if one is configured)
- Your SMTP2GO API key (input hidden, stored securely - see above)

Re-running either form later is safe: it reuses whatever you entered last
time as the default for each prompt (just press Enter to keep it), and
leaving the API key prompt blank keeps the one already stored.

Re-run `install.sh` any time to update these; leave the API key prompt
blank to keep the one already stored.

If `~/.local/bin` isn't already on your `PATH`, the installer will tell you
and show the one-liner to fix it.

## Usage

```bash
agentic-email "Build finished" "The release build passed all checks."
```

Add `--debug` (or set `AGENTIC_EMAIL_DEBUG=1`) to see the request details
on stderr, or `AGENTIC_EMAIL_DEBUG=file` to log them to
`~/.local/state/agentic-email-helper/debug.log` instead. The API key is
always redacted from debug output.

The sender display name is sent as a quoted RFC 5322 display-name, so names
with brackets or commas are accepted by SMTP2GO.

Point your agent's instructions (e.g. `CLAUDE.md`, a Roo mode config, or an
MCP tool wrapper) at this command so it emails you on completion or when it
needs input, instead of relying on a desktop notification.

## Agent skill

`SKILL.md` at the repo root turns this project into a Claude Code / DeepSeek
Harness skill. It covers checking for the installed CLI, sending a concise
subject and body, handling failures, and never invoking `install.sh` or handling
the API key. Place or clone this repository as a directory under a skills root,
for example:

```bash
git clone https://github.com/Kinsman4249/agentic-email-helper.git ~/.claude/skills/agentic-email-helper
```

Skill loaders find the real directory and its `SKILL.md`. When this repo is
nested inside another repository (for example a skills backup repo), the
enclosing repo ignores this whole clone; edits inside it belong to this repo's
git history, not the enclosing repo's.

## Security notes

- The API key is only ever read by `agentic-email` at send time, never
  exported as an environment variable or passed as an argument.
- `install.sh` is the only script that ever holds the key in a shell
  variable, and it `unset`s it as soon as it's stored.
- See [SECURITY.md](SECURITY.md) to report a vulnerability.

## Roadmap

- Package as a Homebrew formula/tap for `brew install` on macOS and
  Linuxbrew, once the CLI's interface has settled.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).
