# Session Progress & Handoff Tracker (`AI_PROGRESS_ETAPES.md`)

> **Purpose:** This file documents each completed and planned *étape* (step) for **Noorify (Quran & Halal Audio)**. Read it to understand the architecture, implemented features, tested commands, provider setup still required, and where to continue.
>
> **Rule:** Update this file immediately upon completing each étape.

---

## Project Snapshot
- **Project Name:** `quran_app` (Display Name: **Noorify** — Quran & Halal Audio)
- **Workspace:** `e:\my project\quran-app`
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

---

## How Another AI Session Should Resume From Here
1. **Read This File First:** Check completed Étapes `1`–`17` above and pick up starting at **Étape 18+** below.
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
   - Theme: `lib/core/theme/app_theme.dart`
   - Models: `lib/models/audio_models.dart`
   - Data, Streams & Media: `lib/data/quran_catalog.dart`, `lib/data/halal_music_catalog.dart`, `assets/data/surahs.json`, `assets/images/`, `assets/videos/`
   - State & Services: `lib/services/catalog_provider.dart`, `lib/services/audio_player_service.dart`, `lib/services/background_audio_handler.dart`, `lib/services/ad_service.dart`, `lib/services/download_service.dart`, `lib/services/download_access_service.dart`, `lib/services/storage_service.dart`, `lib/services/auth_sync_service.dart`
   - Screens: `lib/screens/home_screen.dart`, `lib/screens/auth_screen.dart`, `lib/screens/subscription_screen.dart`, `lib/screens/playlist_detail_screen.dart`, `lib/screens/full_player_screen.dart`, `lib/screens/search_screen.dart`, `lib/screens/library_screen.dart`, `lib/screens/account_sync_screen.dart`
   - Widgets: `lib/widgets/artwork_tile.dart`, `lib/widgets/track_tile.dart`, `lib/widgets/mini_player.dart`, `lib/widgets/ad_break_overlay.dart`, `lib/widgets/quran_ambient_video.dart`

---

## Future Roadmap (Next Étapes for Future AI Sessions)
- **[ ] Étape 18 — Synced Ayah Text, Translation & Tafsir:** Integrate `api.quran.com` / `api.alquran.cloud` verse-by-verse Arabic text + English/French translation inside `FullPlayerScreen`.
- **[ ] Étape 19 — Production Monetization Validation:** Add trusted server-side store receipt/subscription validation before production release; verify Google Play renewal/expiration and AdMob interstitial/reward flows on test accounts.
- **[ ] Étape 20 — Additional Licensed Reciter Portraits:** Add authentic, licensed portraits for other reciters after verifying source, identity, and attribution requirements.
