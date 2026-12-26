# Changelog

## Change history

### Standalone skill repo (2026-12-25)

1. Added `AGENTS.md` with the harness link targets, commands, and boundaries.
2. Updated the README to link this repo as a per-skill directory under the
   active harness root instead of nesting it in an enclosing skills repo.
   DeepSeek Harness uses its native `~/.dsh/skills` root; the Claude bridge is
   no longer required.

### macOS Keychain support (2026-12-25)

1. `bin/agentic-email` and `install.sh` now support the macOS login Keychain
   through the built-in `security` command. The installer stores the SMTP2GO
   API key as generic password service `agentic-email-helper`, account
   `api-key`, label `SMTP2GO API key (agentic-email-helper)`; the CLI reads it
   with `security find-generic-password` at send time. Linux keeps the
   `secret-tool` keyring path and both platforms keep the chmod 600 fallback
   file when no keyring tool exists. README updated for the macOS storage and
   requirements.
2. Quoted the sender display name as an RFC 5322 quoted-string before JSON
   escaping, so names with brackets or commas (such as `Mac Studio
   [ethanantonio.com]`) pass SMTP2GO validation. Verified a real send through
   the installed `agentic-email` CLI: the key was read from the macOS Keychain,
   sender `mac_agent@ethanantonio.com`, recipient `info@ethanantonio.com`, and
   the CLI printed `agentic-email: sent`.

### Agent skill (2026-12-25)

1. Added `SKILL.md` at the repo root, with `name: agentic-email-helper`, a
   description for skill discovery, and instructions for notifying the user by
   email when a long task finishes or hits a blocker. The skill checks that
   `agentic-email` is installed, sends a concise subject and body, reports
   failures and the `--debug` options, and keeps the boundaries: the agent never
   invokes `install.sh` for the user and never reads, passes, or exports the
   SMTP2GO API key. README now documents cloning this repo directly as a
   directory under a skills root; skill loaders find the real directory and
   `SKILL.md`. When nested inside an enclosing repo, that repo ignores the whole
   clone, so edits here belong to this repo's git history rather than the
   enclosing skills repo. At the time, the skill was nested at
   `.claude/skills/agentic-email-helper`.

### v1.0.1 patch: stdin/terminal handling fix

1. Fixed `install.sh` to work correctly when piped via `curl | bash` by explicitly redirecting all `read` prompts from `/dev/tty` instead of relying on stdin. Added an early validation that `/dev/tty` is readable and available (a controlling terminal must exist); if not, the script now exits with a clear error message and instructions to download and run the script directly instead. This ensures the installer can be used both via the one-liner (`curl | bash`) and via direct invocation on a cloned repository, without silent failures or input hangs when piped.

### Initial project setup (round one)

1. Added `install.sh` and the `bin/agentic-email` CLI it installs to `~/.local/bin`, giving agentic coding tools a single command, `agentic-email "Subject" "Body"`, to send an email via the SMTP2GO HTTP API instead of relying on a desktop notification. The SMTP2GO API key is fetched at send time from the OS keyring via `secret-tool` (libsecret), falling back to a `chmod 600` file under `~/.config/agentic-email-helper` when `secret-tool` isn't installed; either way the key is never passed as a CLI argument or exported as an environment variable, so it cannot leak through `ps` output or a supervising agent's transcript. `install.sh` is the only script that ever holds the raw key in a shell variable, and it `unset`s it immediately after storing it. The installed CLI script itself was kept intentionally short and free of extra dependencies (no `jq`/`python3` requirement; JSON string escaping is done with a small `bash` function) since it is the file an agent reads to learn how to call it, and a shorter file costs the agent less context. If `secret-tool` and the fallback file are both missing, or the non-secret config file (sender/recipient addresses) hasn't been written yet, the CLI exits with a clear error pointing back at `install.sh` rather than failing silently. Verified end to end with a stubbed `curl` standing in for the network call: confirmed the JSON payload correctly escapes embedded quotes and newlines in the subject/body, confirmed the fallback-file key path works when `secret-tool` is absent, and confirmed `--debug` output redacts the API key from the request headers it prints.
2. Filled in the community-health files copied from the `Kinsman4249/.github-private` template repo with real project details, and trimmed the release workflow to match this project. `<REPO_URL>` placeholders in `CODE_OF_CONDUCT.md` and `SECURITY.md` now point at `https://github.com/Kinsman4249/agentic-email-helper`, `<PROJECT_NAME>` in `CONTRIBUTING.md` is now `agentic-email-helper`, and `<TESTING_INSTRUCTIONS>` was replaced with the actual local test steps for this repo (syntax check both scripts, install into a scratch `$HOME`, confirm a send works and that `--debug` never prints the key). `.github/workflows/release.yml` came from the template's generic multi-language version, which builds on Ubuntu, macOS, and Windows so compiled languages get a per-OS binary; this project is plain shell with no compilation step, and `git archive` produces byte-identical output regardless of the runner OS, so the build matrix was trimmed to `ubuntu-latest` only rather than running the same archive step three times for no benefit. The now-unused Go/Node/Python/Rust/Java build blocks were removed from the workflow, leaving only the shell "bundle scripts" step, to keep the file focused on what this project actually does. `.github/workflows/release.properties.json` was deleted: it exists to register a workflow template in GitHub's "new workflow" picker, which only has an effect from within the `.github-private` source repo itself, so a copy sitting in a downstream repo's `workflows/` directory did nothing and was just clutter. No release has been tagged yet; this entry documents the setup that a first `v0.1.0` tag will ship.
3. Added a one-line `curl | bash` install option to the README, and made `install.sh` idempotent with sane defaults so both the one-liner and the git-clone install method can be re-run safely. This runs before the sender/recipient/API-key prompts described in item 1 above; it does not replace the git-clone install path, which is kept as the second, inspect-before-you-run option for anyone wary of piping a script straight into `bash`. Because a piped script has no sibling files on disk, `install.sh` now detects whether `bin/agentic-email` exists next to itself (a real clone) and, if not, fetches it directly from the repository's raw GitHub URL instead of erroring out; either path installs the identical file. Re-running the installer now shows the previously entered sender email, sender name, and recipient email as the default for each prompt (press Enter to keep them), and leaving the API key prompt blank keeps whatever key is already stored, so updating one setting no longer requires re-entering all of them. On a first run with no prior config, the recipient email prompt now defaults to `git config --get user.email` when one is set, rather than leaving the field with no suggested value. This decision was not obvious: the earlier per-question review during design had considered hardcoding a specific known address as the recipient default, but asking at install time was chosen instead so the script carries no address baked in; deriving a default from the user's own git identity gets most of the same convenience without hardcoding anything project-specific. Verified by running `install.sh` twice against a scratch `$HOME`: the first run wrote a fresh config from typed answers; a second run with every prompt left blank reproduced the identical config file untouched, and, with `secret-tool` hidden from `PATH` to force the fallback branch, correctly reported keeping the existing key rather than prompting again for one already stored. A test API key written to the real system keyring during an earlier manual check of the `secret-tool` path was found and removed with `secret-tool clear` immediately after being noticed.
