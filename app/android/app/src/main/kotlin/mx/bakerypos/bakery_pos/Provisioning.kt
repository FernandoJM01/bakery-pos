package mx.bakerypos.bakery_pos

import android.app.Activity
import android.app.admin.DevicePolicyManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.PersistableBundle

/**
 * Kiosk set up by QR (Android's own provisioning): a new or reset tablet
 * scans the QR from Dispositivos, downloads this app, makes it the device
 * owner and hands over the extras in the QR (server address, enrollment
 * code). They are kept here until the app reads them once ("take").
 */
object Provisioning {
    private const val PREFS = "provisioning"

    fun store(context: Context, extras: PersistableBundle?) {
        if (extras == null) return
        val server = extras.getString("serverUrl") ?: return
        val code = extras.getString("enrollmentCode") ?: return
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString("serverUrl", server)
            .putString("enrollmentCode", code)
            .apply()
    }

    fun storeFrom(context: Context, intent: Intent?) {
        @Suppress("DEPRECATION")
        val extras = intent?.getParcelableExtra<PersistableBundle>(
            DevicePolicyManager.EXTRA_PROVISIONING_ADMIN_EXTRAS_BUNDLE,
        )
        store(context, extras)
    }

    /** The QR's server and code, once; null when there are none. */
    fun take(context: Context): Map<String, String>? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val server = prefs.getString("serverUrl", null) ?: return null
        val code = prefs.getString("enrollmentCode", null) ?: return null
        prefs.edit().clear().apply()
        return mapOf("serverUrl" to server, "enrollmentCode" to code)
    }
}

/** Android 12+ asks which kind of provisioning: a fully managed tablet. */
class ProvisioningModeActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Provisioning.storeFrom(this, intent)
        setResult(
            RESULT_OK,
            Intent().putExtra(
                DevicePolicyManager.EXTRA_PROVISIONING_MODE,
                DevicePolicyManager.PROVISIONING_MODE_FULLY_MANAGED_DEVICE,
            ),
        )
        finish()
    }
}

/** Android 12+: the last step of provisioning; nothing more to agree to. */
class PolicyComplianceActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Provisioning.storeFrom(this, intent)
        setResult(RESULT_OK)
        finish()
    }
}
