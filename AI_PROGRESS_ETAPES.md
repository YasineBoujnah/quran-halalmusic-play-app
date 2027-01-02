# Session Progress & Handoff Tracker (`AI_PROGRESS_ETAPES.md`)

> **Purpose:** This file documents each completed and planned *étape* (step) for **Noorify (Quran & Halal Audio)**. Read it to understand the architecture, implemented features, tested commands, provider setup still required, and where to continue.
>
> **Rule:** Update this file immediately upon completing each étape.

---

## Project Snapshot
- **Project Name:** `quran_app` (Display Name: **Sakinah** — Quran & Halal Audio; Android package `com.noorify.app.quran_app` preserved for OAuth, AdMob & Play Billing)
- **Workspace:** `E:\Projects\quran-app`
- **Framework / SDK:** Flutter `3.47.5` (stable) / Dart `3.13.4`
- **Target Platforms:** Cross-platform Flutter (Android, iOS, Windows Desktop, Web)
- **Core Concept:**
  - Spotify-inspired dark luxury Islamic audio streaming experience (deep obsidian surfaces, emerald green `#1DB954` / `#10B981` + warm gold `#D4AF37` accents).
  - Main home screen lets users seamlessly browse & pick **Quran Playlists / Famous Reciters** (Yasser Al-Dosari, Mishary Alafasy, Abdul Rahman Al-Sudais, Maher Al-Muaiqly, Saad Al-Ghamdi, Abdul Basit, etc.) OR **Halal Music / Nasheeds** (vocal-only & duff percussion nasheeds, calming Islamic ambient, morning/evening dhikr vibes).
  - Full audio player (mini-player bar + Spotify-style full-screen Now Playing view with play/pause, seek bar, next/prev, shuffle, repeat, playback speed, sleep timer, and Surah/artist metadata).
  - Optional Firebase email/password authentication with verified email links and Google sign-in.
  - Local playback recovery, rewarded-ad downloads, and a store subscription path.

---

## Étapes (Step-by-Step Progress)

### [x] Étape 1 — Project Initialization & Progress Handoff File
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Inspected local Flutter SDK (`3.47.5`) and Dart (`3.13.4`), plus connected targets (`Windows desktop`, `Chrome web`).
  - Scaffolded Flutter project using `flutter create . --project-name quran_app --org com.noorify.app`.
  - Created `AI_PROGRESS_ETAPES.md` as the persistent cross-session AI handoff log.
- **Files Created/Updated:**
  - Scaffolded standard Flutter project files (`pubspec.yaml`, `lib/main.dart`, `android/`, `ios/`, `windows/`, `web/`, `test/`).
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 2 — Verify Audio APIs & Core Dependencies
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Verified `https://www.mp3quran.net/api/v3/reciters?language=en` (244 reciters) and confirmed direct HTTP `200 OK` (`audio/mpeg`, range + CORS enabled) MP3 streaming for **Yasser Al-Dosari** (`https://cdn.mp3quran.net/audio/yasser-dosari/r1/001.mp3`), **Mishary Alafasy** (`https://cdn.mp3quran.net/audio/mishary-alafasy/r1/`), **Abdulrahman Al-Sudais**, **Maher Al-Muaiqly**, **Saad Al-Ghamdi**, **Mansour Al-Salmi**, **Nasser Al-Qatami**, **Mahmoud Khalil Al-Hussary**, **Abdulbasit Abdulsamad**, and **Saud Al-Shuraim**.
  - Fetched complete 114-Surah metadata from `https://api.alquran.cloud/v1/surah` and saved UTF-8 JSON to `assets/data/surahs.json` (19,276 bytes), registered in `pubspec.yaml`.
  - Verified live HTTP `200 OK` (`audio/mpeg`, CORS `*`) Archive.org MP3 streams for vocal-only & duff Halal Nasheeds (Maher Zain Vocal-Only tracks, Mishary Alafasy nasheeds, Mishary Al-Aradah *Ya Rajai* / *Farshy Al-Turab*, Ahmed Bukhatir *Sejadt*, Muhammad Al-Muqit, and *Asma Ul Husna*).
  - Installed `provider ^6.1.5+1`, `audioplayers ^6.8.1`, `http ^1.6.0`, and `shared_preferences ^2.5.6`.
- **Files Created/Updated:**
  - `pubspec.yaml`
  - `pubspec.lock`
  - `assets/data/surahs.json`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 3 — Core Architecture: Theme, Models, Catalog & Audio Engine
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Created Spotify-inspired dark luxury theme (`AppTheme`) with obsidian surfaces (`#0A0F0D`), emerald primary (`#1DB954`), and warm gold (`#D4AF37`).
  - Built core domain models (`AudioKind`, `SurahInfo`, `Reciter`, `AudioTrack`, `AudioPlaylist`, `UserCustomPlaylist`, `AiRecommendationResult`).
  - Created `QuranCatalog` loading all 114 Surahs from `assets/data/surahs.json`, pre-configured with 10 top reciters (**Yasser Al-Dosari**, **Mishary Alafasy**, **Abdul Rahman Al-Sudais**, **Maher Al-Muaiqly**, **Saad Al-Ghamdi**, **Mansour Al-Salmi**, **Nasser Al-Qatami**, **Al-Husary**, **Abdul Basit**, **Saud Al-Shuraim**), curated Quran playlists, plus on-demand `fetchAdditionalReciters()` against MP3Quran v3 API.
  - Created `HalalMusicCatalog` with 16 verified HTTP `200 OK` vocal-only & duff Halal Nasheeds and 4 curated Halal Music playlists.
  - Built `StorageService` (SharedPreferences persistence for likes, recently played, custom playlists), `AudioPlayerService` (testable `AudioBackend` abstraction + queue, shuffle, repeat, playback speed, sleep timer), `NoorAiService` (smart mood/reciter/topic AI recommender), and `CatalogProvider`.
- **Files Created/Updated:**
  - `lib/core/theme/app_theme.dart`
  - `lib/models/audio_models.dart`
  - `lib/data/quran_catalog.dart`
  - `lib/data/halal_music_catalog.dart`
  - `lib/services/storage_service.dart`
  - `lib/services/audio_player_service.dart`
  - `lib/services/noor_ai_service.dart`
  - `lib/services/catalog_provider.dart`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 4 — Main Page (Spotify-Style Home), Category Picker & Playlist Views
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Created `ArtworkTile` (geometric Islamic gradient covers with optional Arabic calligraphy and active playing equalizer overlay).
  - Created `TrackTile` & `showAddToPlaylistDialog` (Spotify-style track rows with `QURAN`/`VOCAL` tags, live emerald highlight, like toggle, add-to-queue, and save-to-custom-playlist sheet).
  - Created `HomeScreen` featuring the **Holy Quran vs. Halal Music** dual path selector cards, quick filter pills (`All`, `Holy Quran`, `Halal Music & Nasheeds`, `AI Mood Mix`), Jump Back In 2-column grid, Famous Quran Reciters horizontal carousel (led by Yasser Al-Dosari, with on-demand MP3Quran API loader), Curated Quran Playlists, Halal Music & Nasheed Playlists, Noor AI CTA banner, and Recently Played strip.
  - Created `PlaylistDetailScreen` with collapsing gradient header, Play All / Shuffle buttons, and live track filter search for 114-Surah reciters.
- **Files Created/Updated:**
  - `lib/widgets/artwork_tile.dart`
  - `lib/widgets/track_tile.dart`
  - `lib/screens/home_screen.dart`
  - `lib/screens/playlist_detail_screen.dart`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 5 — Full-Screen Now Playing Player & Audio Controls
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Created `MiniPlayer` docked above the bottom navigation bar with dynamic accent gradient, live buffering/error indicators, hairline progress bar, Like toggle, and Play/Pause button.
  - Created `FullPlayerScreen` modal with animated equalizer visualizer, interactive scrubber seek bar, shuffle, repeat (`off`/`all`/`one`), playback speed sheet (`0.75x`–`1.5x`), sleep timer sheet (`10m`–`60m` or end of track), queue sheet, and add-to-playlist action.
- **Files Created/Updated:**
  - `lib/widgets/mini_player.dart`
  - `lib/screens/full_player_screen.dart`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 6 — Noor AI (Smart Mood & Topic Recommender), Search & Library
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Built `NoorAiScreen` with natural-language prompt bar, spiritual mood chips, curated AI Mix card with spiritual reflection note, 1-tap Play AI Mix, and refinement chips.
  - Built `SearchScreen` with instant search across 114 Surahs, reciters, and Halal Nasheeds, preferred reciter selector pill, and colorful Browse Playlists grid.
  - Built `LibraryScreen` with Liked Surahs & Nasheeds, Recently Played history, and custom playlist creation/deletion persisted via `SharedPreferences`.
  - Updated `main.dart` with `NoorifyApp` (`MultiProvider`) and `MainShell` (4 tabs + docked `MiniPlayer`).
- **Files Created/Updated:**
  - `lib/screens/noor_ai_screen.dart`
  - `lib/screens/search_screen.dart`
  - `lib/screens/library_screen.dart`
  - `lib/main.dart`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 7 — Quality Verification, Tests & Build Check
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Renamed `RepeatMode` to `PlayerRepeatMode` to avoid Flutter 3.47 `material.dart` name collision and cleaned all lint hints.
  - Ran `flutter analyze`: **No issues found! (0 errors, 0 warnings, 0 infos)**.
  - Created unit & widget test suites with `FakeAudioBackend` abstraction so tests run fast without platform audio channels:
    - `test/audio_player_service_test.dart` (2 tests: playback, queue navigation, pause/resume, repeat cycle, speed, error + retry recovery).
    - `test/noor_ai_service_test.dart` (3 tests: Yasser Al-Dosari matching, Halal-only filter, Quran-only filter).
    - `test/widget_test.dart` (full app smoke test: Home Quran/Halal Music chooser, Yasser Al-Dosari playlist navigation, playback into `MiniPlayer`, `FullPlayerScreen`, Halal Music filter, Search, Noor AI, and Library tabs).
  - Ran `flutter test`: **All 6 tests passed!**
  - Ran `flutter build web`: **Built `build\web` cleanly (Wasm dry run succeeded).**
- **Files Created/Updated:**
  - `lib/services/audio_player_service.dart`
  - `lib/screens/full_player_screen.dart`
  - `lib/data/quran_catalog.dart`
  - `lib/services/storage_service.dart`
  - `test/audio_player_service_test.dart`
  - `test/noor_ai_service_test.dart`
  - `test/widget_test.dart`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 8 — Android Cross-Drive Build Fix & Permissions
- **Status:** Completed
- **Date:** 2026-12-08
- **Context:** Running `flutter run` on Android device (`23090RA98G`) hit a Windows cross-drive Kotlin incremental cache exception (`this and base files have different roots: C:\...\Pub\Cache\... and E:\my project\quran-app\android`) while compiling `audioplayers_android` and `shared_preferences_android`.
- **Actions Done:**
  - Added `kotlin.incremental=false` in `android/gradle.properties` to avoid cross-drive relative-path cache issues on Windows.
  - Added `INTERNET` and `WAKE_LOCK` permissions and updated app label to `Noorify` in `android/app/src/main/AndroidManifest.xml`.
  - Verified `flutter build apk --debug` succeeded cleanly (`build\app\outputs\flutter-apk\app-debug.apk`, 156,582,450 bytes).
- **Files Created/Updated:**
  - `android/gradle.properties`
  - `android/app/src/main/AndroidManifest.xml`
  - `AI_PROGRESS_ETAPES.md`

---

### [x] Étape 9 — Offline Downloads & Audio Caching (`dio` + `path_provider`)
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Added `dio ^5.11.1` and `path_provider ^2.1.6`.
  - Built `DownloadService` saving MP3 tracks into `noorify_audio/` inside app documents directory with real-time progress, cancellation, deletion, and `SharedPreferences` metadata persistence.
  - Extended `AudioBackend` (`playFile` using `DeviceFileSource`) and updated `AudioPlayerService` so downloaded Surahs and Nasheeds automatically play offline (`playingOfflineFile` indicator in Mini-Player & Full-Screen Player).
  - Added per-track download buttons in `TrackTile`, batch "Download first 5" button in `PlaylistDetailScreen`, offline button in `FullPlayerScreen`, and a `Downloaded Audio (Offline)` collection in `LibraryScreen`.
- **Files Created/Updated:**
  - `pubspec.yaml`
  - `lib/services/download_service.dart`
  - `lib/services/audio_player_service.dart`
  - `lib/widgets/track_tile.dart`
  - `lib/widgets/mini_player.dart`
  - `lib/screens/playlist_detail_screen.dart`
  - `lib/screens/full_player_screen.dart`
  - `lib/screens/library_screen.dart`

---

### [x] Étape 10 — Background Media Controls & Lock Screen (`audio_service`)
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Added `audio_service ^0.18.19`.
  - Built `NoorifyAudioHandler` (`BaseAudioHandler with SeekHandler`) bridging OS play, pause, stop, seek, skip next/previous, playback speed, and media notification metadata.
  - Updated `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt` to extend `AudioServiceActivity`.
  - Configured `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `AudioService`, and `MediaButtonReceiver` in `android/app/src/main/AndroidManifest.xml`, plus `UIBackgroundModes` (`audio`) in `ios/Runner/Info.plist`.
  - Guarded initialization safely in `AudioPlayerService.initBackgroundControls()` so Android/iOS get lock-screen controls while Desktop/Web/Widget tests fall back smoothly without errors.
- **Files Created/Updated:**
  - `lib/services/background_audio_handler.dart`
  - `lib/services/audio_player_service.dart`
  - `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt`
  - `android/app/src/main/AndroidManifest.xml`
  - `ios/Runner/Info.plist`

---

### [x] Étape 11 — Islamic Logo, Reciter Covers & Halal Music Artwork
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Generated custom Islamic app logo (`noorify_logo.jpg`) and 5 cohesive Spotify-style editorial covers (`quran_cover.jpg`, `halal_music_cover.jpg`, `reciter_madinah.jpg`, `reciter_classical.jpg`, `nasheed_peace.jpg`) stored in `assets/images/` and registered in `pubspec.yaml`.
  - Generated launcher icon PNGs from the Islamic logo for Android (`android/app/src/main/res/mipmap-*/ic_launcher.png`) and Web (`web/icons/Icon-192.png`, `web/icons/Icon-512.png`, `web/favicon.png`).
  - Added `imageAsset` across `Reciter`, `AudioTrack`, `AudioPlaylist`, `QuranCatalog`, `HalalMusicCatalog`, `CatalogProvider`, and `NoorAiService`, and updated `ArtworkTile`, `HomeScreen`, `PlaylistDetailScreen`, `MiniPlayer`, and `FullPlayerScreen` to display photographic covers with readability scrims.
- **Files Created/Updated:**
  - `assets/images/*.jpg`
  - `android/app/src/main/res/mipmap-*/ic_launcher.png`
  - `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, `web/favicon.png`
  - `lib/models/audio_models.dart`, `lib/data/quran_catalog.dart`, `lib/data/halal_music_catalog.dart`
  - `lib/services/catalog_provider.dart`, `lib/services/noor_ai_service.dart`
  - `lib/widgets/artwork_tile.dart`, `lib/screens/home_screen.dart`

