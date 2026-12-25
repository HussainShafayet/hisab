package com.hishab.app

import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.app.UiModeManager
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.provider.MediaStore
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private const val UNLOCK_REQUEST = 4801

class MainActivity : FlutterActivity() {
    /// The answer App lock is waiting for, while the phone asks for its lock.
    private var unlockResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The automatic backup: a file in Downloads/Hishab that stays when the
        // app is removed.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hishab/auto_backup")
            .setMethodCallHandler { call, result ->
                if (call.method != "saveToDownloads") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val name = call.argument<String>("name")
                val bytes = call.argument<ByteArray>("bytes")
                if (name == null || bytes == null) {
                    result.error("failed", "The name and the bytes are needed", null)
                    return@setMethodCallHandler
                }
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.error("old_android", "Needs Android 10 or newer", null)
                    return@setMethodCallHandler
                }
                try {
                    result.success(saveToDownloads(name, bytes))
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
        // The credit of the rate service: the one web page the app opens.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hishab/links")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val url = call.argument<String>("url")
                val mail = url != null && url.startsWith("mailto:")
                if (url == null || !(mail || url.startsWith("https://"))) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                try {
                    // SENDTO reaches email apps only.
                    val action = if (mail) Intent.ACTION_SENDTO else Intent.ACTION_VIEW
                    startActivity(Intent(action, Uri.parse(url)))
                    result.success(true)
                } catch (e: Exception) {
                    // No browser or no email app on the phone.
                    result.success(false)
                }
            }
        // The screen before the app draws itself takes the app's own theme.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hishab/look")
            .setMethodCallHandler { call, result ->
                if (call.method != "set") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val manager = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
                    manager.setApplicationNightMode(
                        when (call.argument<String>("theme")) {
                            "light" -> UiModeManager.MODE_NIGHT_NO
                            "dark" -> UiModeManager.MODE_NIGHT_YES
                            // For one app this means: as the phone.
                            else -> UiModeManager.MODE_NIGHT_AUTO
                        },
                    )
                }
                result.success(null)
            }
        // Alert sounds: how loud the phone plays notifications, only read.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hishab/sound")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "state" -> {
                        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val notices =
                            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        val filter = notices.currentInterruptionFilter
                        val stream = AudioManager.STREAM_NOTIFICATION
                        result.success(
                            mapOf(
                                "volume" to audio.getStreamVolume(stream),
                                "max" to audio.getStreamMaxVolume(stream),
                                "silent" to (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL),
                                "doNotDisturb" to
                                    (filter != NotificationManager.INTERRUPTION_FILTER_ALL &&
                                        filter != NotificationManager.INTERRUPTION_FILTER_UNKNOWN),
                            ),
                        )
                    }
                    "openSettings" -> try {
                        startActivity(Intent(Settings.ACTION_SOUND_SETTINGS))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("failed", e.message, null)
                    }
                    else -> result.notImplemented()
                }
            }
        // App lock: the phone's own screen lock.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hishab/app_lock")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAvailable" -> result.success(keyguard().isDeviceSecure)
                    "authenticate" -> authenticate(call.argument<String>("title") ?: "", result)
                    "setSecure" -> {
                        // Blank in the recent apps, and no screenshots.
                        val flag = WindowManager.LayoutParams.FLAG_SECURE
                        if (call.argument<Boolean>("on") == true) {
                            window.addFlags(flag)
                        } else {
                            window.clearFlags(flag)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun keyguard() = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager

    /// Asks for the fingerprint, face, PIN or pattern of the phone and answers
    /// [result] with whether it was passed.
    private fun authenticate(title: String, result: MethodChannel.Result) {
        if (unlockResult != null) {
            result.success(false)
            return
        }
        unlockResult = result
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                BiometricPrompt.Builder(this)
                    .setTitle(title)
                    .setAllowedAuthenticators(
                        BiometricManager.Authenticators.BIOMETRIC_WEAK or
                            BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                    )
                    .build()
                    .authenticate(
                        CancellationSignal(),
                        mainExecutor,
                        object : BiometricPrompt.AuthenticationCallback() {
                            override fun onAuthenticationSucceeded(
                                answer: BiometricPrompt.AuthenticationResult,
                            ) = finishUnlock(true)

                            override fun onAuthenticationError(code: Int, message: CharSequence) =
                                finishUnlock(false)
                        },
                    )
            } else {
                // Older phones show their own lock screen for this.
                @Suppress("DEPRECATION")
                val intent = keyguard().createConfirmDeviceCredentialIntent(title, null)
                if (intent == null) {
                    finishUnlock(false)
                } else {
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, UNLOCK_REQUEST)
                }
            }
        } catch (e: Exception) {
            finishUnlock(false)
        }
    }

    private fun finishUnlock(passed: Boolean) {
        val waiting = unlockResult
        unlockResult = null
        waiting?.success(passed)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == UNLOCK_REQUEST) {
            finishUnlock(resultCode == Activity.RESULT_OK)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    /// Writes [bytes] to Downloads/Hishab/[name]. A file this app made before
    /// is written over; one left by an earlier install is not ours to change,
    /// so Android gives the new file a number in its name.
    private fun saveToDownloads(name: String, bytes: ByteArray): String {
        val folder = "Download/Hishab/"
        val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val resolver = contentResolver

        var uri: Uri? = null
        resolver.query(
            collection,
            arrayOf(MediaStore.Downloads._ID),
            "${MediaStore.Downloads.DISPLAY_NAME} = ? AND ${MediaStore.Downloads.RELATIVE_PATH} = ?",
            arrayOf(name, folder),
            null,
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                uri = ContentUris.withAppendedId(collection, cursor.getLong(0))
            }
        }
        if (uri == null) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, "application/json")
                put(MediaStore.Downloads.RELATIVE_PATH, folder)
            }
            uri = resolver.insert(collection, values)
                ?: throw IllegalStateException("The file could not be created")
        }
        val stream = resolver.openOutputStream(uri!!, "wt")
            ?: throw IllegalStateException("The file could not be opened")
        stream.use { it.write(bytes) }
        return folder + name
    }
}
