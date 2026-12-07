package com.example.teleproxy_flutter

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.aistudio.teleproxy.kxqrmv/native"
        private const val UPDATE_PROGRESS_CHANNEL = "com.aistudio.teleproxy.kxqrmv/update_progress"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "detectTelegramClients" -> {
                    result.success(TelegramAppHelper.detectInstalledClients(this))
                }
                "openProxyInTelegram" -> {
                    val tgLink = call.argument<String>("tgLink") ?: ""
                    val preferred = call.argument<String>("preferredPackage")
                    result.success(TelegramAppHelper.openProxyInTelegram(this, tgLink, preferred))
                }
                "setStabilityServiceEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    result.success(ProxyStabilityService.setEnabled(this, enabled))
                }
                "schedulePeriodicSync" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    val intervalMinutes = call.argument<Int>("intervalMinutes") ?: 30
                    result.success(WorkScheduler.schedulePeriodicSync(this, enabled, intervalMinutes))
                }
                "verifyAppIntegrity" -> {
                    result.success(SecurityGuard.verifyAppIntegrity(this))
                }
                "downloadAndInstallUpdate" -> {
                    val url = call.argument<String>("url") ?: ""
                    val currentVersion = call.argument<String>("currentVersion") ?: "1.0.0"
                    val targetVersion = call.argument<String>("version") ?: currentVersion
                    val expectedSha256 = call.argument<String>("sha256")
                    if (url.isBlank()) {
                        result.success(false)
                    } else {
                        result.success(
                            AppUpdateDownloader.downloadAndInstall(
                                this, url, targetVersion, currentVersion, expectedSha256
                            )
                        )
                    }
                }
                "notifyUpdateAvailable" -> {
                    val versionLabel = call.argument<String>("version") ?: ""
                    result.success(AppUpdateDownloader.notifyUpdateAvailable(this, versionLabel))
                }
                "clearUpdateStateIfInstalled" -> {
                    val installedLabel = call.argument<String>("installedLabel") ?: ""
                    result.success(
                        installedLabel.isNotBlank() &&
                            AppUpdateDownloader.clearUpdateStateIfInstalled(this, installedLabel)
                    )
                }
                "canRequestPackageInstalls" -> {
                    result.success(AppUpdateDownloader.canRequestPackageInstalls(this))
                }
                "openInstallPermissionSettings" -> {
                    result.success(AppUpdateDownloader.openInstallPermissionSettings(this))
                }
                "cancelUpdateDownload" -> {
                    result.success(AppUpdateDownloader.cancelDownload(this))
                }
                "pauseUpdateDownload" -> {
                    result.success(AppUpdateDownloader.pauseDownload(this))
                }
                "resumeUpdateDownload" -> {
                    val currentVersion = call.argument<String>("currentVersion") ?: "2.0.0"
                    result.success(AppUpdateDownloader.resumeDownload(this, currentVersion))
                }
                "getPersistedDownloadState" -> {
                    result.success(AppUpdateDownloader.getPersistedDownloadState(this))
                }
                "openDownloadFolder" -> {
                    result.success(AppUpdateDownloader.openDownloadFolder(this))
                }
                "installDownloadedApk" -> {
                    val currentVersion = call.argument<String>("currentVersion") ?: "2.0.0"
                    result.success(AppUpdateDownloader.installDownloadedApk(this, currentVersion))
                }
                "saveQrImageToGallery" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "teleproxy_qr.png"
                    if (bytes == null || bytes.isEmpty()) {
                        result.success(false)
                    } else {
                        result.success(savePngToGallery(bytes, fileName))
                    }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_PROGRESS_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    AppUpdateDownloader.progressSink = events
                }

                override fun onCancel(arguments: Any?) {
                    AppUpdateDownloader.progressSink = null
                }
            }
        )
    }

    private fun savePngToGallery(bytes: ByteArray, fileName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/TeleProxy")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                    ?: return false
                contentResolver.openOutputStream(uri)?.use { out ->
                    out.write(bytes)
                } ?: return false
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                contentResolver.update(uri, values, null, null)
                true
            } else {
                @Suppress("DEPRECATION")
                val picturesDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES)
                val targetDir = File(picturesDir, "TeleProxy").apply { mkdirs() }
                val outFile = File(targetDir, fileName)
                outFile.writeBytes(bytes)
                MediaScannerConnection.scanFile(this, arrayOf(outFile.absolutePath), arrayOf("image/png"), null)
                true
            }
        } catch (_: Throwable) {
            false
        }
    }
}
