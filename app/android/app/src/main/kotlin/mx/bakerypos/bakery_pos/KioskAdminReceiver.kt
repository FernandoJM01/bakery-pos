package mx.bakerypos.bakery_pos

import android.app.admin.DeviceAdminReceiver

/**
 * Kiosk mode (M28): the component Android names when this app is made the
 * tablet's device owner, once, over USB:
 * adb shell dpm set-device-owner mx.bakerypos.bakery_pos/.KioskAdminReceiver
 */
class KioskAdminReceiver : DeviceAdminReceiver()
