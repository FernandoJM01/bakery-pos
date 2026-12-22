package mx.bakerypos.bakery_pos

import android.app.PendingIntent
import android.app.admin.DevicePolicyManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.os.UserManager
import java.io.File

/**
 * App updates (M30). The Dart side downloads the APK from the server and
 * checks its hash; this installs it. As the tablet's device owner the app
 * may install its own update with nobody at the screen; Android then
 * restarts it and [UpdateReceiver] opens it again.
 */
object Updater {
    private fun prefs(c: Context) = c.getSharedPreferences("updater", Context.MODE_PRIVATE)

    fun version(c: Context): Map<String, Any> {
        val info = c.packageManager.getPackageInfo(c.packageName, 0)
        @Suppress("DEPRECATION")
        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode
        else info.versionCode.toLong()
        return mapOf("versionName" to (info.versionName ?: ""), "versionCode" to code)
    }

    /** The last failed install's reason, once; null when there is none. */
    fun takeError(c: Context): String? {
        val p = prefs(c)
        val e = p.getString("error", null) ?: return null
        p.edit().remove("error").apply()
        return e
    }

    private fun sha256(f: File): String {
        val md = java.security.MessageDigest.getInstance("SHA-256")
        f.inputStream().use { input ->
            val buf = ByteArray(1 shl 16)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }

    /** Whether the downloaded file is exactly the one the server offered. */
    fun verify(path: String, expected: String): Boolean {
        val f = File(path)
        return f.exists() && sha256(f).equals(expected, ignoreCase = true)
    }

    fun install(c: Context, path: String) {
        val dpm = c.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        if (!dpm.isDeviceOwnerApp(c.packageName)) {
            throw IllegalStateException("not device owner")
        }
        // Kiosk mode blocks installs from unknown sources; the update is
        // let through and Kiosk.lock() puts the block back on the restart.
        dpm.clearUserRestriction(
            ComponentName(c, KioskAdminReceiver::class.java),
            UserManager.DISALLOW_INSTALL_UNKNOWN_SOURCES,
        )
        val file = File(path)
        val installer = c.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(c.packageName)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        params.setSize(file.length())
        val id = installer.createSession(params)
        installer.openSession(id).use { session ->
            file.inputStream().use { input ->
                session.openWrite("update.apk", 0, file.length()).use { out ->
                    input.copyTo(out)
                    session.fsync(out)
                }
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
            val pi = PendingIntent.getBroadcast(
                c, id, Intent(c, UpdateReceiver::class.java).setAction(ACTION_STATUS), flags,
            )
            session.commit(pi.intentSender)
        }
    }

    const val ACTION_STATUS = "mx.bakerypos.bakery_pos.UPDATE_STATUS"

    internal fun saveError(c: Context, message: String) {
        prefs(c).edit().putString("error", message.take(190)).apply()
    }
}

/** Install results, and opening the app again once it was replaced. */
class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        when (intent.action) {
            Updater.ACTION_STATUS -> {
                val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
                if (status != PackageInstaller.STATUS_SUCCESS &&
                    status != PackageInstaller.STATUS_PENDING_USER_ACTION
                ) {
                    val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "status $status"
                    Updater.saveError(c, msg)
                }
            }
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                c.startActivity(
                    Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            }
        }
    }
}
