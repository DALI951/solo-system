package com.dali.solosystem.solo_system

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.dali.solosystem/updater"
    private val eventChannelName = "com.dali.solosystem/updater_events"
    private val deepLinkChannelName = "com.dali.solosystem/deeplinks"
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var deepLinkChannel: MethodChannel? = null
    private var pendingDeepLink: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureDeepLinkIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureDeepLinkIntent(intent)
    }

    private fun captureDeepLinkIntent(intent: Intent?) {
        val data = intent?.data ?: return
        val segments = data.pathSegments.filter { it.isNotBlank() }

        // Challenge invite deep link: solosystem://challenge/CODE or https://modali.powerpme.com/solo-system/c/CODE
        val challengeCode = when {
            data.scheme == "solosystem" && data.host == "challenge" -> segments.firstOrNull()
            data.host == "modali.powerpme.com" -> {
                val cIdx = segments.indexOf("c")
                if (cIdx >= 0 && cIdx + 1 < segments.size) segments[cIdx + 1] else null
            }
            else -> null
        }
        if (!challengeCode.isNullOrBlank()) {
            deliverDeepLink(mapOf("type" to "challenge", "code" to challengeCode.trim()))
            return
        }

        // Friend invite deep link: solosystem://invite/CODE or https://modali.powerpme.com/solo-system/invite/CODE
        val friendCode = when {
            data.scheme == "solosystem" && data.host == "invite" -> segments.firstOrNull()
            data.host == "modali.powerpme.com" -> {
                val invIdx = segments.indexOf("invite")
                if (invIdx >= 0 && invIdx + 1 < segments.size) segments[invIdx + 1] else null
            }
            else -> null
        }
        if (!friendCode.isNullOrBlank()) {
            deliverDeepLink(mapOf("type" to "friend", "code" to friendCode.trim()))
        }
    }

    private fun deliverDeepLink(payload: Map<String, String>) {
        val ch = deepLinkChannel
        if (ch != null) {
            mainHandler.post { ch.invokeMethod("onDeepLink", payload) }
        } else {
            pendingDeepLink = payload
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Deep Links & Native Share Sheet Channel (DayMark parity)
        val dlChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, deepLinkChannelName)
        deepLinkChannel = dlChannel
        dlChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialLink" -> {
                    val out = pendingDeepLink
                    pendingDeepLink = null
                    result.success(out)
                }

                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val title = call.argument<String>("title") ?: "Share Solo System"
                    if (text.isBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val shareIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(shareIntent, title))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SHARE_ERROR", e.message, null)
                    }
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    UpdateDownloadService.stateListener = { map ->
                        mainHandler.post { eventSink?.success(map) }
                    }
                    mainHandler.post { eventSink?.success(UpdateDownloadService.snapshot()) }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    UpdateDownloadService.stateListener = null
                }
            }
        )

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startUpdateDownload" -> {
                        val url = call.argument<String>("url")
                        val version = call.argument<String>("version") ?: "latest"
                        if (url.isNullOrBlank()) {
                            result.error("INVALID_URL", "APK download URL is required", null)
                            return@setMethodCallHandler
                        }
                        if (UpdateDownloadService.isRunning.get()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val svcIntent = Intent(this, UpdateDownloadService::class.java).apply {
                            action = UpdateDownloadService.ACTION_START
                            putExtra(UpdateDownloadService.EXTRA_URL, url)
                            putExtra(UpdateDownloadService.EXTRA_VERSION, version)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(svcIntent)
                        } else {
                            startService(svcIntent)
                        }
                        result.success(true)
                    }

                    "cancelUpdateDownload" -> {
                        val cancelIntent = Intent(this, UpdateDownloadService::class.java).apply {
                            action = UpdateDownloadService.ACTION_CANCEL
                        }
                        startService(cancelIntent)
                        result.success(true)
                    }

                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("NO_APK", "APK path missing", null)
                            return@setMethodCallHandler
                        }
                        val file = File(path)
                        if (!file.exists()) {
                            result.error("MISSING_APK", "Downloaded APK file not found", null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
                            val permIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                            startActivity(permIntent)
                            result.success("PERMISSION_REQUIRED")
                            return@setMethodCallHandler
                        }
                        startActivity(UpdateDownloadService.buildInstallIntent(this, file))
                        result.success("LAUNCHED")
                    }

                    "getAppVersion" -> {
                        try {
                            val pi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                pi.longVersionCode.toString()
                            } else {
                                @Suppress("DEPRECATION")
                                pi.versionCode.toString()
                            }
                            result.success(mapOf("version" to (pi.versionName ?: "1.0.0"), "build" to code))
                        } catch (_: Exception) {
                            result.success(mapOf("version" to "1.0.0", "build" to "1"))
                        }
                    }

                    "getUpdateState" -> {
                        result.success(UpdateDownloadService.snapshot())
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                                != PackageManager.PERMISSION_GRANTED
                            ) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    901
                                )
                            }
                        }
                        result.success(true)
                    }

                    "showNotification" -> {
                        val title = call.argument<String>("title") ?: "Solo System"
                        val body = call.argument<String>("body") ?: ""
                        val id = call.argument<Int>("id") ?: (System.currentTimeMillis() % 10000).toInt()
                        UpdateDownloadService.postAlertNotification(this, title, body, id)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
