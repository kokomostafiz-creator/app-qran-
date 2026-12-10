# Firebase setup

The app is designed to remain usable without an account. Firebase is only
used after the user signs in, for the profile and reading-state sync.

## Create the project

1. Create a project in Firebase Console.
2. Add an Android app with application id:

   `com.abdullahkhaled.quranapp`

3. Download `google-services.json` into `android/app/`.
4. Enable Email/Password in Authentication.
5. Create a Firestore database.
6. Deploy [`firestore.rules`](../firestore.rules).

From the project root, deployment can be performed with:

```bash
firebase login
firebase deploy --only firestore:rules
```

The current code initializes Firebase defensively. Until the native Firebase
configuration is added, the app continues to start and work with local data.
