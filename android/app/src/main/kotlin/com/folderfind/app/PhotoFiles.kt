package com.folderfind.app

import java.io.File
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

// A reference becomes visible to the catalog only once both immutable files
// are durable. Unreferenced pairs (including partial writes) can be swept.
internal class PhotoFiles(
    private val directory: File,
    private val key: (create: Boolean) -> SecretKey,
) {
    private val prefix = "photo:v1:"
    private val idPattern = Regex("[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}")

    private fun file(reference: String, thumbnail: Boolean): File {
        val id = reference.removePrefix(prefix)
        require(reference.startsWith(prefix) && idPattern.matches(id))
        return File(directory, id + if (thumbnail) ".thumb" else ".full")
    }

    fun hasFiles() = directory.exists() && checkNotNull(directory.list()).isNotEmpty()

    fun stage(full: ByteArray, thumbnail: ByteArray): String {
        check(directory.isDirectory || directory.mkdirs())
        val secret = key(!hasFiles())
        val reference = prefix + UUID.randomUUID()
        try {
            write(file(reference, false), secret, full)
            write(file(reference, true), secret, thumbnail)
            return reference
        } catch (failure: Exception) {
            delete(reference)
            throw failure
        }
    }

    private fun write(file: File, secret: SecretKey, bytes: ByteArray) {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, secret)
        check(cipher.iv.size == 12)
        // Authenticate the ID and size variant so swapped files fail closed.
        cipher.updateAAD(file.name.toByteArray())
        val encrypted = cipher.doFinal(bytes)
        check(file.createNewFile())
        file.outputStream().use {
            it.write(cipher.iv)
            it.write(encrypted)
            it.fd.sync()
        }
    }

    fun read(reference: String, thumbnail: Boolean): ByteArray {
        val file = file(reference, thumbnail)
        val blob = file.readBytes()
        require(blob.size > 12 + 16)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key(false), GCMParameterSpec(128, blob, 0, 12))
        cipher.updateAAD(file.name.toByteArray())
        return cipher.doFinal(blob, 12, blob.size - 12)
    }

    fun delete(reference: String) {
        file(reference, false).delete()
        file(reference, true).delete()
    }

    fun prune(keep: Set<String>) {
        directory.listFiles()?.forEach { file ->
            val id = file.nameWithoutExtension
            if (file.extension in setOf("full", "thumb") && idPattern.matches(id) &&
                prefix + id !in keep
            ) file.delete()
        }
    }
}
