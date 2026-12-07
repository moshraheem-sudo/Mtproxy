package com.example.teleproxy_flutter

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build

object TelegramAppHelper {
    private val knownClients = listOf(
        "org.telegram.messenger",
        "org.telegram.messenger.web",
        "org.telegram.plus",
        "tw.nekomimi.nekogram",
        "xyz.nextalone.nagram",
        "app.nicegram"
    )

    fun detectInstalledClients(context: Context): List<String> {
        val pm = context.packageManager
        return knownClients.filter { pkg ->
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    pm.getPackageInfo(pkg, 0)
                }
                true
            } catch (_: Throwable) {
                false
            }
        }
    }

    fun openProxyInTelegram(
        context: Context,
        tgLink: String,
        preferredPackage: String? = null
    ): Boolean {
        return try {
            val uri = Uri.parse(tgLink)
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (!preferredPackage.isNullOrBlank()) {
                    setPackage(preferredPackage)
                }
            }
            context.startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }
}
