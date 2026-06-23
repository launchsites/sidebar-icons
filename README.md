# Sidebar Icons

Sidebar Icons is a native macOS app that assigns SF Symbol icons to custom
folders in Finder's sidebar.

Finder Sync extensions declare their sidebar icon through static bundle
metadata. Because that icon cannot vary at runtime, Sidebar Icons generates a
small helper app with its own Finder Sync extension for each folder/icon pair.

## Status

This is an early developer-oriented release. It builds helpers locally with
Xcode and relies on macOS's normal extension approval flow. It does not bypass
system security, silently enable extensions, or install privileged services.

## Features

- Manage multiple folder/icon entries.
- Search and preview a curated catalog of SF Symbols.
- Persist configuration locally as JSON.
- Generate a standalone Xcode helper project per entry.
- Build helpers with `/usr/bin/xcodebuild`.
- Install built helpers in `~/Applications/Sidebar Icons Helpers/`.
- Capture and display build output.
- Open Finder extension settings and restart Finder.
- Create ordinary user-owned folders.

## Requirements

- A Mac running a recent macOS release.
- Xcode with the macOS SDK installed.
- An Apple development team selected in Xcode.
- A valid local signing setup if building from Xcode. The DMG script can also
  produce an ad-hoc build for local testing.

Finder Sync extensions require code signing and explicit approval in System
Settings.

## Build the manager

1. Clone the repository.
2. Open `sidebar-icons.xcodeproj` in Xcode.
3. Select the **sidebar-icons** application target.
4. Open **Signing & Capabilities** and select your own development team.
5. Set a unique bundle identifier that you control, such as
   `com.example.SidebarIcons`.
6. Keep **Automatically manage signing** enabled.
7. The manager currently needs App Sandbox disabled because it runs
   `xcodebuild` and writes helpers to Application Support and `~/Applications`.
8. Select **My Mac**, then build and run.

Never commit your development team ID, signing identity, provisioning profile,
or personal bundle namespace.

## Create a DMG

For a local ad-hoc DMG that contains no development identity:

```sh
scripts/build-dmg.sh
```

For a public download, use Developer ID signing and notarization. See
[docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

## Use the app

1. Add or select an entry.
2. Choose the folder.
3. Choose an SF Symbol.
4. Give the helper a unique reverse-DNS bundle identifier.
5. Save and select **Build Helper**.
6. Open **System Settings → General → Login Items & Extensions → Extensions →
   Finder Extensions** and enable the generated extension.
7. Add the configured folder—not the helper app—to Finder's Favorites sidebar.
8. Restart Finder if the icon is cached.

Generated source projects are written to:

```text
~/Library/Application Support/Sidebar Icons/Helpers/<HelperName>/
```

Installed helper apps are copied to:

```text
~/Applications/Sidebar Icons Helpers/
```

## Data and privacy

Sidebar Icons has no analytics, accounts, network service, cloud sync, or
third-party dependencies. Entries are stored locally at:

```text
~/Library/Application Support/Sidebar Icons/entries.json
```

The app launches local developer tools and writes generated source/build
artifacts. Review generated projects before distribution.

## Architecture

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the component model,
generated helper layout, signing behavior, and security boundaries.

Repository maintainers should also follow
[docs/PUBLISHING.md](docs/PUBLISHING.md) before making a fork public.

## Troubleshooting

### The helper does not build

Expand **Build Output**. Most failures are caused by:

- no development team selected for the manager;
- an expired or missing Apple Development certificate when building from Xcode;
- invalid or duplicate bundle identifiers; or
- an Xcode account that needs to be signed in again.

### The folder shows a generic icon

- Rebuild the helper after changing the symbol.
- Disable and re-enable its Finder extension.
- Remove the folder from Finder's sidebar.
- Restart Finder.
- Add the folder back to the sidebar.

Finder caches sidebar metadata aggressively.

### A root-level folder cannot be created

Modern macOS protects the system volume. Prefer a folder inside your home
directory, such as `~/Vault`, instead of `/vault`.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes.

## License

Sidebar Icons is source available under the
[Sidebar Icons Community Source License 1.0](LICENSE). Unmodified use is free,
including commercial use. Commercial exploitation of modified versions
requires prior written permission or separate terms.

This is not an OSI-approved open-source license. See
[COMMERCIAL.md](COMMERCIAL.md) for a plain-language summary.
