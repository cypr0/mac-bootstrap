#!/usr/bin/env python3
"""Render the Mailu mail, calendar and contacts profile from a local config.

This repository is public, so it only holds this generator and an example
config. Addresses and host names stay in a config file outside the repository
(default: ~/.config/mac-bootstrap/mailu.json, see mailu.example.json).

The rendered profile carries no passwords. macOS asks for each account's
password while installing the profile and keeps it in the keychain.

S/MIME needs nothing here: Apple Mail on macOS signs and encrypts with any
identity in the login keychain whose certificate matches the sending address.
The com.apple.mail.managed S/MIME keys are iOS-only.

Usage:
  render_profile.py                 # write the profile to a private temp dir
  render_profile.py --install       # write it, open it for installation, delete it
  render_profile.py --config FILE   # use another config file
"""

import argparse
import json
import os
import plistlib
import subprocess
import sys
import tempfile
import time
import uuid
from pathlib import Path
from urllib.parse import quote

DEFAULT_CONFIG = Path("~/.config/mac-bootstrap/mailu.json").expanduser()
REPO_ROOT = Path(__file__).resolve().parents[2]
PROFILE_ID = "com.settings.mailu"
FILE_NAME = "mailu_accounts_user_profile.mobileconfig"
# Stable UUIDs: rendering the same config twice gives the same payload UUIDs,
# so installing a re-rendered profile replaces the old one instead of adding
# a second set of accounts.
NAMESPACE = uuid.uuid5(uuid.NAMESPACE_URL, "mac-bootstrap:" + PROFILE_ID)


def stable_uuid(*parts):
    return str(uuid.uuid5(NAMESPACE, ":".join(parts))).upper()


def fail(msg):
    sys.exit(f"error: {msg}")


def load_config(path):
    if not path.is_file():
        fail(f"{path} not found; copy mailu.example.json there and fill it in")
    cfg = json.loads(path.read_text())

    def walk(node):
        if isinstance(node, dict):
            for key, value in node.items():
                if any(word in key.lower() for word in ("password", "secret", "token")):
                    fail(f"{path} must not contain credentials (key '{key}')")
                walk(value)
        elif isinstance(node, list):
            for item in node:
                walk(item)

    walk(cfg)
    for key in ("mail_host", "dav_host", "accounts"):
        if not cfg.get(key):
            fail(f"{path}: '{key}' is missing")
    for acc in cfg["accounts"]:
        if "@" not in acc.get("email", "") or not acc.get("label"):
            fail(f"{path}: every account needs 'label' and 'email'")
        if not any(acc.get(k) for k in ("mail", "calendar", "contacts")):
            fail(f"{path}: account '{acc['label']}' enables nothing")
    return cfg


def payload(ptype, kind, email, display_name, **keys):
    pid = stable_uuid(kind, email)
    return {
        "PayloadType": ptype,
        "PayloadVersion": 1,
        "PayloadIdentifier": f"{PROFILE_ID}.{kind}.{pid}",
        "PayloadUUID": pid,
        "PayloadDisplayName": display_name,
        **keys,
    }


def build_profile(cfg):
    mail_host, dav_host = cfg["mail_host"], cfg["dav_host"]
    imap_port = int(cfg.get("imap_port", 993))
    smtp_port = int(cfg.get("smtp_port", 587))
    dav_port = int(cfg.get("dav_port", 443))
    dav_base = f"https://{dav_host}" + ("" if dav_port == 443 else f":{dav_port}")
    content = []
    for acc in cfg["accounts"]:
        email, label = acc["email"], acc["label"]
        if acc.get("mail"):
            content.append(payload(
                "com.apple.mail.managed", "mail", email, f"{label} Mail",
                EmailAccountDescription=label,
                EmailAccountName=acc.get("name", label),
                EmailAccountType="EmailTypeIMAP",
                EmailAddress=email,
                IncomingMailServerAuthentication="EmailAuthPassword",
                IncomingMailServerHostName=mail_host,
                IncomingMailServerPortNumber=imap_port,
                IncomingMailServerUseSSL=True,
                IncomingMailServerUsername=email,
                OutgoingMailServerAuthentication="EmailAuthPassword",
                OutgoingMailServerHostName=mail_host,
                OutgoingMailServerPortNumber=smtp_port,
                OutgoingMailServerUseSSL=True,
                OutgoingMailServerUsername=email,
                OutgoingPasswordSameAsIncomingPassword=True,
            ))
        if acc.get("calendar"):
            content.append(payload(
                "com.apple.caldav.account", "caldav", email, f"{label} Calendar",
                CalDAVAccountDescription=label,
                CalDAVHostName=dav_host,
                CalDAVPort=dav_port,
                CalDAVUseSSL=True,
                CalDAVUsername=email,
                # Mailu serves Radicale under /webdav/, one principal per mailbox.
                CalDAVPrincipalURL=f"{dav_base}/webdav/{quote(email, safe='')}/",
            ))
        if acc.get("contacts"):
            content.append(payload(
                "com.apple.carddav.account", "carddav", email, f"{label} Contacts",
                CardDAVAccountDescription=label,
                CardDAVHostName=dav_host,
                CardDAVPort=dav_port,
                CardDAVUseSSL=True,
                CardDAVUsername=email,
            ))
    return {
        "PayloadContent": content,
        "PayloadDescription": "Mail, calendar and contacts accounts for Mailu",
        "PayloadDisplayName": "Mailu Accounts",
        "PayloadIdentifier": PROFILE_ID,
        "PayloadOrganization": cfg.get("organization", "mac-bootstrap"),
        "PayloadScope": "User",
        "PayloadType": "Configuration",
        "PayloadUUID": stable_uuid("profile"),
        "PayloadVersion": int(cfg.get("profile_version", 1)),
        "TargetDeviceType": 5,
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    ap.add_argument("--output", type=Path, help="write here instead of a private temp dir")
    ap.add_argument("--install", action="store_true",
                    help="open the profile for installation, then delete the rendered file")
    args = ap.parse_args()

    profile = build_profile(load_config(args.config.expanduser()))

    if args.output:
        out = args.output.expanduser().resolve()
        if REPO_ROOT == out or REPO_ROOT in out.parents:
            fail("refusing to write a rendered profile inside the repository")
    else:
        out = Path(tempfile.mkdtemp(prefix="mailu-profile-")) / FILE_NAME
    old_umask = os.umask(0o077)
    try:
        with open(out, "wb") as fh:
            plistlib.dump(profile, fh, sort_keys=True)
    finally:
        os.umask(old_umask)
    subprocess.run(["plutil", "-lint", "-s", str(out)], check=True)
    kinds = [p["PayloadIdentifier"].split(".")[3] for p in profile["PayloadContent"]]
    print(f"rendered {len(kinds)} payloads ({', '.join(kinds)}) to {out}")

    if args.install:
        subprocess.run(["open", str(out)], check=True)
        subprocess.run(["open", "x-apple.systempreferences:com.apple.Profiles-Settings.extension"],
                       check=False)
        time.sleep(5)
        out.unlink()
        if not args.output:
            out.parent.rmdir()
        print("staged in System Settings > General > Device Management; rendered file deleted")
        print("install it now: the staged profile expires after a few minutes")


if __name__ == "__main__":
    main()
