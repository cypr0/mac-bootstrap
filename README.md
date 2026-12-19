# mac-bootstrap

Automated macOS provisioning and hardening for new developer workstations. The bootstrap flow installs Apple tooling, runs a curated Homebrew bundle, hardens the system with CIS-aligned scripts derived from the **CIS Apple macOS 15.0 Sequoia Benchmark v1.1.0 (06-30-2025)** as well as from the **CIS Apple macOS 26 Tahoe Benchmark v1.0.0 (2025-10-31)**, and applies opinionated shell/profile defaults so that a fresh Mac is ready for secure daily work within minutes. The configuration profiles under `profiles/` follow the **CIS Apple macOS 27 Golden Gate Benchmark v1.0.0**.

> **Note:** The profiles deliberately carry no `com.apple.MCX.TimeMachine` payload. MCX expands it into forced Time Machine defaults (automatic backups off, plus an exclusion that resolves to the Data volume), and every backup then fails with `BACKUP_FAILED_NO_SOURCE_VOLUMES`. Configure Time Machine in System Settings instead.

## Highlights

- **Turnkey bootstrap** – installs Xcode CLT, Homebrew, Brewfile packages, Fish + Starship, Tabby, and optional configuration profiles in one go via `bootstrap.sh`.
- **Security first** – executes CIS Level 1/2 style checks under `cis/` with guardrails (temporary sudoers entry, per-script logging, graceful failure handling).
- **Reproducible tooling** – Brewfile captures command-line apps, GUI casks, MAS apps, and fonts for deterministic provisioning.
- **Shell experience** – ships curated Fish config, aliases, completions, and Starship prompt, plus Tabby terminal profile.
- **Profile enrollment** – installs system/user configuration profiles (CIS baseline, Microsoft, 1Password, etc.) with idempotent checks.

## Repository layout

```
bootstrap.sh                   # Primary entrypoint
Brewfile                        # Homebrew bundle (CLI, casks, MAS, fonts)
cis/                            # CIS control scripts grouped by control ID
  cis_main.sh                  # Runner that iterates all control scripts
  */*.sh                       # Individual remediation/audit scripts
dotfiles/
  fish/                        # Fish shell config + aliases
  starship.toml                # Starship prompt theme
  tabby/                       # Tabby terminal configuration
profiles/
  *.mobileconfig               # System & user configuration profiles
  mailu/                       # Generator for the Mailu mail/calendar/contacts profile
```

## Requirements

- macOS 13+ with administrator rights.
- An Apple ID signed into the Mac App Store (for `mas` installs).
- Internet access to download Xcode CLT, Homebrew, and Brew packages.
- Willingness to log out or restart after shell/profile changes.

## Usage

```bash
# From the repo root
chmod +x bootstrap.sh
./bootstrap.sh
```

The script performs the following phases:

1. Install Xcode Command Line Tools (prompts from Apple installer if needed).
2. Install Homebrew and apply the curated `Brewfile`.
3. Create a temporary sudoers exception so CIS scripts can run unattended, then execute every control script under `cis/`.
4. Remove the temporary sudoers entry after hardening completes.
5. Install the latest Python via `mise` (with a fallback to Homebrew `python`).
6. Guide you through installing system and user `.mobileconfig` profiles, plus the Mailu accounts profile if `~/.config/mac-bootstrap/mailu.json` exists.
7. Apply Fish, Starship, and Tabby configurations; register Fish as the default shell.
8. Show final reminders (open a new terminal session, confirm settings, etc.).

> **Tip:** Run the script in a full-screen terminal and stay nearby—some steps (Xcode CLT install, profile enrollment) still require interactive confirmation.

## State-of-the-art review (Dec 2025)

