package bd.howlader.staff_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.android.gms.common.api.ResolvableApiException
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.LocationSettingsRequest
import com.google.android.gms.location.Priority
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "com.howlader.staff/permissions"
    private var pendingResult: MethodChannel.Result? = null
    private var pendingRequestCode: Int = 0

    companion object {
        private const val RC_CAMERA = 1001
        private const val RC_NOTIFICATIONS = 1002
        private const val RC_BATTERY = 1003
        private const val RC_GPS = 1004
    }

    private var pendingGpsResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestCamera" -> requestCamera(result)
                "requestNotifications" -> requestNotifications(result)
                "requestBatteryOptimisation" -> requestBatteryOptimisation(result)
                "isCameraGranted" -> result.success(
                    ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
                )
                "isNotificationsGranted" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        result.success(
                            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
                        )
                    } else {
                        result.success(true)
                    }
                }
                "isBatteryOptimised" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                        result.success(false)
                    } else {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(!pm.isIgnoringBatteryOptimizations(packageName))
                    }
                }
                "openBatterySettings" -> result.success(openBatterySettings())
                // FR-M-060: survives an app reinstall (same signing key, same phone), so the device stays approved.
                "androidId" -> result.success(Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID))
                "openAppSettings" -> {
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", packageName, null)
                    }
                    startActivity(intent)
                    result.success(true)
                }
                "storeTrackingCredentials" -> {
                    // FR-M-077: the points-only tracking token (contract 1.49.0), not the access token.
                    LocationTrackingService.storeCredentials(
                        this,
                        call.argument<String>("apiBaseUrl") ?: "",
                        call.argument<String>("trackingToken") ?: "",
                        call.argument<Number>("expiresAtMs")?.toLong() ?: 0L,
                        call.argument<String>("deviceId") ?: "",
                        call.argument<String>("reauthText"),
                    )
                    result.success(true)
                }
                "clearTrackingCredentials" -> {
                    LocationTrackingService.clearCredentials(this)
                    result.success(true)
                }
                "isTrackingAuthFailed" -> result.success(LocationTrackingService.isAuthFailed(this))
                "manufacturer" -> result.success(Build.MANUFACTURER ?: "")
                // ── Native location service ──
                "startNativeTracking" -> {
                    val title = call.argument<String>("title") ?: "On duty"
                    val text = call.argument<String>("text") ?: "Location is being tracked"
                    TrackingBootReceiver.setOnDuty(this, true, call.argument<Number>("stopAtMs")?.toLong() ?: 0L)
                    // FR-M-132: what the ongoing notification shows, before the service posts it.
                    LocationTrackingService.updateStatus(
                        this,
                        call.argument<Number>("sinceMs")?.toLong(),
                        call.argument<Number>("waiting")?.toInt(),
                        call.argument<Map<String, String?>>("labels"),
                    )
                    LocationTrackingService.start(this, title, text, call.argument<String>("reason"))
                    result.success(true)
                }
                "updateTrackingStatus" -> {
                    LocationTrackingService.updateStatus(
                        this,
                        call.argument<Number>("sinceMs")?.toLong(),
                        call.argument<Number>("waiting")?.toInt(),
                        call.argument<Map<String, String?>>("labels"),
                    )
                    result.success(true)
                }
                // FR-M-132: notifications allowed and the duty channel not turned off (else the duty notice is hidden).
                "areDutyNotificationsShown" -> result.success(dutyNotificationsShown())
                "openNotificationSettings" -> {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    } else {
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply { data = Uri.fromParts("package", packageName, null) }
                    }
                    try { startActivity(intent) } catch (_: Exception) {}
                    result.success(true)
                }
                // FR-M-090: state events the native service queued (the app sends them with the access token).
                "readBufferedStates" -> result.success(LocationTrackingService.readAndClearStates(this))
                // FR-M-090: the current state as the contract names it (for the app's own state events).
                "locationState" -> result.success(mapOf(
                    "permission" to LocationTrackingService.permissionWire(this),
                    "gpsOn" to LocationTrackingService.isGpsOn(this),
                    "batteryOptimized" to LocationTrackingService.isBatteryOptimized(this),
                ))
                // FR-M-090: Google Play services' one-tap "turn on location" dialog; the settings screen without it.
                "requestGpsEnable" -> requestGpsEnable(result)
                "stopNativeTracking" -> {
                    // FR-M-141 (M1): the next duty (or the end of a break) waits for its own attendance event again.
                    LocationTrackingService.setWorkInConfirmed(this, null)
                    TrackingBootReceiver.setOnDuty(this, false)
                    LocationTrackingService.stop(this)
                    LocationTrackingService.markStopped(this)
                    result.success(true)
                }
                "isNativeTrackingRunning" -> {
                    result.success(LocationTrackingService.isRunning(this))
                }
                // FR-M-141 (M2): read without removing (the points are "claimed"); removed only when the app confirms
                // it saved them ("clearBufferedPoints" with their count), so a failure in between loses nothing.
                "readBufferedPoints" -> {
                    result.success(readBufferedPoints())
                }
                "clearBufferedPoints" -> result.success(
                    LocationTrackingService.confirmClaim(this, call.argument<Number>("count")?.toInt() ?: -1)
                )
                // FR-M-141 (H2): for the Me card: points waiting, set aside and dropped today.
                "trackingBufferStats" -> result.success(LocationTrackingService.bufferStats(this))
                // FR-M-141 (M1): the day's work-in is on the server; the service may send its points.
                "setWorkInConfirmed" -> {
                    LocationTrackingService.setWorkInConfirmed(this, call.argument<String>("date"))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        handleAppAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleAppAction(intent)
    }

    /** A tap on a "GPS বন্ধ" notification opens the app with this extra: show the enable dialog at once. */
    private fun handleAppAction(intent: Intent?) {
        if (intent?.getStringExtra(LocationTrackingService.EXTRA_APP_ACTION) != LocationTrackingService.ACTION_ENABLE_GPS) return
        intent.removeExtra(LocationTrackingService.EXTRA_APP_ACTION)
        requestGpsEnable(null)
    }

    private fun requestGpsEnable(result: MethodChannel.Result?) {
        if (LocationTrackingService.isGpsOn(this)) {
            result?.success(true)
            return
        }
        try {
            val request = LocationRequest.Builder(Priority.PRIORITY_HIGH_ACCURACY, 15_000L).build()
            val settings = LocationSettingsRequest.Builder().addLocationRequest(request).setAlwaysShow(true).build()
            LocationServices.getSettingsClient(this).checkLocationSettings(settings)
                .addOnSuccessListener { result?.success(true) }
                .addOnFailureListener { e ->
                    if (e is ResolvableApiException) {
                        try {
                            pendingGpsResult?.success(false)
                            pendingGpsResult = result
                            e.startResolutionForResult(this, RC_GPS)
                            return@addOnFailureListener
                        } catch (_: Exception) {}
                    }
                    result?.success(openLocationSourceSettings())
                }
        } catch (_: Throwable) {
            // No Google Play services on this phone: the system's location screen.
            result?.success(openLocationSourceSettings())
        }
    }

    private fun openLocationSourceSettings(): Boolean = try {
        startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        false
    } catch (_: Exception) {
        false
    }

    private fun readBufferedPoints(): String = try {
        "[${LocationTrackingService.claimPoints(this).joinToString(",")}]"
    } catch (_: Exception) {
        "[]"
    }

    private fun requestCamera(result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            result.success("granted")
            return
        }
        if (!ActivityCompat.shouldShowRequestPermissionRationale(this, Manifest.permission.CAMERA) &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_DENIED) {
            // Check if we've asked before — if rationale is false and denied, it might be permanently denied
            // But first time it's also false, so we try requesting
        }
        pendingResult = result
        pendingRequestCode = RC_CAMERA
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), RC_CAMERA)
    }

    private fun dutyNotificationsShown(): Boolean {
        if (!androidx.core.app.NotificationManagerCompat.from(this).areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = getSystemService(android.app.NotificationManager::class.java).getNotificationChannel(LocationTrackingService.CHANNEL_ID)
            if (ch != null && ch.importance == android.app.NotificationManager.IMPORTANCE_NONE) return false
        }
        return true
    }

    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success("granted")
            return
        }
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) {
            result.success("granted")
            return
        }
        pendingResult = result
        pendingRequestCode = RC_NOTIFICATIONS
        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), RC_NOTIFICATIONS)
    }

    private fun component(pkg: String, cls: String) =
        Intent().setClassName(pkg, if (cls.startsWith(".")) pkg + cls else cls)

    // Brand screens that hold the real "run in background / autostart" switch.
    private fun oemBatteryIntents(): List<Intent> {
        val m = Build.MANUFACTURER.lowercase()
        return when {
            m.contains("xiaomi") || m.contains("redmi") || m.contains("poco") -> listOf(
                component("com.miui.powerkeeper", "com.miui.powerkeeper.ui.HiddenAppsConfigActivity")
                    .putExtra("package_name", packageName).putExtra("package_label", "Howlader"),
                component("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
            )
            m.contains("oppo") || m.contains("realme") -> listOf(
                component("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
                component("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity"),
                component("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"),
                component("com.coloros.oppoguardelf", "com.coloros.powermanager.fuelgaue.PowerUsageModelActivity"),
            )
            m.contains("vivo") || m.contains("iqoo") -> listOf(
                component("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
                component("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"),
                component("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"),
            )
            m.contains("huawei") || m.contains("honor") -> listOf(
                component("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
                component("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity"),
            )
            m.contains("samsung") -> listOf(
                component("com.samsung.android.lool", "com.samsung.android.sm.battery.ui.BatteryActivity"),
                component("com.samsung.android.lool", "com.samsung.android.sm.ui.battery.BatteryActivity"),
            )
            m.contains("oneplus") -> listOf(
                component("com.oneplus.security", "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity"),
            )
            m.contains("tecno") || m.contains("infinix") || m.contains("itel") -> listOf(
                component("com.transsion.phonemaster", "com.cyin.himgr.autostart.AutoStartActivity"),
                component("com.transsion.phonemaster", "com.cyin.himgr.whitelist.view.WhiteListActivity"),
            )
            m.contains("asus") -> listOf(
                component("com.asus.mobilemanager", "com.asus.mobilemanager.autostart.AutoStartActivity"),
            )
            m.contains("nokia") || m.contains("hmd") -> listOf(
                component("com.evenwell.powersaving.g3", "com.evenwell.powersaving.g3.exception.PowerSaverExceptionActivity"),
            )
            else -> emptyList()
        }
    }

    // Opens the best settings screen we can find for turning battery optimisation off.
    private fun openBatterySettings(): Boolean {
        val oem = oemBatteryIntents()
        val m = Build.MANUFACTURER.lowercase()
        // Brands that hide or ignore the stock screen get their own screen first.
        val oemFirst = listOf("xiaomi", "redmi", "poco", "oppo", "realme", "vivo", "iqoo", "huawei", "honor", "tecno", "infinix", "itel")
            .any { m.contains(it) }
        val stock = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                add(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            }
            add(Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS))
        }
        val appInfo = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.fromParts("package", packageName, null)
        }
        val chain = (if (oemFirst) oem + stock else stock + oem) + appInfo
        return chain.any {
            try {
                startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun requestBatteryOptimisation(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success("granted")
            return
        }
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        if (pm.isIgnoringBatteryOptimizations(packageName)) {
            result.success("granted")
            return
        }
        try {
            @Suppress("BatteryLife")
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            pendingResult = result
            pendingRequestCode = RC_BATTERY
            @Suppress("DEPRECATION")
            startActivityForResult(intent, RC_BATTERY)
        } catch (_: Exception) {
            pendingResult = null
            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            } catch (_: Exception) {
            }
            result.success("denied")
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == RC_GPS) {
            val r = pendingGpsResult
            pendingGpsResult = null
            r?.success(LocationTrackingService.isGpsOn(this))
            return
        }
        if (requestCode != RC_BATTERY) return
        val result = pendingResult ?: return
        pendingResult = null
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        result.success(if (pm.isIgnoringBatteryOptimizations(packageName)) "granted" else "denied")
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val result = pendingResult ?: return
        if (requestCode != pendingRequestCode) return
        pendingResult = null

        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            result.success("granted")
        } else {
            val perm = permissions.firstOrNull() ?: ""
            if (!ActivityCompat.shouldShowRequestPermissionRationale(this, perm)) {
                result.success("permanently_denied")
            } else {
                result.success("denied")
            }
        }
    }
}
