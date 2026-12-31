# Sakinah (سَكِينَة)

Sakinah is a Flutter app for Quran recitations (10 famous reciters, 1,140 Surahs) and curated Halal vocal audio. It includes reciter and playlist browsing, HD ambient backdrops, background lock-screen playback, offline downloads, likes, custom playlists, Google Sign-In sync, and Sakinah Plus subscriptions.

## Download for Android

- **Branded Download Page:** [Download Sakinah for Android](https://sakinah-download.vercel.app) *(also mirrored at [GitHub Pages](https://yasineboujnah.github.io/quran-halalmusic-play-app/))*
- **Direct Latest APK:** [Download `Sakinah-Android.apk`](https://github.com/YasineBoujnah/quran-halalmusic-play-app/releases/latest/download/Sakinah-Android.apk)
- **All Releases:** [GitHub Releases](https://github.com/YasineBoujnah/quran-halalmusic-play-app/releases)

Releases are built and published automatically by [`.github/workflows/android-release.yml`](.github/workflows/android-release.yml) whenever a version tag (`v*`) is pushed or triggered manually via **Actions → Build & Release Android APK**.

## Features

- Resume the last queue at its saved playback position after reopening the app.
- Mark tracks complete when playback reaches the end.
- A looping, animated cosmic visualizer while audio is playing (drawn in-app;
  no video file or network stream is used).
- Firebase email/password accounts with an email verification link, plus Google
  sign-in. Accounts stay optional; guest listening remains available.
- Android subscriptions through Google Play Billing, verified by a Firebase
  callable function, or one download per completed rewarded ad. iOS purchase
  validation is not enabled yet.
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
   Console, and optionally `noorify_plus_yearly`; add testers and publish the
   products to an internal testing track.
2. The Android manifest currently uses Google's **test app ID**. Replace it for
   production with your AdMob app ID using
   `-PadmobAppId=ca-app-pub-...~...` when building.
3. The app uses Google's test rewarded-ad unit by default. Configure your
   production rewarded-ad unit with
   `--dart-define=ADMOB_ANDROID_REWARDED_ID=ca-app-pub-.../...`.
4. Configure the equivalent App Store subscription and iOS AdMob app/ad IDs
   before an iOS release. iOS subscription verification is not implemented, so
   do not enable iOS purchases yet.

The app uses Google's test ad IDs by default. Test ads do not generate earnings;
replace them with your own production IDs only after your AdMob app and ad units
are ready. Google sends eligible AdMob earnings to the payment method configured
in the AdMob payments profile after the account reaches its displayed payout
threshold.

## Server-side subscription verification (Android)

The app does not grant store-based Plus access based only on a purchase token.
It sends the token to the Firebase callable function, which checks the
subscription with the Google Play Developer API. The function stores only a
SHA-256 hash of each verified purchase token to prevent linking one purchase to
multiple Noorify accounts; the raw token is not stored.

Before deploying the function:

1. Use a Firebase project on the Blaze plan, create its default Cloud Firestore
   database, and configure Firebase Authentication for Noorify.
2. Enable the **Google Play Android Developer API** in the project's Google
   Cloud console.
3. Add the Cloud Functions runtime service account in Play Console and grant
   **View financial data, orders, and cancellation survey responses** and
   **Manage orders and subscriptions** permissions.
4. Configure and activate the Play subscription products and upload an app
   bundle to an internal testing track.
5. From the project root, install the Functions dependencies and deploy:

   ```powershell
   npm --prefix functions install
   firebase login
   firebase use --add
   firebase deploy --only functions:validateGooglePlaySubscription
   ```

Purchasing requires a verified Firebase email account or Google sign-in.
Server-side subscription verification currently supports Google Play on
Android only. iOS purchase validation must be implemented before enabling iOS
subscriptions. Never put service-account credentials or private keys in the
Flutter app.

Real store purchases and production ads require device testing with Play
internal testing and AdMob test ads; ordinary widget tests cannot verify live
transactions or payouts.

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