| Area | Status | Notes |
| --- | --- | --- |
| Shell scripting hygiene | 🟡 | `bootstrap.sh` uses `set -e`, but consider adding `set -uo pipefail`, double-quoting more variables, and replacing heredoc-in-sudo with a safer `tee` pattern for better lint compliance (ShellCheck SC2024/SC2155). |
| CIS runner | 🟢 | `cis_main.sh` enumerates and sources scripts with sorting + per-script error handling; continue ensuring each individual control is idempotent and logs remediation results. |
| Package management | 🟢 | Brewfile covers CLI, casks, MAS, and fonts; consider splitting optional/heavy casks (e.g., `mactex`) into a secondary Brewfile to trim defaults. |
| Profile handling | 🟡 | User profiles rely on `open` + manual confirmation; long term consider `profiles install -path` with a notarized profile to avoid GUI steps. |
| Secrets & credentials | 🔵 | No credential material checked in. If future scripts require secrets, integrate with `1Password CLI` or `sops` to keep them encrypted. |
| CI / linting | 🔴 | No automated ShellCheck / action workflows yet. Add GitHub Actions (macOS-latest) to run `shellcheck` + `brew bundle check` for regression coverage. |
| Documentation | 🟢 | This README now documents flow, requirements, and review notes. Keep it updated as controls evolve. |

Legend: 🟢 = solid, 🟡 = acceptable w/ room to improve, 🔵 = informational, 🔴 = missing.

## Mail, calendar and contacts (Mailu)

`profiles/mailu/render_profile.py` builds a user profile with IMAP/SMTP, CalDAV and CardDAV accounts for a Mailu server. The repository only holds the generator and `mailu.example.json`. Your addresses and host names go into `~/.config/mac-bootstrap/mailu.json`, outside the repository, and the generator refuses to write a rendered profile into the repository.

```bash
mkdir -p ~/.config/mac-bootstrap
cp profiles/mailu/mailu.example.json ~/.config/mac-bootstrap/mailu.json   # then edit it
python3 profiles/mailu/render_profile.py --install
```

- The profile carries no passwords. macOS asks for each account's password during installation and stores it in the keychain. The config is rejected if it contains a password, secret or token key.
- `--install` stages the profile in System Settings and deletes the rendered file. Install it right away, because a staged profile expires after a few minutes.
- Rendering the same config again gives the same payload UUIDs, so installing it replaces the accounts instead of adding a second set. Raise `profile_version` in the config after a change.
- Accounts from a profile cannot be edited by hand. Remove any manually added account for the same mailbox after installing, or Mail shows it twice.
- A profile cannot choose the defaults. Set them once by hand: Calendar → Settings → General → Default Calendar (otherwise new events go to the last selected calendar, which may be someone else's), Contacts → Settings → General → Default Account, and Mail → Settings → Composing → Send new messages from.

**S/MIME:** Apple Mail on macOS uses any identity in the login keychain whose certificate matches the sender address. The S/MIME keys of the Mail payload only work on iOS. Import the `.p12` locally (Keychain Access, or `security import cert.p12 -k ~/Library/Keychains/login.keychain-db`) and keep it out of the repository; `*.p12` is git-ignored. Keep expired certificates in the keychain, because Mail needs them to decrypt older messages.

## Customization tips

- **Brewfile overrides:** Fork the repo and maintain a `Brewfile.local` for team-specific additions, then invoke `brew bundle --file=Brewfile.local` after the main run.
- **CIS scope:** Disable or adjust specific controls by removing their script or adding guards inside each script (e.g., check for managed devices vs. BYOD).
- **Shell prefs:** Modify files under `dotfiles/` and re-run only the relevant section of `bootstrap.sh` if you do not need a full reinstall.

## Troubleshooting

- If a CIS control fails, the runner logs the warning but continues. Re-run the individual script manually (e.g., `bash cis/2_system_settings/2.3.3.2_disable_file_sharing.sh`).
- For MAS installs (`mas "Xcode"`), ensure `mas` is signed into the same Apple ID as System Settings ➜ Apple ID.
- When Fish becomes the default shell, macOS may prompt for admin approval the first time. Confirm via System Settings ➜ Privacy & Security if needed.

## Roadmap ideas

- Add GitHub Actions with ShellCheck + linting.
- Provide an `apply_profiles.sh` helper that uses the `profiles` CLI for zero-click installs.
- Introduce a `--dry-run` flag to `bootstrap.sh` to only print steps without executing.
- Publish CIS control compliance reports (JSON/HTML) after each run.

## License

Distributed under the [WTFPL](LICENSE) – do what the 🤘 you want.
