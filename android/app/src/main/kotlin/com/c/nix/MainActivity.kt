package com.c.nix

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : AudioServiceActivity() {
    companion object {
        private const val UPDATER_CHANNEL = "com.c.nix/app_updater"
        private const val APK_MIME_TYPE = "application/vnd.android.package-archive"
        private const val UPDATES_SUBDIR = "nix_updates"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSupportedAbis" -> {
                        result.success(Build.SUPPORTED_ABIS.toList())
                    }
                    "canRequestPackageInstalls" -> {
                        result.success(canRequestPackageInstalls())
                    }
                    "requestInstallPermission" -> {
                        openUnknownAppSourcesSettings()
                        result.success(true)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing APK path", null)
                            return@setMethodCallHandler
                        }
                        handleInstallApk(path, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openUnknownAppSourcesSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        }
    }

    private fun handleInstallApk(path: String, result: MethodChannel.Result) {
        val updatesRoot = File(cacheDir, UPDATES_SUBDIR).canonicalFile
        val apkFile = File(path).canonicalFile
        val expectedPrefix = updatesRoot.path + File.separator
        if (!apkFile.path.startsWith(expectedPrefix) ||
            !apkFile.name.endsWith(".apk", ignoreCase = true)) {
            result.error(
                "INVALID_PATH",
                "Refusing to install APK outside the app updater cache directory.",
                null
            )
            return
        }

        if (!apkFile.exists() || !apkFile.isFile) {
            result.error("FILE_NOT_FOUND", "Downloaded APK does not exist.", null)
            return
        }

        val securityError = verifyUpdateApkSecurity(apkFile)
        if (securityError != null) {
            apkFile.delete()
            result.error(securityError.first, securityError.second, null)
            return
        }

        if (!canRequestPackageInstalls()) {
            openUnknownAppSourcesSettings()
            result.success("permission_required")
            return
        }

        try {
            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, APK_MIME_TYPE)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(installIntent)
            result.success("launched")
        } catch (e: Exception) {
            result.error("INSTALL_FAILED", e.localizedMessage ?: "Unable to launch APK installer", null)
        }
    }

    private fun verifyUpdateApkSecurity(apkFile: File): Pair<String, String>? {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }

        val archiveInfo = packageManager.getPackageArchiveInfo(apkFile.absolutePath, flags)
            ?: return Pair("INVALID_APK", "Downloaded file is not a valid Android package.")

        if (archiveInfo.packageName != packageName) {
            return Pair(
                "PACKAGE_MISMATCH",
                "Update APK package ID does not match installed app."
            )
        }

        val installedInfo = try {
            packageManager.getPackageInfo(packageName, flags)
        } catch (e: Exception) {
            return Pair("VERIFY_FAILED", "Unable to inspect installed app signature.")
        }

        if (PackageInfoCompat.getLongVersionCode(archiveInfo) <
            PackageInfoCompat.getLongVersionCode(installedInfo)
        ) {
            return Pair(
                "DOWNGRADE_BLOCKED",
                "Refusing to install an older version code over the current build."
            )
        }

        val archiveSigners = extractCertificateSha256s(archiveInfo)
        val installedSigners = extractCertificateSha256s(installedInfo)
        if (archiveSigners.isEmpty() ||
            installedSigners.isEmpty() ||
            !archiveSigners.all { it in installedSigners }
        ) {
            return Pair(
                "SIGNATURE_MISMATCH",
                "Update APK signing certificate does not match the installed app."
            )
        }

        return null
    }

    private fun extractCertificateSha256s(packageInfo: PackageInfo): Set<String> {
        val signatures: Array<Signature>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = packageInfo.signingInfo
            if (signingInfo != null) {
                if (signingInfo.hasMultipleSigners()) {
                    signingInfo.apkContentsSigners
                } else {
                    signingInfo.signingCertificateHistory ?: signingInfo.apkContentsSigners
                }
            } else {
                null
            }
        } else {
            @Suppress("DEPRECATION")
            packageInfo.signatures
        }

        if (signatures.isNullOrEmpty()) return emptySet()

        val digest = MessageDigest.getInstance("SHA-256")
        return signatures.map { sig ->
            digest.digest(sig.toByteArray()).joinToString("") { byte ->
                "%02x".format(byte)
            }
        }.toSet()
    }
}
