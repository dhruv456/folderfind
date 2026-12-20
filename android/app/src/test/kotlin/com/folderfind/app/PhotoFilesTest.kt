package com.folderfind.app

import java.io.File
import java.security.GeneralSecurityException
import javax.crypto.KeyGenerator
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class PhotoFilesTest {
    @get:Rule val temp = TemporaryFolder()
    private val secret = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
    private val full = "Private file label".repeat(6000).toByteArray()
    private val thumb = "Private thumbnail".toByteArray()
    private fun files() = PhotoFiles(temp.root) { secret }

    @Test fun encryptedPairReopensAndDeletesTogether() {
        val reference = files().stage(full, thumb)
        val disk = temp.root.listFiles()!!
        assertEquals(2, disk.size)
        disk.forEach {
            assertFalse(it.readText(Charsets.ISO_8859_1).contains("Private"))
        }
        assertArrayEquals(full, files().read(reference, false))
        assertArrayEquals(thumb, files().read(reference, true))
        files().delete(reference)
        assertTrue(temp.root.list()!!.isEmpty())
    }

    @Test fun swapsTamperingAndWrongKeysAreRejected() {
        val reference = files().stage(full, thumb)
        val other = KeyGenerator.getInstance("AES").generateKey()
        assertThrows(GeneralSecurityException::class.java) {
            PhotoFiles(temp.root) { other }.read(reference, false)
        }
        val disk = temp.root.listFiles()!!
        val photo = disk.single { it.extension == "full" }
        val thumbnail = disk.single { it.extension == "thumb" }
        photo.copyTo(thumbnail, overwrite = true)
        assertThrows(GeneralSecurityException::class.java) { files().read(reference, true) }
        val bytes = photo.readBytes()
        bytes[20] = bytes[20].inc()
        photo.writeBytes(bytes)
        assertThrows(GeneralSecurityException::class.java) { files().read(reference, false) }
        assertThrows(IllegalArgumentException::class.java) { files().delete("photo:v1:../catalog") }
    }

    @Test fun interruptedWriteCleanupPreservesLivePairsAndUnrelatedFiles() {
        val saved = files().stage(full, thumb)
        val abandoned = files().stage(full, thumb)
        val id = abandoned.substringAfterLast(':')
        File(temp.root, "$id.thumb").delete()
        val unrelated = File(temp.root, "other.full").apply { writeText("keep") }
        files().prune(setOf(saved))
        assertEquals(3, temp.root.list()!!.size)
        assertTrue(unrelated.exists())
        assertArrayEquals(full, files().read(saved, false))
        assertArrayEquals(thumb, files().read(saved, true))
    }

    @Test fun neverRequestsNewKeyForExistingMedia() {
        val saved = files().stage(full, thumb)
        val locked = PhotoFiles(temp.root) { create ->
            assertFalse(create)
            error("Key unavailable")
        }
        assertThrows(IllegalStateException::class.java) { locked.stage(full, thumb) }
        assertThrows(IllegalStateException::class.java) { locked.read(saved, true) }
        assertArrayEquals(full, files().read(saved, false))
    }
}
