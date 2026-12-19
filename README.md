# mac-bootstrap

Sets up and hardens a Mac running **macOS 27 (Golden Gate)** along the
**CIS Apple macOS 27 Benchmark v1.0.0**. Configuration profiles enforce every
recommendation a profile can set; `cis/cis.sh` checks and fixes the rest.
[docs/coverage.md](docs/coverage.md) lists all 127 recommendations and how
each one is handled.

Every step checks first and changes only what is missing or different, so
`bootstrap.sh` can be run again at any time, for example after a macOS update.

> **Note:** The profiles deliberately carry no `com.apple.MCX.TimeMachine` payload. MCX expands it into forced Time Machine defaults (automatic backups off, plus an exclusion that resolves to the Data volume), and every backup then fails with `BACKUP_FAILED_NO_SOURCE_VOLUMES`. Configure Time Machine in System Settings instead.

## Usage

```bash
./bootstrap.sh --check    # report only; changes nothing
./bootstrap.sh            # all steps; asks before each change
./bootstrap.sh profiles cis   # selected steps only
```

Run it as your own administrator account, not with `sudo`. It asks for your
password where root is needed. Options: `--check`, `--optional` (also install
`Brewfile.optional`), `--yes` (do not ask), `--help`.

| Step | What it does |
|---|---|
| `clt` | Installs the Xcode Command Line Tools |
| `homebrew` | Installs Homebrew from its release package after Gatekeeper has confirmed the Developer ID signature and Apple notarization. The script never pipes a download into a shell |
| `packages` | Installs what is missing from `Brewfile` (and `Brewfile.optional` with `--optional`) without upgrading anything; run `brew upgrade` for that. App Store entries need an App Store sign-in |
| `profiles` | Compares each profile in `profiles/` with the installed one (identifier and `PayloadUUID`), then opens missing or outdated profiles one at a time for installation in System Settings. Also renders the Mailu profile if `~/.config/mac-bootstrap/mailu.json` exists |
| `cis` | Runs `sudo cis/cis.sh --apply` (or `--check`) |
| `dotfiles` | Installs the fish drop-in `~/.config/fish/conf.d/mac-bootstrap.fish`, backing up any differing copy first. Copies the starship and Tabby configs only if none exist yet |
| `shell` | Makes fish the login shell |

## CIS controls outside the profiles

```bash
sudo cis/cis.sh --check            # audit, change nothing
sudo cis/cis.sh --apply            # fix what has a safe automatic fix
sudo cis/cis.sh --check --only 5.4,5.5
cis/cis.sh --list                  # catalogue, no root needed
```

- **Safe to rerun.** Each control first audits. `--apply` fixes only failing controls, then audits them again, so the result shows `FIXED` only when the fix took effect.
- **Isolated.** Every control runs in its own bash process with a clean environment, so one control cannot break or skip another.
- **Report only where a fix needs a person:** pending updates (1.1, which can force a restart), SIP, SSV and AMFI (Recovery), unencrypted disks (erasing them), and the manual reviews.
- **User settings belong to the user.** User-scope settings are written as the user logged in at the console, inside that user's session.
- **sudo changes are validated.** They go into one drop-in, `/etc/sudoers.d/50-mac-bootstrap`, which `visudo` checks before and after each change. If the result is invalid, the previous state is restored.
- **Backups and logs.** Files are backed up to `/Library/Application Support/mac-bootstrap/backup/` before they change. Every run writes a log to `/var/log/mac-bootstrap/`. Both are readable by root only.
- **Exit code.** It is 0 only if no control failed or errored, so the runner can gate automation.

### Exceptions

`cis/tailoring.tsv` lists the recommendations this setup deliberately does not
apply, each with its reason. The runner skips those controls and
`docs/coverage.md` shows them as exceptions. Add a line there rather than
deleting a control.

Passwords do not expire (5.2.7). Instead, as NIST SP 800-63B recommends, the
password is changed when it appears in a breach. Check it at least every 90
days; control MB.3 fails when the last clean check is older:

```bash
cis/password-breach-check.sh       # as yourself, not with sudo
```

It sends only the first five hex digits of the password's SHA-1 hash to the
Have I Been Pwned Pwned Passwords service and compares the rest locally. It
stores the date of a clean check, nothing about the password.

### Adding a control

Controls live in `cis/controls/<section>.sh`. Each one is a `#@` line
(`id | level | scope | title`), an `audit_<id>` function that ends with
`pass`, `fail`, `not_applicable` or `manual`, and, where an automatic fix is
safe, a `fix_<id>` function. Dots in the id become underscores. The helpers are
in `cis/lib/control.sh`. The code must run on the `/bin/bash` 3.2 that macOS
ships.

## Profiles

| File | Scope | Content |
|---|---|---|
| `cis_macos_combined_system_profile.mobileconfig` | device | CIS settings in system scope |
| `cis_macos_combined_user_profile.mobileconfig` | user | CIS settings in user scope, including password policy |
| `microsoft_settings_user_profile.mobileconfig` | user | Microsoft telemetry and update settings |
| `1password_settings_user_profile.mobileconfig` | user | 1Password settings |

**Give a changed profile a new top-level `PayloadUUID`.** `bootstrap.sh`
recognises an outdated installed profile by its UUID, and CI rejects a changed
profile that keeps the old one.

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

## fish

`dotfiles/fish/conf.d/mac-bootstrap.fish` sets up Homebrew, starship, direnv,
mise and the aliases. fish reads `conf.d` before `config.fish`, so keep
personal additions in `config.fish`; the bootstrap never touches that file.
Old copies of `config.fish` and `aliases.fish` from earlier versions of this
repository are detected and reported.

## Development

```bash
tests/lint.sh                       # syntax (bash 3.2), shellcheck, catalogue, tailoring, profiles
BASE_REF=origin/main tests/lint.sh  # also: changed profiles have a new PayloadUUID
```

GitHub Actions runs the same checks on macOS for every pull request.

## Layout

```
bootstrap.sh            entry point
Brewfile                core packages; Brewfile.optional for large apps
cis/cis.sh              CIS runner
cis/controls/           controls, one file per benchmark section
cis/password-breach-check.sh  checks the login password against known breaches
cis/lib/control.sh      helpers for controls
cis/tailoring.tsv       deliberate exceptions with reasons
docs/coverage.md        all recommendations and how each is handled
dotfiles/               fish drop-in, starship and Tabby configuration
lib/                    helpers for bootstrap.sh
profiles/               configuration profiles and the Mailu generator
tests/lint.sh           static checks
```

## License

Distributed under the [WTFPL](LICENSE).
