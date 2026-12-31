package com.asptech.purseleaf

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

private const val ACTION = "com.asptech.purseleaf.INSTALL_STATUS"

/** Lets lib/updates/updater.dart install an APK that it has downloaded and checked. */
fun registerUpdater(activity: Activity, flutterEngine: FlutterEngine) {
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "purseleaf/updates")
        .setMethodCallHandler { call, result ->
            val path = call.argument<String>("path")
            if (call.method != "install" || path == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            thread {
                try {
                    install(activity, File(path), result)
                } catch (error: Exception) {
                    activity.runOnUiThread { result.error("install", error.message, null) }
                }
            }
        }
}

/**
 * Android asks the user to confirm the first update. From Android 12 it installs later ones without
 * asking. It only accepts an APK with this application's ID and signing key.
 */
private fun install(activity: Activity, apk: File, result: MethodChannel.Result) {
    val installer = activity.packageManager.packageInstaller
    val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
    params.setAppPackageName(activity.packageName)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
    }
    val sessionId = installer.createSession(params)

    installer.openSession(sessionId).use { session ->
        session.openWrite("purseleaf.apk", 0, apk.length()).use { output ->
            apk.inputStream().use { it.copyTo(output) }
            session.fsync(output)
        }
        listenForStatus(activity, sessionId, result)
        val status = PendingIntent.getBroadcast(
            activity,
            sessionId,
            Intent(ACTION).setPackage(activity.packageName),
            // The installer adds the status to the intent, so it must be mutable.
            PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0,
        )
        session.commit(status.intentSender)
    }
}

private fun listenForStatus(activity: Activity, sessionId: Int, result: MethodChannel.Result) {
    val context = activity.applicationContext
    val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != sessionId) return
            when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
                PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                    @Suppress("DEPRECATION")
                    val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                    if (confirm != null) activity.startActivity(confirm)
                    return
                }
                PackageInstaller.STATUS_SUCCESS -> result.success(null)
                PackageInstaller.STATUS_FAILURE_ABORTED ->
                    result.error("cancelled", "The update was not installed.", null)
                else -> result.error(
                    "install",
                    intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                        ?: "Android could not install the update.",
                    null,
                )
            }
            context.unregisterReceiver(this)
        }
    }
    val filter = IntentFilter(ACTION)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
    } else {
        context.registerReceiver(receiver, filter)
    }
}