---

### [x] Étape 12 — Optional User Accounts & Cloud Sync (Completed Roadmap Étape 13)
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Built `AuthSyncService` and `UserAccount` model supporting optional Sign-In / Sign-Out / Guest Mode, portable Base64 `NOORIFY-SYNC:...` cross-device backup & restore codes, and optional HTTP REST PUT sync (ready for Firebase Realtime DB / Supabase / custom JSON endpoint).
  - Added `StorageService.mergeRemoteSnapshot(...)` to merge liked tracks, custom playlists, and recent history cleanly without duplicates.
  - Built `AccountSyncScreen` accessible from both `HomeScreen` top bar and `LibraryScreen`, and wired `DownloadService` + `AuthSyncService` into `NoorifyApp` in `lib/main.dart`.
  - Verified with `flutter analyze` (0 issues), `flutter test` (9/9 passing including `test/auth_sync_service_test.dart` & offline playback tests), and `flutter build apk --debug`.
- **Files Created/Updated:**
  - `lib/services/auth_sync_service.dart`
  - `lib/services/storage_service.dart`
  - `lib/screens/account_sync_screen.dart`
  - `lib/main.dart`
  - `test/audio_player_service_test.dart`
  - `test/auth_sync_service_test.dart`
  - `test/widget_test.dart`
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 13 — Resume Playback & Track Completion
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Persisted the current queue, track index, and exact playback position; restore the last selection paused on app startup and resume it at the saved position.
  - Persisted completed track IDs when the audio completion event fires and show a completion check in track rows.
  - Added a Home `Continue listening` action and included playback/completion state in sync snapshots.
- **Verification:** Added service tests for exact-position restoration and completion state.

### [x] Étape 14 — Remove Noor AI & Add Ambient Player Visual
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Removed Noor AI from the home screen and bottom navigation and deleted its screen, recommender service, and dedicated tests.
  - Replaced the player equalizer-only presentation with a looping, locally drawn cosmic animation while retaining the audio controls.
  - This is an animated visualizer, not a short video asset.

### [x] Étape 15 — Authentic Reciter Artwork
- **Status:** Completed with licensed portraits for two featured reciters
- **Date:** 2026-12-08
- **Actions Done:**
  - Added attributed Wikimedia Commons portraits of Yasser Al-Dosari and Abdul Rahman Al-Sudais to their featured reciter cards.
  - Removed unrelated stock-style art from all other reciter cards; those without sourced/licensed portraits now show a neutral icon.
  - Added image attribution and license details to `README.md`.

### [x] Étape 16 — Firebase Authentication & Download Access
- **Status:** Client integration implemented; provider/store setup required before live transactions
- **Date:** 2026-12-08
- **Actions Done:**
  - Replaced local email-only profile creation with Firebase email/password sign-up and sign-in; new email accounts require Firebase's verification link before account activation.
  - Added Firebase Google sign-in, Google profile photo support, verification refresh, and explicit configuration errors.
  - Added Google Play Billing subscription handling (`noorify_plus_monthly`), purchase restoration, and one rewarded ad per free download. Added test AdMob IDs and Android app-ID configuration.
  - Added a download access screen and enforced download authorization in the app's `DownloadService`.
- **Setup Still Required:**
  - Firebase project/API values, enabled auth providers, and Google OAuth client IDs must be configured using the steps in `README.md`.
  - The Google Play subscription product and AdMob production app/ad IDs must be configured in their respective consoles. Android uses test AdMob identifiers until then.
  - Real store/ad transactions require device-based Play internal testing; they cannot be validated by Flutter unit/widget tests alone.
- **Final Verification:** `dart format` completed; `flutter analyze` reported no issues; `flutter test` passed all 9 tests; sequential `flutter build apk --debug` succeeded (`build\app\outputs\flutter-apk\app-debug.apk`). The first Android build attempt failed during asset copying; the sequential retry succeeded.

### [x] Étape 17 — Login/Google UI, Smart Ad Cadence, Subscription Page & Quran Videos
- **Status:** Completed
- **Date:** 2026-12-08
- **Actions Done:**
  - Built dedicated full-screen `AuthScreen` (`lib/screens/auth_screen.dart`) with Sign In / Create Account tabs, styled inputs, Google button, and Guest option.
  - Upgraded `AuthSyncService` to keep Firebase/Google OAuth when configured AND provide persistent local email/password + interactive Google Account Chooser (`signInWithGoogleAccount`) fallback when Firebase keys are not supplied yet, so "Continue with Google" works smoothly without configuration errors.
  - Added a large Sign-In prompt card (`_LargeLoginBanner`) on `HomeScreen` when signed out, plus a prominent top **Subscribe / Plus** pill button linking to `SubscriptionScreen`.
  - Built `SubscriptionScreen` (`lib/screens/subscription_screen.dart`, aliased by `DownloadAccessScreen`) detailing Plus optimizations (**No Ads**, **Unlimited Offline Downloads**, **HD Quran Videos**, **Cloud Sync**), Free vs. Plus comparison, and Monthly/Yearly plan cards with preview activation (`DownloadAccessService.activatePreviewSubscription`) when store products aren't configured.
  - Built `AdService` (`lib/services/ad_service.dart`) and `AdBreakListener` (`lib/widgets/ad_break_overlay.dart`) enforcing the exact ad rule for free users: **1 ad immediately after a long track (>= 180s)** or **1 ad after 3 finished short tracks (< 180s)**, and **0 ads when subscribed**, integrated into `AudioPlayerService` (`pendingAdBreak`, `completeAdBreak`).
  - Added `video_player ^2.14.1` and bundled 3 verified public-domain MP4 looping videos in `assets/videos/` (`galaxy.mp4`, `nature.mp4`, `earth.mp4`), rendered behind `FullPlayerScreen` via `QuranAmbientVideoBackdrop` with live `Galaxy`, `Nature`, `Earth`, and `Classic` theme chips during Quran playback.
