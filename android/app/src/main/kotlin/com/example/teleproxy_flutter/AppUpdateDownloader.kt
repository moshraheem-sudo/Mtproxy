package com.example.teleproxy_flutter

import android.app.DownloadManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.FileProvider
import io.flutter.plugin.common.EventChannel
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.Locale
import kotlin.concurrent.thread

object AppUpdateDownloader {
    private const val CHANNEL_ID = "teleproxy_updates_channel"
    private const val NOTIF_ID = 2002
    private const val PREFS_NAME = "teleproxy_update_state"

    @Volatile
    private var cancelled = false

    @Volatile
    private var paused = false

    @Volatile
    private var activeThread: Thread? = null

    @Volatile
    var progressSink: EventChannel.EventSink? = null

    private val mainHandler = Handler(Looper.getMainLooper())

    fun canRequestPackageInstalls(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    fun openInstallPermissionSettings(context: Context): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${context.packageName}")
                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                context.startActivity(intent)
                true
            } else {
                true
            }
        } catch (_: Throwable) {
            false
        }
    }

    fun getPersistedDownloadState(context: Context): Map<String, Any?> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        var status = prefs.getString("status", "idle") ?: "idle"
        val localPath = prefs.getString("localPath", null)
        val partPath = prefs.getString("partPath", null)
        var downloaded = prefs.getLong("downloadedBytes", 0L)
        val total = prefs.getLong("totalBytes", 0L)

        if (status == "ready" && (localPath == null || !File(localPath).exists())) {
            status = "idle"
            downloaded = 0L
            prefs.edit().putString("status", "idle").putLong("downloadedBytes", 0L).remove("localPath").apply()
        } else if (status == "paused" && (partPath == null || !File(partPath).exists())) {
            status = "idle"
            downloaded = 0L
            prefs.edit().putString("status", "idle").putLong("downloadedBytes", 0L).remove("partPath").apply()
        } else if (status == "downloading" && activeThread?.isAlive != true) {
            status = if (partPath != null && File(partPath).exists()) "paused" else "idle"
            prefs.edit().putString("status", status).apply()
        }

        return mapOf(
            "status" to status,
            "url" to prefs.getString("url", null),
            "version" to prefs.getString("version", null),
            "downloadedBytes" to downloaded,
            "totalBytes" to total,
            "publishedUri" to prefs.getString("publishedUri", null),
            "fileExists" to (localPath != null && File(localPath).exists())
        )
    }

    fun pauseDownload(context: Context): Boolean {
        paused = true
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString("status", "paused").apply()
        return true
    }

    fun cancelDownload(context: Context): Boolean {
        cancelled = true
        paused = false
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.getString("localPath", null)?.let { runCatching { File(it).delete() } }
        prefs.getString("partPath", null)?.let { runCatching { File(it).delete() } }
        val updatesDir = File(context.filesDir, "updates")
        updatesDir.listFiles()?.forEach { file ->
            if (file.name.endsWith(".apk") || file.name.endsWith(".apk.part")) {
                runCatching { file.delete() }
            }
        }
        prefs.edit().clear().apply()
        emitProgress("cancelled", 0L, 0L, null)
        return true
    }

    /**
     * Clears a finished download when its target version is already installed,
     * so the update card never offers an installation that cannot happen.
     */
    fun clearUpdateStateIfInstalled(context: Context, installedLabel: String): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val downloadedLabel = prefs.getString("version", null) ?: return false
        if (!sameVersionLabel(downloadedLabel, installedLabel)) return false
        return cancelDownload(context)
    }

    private fun sameVersionLabel(left: String, right: String): Boolean {
        fun parts(value: String): Pair<String, Long> {
            val trimmed = value.trim().removePrefix("v").removePrefix("V")
            val name = trimmed.substringBefore('+', trimmed)
            val build = trimmed.substringAfter('+', "0").toLongOrNull() ?: 0L
            return name to build
        }
        val a = parts(left)
        val b = parts(right)
        return a.first == b.first && a.second == b.second
    }

    fun resumeDownload(context: Context, currentVersion: String = "2.0.0"): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val url = prefs.getString("url", null) ?: return false
        val version = prefs.getString("version", currentVersion) ?: currentVersion
        val expectedSha256 = prefs.getString("sha256", null)
        return downloadApk(context, url, version, currentVersion, isResume = true, expectedSha256 = expectedSha256)
    }

    /** Posts one system notification per newly detected update (no repeats). */
    fun notifyUpdateAvailable(context: Context, versionLabel: String): Boolean {
        if (versionLabel.isBlank()) return false
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getString("notifiedVersion", null) == versionLabel) return false
        createChannel(context)
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val pendingIntent = launchIntent?.let {
            PendingIntent.getActivity(
                context,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentTitle("TeleProxy $versionLabel")
            .setContentText("A new TeleProxy update is available")
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .apply { if (pendingIntent != null) setContentIntent(pendingIntent) }
            .build()
        val id = 3000 + (versionLabel.hashCode() and 0x0FFF)
        NotificationManagerCompat.from(context).notify(id, notification)
        prefs.edit().putString("notifiedVersion", versionLabel).apply()
        return true
    }

    fun openDownloadFolder(context: Context): Boolean {
        return try {
            val intent = Intent(DownloadManager.ACTION_VIEW_DOWNLOADS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (intent.resolveActivity(context.packageManager) != null) {
                context.startActivity(intent)
                true
            } else {
                false
            }
        } catch (_: Throwable) {
            false
        }
    }

    fun installDownloadedApk(context: Context, currentVersion: String = "2.0.0"): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val localPath = prefs.getString("localPath", null) ?: return false
        val apkFile = File(localPath)
        if (!apkFile.exists()) {
            prefs.edit().putString("status", "idle").remove("localPath").apply()
            emitProgress("idle", 0L, 0L, "apk_missing")
            return false
        }
        if (!canRequestPackageInstalls(context)) {
            openInstallPermissionSettings(context)
            emitProgress("ready", apkFile.length(), apkFile.length(), "install_permission_required")
            return false
        }
        val expectedSha256 = prefs.getString("sha256", null)
        if (!expectedSha256.isNullOrBlank() && !sha256Matches(apkFile, expectedSha256)) {
            emitProgress("error", apkFile.length(), apkFile.length(), "apk_hash_mismatch")
            return false
        }
        return when (val check = SecurityGuard.verifyDownloadedUpdateApk(context, apkFile, currentVersion)) {
            is ApkVerificationResult.Invalid -> {
                if (check.reasonKey == "apk_already_installed" ||
                    check.reasonKey == "apk_downgrade_blocked"
                ) {
                    // The stored file can never install: drop it instead of
                    // leaving a contradictory "ready" state behind.
                    cancelDownload(context)
                } else {
                    emitProgress("error", apkFile.length(), apkFile.length(), check.reasonKey)
                }
                false
            }
            ApkVerificationResult.Valid -> {
                installVerifiedApk(context, apkFile)
                true
            }
        }
    }

    fun downloadAndInstall(
        context: Context,
        apkUrl: String,
        targetVersion: String,
        currentVersion: String,
        expectedSha256: String? = null
    ): Boolean {
        return downloadApk(
            context, apkUrl, targetVersion, currentVersion,
            isResume = false, expectedSha256 = expectedSha256
        )
    }

    fun downloadApk(
        context: Context,
        apkUrl: String,
        targetVersion: String,
        currentVersion: String,
        isResume: Boolean,
        expectedSha256: String? = null
    ): Boolean {
        if (!SecurityGuard.isTrustedHttpsUrl(apkUrl)) {
            emitProgress("error", 0L, 0L, "untrusted_source")
            return false
        }
        if (activeThread?.isAlive == true) {
            return false
        }

        cancelled = false
        paused = false
        createChannel(context)

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val updatesDir = File(context.filesDir, "updates").apply { mkdirs() }
        val safeLabel = targetVersion.replace(Regex("[^A-Za-z0-9._+-]"), "_")
        val apkFileName = "TeleProxy-$safeLabel.apk"
        val tempFile = File(updatesDir, "$apkFileName.part")
        val targetFile = File(updatesDir, apkFileName)

        if (!isResume) {
            tempFile.delete()
            targetFile.delete()
            // Drop APKs left from older versions so no stale file can be installed.
            updatesDir.listFiles()?.forEach { file ->
                if (file.absolutePath != tempFile.absolutePath &&
                    file.absolutePath != targetFile.absolutePath &&
                    (file.name.endsWith(".apk") || file.name.endsWith(".apk.part"))
                ) {
                    runCatching { file.delete() }
                }
            }
            prefs.edit()
                .putString("url", apkUrl)
                .putString("version", targetVersion)
                .putString("partPath", tempFile.absolutePath)
                .putString("status", "downloading")
                .putLong("downloadedBytes", 0L)
                .putLong("totalBytes", 0L)
                .remove("etag")
                .remove("localPath")
                .remove("publishedUri")
                .remove("sha256")
                .apply {
                    if (!expectedSha256.isNullOrBlank()) {
                        putString("sha256", expectedSha256.lowercase(Locale.US))
                    }
                }
        } else {
            prefs.edit().putString("status", "downloading").apply()
        }

        activeThread = thread(start = true) {
            try {
                val existingBytes = if (isResume && tempFile.exists()) tempFile.length() else 0L
                val savedEtag = if (isResume) prefs.getString("etag", null) else null

                emitProgress("downloading", existingBytes, prefs.getLong("totalBytes", 0L), null)
                updateNotification(context, "TeleProxy Update", "Starting download...", 0, true)

                val conn = (URL(apkUrl).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 20000
                    readTimeout = 60000
                    instanceFollowRedirects = true
                    setRequestProperty("User-Agent", "TeleProxy-Android/$currentVersion")
                    if (existingBytes > 0L) {
                        setRequestProperty("Range", "bytes=$existingBytes-")
                        if (!savedEtag.isNullOrBlank()) {
                            setRequestProperty("If-Range", savedEtag)
                        }
                    }
                }

                val code = conn.responseCode
                if (code !in 200..299 && code != 206) {
                    prefs.edit().putString("status", "error").apply()
                    emitProgress("error", existingBytes, 0L, "http_$code")
                    updateNotification(context, "Update Failed", "HTTP $code", 0, false)
                    return@thread
                }

                val appendMode = (code == 206 && existingBytes > 0L)
                val responseLen = conn.contentLengthLong
                val totalBytes = if (appendMode && responseLen > 0L) {
                    existingBytes + responseLen
                } else {
                    responseLen
                }
                val etag = conn.getHeaderField("ETag")
                if (!etag.isNullOrBlank()) {
                    prefs.edit().putString("etag", etag).apply()
                }
                prefs.edit().putLong("totalBytes", totalBytes).apply()

                var downloaded = if (appendMode) existingBytes else 0L
                val buffer = ByteArray(16 * 1024)
                var lastEmit = 0L

                conn.inputStream.use { input ->
                    FileOutputStream(tempFile, appendMode).use { output ->
                        while (!cancelled && !paused) {
                            val read = input.read(buffer)
                            if (read == -1) break
                            output.write(buffer, 0, read)
                            downloaded += read

                            val now = System.currentTimeMillis()
                            if (now - lastEmit >= 200L) {
                                lastEmit = now
                                prefs.edit().putLong("downloadedBytes", downloaded).apply()
                                val pct = if (totalBytes > 0L) ((downloaded * 100) / totalBytes).toInt() else -1
                                emitProgress("downloading", downloaded, totalBytes, null)
                                val text = if (totalBytes > 0L) {
                                    "${formatMb(downloaded)} / ${formatMb(totalBytes)} ($pct%)"
                                } else {
                                    formatMb(downloaded)
                                }
                                updateNotification(context, "Downloading TeleProxy", text, pct.coerceAtLeast(0), totalBytes <= 0L)
                            }
                        }
                    }
                }

                if (cancelled) {
                    tempFile.delete()
                    prefs.edit().clear().apply()
                    emitProgress("cancelled", 0L, 0L, null)
                    return@thread
                }

                if (paused) {
                    prefs.edit()
                        .putString("status", "paused")
                        .putLong("downloadedBytes", downloaded)
                        .apply()
                    emitProgress("paused", downloaded, totalBytes, null)
                    updateNotification(context, "Update Paused", formatMb(downloaded), 0, false)
                    return@thread
                }

                if (targetFile.exists()) targetFile.delete()
                tempFile.renameTo(targetFile)

                val requiredSha256 = prefs.getString("sha256", null)
                if (!requiredSha256.isNullOrBlank() && !sha256Matches(targetFile, requiredSha256)) {
                    targetFile.delete()
                    prefs.edit().putString("status", "error").remove("localPath").apply()
                    emitProgress("error", downloaded, totalBytes, "apk_hash_mismatch")
                    updateNotification(context, "Update Rejected", "apk_hash_mismatch", 0, false)
                    return@thread
                }

                when (val check = SecurityGuard.verifyDownloadedUpdateApk(context, targetFile, currentVersion)) {
                    is ApkVerificationResult.Invalid -> {
                        targetFile.delete()
                        prefs.edit().putString("status", "error").remove("localPath").apply()
                        emitProgress("error", downloaded, totalBytes, check.reasonKey)
                        updateNotification(context, "Update Rejected", check.reasonKey, 0, false)
                        return@thread
                    }
                    ApkVerificationResult.Valid -> {
                        val publishedUri = publishToDownloads(context, targetFile, apkFileName)
                        prefs.edit()
                            .putString("status", "ready")
                            .putString("localPath", targetFile.absolutePath)
                            .putLong("downloadedBytes", downloaded)
                            .putLong("totalBytes", targetFile.length())
                            .apply {
                                if (publishedUri != null) putString("publishedUri", publishedUri)
                            }
                            .apply()
                        emitProgress("ready", targetFile.length(), targetFile.length(), null)
                        updateNotification(context, "Update Ready", "${formatMb(targetFile.length())} verified", 100, false)
                    }
                }
            } catch (t: Throwable) {
                prefs.edit().putString("status", "error").apply()
                emitProgress("error", prefs.getLong("downloadedBytes", 0L), prefs.getLong("totalBytes", 0L), t.message ?: "download_error")
                updateNotification(context, "Update Failed", t.message ?: "Network error", 0, false)
            }
        }
        return true
    }

    private fun publishToDownloads(context: Context, apkFile: File, fileName: String): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                    put(MediaStore.Downloads.MIME_TYPE, "application/vnd.android.package-archive")
                    put(MediaStore.Downloads.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/TeleProxy")
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val uri = context.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: return null
                context.contentResolver.openOutputStream(uri)?.use { out ->
                    apkFile.inputStream().use { it.copyTo(out) }
                } ?: return null
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                context.contentResolver.update(uri, values, null, null)
                uri.toString()
            } else {
                @Suppress("DEPRECATION")
                val dlDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                val targetDir = File(dlDir, "TeleProxy").apply { mkdirs() }
                val dest = File(targetDir, fileName)
                apkFile.copyTo(dest, overwrite = true)
                Uri.fromFile(dest).toString()
            }
        } catch (_: Throwable) {
            null
        }
    }

    /** Opens Android's official package installer for the verified APK. */
    private fun installVerifiedApk(context: Context, apkFile: File) {
        mainHandler.post {
            try {
                val uri: Uri = FileProvider.getUriForFile(
                    context,
                    "${context.packageName}.fileprovider",
                    apkFile
                )
                val installIntent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                context.startActivity(installIntent)
                emitProgress("installer_opened", apkFile.length(), apkFile.length(), null)
            } catch (t: Throwable) {
                emitProgress("error", apkFile.length(), apkFile.length(), t.message ?: "installer_unavailable")
            }
        }
    }

    private fun emitProgress(status: String, downloaded: Long, total: Long, error: String?) {
        val payload = mapOf(
            "status" to status,
            "downloadedBytes" to downloaded,
            "totalBytes" to total,
            "error" to error
        )
        mainHandler.post {
            progressSink?.success(payload)
        }
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "TeleProxy Updates",
                NotificationManager.IMPORTANCE_LOW
            )
            context.getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
        }
    }

    private fun updateNotification(context: Context, title: String, text: String, progress: Int, indeterminate: Boolean) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(text)
            .setOnlyAlertOnce(true)
        if (progress in 1..99 || indeterminate) {
            builder.setProgress(100, progress, indeterminate)
        }
        manager.notify(NOTIF_ID, builder.build())
    }

    private fun formatMb(bytes: Long): String {
        val mb = bytes.toDouble() / (1024.0 * 1024.0)
        return String.format(Locale.US, "%.2f MB", mb)
    }

    private fun sha256Matches(file: File, expected: String): Boolean {
        return try {
            val digest = MessageDigest.getInstance("SHA-256")
            file.inputStream().use { input ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val read = input.read(buffer)
                    if (read == -1) break
                    digest.update(buffer, 0, read)
                }
            }
            val actual = digest.digest().joinToString("") { "%02x".format(it) }
            actual.equals(expected.trim(), ignoreCase = true)
        } catch (_: Throwable) {
            false
        }
    }
}
