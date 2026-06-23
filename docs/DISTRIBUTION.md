# Distribution

Sidebar Icons can produce two kinds of DMG:

1. **Ad-hoc/local DMG** — contains no Apple Development identity and is useful
   for testing or sharing with technical users. Gatekeeper may warn because it
   is not Developer ID signed and notarized.
2. **Developer ID/notarized DMG** — the correct format for a public download
   that ordinary users can open with normal macOS trust prompts.

Apple's notary service requires Developer ID signing for public distribution.
Do not ship builds signed with an Apple Development certificate.

## Why generated helpers use ad-hoc signing

Sidebar Icons generates a small helper app and Finder Sync extension on the
user's Mac for each folder/icon pair. End users do not have the app author's
private signing key, so generated helpers cannot depend on the author's Apple
Development or Developer ID identity.

Generated helper projects therefore use local ad-hoc signing. The manager app
itself can still be Developer ID signed and notarized for distribution.

## Build an ad-hoc DMG

```sh
scripts/build-dmg.sh
```

Output:

```text
dist/Sidebar Icons.dmg
```

This DMG does not contain your development team or private signing identity.

By default the script builds the active Mac architecture. To build a universal
release on a normal local machine or CI runner:

```sh
ONLY_ACTIVE_ARCH=NO scripts/build-dmg.sh
```

## Build a Developer ID DMG

Prerequisites:

- Apple Developer Program membership.
- A **Developer ID Application** certificate in your keychain.
- A notarytool keychain profile.
- A unique bundle identifier that you control.

Example:

```sh
xcrun notarytool store-credentials "sidebar-icons-notary" \\
  --apple-id "you@example.com" \\
  --team-id "TEAMID1234" \\
  --password "app-specific-password"
```

Then build:

```sh
SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID1234)' \\
DEVELOPMENT_TEAM='TEAMID1234' \\
BUNDLE_ID='com.example.SidebarIcons' \\
NOTARIZE=1 \\
NOTARY_PROFILE='sidebar-icons-notary' \\
scripts/build-dmg.sh
```

The script signs the app, creates the DMG, signs the DMG, submits it to Apple,
and staples the notarization ticket.

## Validate a DMG

```sh
spctl -a -vvv --type open "dist/Sidebar Icons.dmg"
spctl -a -vvv --type exec "/Volumes/Sidebar Icons/Sidebar Icons.app"
codesign --verify --deep --strict --verbose=2 "/Volumes/Sidebar Icons/Sidebar Icons.app"
```

Unmount the DMG afterward:

```sh
hdiutil detach "/Volumes/Sidebar Icons"
```

## Publishing notes

- Do not commit a development team ID or personal bundle namespace.
- Do not commit certificates, provisioning profiles, or exported identities.
- Do not distribute a build signed with `Apple Development`.
- For a consumer-facing release, use Developer ID signing and notarization.
