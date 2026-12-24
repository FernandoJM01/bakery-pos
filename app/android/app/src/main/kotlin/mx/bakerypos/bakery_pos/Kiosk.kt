package mx.bakerypos.bakery_pos

import android.app.Activity
import android.app.ActivityManager
import android.app.admin.DevicePolicyManager
import android.app.admin.SystemUpdatePolicy
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.UserManager
import android.provider.Settings

/**
 * Kiosk mode (M28). With the app as the tablet's device owner it keeps the
 * tablet on the till: the screen is locked to the app (lock task), the app
 * is the home screen and opens at power-on, it can't be uninstalled, and
 * the status bar, factory reset from Settings, safe mode, new accounts and
 * unknown apps are off. Without device owner it can only pin the screen.
 */
object Kiosk {
    private val restrictions = listOf(
        UserManager.DISALLOW_FACTORY_RESET,
        UserManager.DISALLOW_SAFE_BOOT,
        UserManager.DISALLOW_ADD_USER,
        UserManager.DISALLOW_MODIFY_ACCOUNTS,
        UserManager.DISALLOW_INSTALL_UNKNOWN_SOURCES,
    )

    private fun dpm(c: Context) =
        c.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager

    private fun admin(c: Context) = ComponentName(c, KioskAdminReceiver::class.java)

    private fun home(c: Context) = ComponentName(c.packageName, "${c.packageName}.KioskHome")

    private fun prefs(c: Context) = c.getSharedPreferences("kiosk", Context.MODE_PRIVATE)

    fun isOwner(c: Context) = dpm(c).isDeviceOwnerApp(c.packageName)

    /** On when the owner turned it on; only a device owner keeps it. */
    fun isEnabled(c: Context) = isOwner(c) && prefs(c).getBoolean("enabled", false)

    private fun isLocked(c: Context): Boolean {
        val am = c.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return am.lockTaskModeState != ActivityManager.LOCK_TASK_MODE_NONE
    }

    /**
     * [unlocking]: right after stopLockTask() Android still reports the
     * screen as locked for a moment, so disable/maintenance/release say
     * "not locked" themselves instead of showing "pinned" by mistake.
     */
    fun status(c: Context, unlocking: Boolean = false) = mapOf(
        "owner" to isOwner(c),
        "enabled" to isEnabled(c),
        "locked" to (!unlocking && isLocked(c)),
    )

    /** Turns kiosk mode on and locks the screen to the app. */
    fun enable(a: Activity) {
        if (!isOwner(a)) {
            // Plain screen pinning: Android asks once and the tablet's PIN
            // unpins it.
            a.startLockTask()
            return
        }
        val d = dpm(a)
        val ad = admin(a)
        d.setLockTaskPackages(ad, arrayOf(a.packageName))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // The clock and battery stay; Home, Recents and notifications go.
            d.setLockTaskFeatures(ad, DevicePolicyManager.LOCK_TASK_FEATURE_SYSTEM_INFO)
        }
        d.setUninstallBlocked(ad, a.packageName, true)
        restrictions.forEach { d.addUserRestriction(ad, it) }
        // Android's own updates install between 1:00 and 5:00, never mid-sale.
        d.setSystemUpdatePolicy(ad, SystemUpdatePolicy.createWindowedInstallPolicy(60, 300))
        prefs(a).edit().putBoolean("enabled", true).apply()
        lock(a)
    }

    /** Locks the screen to the app again; on every resume while enabled. */
    fun lock(a: Activity) {
        if (!isEnabled(a)) return
        val d = dpm(a)
        val ad = admin(a)
        setHome(a, true)
        // Back after an update (M30), which lifts the unknown-sources block.
        restrictions.forEach { d.addUserRestriction(ad, it) }
        d.setStatusBarDisabled(ad, true)
        d.setKeyguardDisabled(ad, true)
        if (!isLocked(a)) a.startLockTask()
    }

    /**
     * Maintenance: frees the tablet and opens Android's Settings (to change
     * the Wi-Fi, say). Coming back to the app locks it again.
     */
    fun maintenance(a: Activity) {
        unlock(a)
        a.startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    private fun unlock(a: Activity) {
        if (isLocked(a)) a.stopLockTask()
        if (!isOwner(a)) return
        val d = dpm(a)
        val ad = admin(a)
        d.setStatusBarDisabled(ad, false)
        d.setKeyguardDisabled(ad, false)
        setHome(a, false)
    }

    /** Turns kiosk mode off; the app stays the device owner. */
    fun disable(a: Activity) {
        unlock(a)
        if (!isOwner(a)) return
        val d = dpm(a)
        val ad = admin(a)
        d.setUninstallBlocked(ad, a.packageName, false)
        restrictions.forEach { d.clearUserRestriction(ad, it) }
        d.setSystemUpdatePolicy(ad, null)
        prefs(a).edit().putBoolean("enabled", false).apply()
    }

    /**
     * Gives the tablet back: kiosk mode off and the app no longer its device
     * owner. Turning kiosk mode on again then needs a factory reset.
     */
    fun release(a: Activity) {
        disable(a)
        if (isOwner(a)) dpm(a).clearDeviceOwnerApp(a.packageName)
    }

    private fun setHome(a: Activity, on: Boolean) {
        val d = dpm(a)
        val ad = admin(a)
        a.packageManager.setComponentEnabledSetting(
            home(a),
            if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP,
        )
        if (on) {
            val filter = IntentFilter(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                addCategory(Intent.CATEGORY_DEFAULT)
            }
            d.addPersistentPreferredActivity(ad, filter, home(a))
        } else {
            d.clearPackagePersistentPreferredActivities(ad, a.packageName)
        }
    }
}
