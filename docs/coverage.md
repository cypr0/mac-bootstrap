# CIS coverage

How each recommendation of the CIS Apple macOS 27 (Golden Gate) Benchmark
v1.0.0 is handled in this repository. Titles are shortened; the benchmark is
the reference for the full text.

| Handled by | Meaning |
|---|---|
| Profile | Enforced by `profiles/cis_macos_combined_system_profile.mobileconfig` or `..._user_profile.mobileconfig` |
| Script, fixes | Checked by `cis/cis.sh`; `--apply` fixes it |
| Script, reports | Checked by `cis/cis.sh`; fixing it needs a person (erasing a disk, Recovery, installing updates) |
| Script, review | `cis/cis.sh` prints what to look at |
| Owner decision | An "Audit" recommendation whose setting the owner chose to allow |
| Manual review | An "Audit" recommendation with no setting to enforce; check it by hand from time to time |
| Default | The macOS default already meets it |
| Exception | Deliberately not applied; reason from `cis/tailoring.tsv` |

127 recommendations. Profile: 47, Script, fixes: 29, Manual review: 15, Exception: 11, Script, reports: 10, Owner decision: 8, Script, review: 4, Default: 3.

| ID | Level | Recommendation | Handled by | Details |
|---|---|---|---|---|
| 1.1 | L1 | Apple software updates are installed | Script, reports | `cis.sh` (system) |
| 1.2 | L1 | Download New Updates When Available enabled | Profile | system profile: `AutomaticDownload` |
| 1.3 | L1 | Install of macOS Updates enabled | Profile | system profile: `AutomaticallyInstallMacOSUpdates` |
| 1.4 | L1 | Install Application Updates from the App Store enabled | Profile | system profile: `AutomaticallyInstallAppUpdates` |
| 1.5 | L1 | Install Security Responses and System Files enabled | Profile | system profile: `ConfigDataInstall`, `CriticalUpdateInstall` |
| 1.6 | L1 | Software Update Deferment Is Less Than or Equal to 30 Days | Default | no deferral configured, which meets the 30-day limit |
| 2.1.1.1 | L2 | Review: iCloud Passwords & Keychain | Owner decision | allowed, not restricted |
| 2.1.1.2 | L2 | Review: iCloud Drive | Owner decision | allowed, not restricted |
| 2.1.1.3 | L2 | ICloud Drive Document and Desktop Sync disabled | Exception | Desktop and Documents sync to iCloud Drive is used on purpose. |
| 2.1.1.4 | L2 | Review: Security Keys Used With Apple Accounts | Manual review | check by hand |
| 2.1.1.5 | L2 | Review: Freeform Sync to iCloud | Owner decision | allowed, not restricted |
| 2.1.1.6 | L2 | Review: Find My Mac | Owner decision | allowed, not restricted |
| 2.2.1 | L1 | Firewall enabled | Profile | system profile: `EnableFirewall` |
| 2.2.2 | L1 | Firewall Stealth Mode enabled | Profile | system profile: `EnableStealthMode` |
| 2.3.1.1 | L1 | AirDrop disabled When Not Actively Transferring Files | Profile | system profile: `allowAirDrop` |
| 2.3.1.2 | L1 | AirPlay Receiver disabled | Profile | system profile: `allowAirPlayIncomingRequests` |
| 2.3.2.1 | L1 | Set time and date automatically is on | Script, fixes | `cis.sh` (system) |
| 2.3.2.2 | L1 | The time service (timed) is running | Script, reports | `cis.sh` (system) |
| 2.3.3.1 | L1 | Screen Sharing is off | Script, fixes | `cis.sh` (system) |
| 2.3.3.2 | L1 | File Sharing (SMB) is off | Script, fixes | `cis.sh` (system) |
| 2.3.3.3 | L1 | Printer Sharing is off | Script, fixes | `cis.sh` (system) |
| 2.3.3.4 | L1 | Remote Login (SSH) is off | Script, fixes | `cis.sh` (system) |
| 2.3.3.5 | L1 | Remote Management (ARD) is off | Script, fixes | `cis.sh` (system) |
| 2.3.3.6 | L1 | Remote Apple Events are off | Script, fixes | `cis.sh` (system) |
| 2.3.3.7 | L1 | Internet Sharing disabled | Profile | system profile: `forceInternetSharingOff` |
| 2.3.3.8 | L2 | Content Caching disabled | Profile | system profile: `allowContentCaching` |
| 2.3.3.9 | L2 | Media Sharing disabled | Profile | system profile: `allowMediaSharing`, `allowMediaSharingModification` |
| 2.3.3.10 | L1 | Bluetooth Sharing is off | Script, fixes | `cis.sh` (user) |
| 2.3.3.11 | L2 | Computer name contains no personal or organisational data | Script, review | `cis.sh` (system) |
| 2.3.4.1 | L2 | Backup Automatically is Enabled If Time Machine enabled | Default | macOS default: Time Machine backs up automatically once it is set up |
| 2.3.4.2 | L1 | Time Machine destinations are encrypted | Script, reports | `cis.sh` (system) |
| 2.3.5.1 | L2 | 'allowUIConfigurationProfileInstallation' set to Disabled | Exception | Profiles are installed by hand (no MDM). Blocking installation in System Settings would also block updates to these profiles. |
| 2.4.1 | L1 | Review: Menu Bar and Control Center Icons | Manual review | check by hand |
| 2.5.1.1 | L2 | Configure Access Apple Private Cloud Compute for Organizational Compliance | Manual review | check by hand |
| 2.5.1.2 | L1 | External Intelligence Extensions disabled | Exception | External intelligence extensions in Apple Intelligence are used on purpose. |
| 2.5.1.3 | L1 | Writing Tools disabled | Profile | system profile: `allowWritingTools` |
| 2.5.1.4 | L1 | Mail Summarization disabled | Profile | system profile: `allowMailSummary` |
| 2.5.1.5 | L1 | Notes Summarization disabled | Profile | system profile: `allowNotesTranscriptionSummary` |
| 2.5.1.6 | L1 | Safari Reader Summarization disabled | Profile | system profile: `allowSafariSummary` |
| 2.5.1.7 | L1 | Mail Smart Replies disabled | Profile | system profile: `allowMailSmartReplies` |
| 2.5.2.1 | L1 | Siri disabled | Exception | Siri is used on purpose. Voice activation and sharing of Siri, dictation and search data stay off (2.5.2.2, 2.6.3.2, 2.9.1). |
| 2.5.2.2 | L1 | Listen for (Siri) disabled | Profile | user profile: `VoiceTriggerUserEnabled` |
| 2.6.1.1 | L2 | Location Services are on | Script, fixes | `cis.sh` (system) |
| 2.6.1.2 | L2 | Location icon shows when system services use the location | Script, fixes | `cis.sh` (system) |
| 2.6.1.3 | L2 | Review: Location Services Access | Manual review | check by hand |
| 2.6.2.1 | L2 | Review: Full Disk Access for Applications | Manual review | check by hand |
| 2.6.3.1 | L1 | Share Mac Analytics disabled | Profile | user profile: `AutoSubmit` |
| 2.6.3.2 | L1 | Improve Siri & Dictation disabled | Profile | user profile: `Siri Data Sharing Opt-In Status` |
| 2.6.3.3 | L1 | Improve Assistive Voice Features disabled | Profile | user profile: `AXSAudioDonationSiriImprovementEnabled` |
| 2.6.3.4 | L1 | 'Share with app developers' disabled | Profile | system profile: `allowDiagnosticSubmission` |
| 2.6.3.5 | L1 | Share iCloud Analytics disabled | Manual review | check by hand |
| 2.6.4 | L1 | Limit Ad Tracking enabled | Profile | system profile: `allowApplePersonalizedAdvertising` |
| 2.6.5 | L1 | Gatekeeper enabled | Profile | system profile: `EnableAssessment` |
| 2.6.6 | L1 | FileVault enabled and Cannot be Disabled | Profile | system profile: `dontAllowFDEDisable` |
| 2.6.7 | L2 | Review: Lockdown Mode | Manual review | check by hand |
| 2.6.8 | L1 | An administrator password is required for system-wide settings | Script, fixes | `cis.sh` (system) |
| 2.7.1 | L1 | No hot corner turns the screen saver off | Script, fixes | `cis.sh` (user) |
| 2.7.2 | L2 | Review: iPhone Mirroring | Owner decision | allowed, not restricted |
| 2.8.1 | L1 | Review: Universal Control Settings | Owner decision | allowed, not restricted |
| 2.9.1 | L1 | Help Apple Improve Search disabled | Profile | user profile: `Search Queries Data Sharing Status` |
| 2.10.1 | L2 | Sleep and display sleep are on for battery power | Script, fixes | `cis.sh` (system) |
| 2.10.2 | L1 | Wake for Network Access disabled | Profile | system profile: `com.apple.EnergySaver.portable.ACPower` |
| 2.11.1 | L1 | Inactivity Interval of 15 Minutes Or Less for the Screen Saver enabled | Profile | system profile: `idleTime` |
| 2.11.2 | L1 | Require Password After Screen Saver Begins or Display Is Turned Off enabled for 5 Seconds or Immediately | Profile | system profile: `askForPassword`, `askForPasswordDelay` |
| 2.11.3 | L1 | Custom Message for the Login Screen enabled | Profile | system profile: `LoginwindowText` |
| 2.11.4 | L1 | Login Window Displays as Name and Password enabled | Profile | system profile: `SHOWFULLNAME` |
| 2.11.5 | L1 | Show Password Hints disabled | Profile | system profile: `RetriesUntilHint` |
| 2.12.1 | L1 | No user account has a password hint | Script, fixes | `cis.sh` (system) |
| 2.12.2 | L1 | Touch ID settings match policy | Script, review | `cis.sh` (system) |
| 2.13.1 | L1 | Guest Account disabled | Profile | system profile: `DisableGuestAccount` |
| 2.13.2 | L1 | Guests cannot access shared folders | Script, fixes | `cis.sh` (system) |
| 2.13.3 | L1 | Automatic Login disabled | Profile | system profile: `com.apple.login.mcx.DisableAutoLoginClient` |
| 2.13.4 | L2 | Local Admin MCX Bypass disabled | Profile | system profile: `AdminMayDisableMCX` |
| 2.14.1 | L2 | Review: Game Center Settings | Owner decision | allowed, not restricted |
| 2.15.1 | L1 | Review: Notification Settings | Manual review | check by hand |
| 2.16.1 | L2 | Review: Wallet & Apple Pay Settings | Manual review | check by hand |
| 2.17.1 | L1 | Review: Internet Accounts for Authorized Use | Manual review | check by hand |
| 2.18.1 | L1 | On-Device Dictation enabled | Profile | system profile: `forceOnDeviceOnlyDictation` |
| 3.1 | L1 | Security auditing (auditd) is on | Exception | Apple has deprecated OpenBSM auditing. Security events are taken from the unified log and kept in a central SIEM. |
| 3.2 | L2 | Audit flags cover user-attributable events | Exception | Part of OpenBSM auditing, which is not used (see 3.1). |
| 3.3 | L1 | install.log is kept for 365 days without a size cap | Script, fixes | `cis.sh` (system) |
| 3.4 | L1 | Security audit logs are kept for at least 30 days | Exception | Part of OpenBSM auditing, which is not used (see 3.1). |
| 3.5 | L1 | Only root can read audit records | Exception | Part of OpenBSM auditing, which is not used (see 3.1). |
| 3.6 | L2 | Installed software is inventoried and reviewed | Script, review | `cis.sh` (system) |
| 4.1 | L2 | Bonjour Advertising Services disabled | Exception | Bonjour advertising is needed for local services between the owner's own devices. |
| 4.2 | L1 | The built-in Apache web server is off | Script, fixes | `cis.sh` (system) |
| 4.3 | L1 | The NFS server is off and nothing is exported | Script, fixes | `cis.sh` (system) |
| 5.1.1 | L1 | Home folders are not readable by other users | Script, fixes | `cis.sh` (system) |
| 5.1.2 | L1 | System Integrity Protection is on | Script, reports | `cis.sh` (system) |
| 5.1.3 | L1 | Apple Mobile File Integrity is on | Script, reports | `cis.sh` (system) |
| 5.1.4 | L1 | Signed System Volume is on | Script, reports | `cis.sh` (system) |
| 5.1.5 | L1 | Applications are not writable by everyone | Script, fixes | `cis.sh` (system) |
| 5.1.6 | L1 | No world-writable folders under /System | Script, fixes | `cis.sh` (system) |
| 5.1.7 | L2 | No world-writable folders under /Library | Script, fixes | `cis.sh` (system) |
| 5.2.1 | L1 | Password Account Lockout Threshold configured | Profile | user profile: `maxFailedAttempts` |
| 5.2.2 | L1 | Password Minimum Length configured | Profile | user profile: `minLength` |
| 5.2.3 | L2 | Complex Password Must Contain Alphabetic Characters configured | Profile | user profile: `requireAlphanumeric` |
| 5.2.4 | L2 | Complex Password Must Contain Numeric Character configured | Profile | user profile: `requireAlphanumeric` |
| 5.2.5 | L2 | Complex Password Must Contain Special Character configured | Profile | user profile: `minComplexChars` |
| 5.2.6 | L2 | Passwords need upper and lower case letters | Script, fixes | `cis.sh` (system) |
| 5.2.7 | L1 | Password Age configured | Exception | No forced password expiry, following NIST SP 800-63B: the password is changed when it appears in a breach. Control MB.3 requires a check against known breaches at least every 90 days. |
| 5.2.8 | L1 | Password History set to at least 24 | Profile | user profile: `pinHistory` |
| 5.3.1 | L1 | Internal APFS volumes with user data are encrypted | Script, reports | `cis.sh` (system) |
| 5.3.2 | L1 | Writable external APFS and HFS+ volumes are encrypted | Script, reports | `cis.sh` (system) |
| 5.3.3 | L2 | Connected FAT32 and exFAT drives are reviewed | Script, review | `cis.sh` (system) |
| 5.4 | L1 | sudo asks for the password every time (timeout 0) | Script, fixes | `cis.sh` (system) |
| 5.5 | L1 | sudo keeps a separate timestamp per terminal | Script, fixes | `cis.sh` (system) |
| 5.6 | L1 | The root account is disabled | Script, fixes | `cis.sh` (system) |
| 5.7 | L1 | Admins cannot unlock another user's locked session | Script, fixes | `cis.sh` (system) |
| 5.8 | L2 | A login window banner is shown | Exception | Single-user device. A click-through banner at every login adds no protection; the login window message (2.11.3) states the terms. |
| 5.9 | L1 | No leftover Guest home folder | Script, reports | `cis.sh` (system) |
| 5.10 | L1 | XProtect is running | Script, reports | `cis.sh` (system) |
| 5.11 | L1 | sudo logs every allowed command | Script, fixes | `cis.sh` (system) |
| 6.1.1 | L1 | Finder shows all file name extensions | Script, fixes | `cis.sh` (user) |
| 6.2.1 | L2 | Protect Mail Activity in Mail enabled | Manual review | check by hand |
| 6.3.1 | L1 | Automatic Opening of Safe Files in Safari disabled | Profile | user profile: `AutoOpenSafeDownloads` |
| 6.3.2 | L2 | Review: History and Remove History Items | Manual review | check by hand |
| 6.3.3 | L1 | Warn When Visiting A Fraudulent Website in Safari enabled | Profile | user profile: `WarnAboutFraudulentWebsites` |
| 6.3.4 | L1 | Prevent Cross-site Tracking in Safari enabled | Profile | user profile: `BlockStoragePolicy` |
| 6.3.5 | L2 | Review: Hide IP Address in Safari Setting | Manual review | check by hand |
| 6.3.6 | L1 | Advertising Privacy Protection in Safari enabled | Default | Safari default (on); no profile key needed |
| 6.3.7 | L1 | Show Full Website Address in Safari enabled | Profile | user profile: `ShowFullURLInSmartSearchField` |
| 6.3.8 | L2 | Review: AutoFill | Owner decision | allowed, not restricted |
| 6.3.9 | L1 | Review: Pop-up Windows | Manual review | check by hand |
| 6.3.10 | L1 | Show Status Bar enabled | Profile | user profile: `ShowOverlayStatusBar` |
| 6.4.1 | L1 | Secure Keyboard Entry Terminal.app enabled | Profile | system profile: `SecureKeyboardEntry` |
| 6.5.1 | L1 | Review: Passwords | Manual review | check by hand |