- **Verification:** `flutter analyze` passed with 0 issues; `flutter test` passed 15/15 tests (`ad_service_test.dart`, `audio_player_service_test.dart`, `auth_sync_service_test.dart`, `widget_test.dart`); `flutter build apk --debug` succeeded cleanly (`build\app\outputs\flutter-apk\app-debug.apk`).
- **Files Created/Updated:**
  - `pubspec.yaml`, `assets/videos/galaxy.mp4`, `assets/videos/nature.mp4`, `assets/videos/earth.mp4`
  - `lib/services/ad_service.dart`, `lib/services/download_access_service.dart`, `lib/services/auth_sync_service.dart`, `lib/services/audio_player_service.dart`
  - `lib/screens/auth_screen.dart`, `lib/screens/subscription_screen.dart`, `lib/screens/download_access_screen.dart`, `lib/screens/account_sync_screen.dart`, `lib/screens/home_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/full_player_screen.dart`
  - `lib/widgets/ad_break_overlay.dart`, `lib/widgets/quran_ambient_video.dart`, `lib/main.dart`
  - `test/ad_service_test.dart`, `test/audio_player_service_test.dart`, `test/auth_sync_service_test.dart`, `test/widget_test.dart`
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 18 — Multi-Plan Play Billing, Centralized AdMob Config & Release Signing
- **Status:** Completed (awaiting user's live AdMob IDs & \$25 Play Console activation)
- **Date:** 2026-12-08
- **Actions Done:**
  - Created `MonetizationConfig` (`lib/core/config/monetization_config.dart`) centralizing `noorify_plus_monthly`, `noorify_plus_yearly`, and AdMob Interstitial/Rewarded unit IDs with `--dart-define` overrides and test-ID detection.
  - Upgraded `DownloadAccessService` and `SubscriptionScreen` to query and purchase both Monthly (`noorify_plus_monthly`) and Annual (`noorify_plus_yearly`) products and show live Play Billing & AdMob connection status.
  - Updated `android/app/build.gradle.kts` to support release keystore signing from `android/key.properties` (with safe fallback to debug signing when absent) and added an `admobAppId` placeholder comment in `android/gradle.properties`.
  - Created `GOOGLE_PLAY_ADMOB_SETUP.md` tailored to `yassineboujnah567@gmail.com` and package `com.noorify.app.quran_app`.
- **Files Created/Updated:**
  - `lib/core/config/monetization_config.dart`
  - `lib/services/ad_service.dart`, `lib/services/download_access_service.dart`
  - `lib/screens/subscription_screen.dart`
  - `android/app/build.gradle.kts`, `android/gradle.properties`
  - `GOOGLE_PLAY_ADMOB_SETUP.md`
  - `AI_PROGRESS_ETAPES.md`

---

## How Another AI Session Should Resume From Here
1. **Read This File First:** Check completed Étapes `1`–`18`, partially complete `19`, and completed `20` below.
2. **Verify Baseline Before Editing:**
   ```powershell
   flutter analyze
   flutter test
   ```
3. **Run the App Locally:**
   - Chrome / Web: `flutter run -d chrome`
   - Windows Desktop: `flutter run -d windows`
   - Android / iOS Emulator or Device: `flutter run`
4. **Architecture Map:**
   - Entry & Navigation Shell: `lib/main.dart` (`NoorifyApp`, `MainShell`)
   - Config & Theme: `lib/core/config/monetization_config.dart`, `lib/core/config/auth_config.dart`, `lib/core/theme/app_theme.dart`
   - Setup Guide: `GOOGLE_PLAY_ADMOB_SETUP.md`
   - Models: `lib/models/audio_models.dart`
   - Data, Streams & Media: `lib/data/quran_catalog.dart`, `lib/data/halal_music_catalog.dart`, `assets/data/surahs.json`, `assets/images/`, `assets/videos/`
   - State & Services: `lib/services/catalog_provider.dart`, `lib/services/audio_player_service.dart`, `lib/services/background_audio_handler.dart`, `lib/services/ad_service.dart`, `lib/services/download_service.dart`, `lib/services/download_access_service.dart`, `lib/services/purchase_verifier.dart`, `lib/services/storage_service.dart`, `lib/services/auth_sync_service.dart`
   - Backend: `functions/` (`validateGooglePlaySubscription`)
   - Screens: `lib/screens/home_screen.dart`, `lib/screens/auth_screen.dart`, `lib/screens/subscription_screen.dart`, `lib/screens/playlist_detail_screen.dart`, `lib/screens/full_player_screen.dart`, `lib/screens/search_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/account_sync_screen.dart`
   - Widgets: `lib/widgets/artwork_tile.dart`, `lib/widgets/track_tile.dart`, `lib/widgets/mini_player.dart`, `lib/widgets/ad_break_overlay.dart`, `lib/widgets/quran_ambient_video.dart`, `lib/widgets/user_avatar.dart`

---

### [~] Étape 19 — Production Monetization & Play Store Launch
- **Status:** Android server-side purchase validation implemented; production launch configuration still requires the owner's Google/Firebase accounts.
- **Date:** 2026-12-08
- **Actions Done:**
  - Added a Firebase callable function that checks Google Play subscription state and expiry through the Android Publisher API.
  - Required a verified Firebase email or Google account before purchase; the client no longer treats a non-empty local purchase token as proof of entitlement.
  - Hashes validated purchase tokens in Firestore to prevent the same token from being attached to multiple Noorify accounts. Raw purchase tokens are not stored.
  - Restricted preview subscriptions to debug builds and added focused backend tests for active, canceled-but-paid-through, expired, paused, and mismatched products.
  - Documented deployment and Play Console permissions in `README.md` and `GOOGLE_PLAY_ADMOB_SETUP.md`.
- **Still Required (account/device actions):**
  - Select the Firebase project, enable Blaze billing and Firestore, enable the Google Play Android Developer API, grant the Functions runtime identity the required Play Console permissions, and deploy `validateGooglePlaySubscription`.
  - Enter live AdMob app/ad-unit IDs. The repository intentionally retains Google test IDs; test ads do not pay.
  - Pay the Play Console registration fee, create/activate subscription products, configure release signing, upload the signed `.aab`, and test through Play internal testing.
  - Implement and deploy App Store receipt validation before enabling iOS subscriptions.
- **Verification:** Run `npm --prefix functions test`, `flutter analyze`, `flutter test`, and a sequential Android debug build. Live Play/AdMob transactions and payouts require the account steps above.

### [x] Étape 20 — Real Google Sign-In OAuth Refactor & Profile Avatar UI (Reconciled With Étape 19)
- **Status:** Completed and verified (live Google account chooser requires adding Web OAuth Client ID + Android OAuth Client in Google Cloud Console)
- **Date:** 2026-12-14
- **Actions Done:**
  - Added `AuthConfig` (`lib/core/config/auth_config.dart`) centralizing `androidPackageName` (`com.noorify.app.quran_app`), debug `SHA-1` (`E8:F0:CD:50:76:26:49:21:6E:40:A9:1C:51:D2:01:DD:9E:7B:7F:43`), debug `SHA-256`, and `GOOGLE_SERVER_CLIENT_ID` / `GOOGLE_IOS_CLIENT_ID`.
  - Added reusable `UserAvatar` (`lib/widgets/user_avatar.dart`) displaying the signed-in Google profile image (`photoUrl`) with graceful fallback to initials/icon.
  - Updated `AuthSyncService` (`lib/services/auth_sync_service.dart`) so `signInWithGoogle()` can run real `GoogleSignIn.instance.authenticate()` with or without Firebase configured, persists `photoUrl` and runtime `serverClientId`, and keeps `FirebaseAuth` linking enabled when Firebase config is present.
  - Updated `AuthScreen` (`lib/screens/auth_screen.dart`) to replace the manual email-entry Google bottom sheet with a **Connect Google Sign-In** sheet providing copyable Package ID & SHA-1 plus a Web OAuth Client ID input.
  - Updated `HomeScreen` (`Salam, <name>` + `UserAvatar`), `LibraryScreen` (`UserAvatar` + email), and `AccountSyncScreen` (uses `googleOAuthConfigured`).
  - Reconciled with Étape 19 (`FirebasePlayPurchaseVerifier`): when Firebase isn't configured, Google Sign-In imports profile photo/name/email locally while `FirebasePlayPurchaseVerifier.isReady` safely remains `false` so unverified local accounts cannot trigger live Play Store purchases.
  - Updated `GOOGLE_PLAY_ADMOB_SETUP.md` with **Part 4 — Connect Real Google Sign-In**.
- **Files Created/Updated:**
  - `lib/core/config/auth_config.dart`, `lib/widgets/user_avatar.dart`
  - `lib/services/auth_sync_service.dart`
  - `lib/screens/auth_screen.dart`, `lib/screens/home_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/account_sync_screen.dart`
  - `test/auth_sync_service_test.dart`, `test/widget_test.dart`
  - `GOOGLE_PLAY_ADMOB_SETUP.md`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `flutter analyze` passed (`No issues found!`, `116.4s`); `flutter test` passed (`16/16` tests, including fake `GoogleSignIn` `photoUrl`/`displayName`/`email` test and `AuthScreen`/`Salam, Yassine` widget flow); `npm --prefix functions test` passed (`3/3` tests).

### [x] Étape 21 — Wired Google Cloud OAuth Client IDs (Android + Web)
- **Status:** Completed and verified in code/APK; ready for live Google Account Chooser test on Android device (`23090RA98G`)
- **Date:** 2026-12-15
- **Actions Done:**
  - Configured `AuthConfig.androidOAuthClientId` (`860191789962-73810garclj2qa74j8mjps7a8pb1tubp.apps.googleusercontent.com`) and `_defaultGoogleServerClientId` / `AuthConfig.googleServerClientId` (`860191789962-7r880uhuk3ub40loner1rdd3dornjpr2.apps.googleusercontent.com`) in `lib/core/config/auth_config.dart` for Google Cloud project `ProjetIntegration`.
  - Updated `test/widget_test.dart` so `Continue with Google` invokes the direct Google Sign-In flow (`AuthSyncService.signInWithGoogle()`), verifying `serverClientId`, imported `photoUrl`, `email`, and `Salam, Yassine` on `HomeScreen`.
  - Cleaned stray pasted Client ID text from the bottom of `AI_PROGRESS_ETAPES.md`.
- **Files Updated:**
  - `lib/core/config/auth_config.dart`
  - `test/widget_test.dart`
  - `AI_PROGRESS_ETAPES.md`
- **Verification:**
  - `flutter analyze`: `No issues found! (8.1s)`
  - `flutter test`: `16/16` passed (`All tests passed!`)
  - `flutter build apk --debug`: Built `build\app\outputs\flutter-apk\app-debug.apk` (`156.1s`, `~240 MB`)
  - Device install note (`23090RA98G` wireless ADB): phone was in `Dozing` state and an external IDE `flutter run` process (`adb install`) was also transferring the APK concurrently, so our duplicate `flutter install` command was cancelled (`task-611`); live tap of `Continue with Google` on phone requires waking/unlocking the phone (and accepting Xiaomi `Install via USB` if shown) or running `flutter run` cleanly once no other `adb install` is active.

### [x] Étape 22 — Epic Halal Vocal Catalog, All 10 Reciter Photos, Luxury HD Quran Player & Real Google Play Subscription UI
- **Status:** Completed and verified
- **Date:** 2026-12-29
- **Actions Done:**
  - **Expanded Halal Music Catalog (`lib/data/halal_music_catalog.dart`):** Added 8 verified live-streamable Spotify-style epic & modern Arabic Halal vocal tracks (verified HTTP 206 via `curl.exe`) including *Darbuna Darbun Tawil* (`دربنا درب طويل`), *Rahmatun Lil'Alameen (Vocals Only)*, *Salamun Salamun (All-Star Mashup)*, *Qamarun (Sidnan Nabi)*, *Tomoh (طموحنا)*, *Ana Muslimun*, *Hasbi Rabbi*, and *Ya Taiba*, featured in a new #1 playlist **Epic & Trending Halal Hits** with custom cover art (`assets/images/halal_epic_cover.jpg`).
  - **All 10 Famous Quran Reciter Photos (`lib/data/quran_catalog.dart` & `assets/images/`):** Downloaded and wired real Wikimedia Commons portraits for the 8 previously missing reciters (`mishary_alafasy.jpg`, `maher_al_muaiqly.png`, `saad_al_ghamdi.jpg`, `mansour_al_salmi.jpg`, `nasser_al_qatami.jpg`, `mahmoud_al_husary.jpg`, `abdul_basit.jpg`, `saud_al_shuraim.jpg`) alongside Yasser Al-Dosari & Abdul Rahman Al-Sudais, and upgraded portrait framing (`Alignment.topCenter` + clean bottom scrim) in `HomeScreen` and `ArtworkTile`.
  - **Luxury HD Quran Player UI (`lib/widgets/quran_ambient_video.dart` & `lib/screens/full_player_screen.dart`):** Generated 4 vertical HD photographic backdrops (`quran_bg_haramain.jpg`, `quran_bg_galaxy.jpg`, `quran_bg_nature.jpg`, `quran_bg_earth.jpg`), added subtle Ken Burns motion + smooth crossfade into looping videos + blurred reciter mode (`Reciter`), and redesigned `FullPlayerScreen` with frosted-glass (`BackdropFilter`) header/controls, glowing circular reciter portrait centerpiece, Arabic Surah calligraphy, and emerald-gold equalizer/play orb.
  - **Real Google Play Subscription & AdMob UI (`lib/screens/subscription_screen.dart` & `lib/services/download_access_service.dart`):** Removed the fake debug-preview activation button from `SubscriptionScreen`, added `refreshStoreProducts()` on `DownloadAccessService`, required real Google Sign-In + Google Play Billing + Firebase verification, and added a live **Google Play & AdMob Setup** readiness sheet with copyable Package ID & Subscription Product IDs (`noorify_plus_monthly`, `noorify_plus_yearly`).
- **Files Created/Updated:**
  - `assets/images/`: 8 real reciter portraits + `quran_bg_haramain.jpg`, `quran_bg_galaxy.jpg`, `quran_bg_nature.jpg`, `quran_bg_earth.jpg`, `halal_epic_cover.jpg`
  - `lib/data/halal_music_catalog.dart`, `lib/data/quran_catalog.dart`
  - `lib/screens/home_screen.dart`, `lib/screens/full_player_screen.dart`, `lib/screens/subscription_screen.dart`
  - `lib/widgets/artwork_tile.dart`, `lib/widgets/quran_ambient_video.dart`
  - `lib/services/download_access_service.dart`
  - `test/widget_test.dart`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `flutter analyze` passed (`No issues found!`, `88.2s`); `flutter test` passed (`16/16` tests, verifying all 10 reciter photos, `Darbuna Darbun Tawil` & `Epic & Trending Halal Hits`, `Haramain`/`Galaxy`/`Nature`/`Earth`/`Reciter` player themes, and real Google Play subscription CTA with zero debug-preview button).

### [x] Étape 23 — Wired Live Google AdMob App ID, Interstitial & Rewarded Ad Units
- **Status:** Completed and verified
- **Date:** 2026-12-29
- **Actions Done:**
  - Configured live Android Google AdMob App ID `ca-app-pub-3984560152362064~4730795803` in `android/gradle.properties` (`admobAppId`, injected into `AndroidManifest.xml` via `android/app/build.gradle.kts`).
  - Wired live direct-SDK Android AdMob Ad Unit IDs in `lib/core/config/monetization_config.dart`:
    - **Interstitial:** `ca-app-pub-3984560152362064/6289564687` (plays after 1 long Surah or 3 short tracks for free users)
    - **Rewarded:** `ca-app-pub-3984560152362064/7530494161` (optional watch-ad-to-download unlock for free users)
  - Added automatic debug-mode protection in `MonetizationConfig`: release builds serve live production AdMob units automatically, while debug/test builds stay on Google's official test ad units (unless overridden with `--dart-define=USE_LIVE_ADMOB_IN_DEBUG=true`) so AdMob never flags developer self-impressions.
  - Updated `SubscriptionScreen` status card and setup checklist to report `Live IDs Connected (Safe Test Ads in Debug)` in debug builds and `Production Ad Units Active` in release builds.
- **Files Updated:**
  - `android/gradle.properties`
  - `lib/core/config/monetization_config.dart`
  - `lib/screens/subscription_screen.dart`
  - `test/ad_service_test.dart`
  - `AI_PROGRESS_ETAPES.md`
- **Verification:** `flutter analyze` passed (`No issues found!`, `13.8s`); `flutter test` passed (`16/16` tests, including `MonetizationConfig` live Android App ID & safe debug AdMob routing check).

### [x] Étape 24 — Subscription-Gated Offline Downloads With Direct Plan Prompt
- **Status:** Completed and verified
- **Date:** 2026-12-29
- **Actions Done:**
  - Enforced subscription-only offline downloads in `DownloadAccessService.authorizeDownload()` (`lib/services/download_access_service.dart`).
  - Added `requiredForDownload` & `trackTitle` parameters plus `openDownloadSubscriptionPrompt(...)` helper in `SubscriptionScreen` (`lib/screens/subscription_screen.dart`), showing a clear **Subscription Required to Download** notice banner right above the Monthly & Annual plans (moved plans & Subscribe CTA right to the top so unsubscribed users see them immediately without scrolling).
  - Updated all 3 download buttons (`TrackTile`, `PlaylistDetailScreen`, and `FullPlayerScreen`) so tapping Download while unsubscribed immediately tells the user a subscription is required and navigates directly to `SubscriptionScreen`.
  - Updated `test/widget_test.dart` to verify tapping Download while unsubscribed navigates directly to `SubscriptionScreen` with `'Subscription Required to Download'`, `'Monthly'`, and `'Annual'`.
- **Files Updated:**
  - `lib/services/download_access_service.dart`
  - `lib/screens/subscription_screen.dart`
  - `lib/widgets/track_tile.dart`
  - `lib/screens/playlist_detail_screen.dart`
  - `lib/screens/full_player_screen.dart`
  - `test/widget_test.dart`
  - `AI_PROGRESS_ETAPES.md`
- **Verification:** `flutter analyze` passed (`No issues found!`, `11.4s`); `flutter test` passed (`16/16` tests, verifying unsubscribed download tap routes straight to `SubscriptionScreen` with `'Subscription Required to Download'` and the Monthly/Annual plans).

### [x] Étape 25 — Added Graphify Rule File (`graphify.md`)
- **Status:** Completed
- **Date:** 2026-12-29
- **Actions Done:**
  - Copied `rules/graphify.md` from the installed Graphify plugin (`C:\Users\yassi\.gemini\config\plugins\graphify\rules\graphify.md`) into the project root as `graphify.md`.
- **Files Created/Updated:**
  - `graphify.md`
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 26 — Google Play Compliance: Privacy Policy, Terms & Subscription Disclosures, Delete Account & GitHub Pages Docs
- **Status:** Completed and verified
- **Date:** 2026-12-29
- **Actions Done:**
  - Added `LegalConfig` (`lib/core/config/legal_config.dart`) with public GitHub Pages URLs (`https://yasineboujnah.github.io/quran-halalmusic-play-app/privacy-policy.html` and `.../delete-account.html`) and contact email `yassineboujnah567@gmail.com`.
  - Created `LegalPolicyScreen` (`lib/screens/legal_policy_screen.dart`) with **Privacy Policy** (disclosing Google Sign-In, Google AdMob ID/device data, Firebase Auth/Functions, Play Billing, data retention & deletion) and **Terms & Billing** (auto-renewal, cancellation, content rights) plus copyable Play Console URLs.
  - Added `StorageService.clearAllUserData()` and `AuthSyncService.deleteAccount(clearLocalLibrary: ...)` (`lib/services/storage_service.dart`, `lib/services/auth_sync_service.dart`), deleting Firebase Auth users when connected (handling `requires-recent-login`), removing local account records, signing out of Google Sign-In, and optionally wiping local likes/playlists/history.
  - Added **Privacy & Legal** + **Delete Account** confirmation flow to `AccountSyncScreen`, **Privacy Policy & Terms** tile to `LibraryScreen`, **Privacy Policy / Terms** footer links to `AuthScreen`, and auto-renewal/cancellation disclosure + links to `SubscriptionScreen`.
  - Created GitHub Pages static web pages in `docs/` (`docs/privacy-policy.html`, `docs/delete-account.html`, `docs/index.html`) ready for Play Console once pushed and GitHub Pages is enabled on `main` / `/docs`.
- **Files Created/Updated:**
  - `lib/core/config/legal_config.dart`, `lib/screens/legal_policy_screen.dart`
  - `docs/privacy-policy.html`, `docs/delete-account.html`, `docs/index.html`
  - `lib/services/storage_service.dart`, `lib/services/auth_sync_service.dart`
  - `lib/screens/account_sync_screen.dart`, `lib/screens/auth_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/subscription_screen.dart`
  - `test/auth_sync_service_test.dart`, `test/legal_policy_screen_test.dart`, `test/widget_test.dart`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `flutter analyze` passed (`No issues found!`, `10.5s`); `flutter test` passed (`19/19` tests, including `deleteAccount` local-data wipe and `LegalPolicyScreen` Privacy Policy & Terms/Billing tabs).

### [x] Étape 27 — Enabled GitHub Pages for Live Public Privacy Policy & Delete Account URLs
- **Status:** Completed
- **Date:** 2026-12-29
- **Actions Done:**
  - Enabled GitHub Pages on `YasineBoujnah/quran-halalmusic-play-app` (`branch: main`, `path: /docs`, `public: true`, `https_enforced: true`) via the GitHub plugin CLI (`gh api`).
  - Published live public HTTPS compliance URLs matching `LegalConfig`:
    - Privacy Policy: `https://yasineboujnah.github.io/quran-halalmusic-play-app/privacy-policy.html`
    - Delete Account: `https://yasineboujnah.github.io/quran-halalmusic-play-app/delete-account.html`
    - Legal Portal Home: `https://yasineboujnah.github.io/quran-halalmusic-play-app/`
- **Files Updated:**
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 28 — Deployed Public Legal Pages to Vercel (`noorify-legal.vercel.app`)
- **Status:** Completed and verified
- **Date:** 2026-12-29
- **Actions Done:**
  - Connected `YasineBoujnah/quran-halalmusic-play-app` (`rootDirectory: docs`) to a new Vercel project `noorify-legal` (`prj_ImIyrZ3PFtwgKNoh69PXrM0HiCZx`) under team `team_FrTHoUbV438XSF0KOb1KVjyo` (`yasineboujnah`).
  - Disabled Vercel SSO Deployment Protection (`ssoProtection: null`) so Google Play reviewers and users can load the legal pages without signing in.
  - Created and verified production deployment `dpl_8mJPgqzgVsqqG15KYJ3rB1GuqWZ7` (`READY`):
    - Privacy Policy: `https://noorify-legal.vercel.app/privacy-policy.html` (`HTTP 200`, 5,740 bytes)
    - Delete Account: `https://noorify-legal.vercel.app/delete-account.html` (`HTTP 200`, 2,881 bytes)
    - Legal Home: `https://noorify-legal.vercel.app/`
- **Files Updated:**
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 29 — Sakinah Rebrand, Custom App Icon, OLED Luxury UI/UX Redesign & Performance Overhaul
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - **Rebrand to Sakinah (`سَكِينَة`):** Updated display name across Android (`AndroidManifest.xml`), iOS (`Info.plist`), Web (`index.html`, `manifest.json`), Windows (`main.cpp`, `Runner.rc`), audio notification channel, all Flutter UI screens, and hosted legal docs (`docs/index.html`, `docs/privacy-policy.html`, `docs/delete-account.html`). Preserved `com.noorify.app.quran_app` package ID, Play Billing SKUs (`noorify_plus_monthly`, `noorify_plus_yearly`), AdMob IDs, and SharedPreferences keys for zero-breakage upgrades.
  - **New App Icon Across All Platforms:** Generated a minimalist emerald-obsidian & brushed champagne-gold crescent + soundwave icon (`assets/images/app_icon.png`) and exported all Android mipmaps (`mdpi`–`xxxhdpi`), Android adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml` + `drawable-nodpi/ic_launcher_foreground.png` + `#081714` background), 15 iOS `AppIcon.appiconset` PNGs, Web favicon/PWA icons, and multi-size Windows `app_icon.ico`. Also updated Android launch splash screen (`launch_background.xml`, `styles.xml`) to deep obsidian `#070B0A` (no white cold-start flash).
  - **OLED Luxury Palette & Smooth Transitions:** Upgraded `AppTheme` to OLED obsidian-pine (`#070B0A`), luminous jade emerald (`#22C58B`), champagne gold (`#E2C275`), and soft pearl ink (`#F2F6F4`); added `AppTheme.smoothRoute`, `AppTheme.modalRoute`, native platform `PageTransitionsTheme`, floating frosted-glass bottom dock with smooth `_FadeIndexedStack` + `ExcludeSemantics`, and tactile haptics.
  - **Streamlined Low-Clutter UX (Less Text, Fewer Buttons, Fewer Taps):** Removed duplicate filter pills, redundant top Search button, noisy track badges, and verbose helper copy across Home, Search, Library, Playlist Detail, Full Player, Auth, and Subscription screens; added 1-tap play buttons on hero & reciter cards, swipe-to-skip on `MiniPlayer`, compact quick-collection cards (`Liked`, `Offline`, `Recent`) in Library, and Google-first 1-tap Auth layout.
  - **Performance Overhaul:** Split `AudioPlayerService` high-frequency updates into `positionNotifier` / `durationNotifier` (`ValueNotifier<Duration>`) so audio ticks no longer call `notifyListeners()` or rebuild screens/lists; throttled `savePlaybackCheckpoint` disk writes from 5×/sec to every 5s during playback; deferred AdMob/Play Billing/AudioService warmup until after first frame (`addPostFrameCallback`); switched `TrackTile`, `MiniPlayer`, `HomeScreen`, and `FullPlayerScreen` to surgical `context.select`; added `cacheWidth` image downsampling, `RepaintBoundary`, and paused equalizer/backdrop animations when playback pauses.
- **Files Created/Updated:**
  - `assets/images/app_icon.png`, Android/iOS/Web/Windows launcher icons & dark launch splash XMLs
  - `lib/core/theme/app_theme.dart`, `lib/core/config/legal_config.dart`, `lib/main.dart`
  - `lib/services/audio_player_service.dart`, `lib/services/download_access_service.dart`
  - `lib/widgets/artwork_tile.dart`, `lib/widgets/mini_player.dart`, `lib/widgets/track_tile.dart`, `lib/widgets/quran_ambient_video.dart`, `lib/widgets/ad_break_overlay.dart`
  - `lib/screens/home_screen.dart`, `lib/screens/full_player_screen.dart`, `lib/screens/playlist_detail_screen.dart`, `lib/screens/search_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/auth_screen.dart`, `lib/screens/subscription_screen.dart`, `lib/screens/account_sync_screen.dart`, `lib/screens/legal_policy_screen.dart`
  - `docs/index.html`, `docs/privacy-policy.html`, `docs/delete-account.html`
  - `test/widget_test.dart`, `test/legal_policy_screen_test.dart`, `test/audio_player_service_test.dart`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `flutter analyze` passed (`No issues found!`, `5.5s`); `flutter test` passed (`20/20` tests, including the new `AudioPlayerService` zero-rebuild position-tick regression test); `flutter build apk --debug` succeeded (`√ Built build\app\outputs\flutter-apk\app-debug.apk`), confirming the new Android adaptive icons, dark splash XMLs, and manifest label compile cleanly.

### [x] Étape 30 — Sakinah Admin Dashboard Web App (`admin-web/`) & Vercel Deployment
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - Built **Sakinah Admin** (`admin-web/`) using Next.js 15 (App Router), TypeScript, Tailwind CSS v4, and Lucide icons matching Sakinah's OLED obsidian-pine, luminous jade emerald, and champagne gold design system.
  - Implemented signed HttpOnly HMAC-SHA256 admin session authentication (`/api/auth/login`, `/api/auth/logout`, `/api/auth/session`) restricted to owner email `yassineboujnah567@gmail.com` (enforces `ADMIN_PASSWORD` when set; clean Preview Sandbox indicator until configured).
  - Implemented Firebase Admin SDK live-ready data store (`src/lib/data-store.ts`) wired to `verifiedPlayPurchaseTokens` + Firebase Auth (`listUsers`, `updateUser`, `deleteUser`) with automatic fallback to interactive Preview Sandbox when `FIREBASE_SERVICE_ACCOUNT_JSON` is not yet configured.
  - Built 6 admin modules: **Analytics** (interactive 14-day SVG Streams & Revenue charts, Plus plan split ring, Top Regions), **Subscriptions** (`noorify_plus_monthly`/`noorify_plus_yearly` search/filter, Grant Plus modal, Revoke/Reactivate, token hash copy, CSV export), **Accounts** (suspend/reactivate, Grant Plus, permanent GDPR/Play account deletion), **Audio Catalog** (feature/hide reciters & Halal playlists, add items), **AdMob & Billing** (live AdMob App ID & unit IDs, ad cadence tuning, Play Console/AdMob links), and **Live Setup** (Vercel env checklist).
  - Deployed `admin-web/` to Vercel project `sakinah-admin` (`prj_7lrTzn8q5Vmn1Eo86rclN4hSjrN8`) linked to `YasineBoujnah/quran-halalmusic-play-app` (`main`), production deployment `dpl_5UvGerMJYNMCmAwd2AQsciEdU6JV`:
    - Live Dashboard URL: `https://sakinah-admin-beige.vercel.app` (verified `HTTP 200`, `/api/admin/overview` returns `401` unauthenticated).
- **Files Created/Updated:**
  - `admin-web/` (`package.json`, `next.config.ts`, `postcss.config.mjs`, `tsconfig.json`, `.env.example`, `public/app-icon.png`, `public/favicon.png`, `src/lib/*`, `src/app/api/**`, `src/components/*`, `tests/admin-logic.test.mjs`)
  - `.gitignore`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `npm run typecheck` (`0 errors`), `npm test` (`2/2 passed`), `npm run build` (`next build` succeeded, `116 kB` First Load JS), and live Vercel production deployment verified `READY` (`HTTP 200`).

### [x] Étape 31 — Removed All Mock/Sample Data from Sakinah Admin (100% Real Data Only)
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - Removed all placeholder users, fake subscriptions, fake MRR, fake daily stream graphs, and fake country percentages from `admin-web/src/lib/data-store.ts`.
  - Added `admin-web/src/lib/real-catalog.ts` mirroring Sakinah's exact production catalog (`10` famous Quran reciters = `1,140` Surahs on `cdn.mp3quran.net`, `10` curated Quran/Halal playlists, `24` real Halal vocal tracks including *Darbuna Darbun Tawil*, exact AdMob App/Unit IDs, Google OAuth Android & Web Client IDs, Play Console Developer ID `489740613980739805`, and Play SKUs).
  - Replaced mock charts with real server-side HTTP health & latency probes (GitHub Pages Privacy Policy/Delete Account, Vercel Legal Portal, Yasser Al-Dosari CDN, Darbuna Darbun Tawil CDN) plus real catalog composition charts (Reciters by Origin, Halal Tracks by Artist, Playlist Track Counts).
  - Accounts and Subscriptions now show `0` (honest empty state with setup guidance) until `FIREBASE_SERVICE_ACCOUNT_JSON` is added in Vercel, at which point they display live Firebase Auth users and Firestore `verifiedPlayPurchaseTokens`.
- **Files Created/Updated:**
  - `admin-web/src/lib/real-catalog.ts`, `admin-web/src/lib/types.ts`, `admin-web/src/lib/data-store.ts`
  - `admin-web/src/app/api/admin/subscriptions/route.ts`, `admin-web/src/app/api/admin/accounts/route.ts`, `admin-web/src/app/api/admin/catalog/route.ts`
  - `admin-web/src/components/AnalyticsCharts.tsx`, `admin-web/src/components/AdminDashboard.tsx`, `admin-web/src/components/LoginGate.tsx`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `npm run typecheck` (`0 errors`), `npm test` (`2/2 passed`), `npm run build` (`10.3s`, `115 kB` First Load JS), redeployed to Vercel `https://sakinah-admin-beige.vercel.app`.

### [x] Étape 32 — Enforced Admin-Only Password Authentication on Vercel
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - Configured Vercel project `sakinah-admin` (`prj_7lrTzn8q5Vmn1Eo86rclN4hSjrN8`) Environment Variables for `production` and `preview` (no secrets stored in git):
    - `ADMIN_EMAIL` (`plain`, set to `yassineboujnah567@gmail.com`)
    - `ADMIN_PASSWORD` (`sensitive`, secret)
    - `ADMIN_SESSION_SECRET` (`sensitive`, 64-hex random HMAC-SHA256 signing key)
  - Redeployed `sakinah-admin` to production (`dpl_2x75q9Wo24ZYSRy5aon1UMURnW3F`) so `passwordEnforced: true` is active on `https://sakinah-admin-beige.vercel.app`.
  - No source code changes needed (`src/lib/auth.ts` and `src/components/LoginGate.tsx` already enforce exact owner email + `timingSafeEqual` password check + signed HttpOnly cookie).
- **Files Updated:**
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 33 — Connected Live Firebase Admin SDK (`projetintegration-7260f`) to Vercel
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - Identified matching Firebase project `projetintegration-7260f` (number `860191789962`, matching Android & Web Google OAuth Client IDs; Firestore `(default)` in `nam5` already active).
  - Stored service account credentials in Vercel `sakinah-admin` (`prj_7lrTzn8q5Vmn1Eo86rclN4hSjrN8`) as a `sensitive` environment variable `FIREBASE_SERVICE_ACCOUNT_JSON` (`production` and `preview`) — never committed to GitHub.
  - Redeployed `sakinah-admin` to production (`dpl_Dr9KNCRnnPaY3hs369Zh9vAKESxX`, `READY`, 0 runtime errors).
- **Verification:** Live `https://sakinah-admin-beige.vercel.app` confirmed `passwordEnforced: true`, `firebaseConfigured: true`, `mode: "live-firebase"`, `firebaseError: null`, `registeredUsers: 10`, `activeSubscribers: 0`, and `5/5` healthy CDN/legal endpoints.
- **Security Follow-Up:** Because the service account private key (`2848ad616bdd558cc6c492fded0e7b5943c79a54`) was pasted in chat, rotate/revoke it in Firebase Console → Service Accounts and replace `FIREBASE_SERVICE_ACCOUNT_JSON` directly in Vercel Settings when convenient.
- **Files Updated:**
  - `AI_PROGRESS_ETAPES.md`

### [x] Étape 34 — Fixed End-to-End Google Account Sync, In-App Sakinah Plus Activation & Subscription Deduplication
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - **1 Subscription Per Account (Anti-Duplicate Logic):** Replaced timestamp-hashed `grantSubscription` doc IDs with deterministic `canonicalAdminGrantDocId(email)` in `admin-web/src/lib/data-store.ts`. Granting an already-active identical plan now returns HTTP `409 Conflict`, switching plans updates the single canonical doc and batch-deletes legacy duplicates, and added `DELETE /api/admin/subscriptions` + a trash icon button in `AdminDashboard.tsx`.
  - **Google Sign-In Account Sync (`POST /api/app/sync`):** Created `admin-web/src/app/api/app/sync/route.ts` which verifies Google OAuth `idToken`s against Google's `tokeninfo` endpoint (checking `email_verified` and Sakinah's exact OAuth Client IDs), upserts the real user in Firebase Auth + Firestore `sakinahUsers`, links pre-granted subscriptions from `manual_<email>` to the real Firebase `uid`, checks suspension status, and returns real subscription entitlement from `verifiedPlayPurchaseTokens`. Merged `auth.listUsers` + `sakinahUsers` + email-matched subscriptions in `getAdminOverview()` and added Google avatars in the Accounts table.
  - **Live In-App Sakinah Plus Activation:** Wired `AuthSyncService` (`googleIdToken` capture + silent `attemptLightweightAuthentication`) and `DownloadAccessService` (`syncRemoteEntitlement` + per-email offline cache + sign-out clear + `restorePurchases` server check) in `lib/main.dart` and `lib/screens/subscription_screen.dart` so Admin Grants and Play-verified subscriptions immediately unlock offline downloads and disable ads in Sakinah, and revocations/suspensions sync back immediately.
