package com.mithan.mithan

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.StatFs
import android.provider.Settings
import java.io.File
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mithan/system").setMethodCallHandler { call, result ->
            when (call.method) {
                "batterySettings" -> {
                    try {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        val i = if (Build.VERSION.SDK_INT >= 23 && !pm.isIgnoringBatteryOptimizations(packageName)) {
                            Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))
                        } else {
                            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        }
                        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(i)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "versionCode" -> {
                    try {
                        val pi = packageManager.getPackageInfo(packageName, 0)
                        @Suppress("DEPRECATION")
                        val code = if (Build.VERSION.SDK_INT >= 28) pi.longVersionCode else pi.versionCode.toLong()
                        result.success(code)
                    } catch (e: Exception) {
                        result.success(-1L)
                    }
                }
                "freeBytes" -> {
                    try {
                        val st = StatFs(cacheDir.absolutePath)
                        result.success(st.availableBytes)
                    } catch (e: Exception) {
                        result.success(-1L)
                    }
                }
                "canInstall" -> {
                    result.success(if (Build.VERSION.SDK_INT >= 26) packageManager.canRequestPackageInstalls() else true)
                }
                "installSettings" -> {
                    try {
                        val i = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(i)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "installApk" -> {
                    try {
                        val f = File(call.argument<String>("path") ?: "")
                        if (!f.exists()) {
                            result.error("nofile", "APK file not found", null)
                        } else {
                            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", f)
                            val i = Intent(Intent.ACTION_VIEW)
                            i.setDataAndType(uri, "application/vnd.android.package-archive")
                            i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(i)
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.error("install", e.toString(), null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
