# Huawei compatibility

The Android app keeps its core Quran features working on Huawei devices,
including devices without Google Mobile Services (GMS):

- Quran data, search, Mushaf pages, tafsir, azkar, and local settings work offline.
- Scheduled reminders use `flutter_local_notifications`, not FCM.
- Email/password Firebase Auth and Firestore sync are the supported cloud path.
- Google Sign-In and Firebase Cloud Messaging are not assumed to exist on a
  Huawei device without GMS.

## Full Huawei cloud support

For Huawei-only services, create an AppGallery Connect app and add its
`agconnect-services.json` under `android/app/`. Add HMS Push Kit only if remote
push notifications are required. Local scheduled notifications should remain
the fallback when HMS Push is unavailable.

The Android application id must remain:

`com.abdullahkhaled.quranapp`

Do not remove `google-services.json`: devices with GMS use Firebase normally,
while Huawei devices use the no-GMS fallback path.