- **Files Created/Updated:**
  - `admin-web/src/lib/types.ts`, `admin-web/src/lib/data-store.ts`, `admin-web/src/app/api/admin/subscriptions/route.ts`, `admin-web/src/app/api/app/sync/route.ts`, `admin-web/src/components/AdminDashboard.tsx`, `admin-web/tests/admin-logic.test.mjs`
  - `lib/core/config/auth_config.dart`, `lib/services/auth_sync_service.dart`, `lib/services/download_access_service.dart`, `lib/screens/subscription_screen.dart`, `lib/main.dart`, `test/auth_sync_service_test.dart`, `AI_PROGRESS_ETAPES.md`
- **Verification:** `admin-web` (`npm run typecheck` 0 errors, `npm test` 3/3 passed, `npm run build` succeeded); Flutter (`flutter analyze` 0 issues, `flutter test` 21/21 passed); deployed live to Vercel and verified `/api/app/sync`, `409` duplicate blocking, and duplicate cleanup in Firestore.

### [x] Étape 35 — GitHub Actions Android APK Releases & Branded Sakinah Download Landing Page
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - Hardened `.gitignore` to strictly ignore `android/key.properties`, `*.jks`, `*.keystore`, `*.local.txt`, and `android/app/google-services.json`.
  - Generated permanent local release keystore (`android/app/upload-keystore.jks` + `android/key.properties`, gitignored) and saved local GitHub Actions secrets checklist (`android/github-secrets-checklist.local.txt`, gitignored). Public Release SHA-1: `34:04:49:37:CC:5F:DE:59:04:6A:38:D8:17:DF:D9:5B:21:7D:34:77`.
  - Created `.github/workflows/android-release.yml` to automatically run `flutter analyze`, `flutter test`, decode release keystore when GitHub Secrets are set, build `Sakinah-Android.apk` + SHA-256 checksum, and publish to GitHub Releases on any `v*` tag push or manual `workflow_dispatch`.
  - Upgraded `docs/index.html` (+ web-optimized 256px `docs/app-icon.png`) into the branded **Sakinah Android Download Landing Page** (OLED emerald-obsidian & champagne gold theme, live GitHub Releases API version/size/download count, desktop QR code, 3-step Android install guide, and Privacy/Delete Account footer links) and updated `README.md` with download links.
  - Created public Vercel project `sakinah-download` (`prj_4BF6RTM6oECsH4dorePjUVqx9ZE1`, `rootDirectory: docs`, `ssoProtection: null`) linked to `YasineBoujnah/quran-halalmusic-play-app`, pushed to `main`, and tagged `v1.0.0` to trigger the first automated GitHub Release.
