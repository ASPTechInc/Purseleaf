# Privacy policy

Last updated: 31-12-2026

Purseleaf is a free and open source software (FOSS) application for tracking expenses and income
on Android, iOS and the web. This privacy policy explains what data the application handles and how.

## Summary

- Purseleaf does not require an account or sign-in.
- Purseleaf does not contain analytics, advertising or crash-reporting trackers.
- Everything you record is stored on your device.
- The application does not send your data to the developer or to anyone else.

## Data we process

Purseleaf stores the entries you add in a local database inside the application's private storage (or your
browser's storage, in the web version). For each entry it keeps:

- the title, category and note you give it
- the amount and currency
- whether you spent or received it
- its date

It also keeps your recurring entries, your categories with their monthly limits and your settings,
such as the theme and your currency. If you set a PIN, only salted hashes of the PIN and
its recovery code are stored, not the PIN or code themselves. We cannot recover them for you.

This information can be sensitive because it describes your finances. The database is not encrypted
by the application, even if you set a PIN; it is protected by your device's application sandbox and storage encryption.

## Backups and exports

You can save your data to a `.backup` file, wherever you choose. If you give it a password, the file is
encrypted and only someone with the password can read it. We cannot recover the password for you.

A `.backup` file saved without a password and a CSV file are not encrypted and anyone who can open them
can read your data. If you save one to a cloud storage application, that service receives a readable copy.

The Android application is left out of Google's cloud backup. Your phone maker's own tool for moving to a new
phone may still copy it. On an iPhone or iPad, iCloud Backup may include the application's data if you have
turned it on; Apple handles that copy under its privacy policy.

## Permissions

Purseleaf does not ask for access to your contacts, location, camera, microphone or files. Backing up,
restoring and exporting use your system's own file picker, which gives the application only the file you
choose.

The Android application does not have the **Internet** permission, except in the version from GitHub described
below.

## Network connections

**Automatic updates** exist only in the Android version downloaded from GitHub and are off until you
turn them on. When they are on or when you tap **Check for updates**, the application asks GitHub for the
latest release and downloads it if it is newer. As with any website, GitHub can see your IP address.
The application sends nothing about you, your device or your entries.

**Source code** and **Report a problem** open GitHub in your browser when you tap them.

**In the web version**, your browser downloads the application from wherever it is hosted. The host may log
that request, but it never receives your entries. If the application shows
characters that its font does not include, such as Arabic, Chinese, emoji or a few currency symbols,
your browser downloads a matching font from Google Fonts. Google can then see your IP address. The
Android and iOS applications never do this.

## Data retention and deletion

- To delete an entry, tap it and then the bin icon. It is removed straight away.
- Uninstalling the application or clearing its storage in your phone's settings deletes all of its data
  from the device. For the web version, clear the site's data in your browser.

## Children

Purseleaf is a general-purpose budgeting tool. It does not collect any personal information from
anyone, including children.

## Financial disclaimer

Purseleaf adds up the figures you enter. It does not give financial advice, connect to your bank
or convert between currencies.

## Open source transparency

You can inspect the source code to verify how data is handled because Purseleaf is FOSS:

- Repository: https://github.com/ASPTechInc/Purseleaf

## Changes to this policy

This policy may be updated over time to reflect application changes. The latest version is always kept in
the official repository.

## Contact

For privacy questions or concerns, open an issue at
https://github.com/ASPTechInc/Purseleaf/issues (please do not include your personal data in it).
