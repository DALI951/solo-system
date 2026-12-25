package com.dali.solosystem.solo_system

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.Uri
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.FileProvider
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * True Android Foreground Service for background-safe in-app APK updates.
 * - Keeps downloading even if the user minimizes or switches apps.
 * - Enforces an AtomicBoolean process-wide lock so duplicate clicks cannot overlap jobs.
 * - Supports immediate Cancel (from Flutter UI or notification action) and cleans up partial .part files safely.
 * - Posts progress, completion (tap-to-install), and failure OS notifications.
 */
class UpdateDownloadService : Service() {

    companion object {
        const val ACTION_START = "com.dali.solosystem.ACTION_START_UPDATE"
        const val ACTION_CANCEL = "com.dali.solosystem.ACTION_CANCEL_UPDATE"
        const val EXTRA_URL = "extra_url"
        const val EXTRA_VERSION = "extra_version"

        const val CHANNEL_PROGRESS = "solo_system_updates_progress"
        const val CHANNEL_ALERTS = "solo_system_alerts"
        const val NOTIF_ID_PROGRESS = 4001
        const val NOTIF_ID_RESULT = 4002

        val isRunning = AtomicBoolean(false)
        val cancelRequested = AtomicBoolean(false)

        @Volatile var currentState: String = "idle"
        @Volatile var currentProgress: Double = 0.0
        @Volatile var currentDownloaded: Long = 0L
        @Volatile var currentTotal: Long = 0L
        @Volatile var currentApkPath: String? = null
        @Volatile var currentError: String? = null
        @Volatile var currentVersion: String = ""

        @Volatile var stateListener: ((Map<String, Any?>) -> Unit)? = null
        @Volatile private var activeConnection: HttpURLConnection? = null

        fun snapshot(): Map<String, Any?> = mapOf(
            "state" to currentState,
            "progress" to currentProgress,
            "downloadedBytes" to currentDownloaded,
            "totalBytes" to currentTotal,
            "apkPath" to currentApkPath,
            "error" to currentError,
            "version" to currentVersion,
            "isRunning" to isRunning.get()
        )

        fun emitState() {
            stateListener?.invoke(snapshot())
        }

        fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (nm.getNotificationChannel(CHANNEL_PROGRESS) == null) {
                    val ch = NotificationChannel(
                        CHANNEL_PROGRESS,
                        "App Update Downloads",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "Shows background progress while downloading Solo System updates."
                    }
                    nm.createNotificationChannel(ch)
                }
                if (nm.getNotificationChannel(CHANNEL_ALERTS) == null) {
                    val ch = NotificationChannel(
                        CHANNEL_ALERTS,
                        "Solo System Alerts & Completed Tasks",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Notifies when background updates, scans, or rival PR alerts complete."
                    }
                    nm.createNotificationChannel(ch)
                }
            }
        }

        fun buildInstallIntent(context: Context, apkFile: File): Intent {
            val uri: Uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                apkFile
            )
            return Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }

        fun postAlertNotification(context: Context, title: String, body: String, notifId: Int, contentIntent: PendingIntent? = null) {
            ensureChannels(context)
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val builder = NotificationCompat.Builder(context, CHANNEL_ALERTS)
                .setSmallIcon(android.R.drawable.stat_sys_download_done)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
            if (contentIntent != null) {
                builder.setContentIntent(contentIntent)
            }
            nm.notify(notifId, builder.build())
        }
    }

    private val executor = Executors.newSingleThreadExecutor()

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannels(this)
        val action = intent?.action ?: return START_NOT_STICKY

        if (action == ACTION_CANCEL) {
            cancelRequested.set(true)
            try {
                activeConnection?.disconnect()
            } catch (_: Exception) {}
            if (!isRunning.get()) {
                currentState = "cancelled"
                emitState()
                stopSelf()
            }
            return START_NOT_STICKY
        }

        if (action == ACTION_START) {
            val urlStr = intent.getStringExtra(EXTRA_URL) ?: return START_NOT_STICKY
            val version = intent.getStringExtra(EXTRA_VERSION) ?: "latest"

            // Process-wide lock prevents overlapping downloads or duplicate installers
            if (!isRunning.compareAndSet(false, true)) {
                emitState()
                return START_NOT_STICKY
            }

            cancelRequested.set(false)
            currentVersion = version
            currentState = "downloading"
            currentProgress = 0.0
            currentDownloaded = 0L
            currentTotal = 0L
            currentError = null
            currentApkPath = null
            emitState()

            val initialNotif = buildProgressNotification("Downloading Solo System $version", 0, true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIF_ID_PROGRESS, initialNotif, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            } else {
                startForeground(NOTIF_ID_PROGRESS, initialNotif)
            }

            executor.execute {
                performDownload(urlStr, version)
            }
        }
        return START_NOT_STICKY
    }

    private fun buildProgressNotification(title: String, percent: Int, indeterminate: Boolean): Notification {
        val cancelIntent = Intent(this, UpdateDownloadService::class.java).apply {
            action = ACTION_CANCEL
        }
        val cancelPi = PendingIntent.getService(
            this, 10, cancelIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPi = PendingIntent.getActivity(
            this, 11, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_PROGRESS)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(if (indeterminate) "Connecting to GitHub Release..." else "$percent% downloaded (runs in background)")
            .setProgress(100, percent, indeterminate)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPi)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Stop / Cancel", cancelPi)
            .build()
    }

    private fun performDownload(urlStr: String, version: String) {
        val updatesDir = File(cacheDir, "updates").apply { mkdirs() }
        val safeVer = version.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val partFile = File(updatesDir, "solo_system_${safeVer}.apk.part")
        val finalFile = File(updatesDir, "solo_system_${safeVer}.apk")
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        var conn: HttpURLConnection? = null
        try {
            if (partFile.exists()) partFile.delete()

            // Follow redirects safely (GitHub Releases redirect to objects.githubusercontent.com)
            var currentUrl = urlStr
            var redirects = 0
            while (redirects < 6) {
                if (cancelRequested.get()) throw InterruptedException("Cancelled by user")
                val u = URL(currentUrl)
                val c = (u.openConnection() as HttpURLConnection).apply {
                    instanceFollowRedirects = false
                    connectTimeout = 20000
                    readTimeout = 30000
                    setRequestProperty("User-Agent", "SoloSystem-Android-Updater")
                }
                activeConnection = c
                val code = c.responseCode
                if (code in 301..308) {
                    val loc = c.getHeaderField("Location") ?: throw Exception("Redirect missing Location")
                    c.disconnect()
                    currentUrl = loc
                    redirects++
                } else if (code in 200..299) {
                    conn = c
                    break
                } else {
                    c.disconnect()
                    throw Exception("GitHub server returned HTTP $code")
                }
            }

            val activeConn = conn ?: throw Exception("Could not reach APK download endpoint")
            val totalLen = activeConn.contentLengthLong
            currentTotal = if (totalLen > 0) totalLen else 0L

            activeConn.inputStream.use { input ->
                FileOutputStream(partFile).use { output ->
                    val buf = ByteArray(16 * 1024)
                    var read: Int
                    var downloaded = 0L
                    var lastEmit = 0L
                    while (input.read(buf).also { read = it } != -1) {
                        if (cancelRequested.get()) {
                            throw InterruptedException("Cancelled by user")
                        }
                        output.write(buf, 0, read)
                        downloaded += read
                        currentDownloaded = downloaded
                        val pct = if (totalLen > 0) (downloaded.toDouble() / totalLen.toDouble()).coerceIn(0.0, 1.0) else 0.0
                        currentProgress = pct

                        val now = System.currentTimeMillis()
                        if (now - lastEmit >= 250) {
                            lastEmit = now
                            emitState()
                            nm.notify(
                                NOTIF_ID_PROGRESS,
                                buildProgressNotification("Downloading Solo System $version", (pct * 100).toInt(), totalLen <= 0)
                            )
                        }
                    }
                    output.flush()
                }
            }

            if (cancelRequested.get()) throw InterruptedException("Cancelled by user")

            // Atomic swap after complete download
            if (finalFile.exists()) finalFile.delete()
            if (!partFile.renameTo(finalFile)) {
                partFile.copyTo(finalFile, overwrite = true)
                partFile.delete()
            }

            currentProgress = 1.0
            currentApkPath = finalFile.absolutePath
            currentState = "readyToInstall"
            emitState()

            // Post completion notification that launches APK install on tap
            val installIntent = buildInstallIntent(this, finalFile)
            val installPi = PendingIntent.getActivity(
                this, 20, installIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            postAlertNotification(
                this,
                "Solo System $version Ready",
                "Update downloaded cleanly in the background. Tap to install.",
                NOTIF_ID_RESULT,
                installPi
            )

            // Also hand off installer right away if user can install packages
            try {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()) {
                    startActivity(installIntent)
                }
            } catch (_: Exception) {}

        } catch (e: InterruptedException) {
            if (partFile.exists()) partFile.delete()
            currentState = "cancelled"
            currentProgress = 0.0
            currentError = null
            emitState()
        } catch (e: Exception) {
            if (partFile.exists()) partFile.delete()
            currentState = "error"
            currentError = e.message ?: "Update download failed"
            emitState()
            postAlertNotification(
                this,
                "Solo System Update Failed",
                "Could not complete download: ${currentError}. Partial files cleaned up.",
                NOTIF_ID_RESULT
            )
        } finally {
            try { conn?.disconnect() } catch (_: Exception) {}
            activeConnection = null
            isRunning.set(false)
            emitState()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            stopSelf()
        }
    }
}
