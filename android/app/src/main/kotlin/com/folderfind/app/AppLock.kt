package com.folderfind.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.view.View
import android.view.WindowManager.LayoutParams.FLAG_SECURE
import android.widget.Button
import android.widget.TextView
import androidx.activity.ComponentDialog
import androidx.activity.addCallback
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricManager.Authenticators.BIOMETRIC_WEAK
import androidx.biometric.BiometricManager.Authenticators.DEVICE_CREDENTIAL
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel
import java.io.File

internal fun android.content.Context.lockMarker() = File(noBackupFilesDir, "app-lock")

internal class AppLock(private val host: MainActivity) {
    // A marker avoids changing either encryption key or the catalog schema.
    private val marker = host.lockMarker()
    private val session = LockSession(marker.exists())
    private val keyguard = host.getSystemService(KeyguardManager::class.java)
    private val secure get() = keyguard.isDeviceSecure
    private var accessibility = View.IMPORTANT_FOR_ACCESSIBILITY_AUTO
    private var cover: ComponentDialog? = null
    private var disable: MethodChannel.Result? = null
    private var legacyCredential = false
    private val prompt = BiometricPrompt(host, ContextCompat.getMainExecutor(host),
        object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                complete(true)
            }
            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                complete(false)
            }
        })

    init {
        if (Build.VERSION.SDK_INT >= 33) host.setRecentsScreenshotEnabled(false)
        protectWindow()
    }

    private fun protectWindow() {
        if (session.enabled || Build.VERSION.SDK_INT < 33) host.window.addFlags(FLAG_SECURE)
        else host.window.clearFlags(FLAG_SECURE)
    }

    fun register(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "status" -> result.success(mapOf("enabled" to session.enabled, "secure" to secure))
                    "settings" -> {
                        host.startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
                        result.success(null)
                    }
                    "enable" -> {
                        check(!session.enabled && secure && host.active)
                        check(marker.createNewFile())
                        session.changed(true)
                        protectWindow()
                        result.success(true)
                    }
                    "disable" -> {
                        check(session.enabled && !session.locked && !session.authenticating && host.active && secure)
                        disable = result
                        authenticate(false)
                    }
                    "lock" -> {
                        leave()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("privacy", "Privacy control unavailable.", null)
            }
        }
    }

    val canCapture get() = host.active && !session.locked && !session.authenticating

    fun screenOff() {
        leave()
        if (session.authenticating) {
            prompt.cancelAuthentication()
            complete(false)
        }
    }

    fun leave(camera: Boolean = false) {
        session.leave(camera)
        display()
    }

    fun display() {
        if (!session.locked || host.isFinishing || host.isDestroyed) return
        val dialog = cover ?: ComponentDialog(host, android.R.style.Theme_Material_Light_NoActionBar).apply {
            onBackPressedDispatcher.addCallback { host.moveTaskToBack(true) }
            // Keep the Flutter route alive without exposing its accessibility tree.
            val content = host.findViewById<View>(android.R.id.content)
            accessibility = content.importantForAccessibility
            content.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            setContentView(R.layout.locked)
            window!!.setWindowAnimations(0)
            window!!.addFlags(FLAG_SECURE)
            setCanceledOnTouchOutside(false)
            setCancelable(false)
            show()
            cover = this
        }
        val available = secure
        dialog.findViewById<TextView>(R.id.lock_help).setText(
            if (available) R.string.locked_help else R.string.lock_missing
        )
        dialog.findViewById<Button>(R.id.biometric).apply {
            visibility = if (available && BiometricManager.from(host).canAuthenticate(BIOMETRIC_WEAK)
                == BiometricManager.BIOMETRIC_SUCCESS) View.VISIBLE else View.GONE
            setOnClickListener { authenticate(false) }
        }
        dialog.findViewById<Button>(R.id.credential).apply {
            setText(if (available) R.string.use_credential else R.string.open_security)
            setOnClickListener {
                if (secure) authenticate(true)
                else runCatching { host.startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS)) }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun authenticate(credentialOnly: Boolean) {
        if (!host.active || !session.begin()) return
        try {
            val title = host.getString(if (disable == null) R.string.unlock_title else R.string.disable_title)
            if (credentialOnly && Build.VERSION.SDK_INT < 30) {
                legacyCredential = true
                val intent = checkNotNull(keyguard.createConfirmDeviceCredentialIntent(title, null))
                host.startActivityForResult(intent, CREDENTIAL_REQUEST)
            } else {
                val modes = if (credentialOnly) DEVICE_CREDENTIAL else BIOMETRIC_WEAK or DEVICE_CREDENTIAL
                prompt.authenticate(BiometricPrompt.PromptInfo.Builder()
                    .setTitle(title).setAllowedAuthenticators(modes).build())
            }
        } catch (_: Exception) {
            complete(false)
        }
    }

    fun credentialResult(code: Int) {
        if (legacyCredential) complete(code == Activity.RESULT_OK)
    }

    private fun complete(success: Boolean) {
        if (!session.authenticating || host.isDestroyed) return
        legacyCredential = false
        val verified = success && secure && !keyguard.isDeviceLocked
        session.finish(verified)
        disable?.let { reply ->
            disable = null
            val removed = verified && runCatching { marker.delete() }.getOrDefault(false)
            if (removed) {
                session.changed(false)
                protectWindow()
            }
            reply.success(removed)
        }
        if (!session.locked) {
            if (cover != null) {
                host.findViewById<View>(android.R.id.content).importantForAccessibility = accessibility
                cover?.dismiss()
            }
            cover = null
        } else {
            display()
            if (secure) cover?.findViewById<TextView>(R.id.lock_help)?.setText(R.string.retry_unlock)
        }
    }

    fun destroy() {
        cover?.dismiss()
        cover = null
    }

    companion object {
        const val CREDENTIAL_REQUEST = 4202
    }
}
