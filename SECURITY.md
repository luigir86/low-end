# Security policy

Low End has no server, no accounts and, in the Android app, no internet permission: it stores only your settings and your own recordings, on your phone. So the room for security problems is small, but not zero. Examples of what matters:

- a `lowend://action/...` link (see [docs/llm.md](docs/llm.md)) that does more than press the app's own buttons, such as reading files or the microphone;
- a track or file opened in the Player that crashes the app or makes it read other files;
- a recording, or a file shared with "Open with Low End", that another app can read when it should not;
- the web app ([docs/web.md](docs/web.md)) loading or sending anything it should not.

## Supported versions

Only the latest version is fixed: the one on Google Play and the web app at https://luigir86.github.io/low-end/. Older builds are not patched; update instead.

## Reporting a vulnerability

Please do not open a public issue for a security problem. Use **[Report a vulnerability](https://github.com/luigir86/low-end/security/advisories/new)** on the repository's *Security* tab, which only the maintainer can read. Say what you found, on which version and phone or browser, and how to reproduce it.

Low End is kept by one person in spare time: expect a first answer within two weeks. If the problem is confirmed, the fix goes into the next release, and you are credited in the advisory unless you prefer not to be.

Problems in a library the app uses (listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)) are best reported to that library too. CodeQL checks the app's own code on every pull request.
