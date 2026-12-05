# LifeFlow – Entertainment and Lifestyle

An Android Flutter app with seven screens. Open the Dashboard to reach Daily Planner, Habit Tracker, Entertainment Planner, Lifestyle Expense Tracker, Personal Goals and Calendar.

## Connect the coursework Firebase project

1. Register the Android app `com.kishalan.lifeflow` in the existing LifeFlow Firebase project. Download its Android client configuration into `android/app/google-services.json`.
2. In Firebase Authentication, enable the Anonymous sign-in provider. The app signs in silently on the first online launch and reuses that identity on later launches. Keep the app installed to retain the same anonymous identity.
3. Review `firestore.rules` and publish those rules in the LifeFlow project's Firestore Rules tab. Each user can access only their own five collections under `users/{uid}`. No collection needs to be created by hand.
4. With Flutter and the Android SDK available, run `flutter pub get`, then `flutter run` from this folder. The phone needs internet on the first launch.

## Code structure

- `lib/models` contains record fields, date helpers and input validation.
- `lib/screens` contains the Dashboard, five feature lists, Calendar and the Add/Edit form. The five feature lists share a screen layout.
- `lib/viewmodels` contains the ChangeNotifier that provides data to screens.
- `lib/services` contains Firestore reads and writes.
- `lib/widgets` contains the reusable Goal Progress Card.

## Verify the app

Run `flutter analyze` and `flutter test`. The tests use an in-memory service to check validation, form submission, calendar data, spending and habit and goal progress.

For the live offline test, open the app online first. Switch off the device connection, add an activity, complete a saved habit and record an expense. Edit or delete a saved activity and expense. Reopen the app offline to check the local records. Reconnect and check the resulting documents in the Firebase console. Firestore handles synchronisation in the background.

Run `flutter test integration_test/firestore_offline_test.dart -d DEVICE_ID` to exercise offline changes on Android using the configured Firebase project. This test creates its own records and removes them at the end.

To build the signed Android release APK in this checkout, run `flutter build apk --release`. Keep a private backup of `android/lifeflow-release.p12` and `android/key.properties` for future updates. Git excludes both signing files.
