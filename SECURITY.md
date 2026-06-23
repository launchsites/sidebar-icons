# Security policy

## Supported version

Only the latest revision on the default branch is currently supported.

## Reporting a vulnerability

Do not include exploit details, certificates, account information, or private
paths in a public issue. Use GitHub's private vulnerability reporting feature
when it is enabled, or the private contact method published by the repository
owner.

Include:

- affected revision;
- macOS and Xcode versions;
- reproduction steps;
- expected impact; and
- any suggested mitigation.

## Security model

Sidebar Icons:

- runs `xcodebuild` locally;
- generates executable helper projects from local entry data;
- installs helpers into the current user's Applications directory;
- does not request administrator privileges;
- does not silently enable Finder extensions; and
- does not transmit entry data.

Folder paths, display names, bundle identifiers, and symbol names are treated
as untrusted input and must remain escaped when inserted into generated Swift,
XML, and Xcode project files.
