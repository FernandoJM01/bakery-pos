package mx.bakerypos.bakery_pos

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.Context
import android.content.Intent

/**
 * Kiosk mode (M28): the component Android names when this app is made the
 * tablet's device owner: by the kiosk QR from Dispositivos, or over USB with
 * adb shell dpm set-device-owner mx.bakerypos.bakery_pos/.KioskAdminReceiver
 */
class KioskAdminReceiver : DeviceAdminReceiver() {
    /** Provisioned by QR: keep the QR's extras and open the app. */
    override fun onProfileProvisioningComplete(context: Context, intent: Intent) {
        Provisioning.storeFrom(context, intent)
        context.startActivity(
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }
}
