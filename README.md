# Nora Saber

A small offline notes app for Android, and the page that serves it.

- The page (`index.html`) is the whole download site: the name, one line, the button.
- The app is `download/nora-saber.apk`, version 1.0, package `com.mustafasaber.notes`,
  Android 6.0 and up. It asks for no permissions at all, so it has no way to reach
  the network; the notes live in the app's private storage on the phone.
- `source/` holds the app's source and `build.sh`, which builds the APK with the
  Android SDK build-tools and no Gradle. See `source/README` notes inside `build.sh`.

Notes are kept on the device only: no account, no server, no backup.
