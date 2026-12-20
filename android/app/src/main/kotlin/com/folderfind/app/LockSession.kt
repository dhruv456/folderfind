package com.folderfind.app

// Only the setting survives process death. A camera handoff belongs to this
// session until the camera reports a real interruption.
internal class LockSession(enabled: Boolean) {
    var enabled = enabled
        private set
    var locked = enabled
        private set
    var authenticating = false
        private set

    fun leave(camera: Boolean = false) {
        if (enabled && !camera) locked = true
    }

    fun begin(): Boolean {
        if (!enabled || authenticating) return false
        authenticating = true
        return true
    }

    fun finish(success: Boolean) {
        if (!authenticating) return
        authenticating = false
        if (success) locked = false
    }

    fun changed(value: Boolean) {
        enabled = value
        locked = false
    }
}
