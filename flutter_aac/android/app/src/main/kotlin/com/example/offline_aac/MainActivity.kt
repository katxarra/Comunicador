package com.example.offline_aac

import android.app.ActivityManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "offline_aac/kiosk"

    private fun adminComponent() = ComponentName(this, AacDeviceAdminReceiver::class.java)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                val policy = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                when (call.method) {
                    "isDeviceOwner" -> result.success(policy.isDeviceOwnerApp(packageName))
                    "isLockTaskActive" -> {
                        val manager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                        result.success(manager.lockTaskModeState == ActivityManager.LOCK_TASK_MODE_LOCKED)
                    }
                    "enable" -> {
                        if (!policy.isDeviceOwnerApp(packageName)) {
                            result.error("NOT_DEVICE_OWNER", "This tablet has not been provisioned as Device Owner.", null)
                        } else {
                            try {
                                policy.setLockTaskPackages(adminComponent(), arrayOf(packageName))
                                startLockTask()
                                result.success(true)
                            } catch (error: SecurityException) {
                                result.error("KIOSK_PERMISSION", error.message, null)
                            } catch (error: IllegalStateException) {
                                result.error("KIOSK_STATE", error.message, null)
                            }
                        }
                    }
                    "disable" -> {
                        if (!policy.isDeviceOwnerApp(packageName)) {
                            result.error("NOT_DEVICE_OWNER", "Only the provisioned Device Owner can disable kiosk mode.", null)
                        } else {
                            try {
                                stopLockTask()
                                result.success(true)
                            } catch (error: IllegalStateException) {
                                result.error("KIOSK_STATE", error.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
