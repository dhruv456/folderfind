package com.folderfind.app

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LockSessionTest {
    @Test fun defaultOffAndEnablingProtectsNextLeave() {
        val session = LockSession(false)
        session.leave()
        assertFalse(session.locked)
        assertFalse(session.begin())
        session.changed(true)
        assertFalse(session.locked)
        session.leave()
        assertTrue(session.locked)
        assertTrue(LockSession(session.enabled).locked)
    }

    @Test fun failedCanceledAndUnsolicitedResultsNeverUnlock() {
        val session = LockSession(true)
        session.finish(true)
        assertTrue(session.locked)
        assertTrue(session.begin())
        assertFalse(session.begin())
        session.finish(false)
        session.finish(true)
        assertTrue(session.locked)
        assertTrue(session.enabled)
    }

    @Test fun credentialHandoffAndCameraDoNotRelockUntilInterrupted() {
        val session = LockSession(true)
        assertTrue(session.begin())
        session.leave()
        session.finish(true)
        assertFalse(session.locked)
        session.leave(camera = true)
        assertFalse(session.locked)
        session.leave()
        session.leave(camera = true)
        assertTrue(session.locked)
    }

    @Test fun cancelDuringDisableRetainsProtection() {
        val session = LockSession(false)
        session.changed(true)
        assertTrue(session.begin())
        session.leave()
        session.finish(false)
        assertTrue(session.enabled)
        assertTrue(session.locked)
    }
}
