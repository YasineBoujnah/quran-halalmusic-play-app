# Room & WorkManager (fixes release crash: Failed to create an instance of androidx.work.impl.WorkDatabase)
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.** { *; }
-keep class androidx.work.** { *; }
-keep class androidx.startup.** { *; }
-keep class androidx.sqlite.** { *; }

# Google Mobile Ads (AdMob)
-keep public class com.google.android.gms.ads.** { public *; }
-keep public class com.google.ads.** { public *; }

# Google Play Billing
-keep class com.android.billingclient.** { *; }

# Background audio service & media session
-keep class com.ryanheise.audioservice.** { *; }
-keep class androidx.media.** { *; }

# Suppress harmless missing-reference warnings from Play Services / WorkManager
-dontwarn com.google.android.gms.**
-dontwarn androidx.work.**
