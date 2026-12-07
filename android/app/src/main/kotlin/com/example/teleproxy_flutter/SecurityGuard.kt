package com.example.teleproxy_flutter

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import java.io.File
import java.security.MessageDigest

sealed interface ApkVerificationResult {
    data object Valid : ApkVerificationResult
    data class Invalid(val reasonKey: String) : ApkVerificationResult
}

object SecurityGuard {
    private val allowedHttpsHosts = setOf(
        "github.com",
        "api.github.com",
        "raw.githubusercontent.com",
        "objects.githubusercontent.com",
        "release-assets.githubusercontent.com",
        "codeload.github.com",
        "cdn.jsdelivr.net"
    )

    fun isTrustedHttpsUrl(rawUrl: String?): Boolean {
        if (rawUrl.isNullOrBlank()) return false
        val uri = runCatching { Uri.parse(rawUrl.trim()) }.getOrNull() ?: return false
        if (!uri.scheme.equals("https", ignoreCase = true)) return false
        val host = uri.host?.lowercase()?.trim().orEmpty()
        if (host.isEmpty()) return false
        return allowedHttpsHosts.any { allowed ->
            host == allowed || host.endsWith(".$allowed")
        }
    }

    fun verifyAppIntegrity(context: Context): Boolean {
        return getPackageSigningDigests(context, context.packageName).isNotEmpty()
    }

    fun verifyDownloadedUpdateApk(
        context: Context,
        apkFile: File,
        currentVersionName: String
    ): ApkVerificationResult {
        if (!apkFile.exists() || apkFile.length() < 100_000L) {
            return ApkVerificationResult.Invalid("apk_corrupt")
        }

        val pm = context.packageManager
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }

        val archiveInfo: PackageInfo = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageArchiveInfo(apkFile.absolutePath, PackageManager.PackageInfoFlags.of(flags.toLong()))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageArchiveInfo(apkFile.absolutePath, flags)
            }
        } catch (_: Throwable) {
            null
        } ?: return ApkVerificationResult.Invalid("apk_corrupt")

        if (archiveInfo.packageName != context.packageName) {
            return ApkVerificationResult.Invalid("apk_package_mismatch")
        }

        val installedInfo = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(context.packageName, 0)
            }
        } catch (_: Throwable) {
            return ApkVerificationResult.Invalid("installed_package_unavailable")
        }
        // Android upgrades are decided by versionCode, never by versionName:
        // a build can keep the same versionName (2.0.1) while raising the code.
        if (archiveInfo.longVersionCode < installedInfo.longVersionCode) {
            return ApkVerificationResult.Invalid("apk_downgrade_blocked")
        }
        if (archiveInfo.longVersionCode == installedInfo.longVersionCode) {
            return ApkVerificationResult.Invalid("apk_already_installed")
        }
        if ((archiveInfo.applicationInfo?.minSdkVersion ?: 0) > Build.VERSION.SDK_INT) {
            return ApkVerificationResult.Invalid("apk_android_version_unsupported")
        }
        try {
            java.util.zip.ZipFile(apkFile).use { zip ->
                val abis = zip.entries().asSequence()
                    .map { it.name }
                    .filter { it.startsWith("lib/") && it.endsWith(".so") }
                    .map { it.split('/')[1] }
                    .toSet()
                if (abis.isNotEmpty() && abis.none { it in Build.SUPPORTED_ABIS }) {
                    return ApkVerificationResult.Invalid("apk_abi_unsupported")
                }
            }
        } catch (_: Throwable) {
            return ApkVerificationResult.Invalid("apk_corrupt")
        }

        val installedDigests = getPackageSigningDigests(context, context.packageName)
        val archiveDigests = extractSigningDigests(archiveInfo)
        if (installedDigests.isEmpty() || archiveDigests.isEmpty() || installedDigests.intersect(archiveDigests).isEmpty()) {
            return ApkVerificationResult.Invalid("apk_signature_mismatch")
        }

        return ApkVerificationResult.Valid
    }

    fun compareSemVer(a: String, b: String): Int {
        val pa = a.trim().removePrefix("v").removePrefix("V").split(".").map { it.toIntOrNull() ?: 0 }
        val pb = b.trim().removePrefix("v").removePrefix("V").split(".").map { it.toIntOrNull() ?: 0 }
        val len = maxOf(pa.size, pb.size)
        for (i in 0 until len) {
            val va = if (i < pa.size) pa[i] else 0
            val vb = if (i < pb.size) pb[i] else 0
            if (va != vb) return va.compareTo(vb)
        }
        return 0
    }

    private fun getPackageSigningDigests(context: Context, packageName: String): Set<String> {
        val pm = context.packageManager
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
        val info = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(flags.toLong()))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(packageName, flags)
            }
        } catch (_: Throwable) {
            null
        } ?: return emptySet()
        return extractSigningDigests(info)
    }

    private fun extractSigningDigests(info: PackageInfo): Set<String> {
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            @Suppress("DEPRECATION")
            info.signatures
        } ?: return emptySet()

        val md = MessageDigest.getInstance("SHA-256")
        return signatures.map { sig ->
            md.digest(sig.toByteArray()).joinToString("") { "%02x".format(it) }
        }.toSet()
    }
}
