# Publishing checklist

Use this checklist before making the repository public.

## Remove local signing metadata

In Xcode, inspect the project and every target:

- clear committed `DEVELOPMENT_TEAM` values;
- use generic bundle identifiers such as:
  - `com.example.SidebarIcons`
  - `com.example.SidebarIconsTests`
  - `com.example.SidebarIconsUITests`;
- ensure no signing identity is pinned to a personal certificate; and
- keep `xcuserdata` untracked.

Contributors should select their own team and unique bundle namespace locally.
Do not commit those local selections.

## Check repository contents

Search tracked files for:

- names and email addresses;
- Apple team and certificate identifiers;
- private bundle namespaces;
- absolute home-directory paths;
- provisioning profiles and certificates;
- generated helper projects; and
- build output.

Example:

```sh
git grep -nEi \
  'DEVELOPMENT_TEAM|/Users/|@icloud\.com|@gmail\.com|\.p12|\.mobileprovision'
```

Review every result rather than assuming all matches are sensitive.

## Clean Git history

The working tree can be clean while old commits still expose an author email or
deleted secret. Inspect history before publishing:

```sh
git log --all --format='%h %an <%ae> %s'
```

If history contains information that should not be public, rewrite it before
pushing. Rewriting published history disrupts collaborators, so do this before
the first public push. Use a GitHub-provided no-reply address if author privacy
is required.

## GitHub repository settings

- Add a private contact method to the owner profile or repository for
  commercial-license requests.
- Enable private vulnerability reporting.
- Enable branch protection for the default branch.
- Require pull-request review if other maintainers are added.
- Disable unused repository features.
- Add concise repository topics such as `macos`, `swiftui`, `finder-sync`, and
  `sf-symbols`.

## Release validation

- Build the manager.
- Run the unit and UI tests.
- Generate and build a helper with a non-personal test bundle identifier.
- Inspect the generated host and extension property lists.
- Enable the extension and verify the folder icon in Finder.
- Confirm the README instructions match the current macOS Settings interface.

## Licensing

The repository uses a custom source-available license, not an OSI-approved
open-source license. Consider having a qualified lawyer review the license
before relying on it commercially.
