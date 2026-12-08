# Noorify

Noorify is a Flutter app for Quran recitations and halal vocal audio. It includes
reciter and playlist browsing, background playback, offline listening, likes,
custom playlists, and local listening history.

## Features

- Resume the last queue at its saved playback position after reopening the app.
- Mark tracks complete when playback reaches the end.
- A looping, animated cosmic visualizer while audio is playing (drawn in-app;
  no video file or network stream is used).
- Firebase email/password accounts with an email verification link, plus Google
  sign-in. Accounts stay optional; guest listening remains available.
- Android subscription downloads through Google Play Billing or one download
  per completed rewarded ad. iOS StoreKit and AdMob IDs are supported in code
  but still need their own store/ad configuration.
- Attributed, licensed portraits for Yasser Al-Dosari and Abdul Rahman
  Al-Sudais. Reciters without a sourced, properly licensed portrait use a
  neutral person icon instead of an unrelated stock photo.
- Noor AI was removed from navigation and the app.

## Run and test

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

To build a debug Android APK:

```powershell
flutter build apk --debug
```

## Firebase setup

Create a Firebase project, enable **Email/Password** and **Google** sign-in in
Firebase Authentication, and add an Android app with package ID
`com.noorify.app.quran_app`. Add the Android SHA-1/SHA-256 fingerprints required
by Google sign-in. Firebase configuration values are public client identifiers,
not private server credentials. Supply them when running/building:

```powershell
flutter run `
  --dart-define=FIREBASE_API_KEY=your-public-api-key `
  --dart-define=FIREBASE_PROJECT_ID=your-project-id `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id `
  --dart-define=FIREBASE_ANDROID_APP_ID=your-android-app-id `
  --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-oauth-client-id
```

For web, provide `FIREBASE_WEB_APP_ID` and `FIREBASE_AUTH_DOMAIN`. For a future
iOS launch, provide `FIREBASE_IOS_APP_ID` and `GOOGLE_IOS_CLIENT_ID`, and finish
the iOS Firebase/URL-scheme setup. Firebase's built-in email verification
sends a link, not a numeric code; the app asks the user to return and confirm
that the link was opened.

## Google Play Billing and AdMob setup

1. Create a monthly subscription with product ID `noorify_plus_monthly` in Play
   Console, then add testers and publish it to an internal testing track.
2. The Android manifest currently uses Google's **test app ID**. Replace it for
   production with your AdMob app ID using
   `-PadmobAppId=ca-app-pub-...~...` when building.
3. The app uses Google's test rewarded-ad unit by default. Configure your
   production rewarded-ad unit with
   `--dart-define=ADMOB_ANDROID_REWARDED_ID=ca-app-pub-.../...`.
4. Configure the equivalent App Store subscription and iOS AdMob app/ad IDs
   before an iOS release.

Real store purchases and ads cannot be exercised by ordinary widget tests;
test them on a device with Play internal testing and AdMob test ads. Before a
production release, add server-side receipt/subscription validation and
AdMob's production IDs. Never ship private service credentials in the app.

## Portrait attribution

`assets/images/yasser_al_dosari.jpg` is **“Yasser Al-Dosari.jpg”** by
[MAL MALDIVE](https://commons.wikimedia.org/wiki/User:MAL_MALDIVE), from
[Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Yasser_Al-Dosari.jpg),
licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). It is shown
cropped to fit the reciter avatar.

`assets/images/abdul_rahman_al_sudais.png` is **“Abdul Rahman Al-Sudais -
Cropped.png”** by [Avraham](https://commons.wikimedia.org/wiki/User:Avraham),
from [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Abdul_Rahman_Al-Sudais_-_Cropped.png),
licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The other
reciter cards use neutral placeholders until authentic, licensed portraits are
sourced.
