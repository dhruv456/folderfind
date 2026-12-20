package com.folderfind.app

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.File
import java.security.KeyStore
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

internal fun Context.photoFiles() = PhotoFiles(File(noBackupFilesDir, "photos-v1")) { create ->
    val alias = "folderfind.photos.v1"
    val provider = "AndroidKeyStore"
    val store = KeyStore.getInstance(provider).apply { load(null) }
    val existing = store.getKey(alias, null) as? SecretKey
    existing ?: run {
        check(create && !store.containsAlias(alias))
        KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, provider).run {
            init(
                KeyGenParameterSpec.Builder(
                    alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
                ).setKeySize(256)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .build()
            )
            generateKey()
        }
    }
}
