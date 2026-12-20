package com.folderfind.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import androidx.core.net.toUri
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterFragmentActivity() {
    private val privacy by lazy { AppLock(this) }
    private lateinit var screenOff: android.content.BroadcastReceiver
    internal var active = false
        private set

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        screenOff = watchScreenOff { privacy.screenOff() }
        privacy.display()
    }

    override fun onResume() {
        super.onResume()
        active = true
        privacy.display()
    }

    override fun onPause() {
        active = false
        privacy.leave(camera = pendingCapture != null)
        super.onPause()
    }

    override fun onDestroy() {
        unregisterReceiver(screenOff)
        privacy.destroy()
        super.onDestroy()
    }

    private var pendingCapture: MethodChannel.Result? = null
    private val captureRequest = 4201

    @Deprecated("FlutterFragmentActivity uses the legacy result callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == AppLock.CREDENTIAL_REQUEST) {
            privacy.credentialResult(resultCode)
            return
        }
        if (requestCode != captureRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingCapture ?: return
        pendingCapture = null
        if (resultCode == CameraActivity.INTERRUPTED) privacy.leave()
        when (resultCode) {
            RESULT_OK -> result.success(data?.getStringExtra("reference"))
            CameraActivity.DENIED -> result.error("denied", "Camera access is off.", null)
            CameraActivity.FAILED -> result.error("failed", "Photo unavailable.", null)
            else -> result.success(null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        privacy.register(MethodChannel(messenger, "folderfind/privacy"))
        MethodChannel(messenger, "folderfind/camera").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "allowed" -> result.success(
                        checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
                    )
                    "settings" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, "package:$packageName".toUri()))
                        result.success(null)
                    }
                    "capture" -> {
                        if (!privacy.canCapture || pendingCapture != null) {
                            result.error("busy", "Camera already open.", null)
                        } else {
                            pendingCapture = result
                            startActivityForResult(Intent(this, CameraActivity::class.java), captureRequest)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                if (call.method == "capture") pendingCapture = null
                result.error("unavailable", "Camera unavailable.", null)
            }
        }

        val photos = photoFiles()
        MethodChannel(messenger, "folderfind/photos", io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "read" -> result.success(photos.read(
                        call.argument<String>("reference")!!, call.argument<Boolean>("thumbnail")!!
                    ))
                    "verify" -> {
                        val reference = call.arguments as String
                        photos.read(reference, false)
                        photos.read(reference, true)
                        result.success(null)
                    }
                    "delete" -> {
                        photos.delete(call.arguments as String)
                        result.success(null)
                    }
                    "prune" -> {
                        photos.prune((call.arguments as List<*>).filterIsInstance<String>().toSet())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("photo_unavailable", "Photo unavailable.", null)
            }
        }
        MethodChannel(messenger, "folderfind/storage", io.flutter.plugin.common.StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue())
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val db = File(noBackupFilesDir, "catalog.db")
                    // A missing catalog must never turn startup cleanup into a
                    // sweep of previously saved household photos.
                    if (db.length() == 0L) check(!photos.hasFiles())
                    val key = CatalogKey.load(db)
                    result.success(mapOf("path" to db.path, "key" to key))
                } catch (_: Exception) {
                    result.error("storage_unavailable", "Unable to unlock local storage.", null)
                }
            }
    }
}

// Only the wrapped database key is stored on disk. Never regenerate a missing
// key for an existing catalog, even when the device is temporarily locked.
private object CatalogKey {
    private const val alias = "folderfind.catalog.v1"
    private const val provider = "AndroidKeyStore"

    @Synchronized
    fun load(db: File): ByteArray {
        val file = AtomicFile(File(db.parentFile, "catalog.key"))
        val store = KeyStore.getInstance(provider).apply { load(null) }
        val existing = store.getKey(alias, null) as? SecretKey
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        if (file.baseFile.exists() || db.exists()) {
            val blob = file.readFully()
            check(blob.size == 12 + 32 + 16)
            cipher.init(Cipher.DECRYPT_MODE, checkNotNull(existing), GCMParameterSpec(128, blob, 0, 12))
            return cipher.doFinal(blob, 12, blob.size - 12)
        }
        val wrappingKey = existing ?: KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, provider).run {
            init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setKeySize(256)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build())
            generateKey()
        }
        val key = ByteArray(32).also { SecureRandom().nextBytes(it) }
        cipher.init(Cipher.ENCRYPT_MODE, wrappingKey)
        val wrapped = cipher.doFinal(key)
        check(cipher.iv.size == 12)
        val output = file.startWrite()
        try {
            output.write(cipher.iv)
            output.write(wrapped)
            file.finishWrite(output)
        } catch (failure: Exception) {
            file.failWrite(output)
            throw failure
        }
        return key
    }
}
