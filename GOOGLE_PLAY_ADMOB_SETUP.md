# Connecting Noorify to Google AdMob & Google Play Store

This guide is tailored for your account (`yassineboujnah567@gmail.com`) and the project package ID **`com.noorify.app.quran_app`**.

---

## Part 1 — Connect Your Real Google AdMob IDs (Ads)

You already created your AdMob account. To switch from Google's official test ads to your real AdMob IDs:

1. Open [Google AdMob](https://admob.google.com) signed in as `yassineboujnah567@gmail.com`.
2. Go to **Apps → Add App** → **Android** → **No, not listed on a supported app store yet** (you can link Play Store later once published) → Name: **Noorify**.
3. Copy your **App ID** (`ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`).
4. Inside **Ad units → Add ad unit**, create two ad units:
   - **Interstitial** (shown after 1 long track or 3 short tracks for free users): copy its Unit ID (`ca-app-pub-XXXXXXXXXXXXXXXX/1111111111`).
   - **Rewarded** (optional free single-track download unlock): copy its Unit ID (`ca-app-pub-XXXXXXXXXXXXXXXX/2222222222`).

### Where to Paste Your AdMob IDs
1. Open [android/gradle.properties](android/gradle.properties), uncomment the last line, and paste your **App ID**:
   ```properties
   admobAppId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY
   ```
2. Open [lib/core/config/monetization_config.dart](lib/core/config/monetization_config.dart) and replace `_defaultAndroidInterstitialId` and `_defaultAndroidRewardedId` with your two Unit IDs (or pass them at build time using `--dart-define`):
   ```powershell
   flutter build appbundle --release `
     -PadmobAppId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY `
     --dart-define=ADMOB_ANDROID_INTERSTITIAL_ID=ca-app-pub-XXXXXXXXXXXXXXXX/1111111111 `
     --dart-define=ADMOB_ANDROID_REWARDED_ID=ca-app-pub-XXXXXXXXXXXXXXXX/2222222222
   ```

> **Important:** While testing on your own phone during development, keep using test ads or register your phone as an AdMob test device so Google never flags self-clicks.

---

## Part 2 — Connect Google Play Console Billing (Subscriptions)

Google Play Billing (`in_app_purchase`) only works when:
- Your **$25 Google Play Console** registration is completed and identity-verified, AND
- Your signed app bundle (`.aab`) is uploaded to at least the **Internal Testing** track.

### Step-by-Step Checklist (Once the $25 Fee Is Paid)

1. **Create Your Upload Keystore (run once on your PC):**
   ```powershell
   keytool -genkey -v -keystore E:\my project\quran-app\android\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Then create **`android/key.properties`** (already gitignored in `android/.gitignore`):
   ```properties
   storePassword=YOUR_KEYSTORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=upload
   storeFile=../upload-keystore.jks
   ```

2. **Build Signed Release App Bundle (`.aab`):**
   ```powershell
   flutter build appbundle --release
   ```
   Output: `build\app\outputs\bundle\release\app-release.aab`

3. **Create the App & Subscriptions in Google Play Console:**
   - Open [Google Play Console](https://play.google.com/console) with `yassineboujnah567@gmail.com`.
   - Create app **Noorify** (`com.noorify.app.quran_app`).
   - Upload `app-release.aab` to **Testing → Internal testing** (required once before Play Billing products become active!).
   - Go to **Monetize with Play → Products → Subscriptions** and create two subscriptions with these exact Product IDs:
     - **`noorify_plus_monthly`** (Monthly base plan)
     - **`noorify_plus_yearly`** (Annual base plan)
   - Activate both base plans.

4. **Add Yourself as a License Tester (Free Test Purchases):**
   - In Play Console: **Setup → License testing**, add **`yassineboujnah567@gmail.com`** and add yourself to the **Internal testing** email list.
   - Open the Internal Testing opt-in link on your Android phone (`23090RA98G`) signed into `yassineboujnah567@gmail.com` in Google Play Store.
   - Inside **Noorify → Subscribe**, real Play Store prices and Google Play test-card purchases will work automatically!

5. **Before Public Production Launch:**
   - Configure Firebase Authentication and deploy the server-side Play
     subscription validator as described below.
   - Replace AdMob test IDs with the live App ID and ad-unit IDs from your
     AdMob account. Test ads do not generate revenue.

## Part 3 — Deploy Server-Side Play Purchase Verification

The Android client only unlocks a subscription after the Firebase callable
function confirms its status with the Google Play Developer API. The validator
also prevents one purchase token from being linked to multiple Noorify accounts.

1. Use a Firebase project on the **Blaze** plan and create its default
   **Cloud Firestore** database.
2. Enable **Google Play Android Developer API** for that project's Google Cloud
   project.
3. Add the Cloud Functions runtime service account in Play Console and grant
   **View financial data, orders, and cancellation survey responses** and
   **Manage orders and subscriptions** permissions.
4. From the project root, install dependencies, select your Firebase project,
   and deploy the function:
   ```powershell
   npm --prefix functions install
   firebase login
   firebase use --add
   firebase deploy --only functions:validateGooglePlaySubscription
   ```
5. Configure Firebase in the app and require users to sign in with a verified
   email or Google account before purchasing. The current server validation
   supports Google Play on Android only; do not enable iOS subscriptions until
   App Store server verification is implemented.

The function uses its Cloud runtime identity through Application Default
Credentials. Do not create a service-account key file or put one in the app.

---

## Part 4 — Connect Real Google Sign-In ("Choose an Account" + Profile Photo & Name)

To make **Continue with Google** open Google's real account chooser and import
the user's real Google profile photo (`photoUrl`), display name, and email:

1. Open [Google Cloud Credentials](https://console.cloud.google.com/apis/credentials) signed in as `yassineboujnah567@gmail.com` (use the same project as Firebase if you enable Firebase Auth).
2. Configure the **OAuth consent screen** (External, App name: **Noorify**, support email: `yassineboujnah567@gmail.com`).
3. Create an **Android** OAuth 2.0 Client ID with:
   - **Package name:** `com.noorify.app.quran_app`
   - **Debug SHA-1:** `E8:F0:CD:50:76:26:49:21:6E:40:A9:1C:51:D2:01:DD:9E:7B:7F:43`
   - **Debug SHA-256:** `EB:D6:9D:BC:F9:10:B7:19:CF:E8:98:A5:8F:CE:15:E6:D0:B9:16:C0:66:95:1A:25:D2:4C:61:FA:62:FD:0C:BC`
   - *(Also add your release/Play App Signing SHA-1 once you publish to Play Console.)*
4. Create a **Web application** OAuth 2.0 Client ID in the **same project** and copy its Client ID (`...apps.googleusercontent.com`).
5. Paste that Web Client ID into **`lib/core/config/auth_config.dart`** (`_defaultGoogleServerClientId`), or paste it directly inside the app's **Connect Google Sign-In** sheet, or pass it when building:
   ```powershell
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
   ```
   > **Note:** Google Sign-In profile import works even without Firebase configured; live Play Store purchases still require Firebase Authentication + `validateGooglePlaySubscription` (Part 3).
