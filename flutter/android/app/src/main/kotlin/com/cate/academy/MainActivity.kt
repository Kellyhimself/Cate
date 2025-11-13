package com.cate.academy

import android.app.ActivityManager
import android.content.Context
import android.database.ContentObserver
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private val channelName = "com.cate.academy/child_lock"
    private var originalVolume: Int? = null
    private var lockedVolume: Int? = null
    private var volumeObserver: ContentObserver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enableLockTask" -> {
                        enableLockTaskMode()
                        result.success(null)
                    }
                    "disableLockTask" -> {
                        disableLockTaskMode()
                        result.success(null)
                    }
                    "lockVolume" -> {
                        val level = (call.argument<Double>("level") ?: 0.6).coerceIn(0.0, 1.0)
                        lockVolume(level)
                        result.success(null)
                    }
                    "unlockVolume" -> {
                        unlockVolume()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        super.onDestroy()
        cleanupVolumeObserver()
    }

    private fun enableLockTaskMode() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            try {
                if (!isLockTaskModeActive()) {
                    startLockTask()
                }
            } catch (ex: IllegalStateException) {
                Log.w("ChildLock", "Unable to start lock task mode", ex)
            }
        }
    }

    private fun disableLockTaskMode() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            try {
                stopLockTask()
            } catch (ex: IllegalStateException) {
                Log.w("ChildLock", "Unable to stop lock task mode", ex)
            }
        }
    }

    private fun isLockTaskModeActive(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
                ?: return false
            val state = activityManager.lockTaskModeState
            return state == ActivityManager.LOCK_TASK_MODE_LOCKED ||
                state == ActivityManager.LOCK_TASK_MODE_PINNED
        }
        return false
    }

    private fun lockVolume(level: Double) {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        val desired = (level * maxVolume).roundToInt().coerceIn(0, maxVolume)

        if (originalVolume == null) {
            originalVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
        }

        lockedVolume = desired
        audioManager.setStreamVolume(
            AudioManager.STREAM_MUSIC,
            desired,
            AudioManager.FLAG_REMOVE_SOUND_AND_VIBRATE,
        )
        enforceLockedVolume()
        registerVolumeObserver()
    }

    private fun unlockVolume() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        lockedVolume = null
        cleanupVolumeObserver()
        originalVolume?.let { saved ->
            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, saved, 0)
        }
        originalVolume = null
    }

    private fun enforceLockedVolume() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val target = lockedVolume ?: return
        if (audioManager.getStreamVolume(AudioManager.STREAM_MUSIC) != target) {
            audioManager.setStreamVolume(
                AudioManager.STREAM_MUSIC,
                target,
                AudioManager.FLAG_REMOVE_SOUND_AND_VIBRATE,
            )
        }
    }

    private fun registerVolumeObserver() {
        if (volumeObserver != null) return
        volumeObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
            override fun onChange(selfChange: Boolean) {
                super.onChange(selfChange)
                enforceLockedVolume()
            }
        }
        try {
            contentResolver.registerContentObserver(
                Settings.System.CONTENT_URI,
                true,
                volumeObserver!!,
            )
        } catch (ex: SecurityException) {
            Log.w("ChildLock", "Unable to register volume observer", ex)
        }
    }

    private fun cleanupVolumeObserver() {
        volumeObserver?.let {
            try {
                contentResolver.unregisterContentObserver(it)
            } catch (ex: IllegalStateException) {
                Log.w("ChildLock", "Volume observer already unregistered", ex)
            }
        }
        volumeObserver = null
    }
}