- **Files Created/Updated:**
  - `.gitignore`, `.github/workflows/android-release.yml`, `docs/index.html`, `docs/app-icon.png`, `README.md`, `AI_PROGRESS_ETAPES.md`

### [x] Étape 36 — Fixed R8 Release Startup Crash (`WorkDatabase`) & Published `v1.0.1`
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Root Cause (from ADB `logcat -b crash`):** Release APKs crashed immediately on launch with `RuntimeException: Unable to get provider androidx.startup.InitializationProvider: Failed to create an instance of androidx.work.impl.WorkDatabase` because R8 minification stripped Room/WorkManager classes when no `proguard-rules.pro` was attached.
- **Actions Done:**
  - Added `android/app/proguard-rules.pro` keeping Room/`WorkDatabase_Impl`, `androidx.work.**`, `androidx.startup.**`, `androidx.sqlite.**`, AdMob (`com.google.android.gms.ads.**`), Play Billing (`com.android.billingclient.**`), and `audio_service` (`com.ryanheise.audioservice.**`).
  - Wired `proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")` inside `android/app/build.gradle.kts` `buildTypes.release`.
  - Bumped `pubspec.yaml` version to `1.0.1+2` and triggered GitHub Actions release tag `v1.0.1`.
- **Verification:** Local release APK (`77.0 MB`) installed and cold-launched on Redmi Note 13 Pro+ 5G (`LaunchState: COLD`, `Status: ok`, `PID: 8623`, `APP_ALIVE: True`, `NEW_CRASHES: False`).
- **Files Created/Updated:**
  - `android/app/proguard-rules.pro`, `android/app/build.gradle.kts`, `pubspec.yaml`, `AI_PROGRESS_ETAPES.md`

### [x] Étape 37 — Fixed Google Sign-In `[16] Account reauth failed.` & Added Unified CI/CD Pipeline (`ci-cd.yml`)
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Root Cause (`[16] Account reauth failed.`):** The release APK was signed with the new permanent release keystore (`SHA-1: 34:04:49:37:CC:5F:DE:59:04:6A:38:D8:17:DF:D9:5B:21:7D:34:77`), which was not yet registered in Firebase / Google Cloud OAuth for `com.noorify.app.quran_app`.
- **Actions Done:**
  - Registered Android app `Sakinah` (`com.noorify.app.quran_app`, App ID `1:860191789962:android:a0ac49ae355695b97b6e73`) in Firebase project `projetintegration-7260f` and attached all 4 Release + Debug SHA-1 & SHA-256 certificates so Google OAuth recognizes both release and debug builds automatically.
  - Hardened `AuthSyncService.signInWithGoogle()` to automatically clear stale Android Credential Manager cache (`signOut()`) and retry once on `[16] Account reauth failed.`, and replaced raw `GoogleSignInException` strings with clean user-friendly messages in `AuthScreen`.
  - Replaced `.github/workflows/android-release.yml` with unified **`.github/workflows/ci-cd.yml`** (*Sakinah CI/CD — Test, Vercel & Android APK*) that runs automatically on every `push` to `main`:
    1. `flutter-test` (`flutter analyze` + `flutter test`)
    2. `web-test` (`admin-web` `typecheck` + `test` + `next build`)
    3. `vercel-deploy` (deploys via Vercel CLI when `VERCEL_TOKEN` is set, and verifies HTTP `200` on `sakinah-admin-beige.vercel.app`, `sakinah-download.vercel.app`, and `noorify-legal.vercel.app`)
    4. `android-apk` (builds `Sakinah-Android.apk` + `.sha256` and publishes to GitHub Releases `v<pubspec version>`)
  - Bumped `pubspec.yaml` to `1.0.2+3`, added unit test for `[16]` reauth retry, and updated `README.md`.
- **Files Created/Updated:**
  - `.github/workflows/ci-cd.yml` (replaces `.github/workflows/android-release.yml`)
  - `lib/services/auth_sync_service.dart`, `lib/screens/auth_screen.dart`, `test/auth_sync_service_test.dart`, `pubspec.yaml`, `README.md`, `AI_PROGRESS_ETAPES.md`

