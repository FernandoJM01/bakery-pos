package mx.bakerypos.bakery_pos

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Kiosk mode (M28): the owner turns it on and off from the till.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bakery_pos/kiosk")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "status" -> {}
                        "enable" -> Kiosk.enable(this)
                        "maintenance" -> Kiosk.maintenance(this)
                        "disable" -> Kiosk.disable(this)
                        "release" -> Kiosk.release(this)
                        else -> {
                            result.notImplemented()
                            return@setMethodCallHandler
                        }
                    }
                    val unlocking = call.method in setOf("maintenance", "disable", "release")
                    result.success(Kiosk.status(this, unlocking))
                } catch (e: Exception) {
                    result.error("kiosk", e.message, null)
                }
            }

        // Kiosk by QR: the server and enrollment code the QR carried, once.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bakery_pos/provisioning")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "take" -> result.success(Provisioning.take(this))
                    else -> result.notImplemented()
                }
            }

        // App updates (M30).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bakery_pos/updater")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "version" -> result.success(Updater.version(this))
                        "takeError" -> result.success(Updater.takeError(this))
                        "verify" -> result.success(
                            Updater.verify(call.argument<String>("path")!!, call.argument<String>("sha256")!!),
                        )
                        "install" -> {
                            Updater.install(this, call.argument<String>("path")!!)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("updater", e.message, null)
                }
            }
    }

    override fun onResume() {
        super.onResume()
        // Back from maintenance, after a restart or an update: locked again.
        try {
            Kiosk.lock(this)
        } catch (_: Exception) {
        }
    }
}
