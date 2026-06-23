# Architecture

## Why one helper per entry?

Finder obtains a sidebar symbol from bundle metadata. The generated extension
stores the SF Symbol name in:

```text
CFBundleIcons
└── CFBundlePrimaryIcon
    └── CFBundleSymbolName
```

Bundle metadata is static for an extension. A single Finder Sync extension
therefore cannot provide unrelated symbols for multiple sidebar folders.
Sidebar Icons solves that constraint by generating one helper application and
one embedded Finder Sync extension per configured entry.

## Main components

```text
ContentView
├── EntryStore
│   └── entries.json
├── SymbolCatalog
└── HelperGenerator
    ├── generated Xcode project
    ├── xcodebuild
    └── installed helper app
        └── Finder Sync extension
```

### `SidebarIconEntry`

Contains the stable UUID, display name, folder path, symbol name, host bundle
identifier, helper name, build status, and timestamps. It also normalizes user
input and validates required values.

### `EntryStore`

Stores entries as JSON in the user's Application Support directory. It creates
the example entry on first launch.

### `SymbolCatalog`

Provides a curated set of SF Symbol names. The catalog filters candidates with
`NSImage(systemSymbolName:accessibilityDescription:)`, so the UI only displays
symbols available on the current macOS version. Users can still enter another
valid symbol manually.

### `HelperGenerator`

For each entry it:

1. replaces any previously generated project for that helper;
2. writes a minimal AppKit host app;
3. writes a `FIFinderSync` subclass targeting the configured directory;
4. writes host and extension property lists;
5. writes a two-target Xcode project using local ad-hoc signing;
6. invokes `/usr/bin/xcodebuild` in Debug configuration; and
7. copies the built app into `~/Applications/Sidebar Icons Helpers/`.

The host app is an accessory application with no interface. Its purpose is to
contain and register the Finder Sync extension.

## Signing

The repository must not contain a development team ID. Generated host and
extension targets use manual ad-hoc signing so downloaded copies of the manager
do not need the author's private signing key to create local helpers.

The manager app itself can be ad-hoc signed for local testing or Developer ID
signed and notarized for public distribution.

## Security boundaries

- The manager requires access outside an App Sandbox container to run Xcode and
  install helper apps.
- Generated extensions are sandboxed.
- Extension enablement remains under explicit user control in System Settings.
- Root-level folder creation is not attempted by the app.
- Generated projects are local developer artifacts, not trusted downloads.

## Known limitations

- Finder extension state is not detected automatically.
- Helper uninstall is manual.
- Rebuilds are user initiated.
- The symbol picker uses a curated catalog because macOS does not expose a
  public API that enumerates all SF Symbols.
- Custom PNG sidebar icons are not supported.