### [x] Étape 38 — Branded Emerald Splash Screen & In-App Manage/Cancel Subscription Flow (`v1.0.3`)
- **Status:** Completed and verified
- **Date:** 2026-12-31
- **Actions Done:**
  - **Branded Launch Splash Screen:** Replaced the plain `#070B0A` Android launch background in `drawable/launch_background.xml` & `drawable-v21/launch_background.xml` with a radial obsidian-emerald gradient + centered rounded gold-bordered `splash_logo.png`, plus a smooth `_SakinahLaunchOverlay` fade reveal in `lib/main.dart` showing the Sakinah icon, `Sakinah`, `سَكِينَة`, and `Quran & Halal Audio`.
  - **Manage / Cancel Subscription:** Added a zero-dependency `openUrl` MethodChannel in `MainActivity.kt` and a **Manage / Cancel Subscription** button on `SubscriptionScreen` when active — opening the exact Google Play subscription management deep-link (`https://play.google.com/store/account/subscriptions?sku=...&package=com.noorify.app.quran_app`) for Play subscriptions or explaining complimentary Admin Grants with copyable support email.
  - Bumped `pubspec.yaml` to `1.0.3+4` and staged on branch `dev` (not yet merged to `main`, per user's branch-based release workflow).
- **Files Created/Updated:**
  - `android/app/src/main/res/drawable-nodpi/splash_logo.png`, `android/app/src/main/res/drawable/launch_background.xml`, `android/app/src/main/res/drawable-v21/launch_background.xml`, `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt`
  - `lib/main.dart`, `lib/screens/subscription_screen.dart`, `pubspec.yaml`, `AI_PROGRESS_ETAPES.md`

### [x] Étape 39 — Glassmorphism UI, Centered Reciter Portraits, Smooth Transitions, Intelligent Search & Dark/Light Theme + Settings (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-01
- **Branch Policy:** All changes committed & pushed ONLY to `dev` (do NOT push to `main` until user merges for next release).
- **Verification:** `flutter analyze` → `0 issues`; all **33/33 tests passed in 12s** in a single `flutter test` run after fixing the `rootBundle.loadString` cross-zone cache hang in `QuranCatalog.loadSurahs()` (`cache: false` + resolved `_cachedSurahs` cache).
- **Checklist & Ownership (strictly disjoint files):**
  - [x] **Step 39.1 (`theme-settings`) — Dark/Light Theme, Glass Surfaces & Settings Screen:**
    - `lib/core/theme/app_theme.dart`: Add `SakinahColors` (`ThemeExtension<SakinahColors>`), `AppTheme.darkTheme()`, `AppTheme.lightTheme()`, `AppTheme.palette(context)`, plus keep legacy static dark tokens for backward compatibility.
    - `lib/services/settings_service.dart`: Persist `themeMode` (`dark`/`light`/`system`), `glassEnabled` (bool), `preferredReciterId` (String), `autoPlayNext` (bool), `hapticsEnabled` (bool), `audioQuality` (`standard`/`high`), `recentSearches` (`List<String>`), plus live `sleepTimerRemaining` countdown calling `onSleepTimerExpired`.
    - `lib/widgets/glass_surface.dart`: `GlassBackdrop` (smooth animated bokeh emerald/gold glass canvas for dark & light), `GlassCard` (translucent frosted `BackdropFilter` container), `AnimatedPressButton` (smooth spring scale `0.96 -> 1.0` + optional haptic).
    - `lib/screens/settings_screen.dart`: Theme picker (Dark / Light / System), Glass Background toggle, Default Reciter picker, Playback toggles (Auto-Play Next, Haptics, Audio Quality), Sleep Timer selector, Account/Plus/Legal links, Clear History, App version.
    - `test/settings_service_test.dart`: Unit tests for theme, glass, preferences, recent searches, and sleep timer logic.
  - [x] **Step 39.2 (`search-engine`) — Intelligent Multi-Entity Search:**
    - `lib/services/catalog_provider.dart`: Add `SearchScope`, `IntelligentSearchResult`, Arabic diacritics/hamza normalization, transliteration & Islamic synonym/fuzzy matching (`fatiha`, `yasin`, `kahf`, `mulk`, `dosari`, `darbuna`, etc.), scored ranking across Reciters, Playlists, Surahs, and Halal tracks. Keep existing `searchTracks(...)` working for backwards compatibility.
    - `lib/screens/search_screen.dart`: Frosted glass search bar, scope filter chips with smooth transitions, recent search chips (from `SettingsService`), visual mood/intent quick-browse cards, grouped visual results (centered reciter avatars, playlists, ranked tracks), full Dark/Light support.
    - `test/intelligent_search_test.dart`: Tests for Arabic normalization, fuzzy/alias matching, reciter/playlist grouping, and scope filtering.
  - [x] **Step 39.3 (`home-ui`) — Smooth Glass Home/Library, Centered Reciter Portraits & Tactile Transitions:**
    - `lib/screens/home_screen.dart`: Glass card styling (`GlassCard`), Dark/Light adaptive colors via `AppTheme.palette(context)`, smooth animated sliding filter pill (`All` / `Quran` / `Halal Music`), `AnimatedPressButton` on hero/reciter/playlist/subscribe buttons, centered reciter portrait framing (`Alignment.center` inside double-ring frame + balanced card spacing), staggered smooth transitions on filter switch.
    - `lib/screens/playlist_detail_screen.dart`: Centered circular/framed reciter portrait header for reciter playlists (`alignment: Alignment.center`), Dark/Light glass styling, smooth button transitions.
    - `lib/widgets/artwork_tile.dart`, `lib/widgets/mini_player.dart`, `lib/widgets/track_tile.dart`: Center image alignment for reciter portraits, Dark/Light glass adaptation, tactile press transitions on buttons.
    - `lib/screens/library_screen.dart`: Prominent **Settings** button/tile navigating to `SettingsScreen`, Dark/Light glass cards.
  - [x] **Step 39.4 (`shell`) — Root Theme/Glass Shell & Smooth Tab Transitions:**
    - `lib/main.dart`: Provide `SettingsService`, bind `theme: AppTheme.lightTheme()`, `darkTheme: AppTheme.darkTheme()`, `themeMode: settings.themeMode`, wrap `MainShell` in `GlassBackdrop`, upgrade `_GlassBottomDock` with Dark/Light frosted glass + smooth animated sliding active pill, enhance `_FadeIndexedStack` with subtle slide+fade tab transition, wire `settings.onSleepTimerExpired` to `player.pause()`.
    - `test/widget_test.dart`: Update/extend smoke test to cover Settings + Dark/Light toggle + centered tabs + intelligent search without regressions.
  - [x] **Step 39.5 (`verifier`) — Full Audit, `flutter analyze`, `flutter test` & Final Sign-off:**
    - Inspect diffs across all modified files for Dark/Light contrast, disposal safety, overflow risks, and zero regressions.
    - Run `flutter analyze` (expect 0 issues) and `flutter test` (expect all tests green).
    - Once green, mark Étape 39 `[x]` and commit/push to `origin/dev` only (NEVER `main`).

### [x] Étape 40 — Theme-Safe Auth/Account Screens, Persistent Google Session & Salat/Adhan Alarms (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-01
- **Verification:** `flutter analyze` → `0 issues`; `flutter test` → **`37/37 passed in 9s`** (includes new `salat_service_test.dart` 3/3 + persistent Google session restore test in `auth_sync_service_test.dart`).
- **Branch Policy:** All changes committed & pushed ONLY to `dev` (do NOT push to `main` until user asks to merge).
- **Checklist:**
  - [x] **Step 40.1 — Fix Light/Dark theme visibility on Auth, Account, Subscription & Legal screens:**
    - Convert `lib/screens/account_sync_screen.dart` (was black-on-black in Light mode screenshot!), `lib/screens/auth_screen.dart`, `lib/screens/subscription_screen.dart`, `lib/screens/legal_policy_screen.dart` from static dark `AppTheme.*` tokens to `AppTheme.palette(context)` + `GlassBackdrop`/`GlassCard` so Dark & Light themes are both crisp and legible.
  - [x] **Step 40.2 — Persistent Google Sign-In session (no re-login on restart):**
    - `lib/services/auth_sync_service.dart`: Persist `_account` snapshot across restarts even when Firebase is enabled (until explicit `signOut()`, `deleteAccount()`, or confirmed server `suspended == true`), add silent `attemptLightweightAuthentication()` restore when returning with `_account == null`, never clear `_account` on offline/network errors, keep token refresh non-blocking.
    - `lib/main.dart`: Run Google ID token refresh safely after first frame without delaying UI or clearing session offline.
  - [x] **Step 40.3 — Salat (`أذان للصلاة`) Service & Prayer Time Engine:**
    - `lib/models/salat_models.dart`: `SalatPrayer`, `SalatCity`, `SalatCalculationMethod`, `SalatScheduleEntry`, `SalatSettings`.
    - `lib/data/salat_cities.dart`: Curated worldwide Islamic cities (Tunis, Sfax, Sousse, Makkah, Madinah, Cairo, Casablanca, Algiers, Istanbul, Paris, London, Dubai, Doha, Riyadh, Amman, Jerusalem, Kuala Lumpur, Jakarta, New York, Toronto, etc.) + country-to-method defaults.
    - `lib/services/salat_service.dart`: Persisted city, per-prayer Adhan toggles (`Fajr/Dhuhr/Asr/Maghrib/Isha`), pre-alert offset (`0/5/10/15/30` min before prayer), calculation method, live Aladhan API fetch (`api.aladhan.com/v1/timings`) with offline pure-Dart solar calculation fallback, live Open-Meteo city search, next-prayer countdown timer, cached Adhan audio trigger + native Android alarm scheduling via `com.noorify.app.quran_app/platform`.
  - [x] **Step 40.4 — Native Android Adhan Alarms & Audio:**
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/AdhanAlarmReceiver.kt`: High-priority notification with Arabic/English prayer name + **Stop Adhan** action + `MediaPlayer` Adhan playback (cached MP3 or default notification/alarm ringtone fallback offline).
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt`: Add `scheduleAdhanAlarms`, `cancelAdhanAlarms`, `requestNotificationPermission`, `areNotificationsEnabled`, `stopAdhan`, `playAdhanPreview`.
    - `android/app/src/main/AndroidManifest.xml`: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, receiver registration for `AdhanAlarmReceiver` & `AdhanBootReceiver` (re-schedule persisted alarms on reboot).
  - [x] **Step 40.5 — Salat UI (`lib/screens/salat_screen.dart`) & Navigation Entry Points:**
    - Glassmorphism Dark/Light `SalatScreen` with next-prayer countdown card, searchable City Picker modal, 5 prayer rows (Arabic + English, time, switch, reminder offset chip `At time / 5m / 10m / 15m / 30m`), calculation method picker, Adhan preview/stop button, notification permission banner.
    - Provide `SalatService` in `lib/main.dart`; add quick entry points in `HomeScreen`, `LibraryScreen`, and `SettingsScreen`.
  - [x] **Step 40.6 — Tests, Verification & Push to `origin/dev`:**
    - Add `test/salat_service_test.dart` (offline calculation sanity, reminder offset scheduling payload, persistence, city selection) and extend `test/auth_sync_service_test.dart` (persistent session restore across instances).
    - Run `flutter analyze` (0 issues) and `flutter test` (all green), mark Étape 40 `[x]`, commit & push ONLY to `origin/dev`.

### [x] Étape 41 — Download Website Redesign (`v1.0.4`), Main Release & CI/CD Trigger
- **Status:** Completed and pushed to `dev` & `main`
- **Date:** 2027-01-01
- **Actions Done:**
  - Bumped `pubspec.yaml` to `1.0.4+5` and updated `SettingsScreen` About label to `v1.0.4 • Quran, Halal Audio & Salat`.
  - Upgraded `docs/index.html` (both GitHub Pages and `sakinah-download.vercel.app`) with frosted glassmorphism cards, Dark/Light theme toggle, and **What's New in v1.0.4** highlights (Salat & Adhan, Glass UI & Light/Dark Mode, Smart Search & persistent Google session), preserving the Google Search Console verification meta tag.
  - Fast-forward merged `dev` → `main` and pushed to trigger the unified GitHub Actions CI/CD workflow (`flutter-test`, `web-test`, `vercel-deploy`, `android-apk` `v1.0.4` release).

### [x] Étape 42 — Full-Screen Lock-Screen Adhan Alarm, Exact Timing Fix, Home Adhan Card & Arabic/English Switcher (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-01
- **Verification:** `flutter analyze --no-pub` → `0 issues`; `flutter test --no-pub --timeout=30s -r compact` → **`42/42 passed in 14s`**.
- **Branch Policy:** All changes committed & pushed ONLY to `dev` (do NOT push to `main`).
- **Checklist & Ownership (strictly disjoint files):**
  - [x] **Step 42.1 (`adhan-android`) — Exact-Time Adhan Alarms + Full-Screen Lock-Screen Ringing UI:**
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/AdhanRingActivity.kt`: Full-screen alarm activity (`showWhenLocked`, `turnScreenOn`, wakes locked phone) modeled on user's reference video — OLED dark background with emerald/gold radial glow, large live digital clock & date, rocking mosque/bell icon with expanding circular ripples, prayer name (Arabic + English), and large bottom `Silence` / `إيقاف الأذان` pill button (plus hardware volume key silence).
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/AdhanAlarmReceiver.kt`: Use `AlarmManager.setAlarmClock(...)` so Android Doze / Xiaomi MIUI never delays Adhan by ~5 min; launch `AdhanRingActivity` via high-priority full-screen intent notification + direct activity start; close `AdhanRingActivity` immediately on `ACTION_STOP`.
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt` & `AndroidManifest.xml`: Add `USE_FULL_SCREEN_INTENT`, `USE_EXACT_ALARM`, register `AdhanRingActivity`, expose `canScheduleExactAlarms`, `openExactAlarmSettings`, localized `playAdhanPreview`.
    - `lib/models/salat_models.dart`, `lib/services/salat_service.dart`, `test/salat_service_test.dart`: Add manual time fine-tune (`-10..+10 min`), exact-alarm status check, localized alarm payload (`en`/`ar`), and unit tests.
  - [x] **Step 42.2 (`theme-settings`) — Arabic & English Localization + Language Switcher:**
    - `lib/core/l10n/app_strings.dart`: Zero-dependency `AppLanguage` (`en`, `ar`) & `AppStrings` with complete English + Arabic translations across Home, Search, Library, Settings, Salat, Auth, Account, Subscription, and Bottom Dock.
    - `lib/services/settings_service.dart`, `lib/screens/settings_screen.dart`, `test/settings_service_test.dart`: Persist `AppLanguage`, add `English | العربية` segmented picker in Settings, localize Settings UI, and add unit test.
  - [x] **Step 42.3 (`home-ui`) — Home Adhan Hero Card + Localized Home/Salat/Library:**
    - `lib/screens/home_screen.dart`: Add 3rd **Adhan (`الأذان`)** hero card right beside `Quran` and `Halal Music` showing live next prayer & time and opening `SalatScreen`; localize Home UI.
    - `lib/screens/salat_screen.dart`: Add Exact Alarm permission banner, Fine-Tune minute adjustment (`-10..+10 min`), full-screen Adhan preview trigger, and Arabic/English localization.
    - `lib/screens/library_screen.dart`: Localize Library UI via `AppStrings`.
  - [x] **Step 42.4 (`shell`) — Root RTL/LTR Directionality + Localized Dock/Search/Auth/Account/Sub + Widget Tests:**
    - `lib/main.dart`: Apply RTL/LTR `Directionality` from `SettingsService.language`, localize bottom dock labels, sync language code to `SalatService`.
    - `lib/screens/search_screen.dart`, `lib/screens/auth_screen.dart`, `lib/screens/account_sync_screen.dart`, `lib/screens/subscription_screen.dart`: Localize UI strings via `AppStrings` (keeping English defaults intact).
    - `test/widget_test.dart`: Add widget tests for Home Adhan card navigation and English ↔ Arabic RTL/LTR toggle.
  - [x] **Step 42.5 (`verifier`) — Full Audit, Tests, Push to `origin/dev`, and Wireless Phone Install:**
    - Audit all diffs, run `flutter analyze`, `flutter test`, build release APK, commit & push ONLY to `origin/dev` (NEVER `main`), mark Étape 42 `[x]`, and install & launch wirelessly on user's Redmi Note 13 Pro+ 5G.

### [x] Étape 43 — First-Time Welcome Onboarding (Language, GPS City Picker & Glass Login/Guest Flow) (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-01
- **Verification:** `flutter analyze --no-pub` → `0 issues`; `flutter test --no-pub --timeout=30s -r compact` → **`47/47 passed in 13s`**.
- **Branch Policy:** All changes committed & pushed ONLY to `dev` (do NOT push to `main`).
- **Checklist & Ownership (strictly disjoint files):**
  - [x] **Step 43.1 (`adhan-android`) — Native Android GPS Location Bridge + `SalatService.detectCityViaGps()`:**
    - `android/app/src/main/AndroidManifest.xml`: Add `ACCESS_COARSE_LOCATION` and `ACCESS_FINE_LOCATION` permissions.
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt`: Add `getCurrentLocation` MethodChannel handler (requests runtime location permission when needed, returns fresh or last-known `{latitude, longitude}` via `LocationManager` with 8s timeout, safe error/null handling if denied).
    - `lib/services/salat_service.dart` & `test/salat_service_test.dart`: Add `detectCityViaGps()` (calls `getCurrentLocation`, reverse-geocodes city/country via BigDataCloud free endpoint with nearest-city offline fallback from `SalatCities.popular`, updates city & prayer times), `locatingCity`, `locationError`, injectable test location provider, and unit tests.
  - [x] **Step 43.2 (`theme-settings`) — Onboarding Completion Persistence & Settings Replay Entry:**
    - `lib/services/settings_service.dart`: Persist `onboardingCompleted` (`sakinah_onboarding_completed_v1`), defaulting to `false` on fresh installs and `true` when `skipPrefsInit == true` unless `initialOnboardingCompleted` is specified.
    - `lib/screens/settings_screen.dart` & `test/settings_service_test.dart`: Add a replay **Welcome Setup** option in Settings + unit tests for onboarding persistence.
  - [x] **Step 43.3 (`home-ui`) — Glassmorphism 3-Step `OnboardingScreen`:**
    - `lib/screens/onboarding_screen.dart` (new): Step 1 Language (`English` / `العربية` live RTL/LTR + optional Dark/Light preview), Step 2 City & GPS (`Detect My City with GPS` button + live city search + popular city chips + next-prayer preview), Step 3 Welcome Login (`Continue with Google`, `Sign In with Email`, prominent `Continue as Guest` button — plus smart state if already signed in).
  - [x] **Step 43.4 (`shell`) — Root First-Time Launch Gate & Onboarding Widget Test:**
    - `lib/main.dart`: Show `OnboardingScreen` on first launch (`!settings.onboardingCompleted`) with smooth transition into `MainShell` upon completion.
    - `test/widget_test.dart`: Add end-to-end onboarding test (Language → City → Guest → `MainShell`) while keeping all existing tests green.
  - [x] **Step 43.5 (`verifier`) — Audit, Full Tests, Push ONLY to `origin/dev`, and Wireless Phone Install:**
    - Audit all diffs, run `flutter analyze` & `flutter test`, mark Étape 43 `[x]`, commit & push strictly to `origin/dev` (NEVER `main`), build signed release APK, and install & launch wirelessly on user's Redmi Note 13 Pro+ 5G.

### [x] Étape 44 — Synchronized Read & Listen Quran (`المصحف المرتل` Word-by-Word) & Vertical Home Page Redesign (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-01
- **Branch Policy:** Committed & pushed ONLY to `origin/dev` (NEVER `main`).
- **Actions Done:**
  - **Synchronized Read & Listen Data & Timing Engine (`lib/models/quran_reader_models.dart`, `lib/services/quran_reader_service.dart`):**
    - Integrated live Quran.com v4 Uthmani word-by-word text (`verses/by_chapter/{n}?words=true&word_fields=text_uthmani`) + reciter audio & word-level timing segments (`chapter_recitations/{id}/{n}?segments=true`) across 10 curated reciters (including Yasser ad-Dossari `174`, Alafasy `7`, Sudais `3`, Husary `6`, Abdul Basit `2`, Shuraim `10`, Minshawi `9`, Shatri `4`, Maher Al-Muaiqly `159`, Saad Al-Ghamdi `13`), with O(log n) binary-search active word lookup, in-memory cache, `SharedPreferences` persistence, and authentic offline Al-Fatihah fallback.
  - **Mushaf Reader UI & Reciter Switcher (`lib/screens/quran_reader_screen.dart`):**
    - Full-screen dark OLED / warm light parchment Mushaf view with continuous RTL Uthmani text, ornate Arabic-Indic verse medallions (`﴿١٧﴾`), real-time warm gold word-by-word highlighting synced to audio playback, tap-any-word to seek & play, long-press ("Touch any word to hold it") floating word meaning/transliteration card, searchable 114-Surah picker, font-size & auto-scroll settings, and a floating rounded bottom player bar with a tappable Reciter button (avatar, name, `Word by word` / live playback timer) that opens an instant Reciter switcher sheet.
  - **Vertical Home Page Redesign & Reciter Screen Wiring (`lib/screens/home_screen.dart`, `lib/screens/playlist_detail_screen.dart`):**
    - Added a top row of 4 small quick-action buttons (`Quran`, `Halal`, `Adhan`, `Read`) followed by a vertical column of 4 large full-width feature cards (**Quran**, **Halal Music**, **Adhan**, **Quran Read**), each featuring a big prominent CTA button inside it.
    - Added a **Read (`قراءة`)** pill button on Reciter detail screens to jump directly into synchronized Read & Listen with that reciter pre-selected.
  - **Tests (`test/quran_reader_service_test.dart`, `test/widget_test.dart`):**
    - Added unit & widget tests for word-by-word timing sync, Arabic-Indic numerals, offline fallback, interactive word hold & reciter switching, and the redesigned Home layout + Quran Reader navigation.

### [x] Étape 45 — Precision Word-by-Word Sync, Exact Reader Page Resume, Adhan Power/Volume Silence & Liquid-Glass Home Upgrade (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-01
- **Branch Policy:** Committed & pushed ONLY to `origin/dev` (NEVER `main`).
- **Actions Done:**
  - **Precision Word-by-Word Sync & Exact Bookmark Resume (`lib/models/quran_reader_models.dart`, `lib/services/quran_reader_service.dart`, `lib/screens/quran_reader_screen.dart`):**
    - Added 35ms `Stopwatch`-interpolated playback ticker anchored to `onPositionChanged` (eliminating Android `audioplayers` 200ms position step lag), snappy `45ms` gold word highlight transition, `+75ms` default audio-output lead compensation with an adjustable `-400..+400ms` **Word Sync Timing** slider in Reader Settings, and complete 7-verse offline Al-Fatihah word timings.
    - Added `ReaderBookmark` (`surahNumber`, `reciterId`, `verseNumber`, `scrollOffset`, `positionMs`, `fontSize`, `syncOffsetMs`) synced live in memory + `SharedPreferences` on scroll, seek, pause, Surah/reciter switch, and exit (`PopScope` + `dispose`), restoring the exact same Surah, page scroll offset, highlighted verse, and audio resume position on reopen.
  - **Adhan Hardware Power ("Shut") & Volume Button Silence (`android/.../AdhanRingActivity.kt`, `android/.../AdhanAlarmReceiver.kt`):**
    - Overrode `dispatchKeyEvent` in `AdhanRingActivity` for Volume Up/Down/Mute/Power/Media keys and added `ACTION_SCREEN_OFF` receiver (with 1s wake-up grace window).
    - Added dynamic `ACTION_SCREEN_OFF` + `android.media.VOLUME_CHANGED_ACTION` receiver in `AdhanPlayer` so pressing either the physical Power/Shut button or Volume buttons stops Adhan audio, cancels the notification, and closes the ringing UI whether the screen is open or notification-only.
  - **Liquid-Glass Home UI for Dark & Light Modes (`lib/widgets/glass_surface.dart`, `lib/screens/home_screen.dart`):**
    - Fixed status-bar overlap by wrapping `HomeScreen` in `SafeArea(bottom: false)` with a pinned frosted-glass 4-button quick bar (`Quran`, `Halal`, `Adhan`, `Read`).
    - Upgraded `GlassBackdrop` with richer 4-orb emerald/gold/teal aurora depth for both obsidian Dark and sunlit porcelain Light modes.
    - Rebuilt the 4 big vertical cards (`Quran`, `Halal Music`, `Adhan`, `Quran Read`) with layered frosted `BackdropFilter` glass, specular top-edge refraction sheen, dual Dark/Light palettes, scenic Masjid al-Haram twilight + live prayer countdown on Adhan, live `Continue Surah • Ayah` progress on Quran Read, and a 1-tap Dark/Light theme toggle in the Home header.
  - **Dev-Only Preview APK CI/CD (`.github/workflows/dev-preview-apk.yml`):**
    - Added a dedicated `dev`-branch workflow that runs `flutter analyze` + `flutter test`, builds a signed release APK, uploads it as a GitHub Actions artifact, and updates the rolling `dev-preview` pre-release (`prerelease: true`, `make_latest: false`) so the user can test new `dev` builds directly on their phone from anywhere without pushing to `main` or publishing a public version.

### [x] Étape 46 — Halal Mood Mixes (Gym, Sleep, Motivation & Mega-Mix) + 2×2 Liquid-Glass Home Grid (Adhan & Quran Read First) (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-02
- **Branch Policy:** Committed & pushed ONLY to `origin/dev` (triggers `Sakinah Dev Preview APK` automatically; NEVER pushes to `main`).
- **Actions Done:**
  - **7 New Verified Vocal-Only Tracks + 4 Flagship Mood Mixes (`lib/data/halal_music_catalog.dart`, `lib/services/catalog_provider.dart`):**
    - Verified live HTTP 206 `audio/mpeg` vocal-only streams (Muhammad Al-Muqit's *Hibi Ansar Al-Huda*, *Ya Rajaee*, *My Dream Gym Cut*, *Al-Jabiri Slow Sleep*; Maher Zain's *Ya Nabi Salam Alayka Vocals Only*; plus *Bismillah* and *Rabbi Ya Rahman*), bringing the catalog to 31 verified vocal tracks.
    - Added 4 curated mood playlists (`pl-halal-gym-mix`, `pl-halal-sleep-mix`, `pl-halal-motivation-mix`, `pl-halal-gym-megamix`), exposed `CatalogProvider.halalMoodMixes`, and wired gym/workout/motivation/sleep EN & AR search intents.
  - **2×2 Liquid-Glass Home Layout (`lib/screens/home_screen.dart`):**
    - Reordered pinned quick pills (`Adhan`, `Read`, `Quran`, `Halal`) and converted the 4 flagship showcase cards into a symmetrical **2×2 Liquid-Glass grid** with **Adhan & Quran Read FIRST (Row 1)** and **Quran & Halal Music SECOND (Row 2)**.
    - Added a dedicated **2×2 Halal Mood Mixes** (`ميكس أناشيد حلال`) frosted-glass section right underneath with 1-tap Play/Shuffle buttons for **Halal Gym**, **Halal Sleep**, **Motivation**, and **Gym Mega-Mix**.
  - **Tests (`test/widget_test.dart`):**
    - Verified 2×2 grid ordering (`Adhan` & `Quran Read` above `Quran` & `Halal Music`) and all 4 Halal Mood Mix cards + `catalog.halalMoodMixes`.

### [x] Étape 47 — Project Graphify & Graphify Sync Skills Setup (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-02
- **Actions Done:**
  - Verified live `graphify_graphify` MCP connection (`workspace: yassine-s-workspace-94d2ad`, `repository: YasineBoujnah/quran-halalmusic-play-app`, `status: ready`, `1,758` nodes indexed on `main`).
  - Added project-level **Graphify** skill (`.agents/skills/graphify/SKILL.md`) for code navigation, callers/traces, impact analysis, test lookup, and memory recall.
  - Added project-level **Graphify Sync** skill (`.agents/skills/graphify-sync/SKILL.md`) for status checks, background re-indexing, `main` vs `dev` Free-plan awareness, and safe memory updates.

### [x] Étape 48 — Five Flagship Features (Qibla Compass, Adhkar & Tasbih, Fade-Out Sleep Timer, Daily Verse Poster & Custom Mix Offline Pack) (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-02
- **Verification:** `flutter analyze --no-pub` → `0 issues` (23.9s); `flutter test --no-pub --timeout=30s -r compact` → **`65/65 passed`** (20s).
- **Branch Policy:** Committed & pushed strictly to `origin/dev` (triggers `Sakinah Dev Preview APK`; NEVER pushes to `main`).
- **Checklist & Ownership:**
  - [x] **Step 48.1 (`adhan-android`) — Live Qibla Compass & Native Compass/Share Bridges:**
    - `android/app/src/main/res/xml/file_paths.xml`, `AndroidManifest.xml`, `MainActivity.kt`: registered `FileProvider` (`${applicationId}.fileprovider`, `shared_verses/` cache path), `EventChannel("com.noorify.app.quran_app/compass")` (rotation-vector + accel/mag fallback, circular low-pass smoothing, clean unregister in `onCancel`/`onDestroy`), and `MethodChannel("com.noorify.app.quran_app/share")` (`shareImageFile` with `ClipData` & `FLAG_GRANT_READ_URI_PERMISSION`).
    - `lib/services/qibla_compass_service.dart`, `lib/widgets/qibla_compass_card.dart`, `lib/screens/salat_screen.dart`, `test/qibla_compass_test.dart` (4/4 passed): pure spherical bearing/distance math, Liquid-Glass rotating Qibla compass card with ±5° emerald alignment glow + one-shot haptic, embedded in `SalatScreen`.
  - [x] **Step 48.2 (`theme-settings`) — Daily Adhkar & Glass Tasbih + Fade-Out Sleep Timer:**
    - `lib/data/adhkar_catalog.dart`, `lib/screens/adhkar_tasbih_screen.dart`: curated Morning/Evening/Sleep Adhkar + 6 Tasbih phrases, date-keyed daily progress persistence, `33`/`99`/`∞` modes, tactile orb counter + sweep ring, persisted lifetime total.
    - `lib/services/audio_player_service.dart`, `lib/widgets/sleep_timer_sheet.dart`, `lib/screens/full_player_screen.dart`, `test/adhkar_and_sleep_timer_test.dart`: smooth 10s volume fade-out (`1.0 → 0.1`) with volume restore on pause/cancel/next play, frosted-glass `15m / 30m / 45m / End of Track / Turn Off` sheet wired into `FullPlayerScreen`.
  - [x] **Step 48.3 (`home-ui`) — Daily Verse Card + Share Glass Poster + Home Quick Tools:**
    - `lib/data/daily_verses_catalog.dart`, `lib/widgets/daily_verse_card.dart`, `test/daily_verse_test.dart` (3/3 passed): 20 authentic inspiring verses, deterministic daily selection + cyclic shuffle, 3-theme `RepaintBoundary` 3x PNG Story Poster sharing via `shared_verses/sakinah_daily_verse.png` + clipboard fallback.
    - `lib/screens/home_screen.dart`: added 1-tap Sleep Timer (`home-mix-sleep-timer`) on Halal Sleep card, `home-daily-verse` card, and 2-column Quick Tools row (`home-tool-adhkar`, `home-tool-mix-builder`) preserving all existing keys & 2×2 order.
  - [x] **Step 48.4 (`shell`) — Custom Mix Builder / Offline Pack + Library & Playlist Wiring:**
    - `lib/screens/custom_mix_builder_screen.dart`, `test/custom_mix_builder_test.dart`: Saved Packs shelf (Play/Download/Delete), presets, dual Halal Vocals / Quran Surahs multi-select pickers, `Save Mix` & subscription-gated `Save & Download Offline`.
    - `lib/screens/library_screen.dart`, `lib/screens/playlist_detail_screen.dart`, `test/widget_test.dart`: added Library tool shortcuts, Playlist Sleep Timer button, and Home tool/Daily Verse assertions.

### [x] Étape 49 — Sakinah v1.0.5 Release (Light Mode Polish, Zero-Popup Google Session, 120fps Performance, Website v1.0.5 & Main CI/CD)
- **Status:** Completed, verified, and released to `main` (NO wireless phone install)
- **Date:** 2027-01-02
- **Verification:** `flutter analyze --no-pub` → `0 issues` (34.3s); `flutter test --no-pub --timeout=30s -r compact` → **`66/66 passed`** (19s); `admin-web` `typecheck` → `EXIT 0`; `admin-web` `test` → **`3/3 passed`**.
- **Checklist & Ownership:**
  - [x] **Step 49.1 (`theme-settings`) — Zero-Popup Google Startup Session & `v1.0.5+6` Bump:**
    - `lib/services/auth_sync_service.dart`, `lib/main.dart`, `test/auth_sync_service_test.dart` (8/8 passed): stopped automatic `attemptLightweightAuthentication()` on cold launch so returning Google users stay signed in without recurring Credential Manager popups; reduced `_GlassBottomDock` blur to `sigma: 10` inside `RepaintBoundary`.
    - `pubspec.yaml` (`1.0.5+6`), `lib/screens/settings_screen.dart` (`v1.0.5` EN/AR).
  - [x] **Step 49.2 (`home-ui`) — Light Mode Polish, Un-Truncated Mood Mix Cards & GPU Blur Removal:**
    - `lib/widgets/glass_surface.dart`, `lib/core/theme/app_theme.dart`, `lib/widgets/mini_player.dart`, `lib/widgets/daily_verse_card.dart`, `lib/screens/home_screen.dart`: removed 60fps `AnimationController.repeat()` loop from `GlassBackdrop`, capped `GlassCard` blur to `10` (and `blur: 0` on all scrolling cards), polished daylight Light mode palette & `_BigFeatureCard` contrast, redesigned `_HalalMoodMixCard` as a 2-row card so titles never truncate, and trimmed greeting to first name.
  - [x] **Step 49.3 (`adhan-android`) — Performance & Stability Hardening:**
    - `android/app/src/main/kotlin/com/noorify/app/quran_app/MainActivity.kt`: compass `EventChannel` throttled to `60ms` (~16Hz) + `>= 0.8°` delta filter.
    - `lib/screens/quran_reader_screen.dart`, `lib/screens/adhkar_tasbih_screen.dart`, `lib/screens/custom_mix_builder_screen.dart`, `lib/widgets/qibla_compass_card.dart`: 50ms lifecycle-aware reader ticker + per-verse `RepaintBoundary`, `blur: 0` on scrolling cards, and refined Light/Dark contrast.
  - [x] **Step 49.4 (`shell`) — Website Upgrade to `v1.0.5` & Dark/Light Widget Test Verification:**
    - `docs/index.html`: upgraded badges/metadata/highlights to `v1.0.5`, polished Light-mode contrast, preserved Google Search Console meta tag, APK download URL, privacy/delete links, and `#theme-toggle`.
    - `test/widget_test.dart` (4/4 passed).
  - [x] **Step 49.5 (`verifier`) — Full Audit, `dev` → `main` FF Release & Live CI/CD Check.**

### [x] Étape 50 — Light Mode Gradient & Contrast Fix, In-App Share Website + QR Code & Locked-Screen Adhan Wake/Stop Fix (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-02
- **Verification:** `flutter analyze --no-pub` → `0 issues` (8.7s); `flutter test --no-pub --timeout=30s -r compact` → **`67/67 passed`** (19s); `./gradlew :app:compileDebugKotlin` → `BUILD SUCCESSFUL`.
- **Branch Policy:** Committed & pushed strictly to `origin/dev` (triggers `Sakinah Dev Preview APK`; NEVER pushes to `main`).
- **Actions Done:**
  - **Light Mode Background, Cards & Text Fix (`lib/core/theme/app_theme.dart`, `lib/widgets/glass_surface.dart`, `lib/screens/home_screen.dart`, `lib/widgets/daily_verse_card.dart`, `lib/widgets/qibla_compass_card.dart`):**
    - Eliminated the muddy grey smudge band across the top of all 4 Home feature cards in Light Mode by replacing `Colors.transparent` (`#00000000`) stops in white/colored gradients with `Colors.white.withValues(alpha: 0.0)` and `accentColor.withValues(alpha: 0.0)` (also fixed in `DailyVerseCard` and `QiblaCompassCard`).
    - Removed dark artwork bleed on Light Mode `_BigFeatureCard` tiles and refined `AppTheme.light` + `_BokehBackdropPainter` to a crisp alabaster-porcelain backdrop (`#F3F7F5`), pure white glass cards (`#F7FFFFFF`), clean pastel tints, and higher-contrast deep forest ink (`#081C16` / `#334E45` / `#546D64`, emerald `#097D56`, gold `#9A670C`).
  - **In-App Share Download Website + QR Code (`assets/images/sakinah_download_qr.png`, `lib/widgets/share_app_sheet.dart`, `lib/screens/home_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/settings_screen.dart`, `test/share_app_sheet_test.dart`):**
    - Bundled a verified 600×600 offline QR PNG for `https://sakinah-download.vercel.app` (`assets/images/sakinah_download_qr.png`, 793 bytes).
    - Built `ShareAppSheet` with a scannable branded Sakinah QR invite card (`RepaintBoundary` 3× PNG export via existing native `com.noorify.app.quran_app/share` FileProvider channel) + 1-tap `Copy Link`, wired into Home header (`home-share-qr-btn`), Library (`library-share-qr-row`), and Settings (`settings-share-qr-row`).
  - **Locked-Screen Adhan Wake-Up, Visibility & Stop Fix (`android/.../AdhanAlarmReceiver.kt`, `android/.../AdhanRingActivity.kt`, `android/.../MainActivity.kt`, `lib/services/salat_service.dart`, `lib/screens/salat_screen.dart`):**
    - Added temporary `SCREEN_BRIGHT_WAKE_LOCK | ACQUIRE_CAUSES_WAKEUP | ON_AFTER_RELEASE` wake lock on alarm fire so locked screens turn on immediately; added `setDeleteIntent(stopPending)` + `setBypassDnd(true)` so swiping or tapping the lock-screen notification immediately stops Adhan; fixed hardware Volume key silence to trigger even when volume is already at max/min; added `ACTION_USER_PRESENT` fallback to pop `AdhanRingActivity` immediately on unlock if OEM lock-screen restrictions hid it.
    - Added Android 14+ `canUseFullScreenIntent` / `openFullScreenIntentSettings` (`ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT`), Xiaomi/MIUI/HyperOS `openLockScreenPermissionSettings` (`miui.intent.action.APP_PERM_EDITOR` with App Info fallback), lifecycle-aware permission refresh on `SalatScreen`, and a **Test on Lock Screen (5s)** (`scheduleLockScreenAdhanTest`) real `AlarmClock` test button.

### [x] Étape 51 — Top 5 Next-Gen Features: Android Prayer Widget, Muezzin Voice Picker, In-App Update Checker, Khatmah & Streak Tracker (Firebase Sync) & Reader Speed/Hifz Loop (Branch: `dev`)
- **Status:** Completed and verified
- **Date:** 2027-01-02
- **Verification:** `flutter analyze --no-pub --no-fatal-infos` → `0 errors / 0 warnings`; `flutter test --no-pub -r compact` → **`77/77 passed`**; `admin-web` `npm run typecheck` → `EXIT 0`, `npm test` → **`4/4 passed`**; Android XML validation → `6/6 OK`.
- **Branch Policy:** Committed & pushed strictly to `origin/dev` (triggers `Sakinah Dev Preview APK`; NEVER pushes to `main`).
- **Actions Done:**
  - **1. Android Home-Screen Prayer & Next-Adhan Widget (`android/.../SakinahPrayerWidgetProvider.kt`, `res/layout/sakinah_prayer_widget.xml`, `res/drawable/sakinah_widget_*.xml`, `res/xml/sakinah_prayer_widget_info.xml`, `AndroidManifest.xml`, `MainActivity.kt`, `lib/services/salat_service.dart`, `lib/main.dart`):**
    - Built a pure-Kotlin frosted emerald-glass Android `AppWidgetProvider` displaying the live next-prayer countdown (`Chronometer` countdown on API 24+ with offline fallback), city badge, active Muezzin label, and a 1-tap `▶ Play Quran` button launching `MainActivity` with `sakinah_action=play_quran` (plus tapping the widget body opens `SalatScreen`).
    - Synced automatically from `SalatService.syncHomeWidget()` and refreshed natively when Adhan alarms fire or the device boots.
  - **2. Choose Your Muezzin Voice + Softer Fajr Adhan + Offline Caching (`lib/models/salat_models.dart`, `lib/services/salat_service.dart`, `lib/screens/salat_screen.dart`, `android/.../AdhanAlarmReceiver.kt`, `MainActivity.kt`, `test/muezzin_and_widget_payload_test.dart`):**
    - Added 4 verified Muezzin voices (**Makkah**, **Madinah**, **Al-Aqsa**, **Mishary Alafasy**) plus a dedicated **Softer Fajr Adhan** (`softVolume = 0.62f`) with per-voice offline caching into Android `filesDir`, live preview buttons, and `Offline` readiness badges in `SalatScreen`.
  - **3. In-App Update Checker (`lib/core/config/app_version.dart`, `lib/services/update_check_service.dart`, `lib/screens/home_screen.dart`, `lib/screens/settings_screen.dart`, `test/update_check_service_test.dart`):**
    - Compares `AppVersion.current` against GitHub `/releases/latest` (ignoring `dev-preview` prereleases), surfaces a dismissible 1-tap `"New Sakinah Update Available"` glass banner on `HomeScreen` linking straight to `Sakinah-Android.apk`, and adds a manual **Check for Updates** row in `SettingsScreen`.
  - **4. Quran Khatmah & Listening Streak Tracker with Firebase Sync (`lib/data/quran_juz_catalog.dart`, `lib/services/khatmah_streak_service.dart`, `lib/widgets/khatmah_streak_card.dart`, `lib/services/audio_player_service.dart`, `admin-web/src/lib/types.ts`, `admin-web/src/lib/data-store.ts`, `admin-web/src/app/api/app/sync/route.ts`, `test/khatmah_streak_service_test.dart`):**
    - Added customizable daily reading/listening goals (`10/15/30 min` or `1/2 Hizb/day`), 7-day activity dots & streak counter on `HomeScreen`, automatic 30-Juz & 114-Surah completion tracking from both `AudioPlayerService` and `QuranReaderScreen`, and conflict-free Firebase Firestore sync (`sakinahUsers/{uid}.khatmah`) via `/api/app/sync`.
  - **5. Quick Surah Mini-Jump + Playback Speed (`0.75x / 1.0x / 1.25x`) & Hifz Loop-Ayah (`3× / 5× / ∞`) (`lib/models/quran_reader_models.dart`, `lib/services/quran_reader_service.dart`, `lib/screens/quran_reader_screen.dart`, `test/reader_hifz_and_speed_test.dart`):**
    - Added a horizontal Quick Surah Mini-Jump bar (Prev/Next Surah + beloved Surahs + 1-tap Ayah # grid jumper), persisted `0.75x / 1.0x / 1.25x` playback speed with speed-scaled 20Hz word-sync interpolation, and `HifzAyahLoopController` (`Off / 3× / 5× / ∞`) with tap-any-Ayah-number looping directly inside `QuranReaderScreen`.

### [x] Étape 52 — Release v1.0.6: 3-Column Quran Reciters Page, Read/Listen Stats & Medals, SQLite + Cloud Notifications Center, In-App Dual QR Code & Website/CI-CD Release
- **Status:** Completed and verified
- **Date:** 2027-01-02
- **Actions Done:**
  - **3-Column Quran Reciters Gallery (`lib/screens/quran_reciters_screen.dart`, `lib/screens/home_screen.dart`):**
    - Built a dedicated frosted-glass `QuranRecitersScreen` displaying all 10 Quran reciters in a vertical scrolling **3-per-row grid** (`SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3)`) with live search, `All / Featured` filters, active playing glow indicator, and quick Mushaf button.
    - Routed both the Home `Quran` quick chip (`home-quick-quran`) and the Home `Quran` feature card & button (`home-big-quran`) straight to `QuranRecitersScreen`.
  - **Read vs Listen Statistics, Daily Goals & Streak Medals (`lib/services/khatmah_streak_service.dart`, `lib/widgets/khatmah_streak_card.dart`, `lib/screens/quran_reader_screen.dart`, `admin-web/src/lib/data-store.ts`):**
    - Tracked `KhatmahActivitySource.listen` vs `KhatmahActivitySource.read` separately (today, lifetime totals, and 7-day stacked breakdown bar chart).
    - Added 8 milestone medals (`First Step 1d`, `Steady Heart 3d`, `7-Day Medal`, `14-Day Medal`, `30-Day Medal`, `100-Day Crown`, `First Juz`, `Khatmah Master`) with accurate Juz completion progress, surfaced directly on Home (`home-khatmah-medals-pill`) and in the Khatmah detail sheet, and synced conflict-free to Firebase Firestore via `/api/app/sync`.
  - **In-App Notifications Center with Local SQLite & Cloud Sync (`android/.../NotificationDbHelper.kt`, `MainActivity.kt`, `lib/models/app_notification.dart`, `lib/services/notification_center_service.dart`, `lib/screens/notifications_screen.dart`, `admin-web/src/app/api/app/sync/route.ts`):**
    - Built a thread-safe singleton Android `SQLiteOpenHelper` (`sakinah_notifications.db`) with Android 13+ `POST_NOTIFICATIONS` permission check and `MethodChannel` CRUD (`notifInsert`, `notifList`, `notifMarkRead`, `notifMarkAllRead`, `notifMarkSynced`, `notifDelete`, `notifClearAll`).
    - Built `NotificationsScreen` with `All / Unread / Important` filter tabs, swipe-to-delete, cloud sync button, and a dedicated `_SendNotificationSheet` composer (`StatefulWidget` with safe controller disposal and `Material` transparency wrapper).
    - Wired Khatmah daily goals, medal unlocks, and newly discovered GitHub Releases (`UpdateCheckService.onUpdateFound`) to automatically save deduplicated important notifications into SQLite and sync important items to Firestore.
  - **In-App Dual QR Code, Update Checker & v1.0.6 Website / CI-CD Release (`assets/images/sakinah_latest_apk_qr.png`, `lib/widgets/share_app_sheet.dart`, `lib/core/config/app_version.dart`, `pubspec.yaml`, `docs/index.html`):**
    - Bumped version to **`1.0.6+7`**, bundled an offline 600×600 QR PNG for direct latest `Sakinah-Android.apk` downloads alongside `sakinah-download.vercel.app` inside `ShareAppSheet` with a 1-tap **Download Page / Direct APK** switcher and **Check for Updates** action.
    - Updated `docs/index.html` to `v1.0.6` with live `/releases/latest` APK download button, mobile-visible QR code encoding the direct APK link, and refreshed feature cards.

## Deferred by User
- Optional Quran tafsir integration remains deferred; synchronized word-by-word Uthmani reading with live reciter audio is now implemented in Étape 44.