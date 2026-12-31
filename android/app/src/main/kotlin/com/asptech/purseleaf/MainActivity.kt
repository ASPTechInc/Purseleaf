package com.asptech.purseleaf

import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "purseleaf/window")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hideFromRecentApps" -> {
                        hideFromRecentApps(call.arguments == true)
                        result.success(null)
                    }
                    "bootClock" -> result.success(bootClock())
                    else -> result.notImplemented()
                }
            }
        // Comes from src/githubUpdates or src/noUpdates; see build.gradle.kts.
        registerUpdater(this, flutterEngine)
    }

    /** Time since the phone was started, which changing its date and time does not affect. */
    private fun bootClock() = mapOf(
        "boot" to Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, 0),
        "elapsed" to SystemClock.elapsedRealtime(),
    )

    private fun hideFromRecentApps(hide: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(!hide)
        } else if (hide) {
            // Older versions can only do this by blocking screenshots as well.
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
