# Security policy

## Supported versions

Security fixes are made against the latest release and the `main` branch.

## Reporting a vulnerability

If you discover a security issue, please report it privately and responsibly.

Use GitHub's private vulnerability reporting for this repository:
https://github.com/ASPTechInc/Purseleaf/security/advisories/new

Please do not open a public GitHub issue for security vulnerabilities.

## Scope

Purseleaf stores everything on the device and has no server or account system, so the most
relevant issues are ones that could expose or corrupt a user's locally stored entries, for
example:

- other applications being able to read Purseleaf's Hive database (the `ledger` box)
- malformed input (entries, backup files) corrupting the database
- the application using the network, except for the optional GitHub updater
- the GitHub updater installing anything other than a genuine Purseleaf release
- vulnerable dependencies that are shipped inside the application

The database is not encrypted by the application itself; it relies on the operating system's application sandbox
and device encryption. Issues that require a rooted or jailbroken device or physical access to an
unlocked one are generally out of scope.

## What to include

When reporting, include:

- a clear description of the vulnerability
- steps to reproduce it
- the affected version or commit and the platform (Android, iOS or web)
- potential impact
- any suggested mitigation or fix

Please do not include your real financial data.

## Response expectations

We aim to acknowledge valid reports within 5 business days and to provide a clear remediation plan
when possible.

## Disclosure policy

We ask reporters to allow a reasonable time for a fix to be developed and released before public
disclosure. We will coordinate responsibly to avoid exposing users to unnecessary risk.
