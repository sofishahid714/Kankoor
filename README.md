# Kankor

Flutter Android app for Kankor exam practice. It builds as two separately
installable editions from the same Flutter codebase:

- **Kankor** (`free` flavor) gives mixed practice, drawing 3–5 questions from
  each subject without repeating a question in the session. The session ends
  when its questions run out or the learner loses all lives. It has no admin
  screen.
- **Kankor Pro** (`pro` flavor) lets learners choose a subject and includes the
  admin question-manager screen. Firebase admin claims are still required to
  write questions.

Both editions use a right-to-left layout with Dari selected as the default
question language. Existing English-only questions fall back to English; the
interface labels are not fully translated yet. The Android application IDs
are currently `com.example.kankor` and `com.example.kankor_pro`; set
publisher-owned IDs before publishing.

## Launcher icon

The supplied temporary icon is used by both editions. Its Android density
assets are `android/app/src/main/res/mipmap-*/ic_launcher.png`; replace these
files when the final logo is ready.

## Run on Android

The checked toolchain is Flutter 3.44.0 (Dart 3.12.0), JDK 21, Android SDK
platform 36, and Android build-tools 36.0.0. To install locally, set up Flutter
3.44.0 and Android Studio, accept the Android SDK licenses, and confirm the
Android section of `flutter doctor -v` is green. The checked Gradle wrapper,
Android Gradle Plugin, and Kotlin plugin versions are in
`android/gradle/wrapper/gradle-wrapper.properties` and
`android/settings.gradle.kts`.

For a reproducible container environment, open this folder in VS Code with
Dev Containers. Its digest-pinned image provides the Android toolchain and
Java CA certificates, then runs `flutter pub get`. Alternatively:

```sh
docker build -t kankor-dev .devcontainer
docker run --rm -it -v "$PWD":/app -w /app kankor-dev bash
```

The container prepares the SDKs but does not start an Android emulator. Connect
a device or start an Android Virtual Device, confirm it appears in `flutter
devices`, then use `flutter run --flavor free` or `flutter run --flavor pro`.
Flutter creates the machine-specific
`android/local.properties` automatically; it is intentionally ignored by Git.

## Download a release APK

Pushes to any branch trigger the **Android APK** workflow (subject to repository
Actions approval settings); manual runs are also supported. Successful builds
upload both APKs as the `kankor-android-apks` workflow artifact.
Open [the workflow runs](https://github.com/sofishahid714/Kankoor/actions/workflows/android-apk.yml),
select a successful run, and download the artifact. You can also build locally:

```sh
flutter build apk --flavor free --release
flutter build apk --flavor pro --release
```

The APKs are written to `build/app/outputs/flutter-apk/app-free-release.apk`
and `build/app/outputs/flutter-apk/app-pro-release.apk`. The workflow artifacts
are debug-signed APKs for testing, not Play Store releases.

## Connect Firebase

1. Create a Firebase project, enable Email/Password under Authentication, and
   create a Cloud Firestore database.
2. Deploy the included rules with the Firebase CLI:

   ```sh
   firebase use --add
   firebase deploy --only firestore:rules
   ```

3. Run with the project's Web API key and project ID:

   ```sh
   flutter run \
     --dart-define=FIREBASE_API_KEY=your_web_api_key \
     --dart-define=FIREBASE_PROJECT_ID=your_project_id
   ```

The app uses Firebase Auth and Firestore REST APIs, so it adds no Flutter
packages. Sign-in tokens stay in memory and users sign in again after restarting
the app. Question writes require an `admin: true` custom claim; grant it only
from a trusted Firebase Admin SDK environment, never from the app. Firestore
rules are in `firestore.rules`.

Firebase credentials are optional for local practice. Firebase CLI is needed
only to deploy Firestore rules; the app receives its Web API key and project ID
through `FIREBASE_API_KEY` and `FIREBASE_PROJECT_ID` Dart defines.

Quiz scores are submitted by the app, so client-side scores are not tamper-proof.
Use trusted server-side score validation before relying on rankings for prizes
or other consequential decisions.

## Multilingual questions

Question records keep English as the base text and can include `fa` (Persian),
`ps` (Pashto), and `prs` (Dari) translations for the topic, prompt, four
options, and explanation. Learners choose a question language before each
quiz; a question without that translation falls back to English. Admins can
edit each translation from the question editor. The surrounding app interface
is currently English.

## Back up questions to Google Drive

The Profile screen can manually save the current question bank to the app's private
Google Drive `appDataFolder`. The backup includes question text, answers,
correct-answer indexes, explanations, subjects, and a format version; it does
not include account details or quiz scores. When Firebase is configured, the
backup reads the current question bank from Firestore; otherwise it exports
the app's local question data. The app asks for confirmation before starting
Google sign-in and requests Drive access only when a user starts a backup. It
cannot browse other Drive files. Android runtime storage permissions are not
required.

To enable backups:

1. In Google Cloud Console, enable the Google Drive API and configure the OAuth
   consent screen for your app.
2. Create an Android OAuth client for package `com.example.kankor_pro`, adding
   the SHA-1 signing fingerprints for each build you distribute.
3. Create a Web application OAuth client and pass its client ID (not a client
   secret) to the app as `GOOGLE_SERVER_CLIENT_ID`:

   ```sh
   flutter run \
     --dart-define=FIREBASE_API_KEY=your_web_api_key \
     --dart-define=FIREBASE_PROJECT_ID=your_project_id \
     --dart-define=GOOGLE_SERVER_CLIENT_ID=your_web_oauth_client_id
   ```

The OAuth consent screen must permit the
`https://www.googleapis.com/auth/drive.appdata` scope. The app updates one
backup file in that private folder each time; it does not create multiple
versions, sync automatically, or restore data. This hidden folder is not
visible to the separate Krypto Kankor app, which currently downloads encrypted
`.enc` question chunks from a visible Drive folder. Sharing question data
between the apps therefore needs a compatible encrypted-pack export and a
visible shared folder; the two apps do not currently synchronize directly or
continuously.

### Krypto Kankor connection requirements

The `shahid521/kankorlast` app does not expose an HTTP API. Its existing
integration is a read-only Google Drive downloader for AES-256-GCM encrypted
`.enc` chunks. To connect it to Kankor Pro, the publisher must generate chunks
in the exact KRY1 format expected by Krypto Kankor and place them in a visible
Drive folder the Krypto app can read. The apps also need compatible Google
OAuth configuration and a configured folder ID; an optional kill-switch file
ID is needed only if that feature is used. Kankor Pro currently has neither
the KRY1 pack exporter nor the shared-folder sync configured.

The Krypto Kankor deployment notes warn that a previously committed packing
key was compromised. Rotate that key before sharing packs; never send keys or
tokens in chat or commit them to Git. `KANKOR_PACK_KEY_B64` is currently a
build-time value in the Krypto app and can be extracted from a distributed
client, so it is not suitable for protecting secret question content.

## Run checks without a local Dart SDK

With Docker installed, build the pinned toolchain image once, then use it for
checks:

```sh
docker build -t kankor-dev .devcontainer
docker run --rm -v "$PWD":/app -w /app kankor-dev \
  sh -lc 'flutter pub get && flutter analyze && flutter test'
```
