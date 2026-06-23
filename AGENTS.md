# AGENTS.md

## Project purpose

Sidebar Icons is a macOS SwiftUI manager that creates one small Finder Sync
helper application per folder and SF Symbol pair. A Finder Sync extension's
sidebar symbol is static metadata, so entries cannot share a single extension.

## Repository layout

- `sidebar-icons/ContentView.swift`: manager UI and user actions.
- `sidebar-icons/SidebarIconEntry.swift`: persisted entry model and validation.
- `sidebar-icons/EntryStore.swift`: JSON persistence.
- `sidebar-icons/HelperGenerator.swift`: helper project generation, ad-hoc
  signing, build, and installation.
- `sidebar-icons/SymbolCatalog.swift`: curated SF Symbol names filtered against
  symbols available on the current macOS version.
- `sidebar-iconsTests/`: Swift Testing unit tests.
- `sidebar-iconsUITests/`: XCUIAutomation launch checks.
- `docs/ARCHITECTURE.md`: architecture and generated project details.

## Engineering constraints

- Support macOS only.
- Use SwiftUI, Foundation, AppKit, FinderSync, and Security.
- Do not add third-party dependencies without a documented technical need.
- Do not commit Apple team IDs, signing identities, email addresses, absolute
  home-directory paths, provisioning profiles, certificates, or Xcode user data.
- Do not attempt to enable Finder extensions silently or bypass macOS security.
- Generated helpers must remain one app/extension pair per configured entry.
- Keep `CFBundleSymbolName` inside
  `CFBundleIcons > CFBundlePrimaryIcon` in generated property lists.
- Preserve user entries when changing the persistence format, or provide an
  explicit migration.

## Build and validation

1. Open `sidebar-icons.xcodeproj`.
2. Select a local development team for the main app.
3. Build with Xcode or:

   ```sh
   xcodebuild \
     -project sidebar-icons.xcodeproj \
     -scheme sidebar-icons \
     -configuration Debug \
     CODE_SIGNING_ALLOWED=NO \
     build
   ```

4. Run unit tests from the active Xcode test plan.
5. For generator changes, build a helper and inspect its extension plist and
   embedded app extension before considering the work complete.

## Code style

- Use PascalCase for types and camelCase for members.
- Prefer value types and explicit validation.
- Use Swift concurrency instead of Combine.
- Avoid force unwraps.
- Keep UI state private to its view.
- Add comments only for non-obvious architecture or security constraints.

## Licensing

The project uses a custom source-available license. Do not describe it as
"open source." Contributions are accepted under the repository license unless
the maintainer states otherwise.
