# Contributing

## Before starting

- Search existing issues and discussions.
- Keep changes focused on one problem.
- For architectural changes, describe the proposed behavior and security impact
  before implementation.

## Development setup

1. Open `sidebar-icons.xcodeproj`.
2. Select your own development team and bundle identifier locally.
3. Do not commit signing details or Xcode user data.
4. Build the manager and run the relevant tests.

## Pull requests

A pull request should:

- explain the user-visible behavior;
- explain why the approach fits the one-helper-per-entry architecture;
- include tests for model, validation, or persistence changes;
- report the Xcode/macOS versions used for validation;
- avoid unrelated formatting or project-setting changes; and
- contain no certificates, profiles, account IDs, email addresses, or absolute
  user paths.

Generator changes should include the relevant generated plist or build output
in the pull-request description, but not commit generated helper projects.

## Contributor license

By submitting a contribution, you agree that it may be distributed under the
repository's current license. The maintainer may decline contributions that
cannot be distributed under those terms.

## Code of conduct

Be direct, technical, and respectful. Harassment, discrimination, threats, and
personal attacks are not acceptable.
