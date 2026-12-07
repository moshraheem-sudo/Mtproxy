# Keep Room databases, WorkManager, and SQLite classes/constructors for R8 Release builds
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class androidx.sqlite.** { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class androidx.startup.** { *; }

# Keep TeleProxy native Android entrypoints, services, and workers
-keep class com.example.teleproxy_flutter.** { *; }
