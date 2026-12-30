package com.example.mediscanner

import android.Manifest
import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL = "mediscan/device_utils"
        private const val LOCATION_PERMISSION_REQUEST_CODE = 9102
    }

    private var pendingLocationResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getLocationStatus" -> {
                        result.success(
                            mapOf(
                                "serviceEnabled" to isLocationServiceEnabled(),
                                "permissionGranted" to hasLocationPermission()
                            )
                        )
                    }

                    "getCurrentLocation" -> {
                        handleGetCurrentLocation(result)
                    }

                    "openLocationSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    "openAppSettings" -> {
                        try {
                            val intent = Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null)
                            )
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    "dialNumber" -> {
                        val rawNumber = call.argument<String>("number") ?: ""
                        result.success(openDialer(rawNumber))
                    }

                    "openMaps" -> {
                        val lat = call.argument<Double>("lat")
                        val lng = call.argument<Double>("lng")
                        val query = call.argument<String>("query") ?: "pharmacy"
                        val label = call.argument<String>("label")
                        val navigate = call.argument<Boolean>("navigate") ?: false
                        result.success(launchMaps(lat, lng, query, label, navigate))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun isLocationServiceEnabled(): Boolean {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lm.isLocationEnabled
        } else {
            @Suppress("DEPRECATION")
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }
    }

    private fun handleGetCurrentLocation(result: MethodChannel.Result) {
        if (!isLocationServiceEnabled()) {
            result.success(mapOf("status" to "service_disabled"))
            return
        }

        if (!hasLocationPermission()) {
            // Cancel any stale pending request cleanly
            pendingLocationResult?.success(mapOf("status" to "cancelled"))
            pendingLocationResult = result
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ),
                LOCATION_PERMISSION_REQUEST_CODE
            )
            return
        }

        fetchDeviceLocation(result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == LOCATION_PERMISSION_REQUEST_CODE) {
            val pending = pendingLocationResult ?: return
            pendingLocationResult = null

            val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED } ||
                hasLocationPermission()

            if (!granted) {
                val canAskAgain = ActivityCompat.shouldShowRequestPermissionRationale(
                    this,
                    Manifest.permission.ACCESS_FINE_LOCATION
                ) || ActivityCompat.shouldShowRequestPermissionRationale(
                    this,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                )
                pending.success(
                    mapOf(
                        "status" to if (canAskAgain) "permission_denied" else "permission_denied_forever"
                    )
                )
                return
            }

            if (!isLocationServiceEnabled()) {
                pending.success(mapOf("status" to "service_disabled"))
                return
            }

            fetchDeviceLocation(pending)
        }
    }

    @SuppressLint("MissingPermission")
    private fun getBestLastKnownLocation(lm: LocationManager): Location? {
        val candidates = mutableListOf<Location>()
        val providers = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                add(LocationManager.FUSED_PROVIDER)
            }
            add(LocationManager.GPS_PROVIDER)
            add(LocationManager.NETWORK_PROVIDER)
            add(LocationManager.PASSIVE_PROVIDER)
        }

        for (provider in providers) {
            try {
                if (lm.allProviders.contains(provider)) {
                    lm.getLastKnownLocation(provider)?.let { candidates.add(it) }
                }
            } catch (_: Exception) {
            }
        }

        if (candidates.isEmpty()) return null

        // Prefer freshest location; break ties by better accuracy
        return candidates.maxWithOrNull(
            compareBy<Location> { it.time }.thenByDescending { it.accuracy }
        )
    }

    @SuppressLint("MissingPermission")
    private fun fetchDeviceLocation(result: MethodChannel.Result) {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (lm == null) {
            result.success(mapOf("status" to "error", "message" to "Location service unavailable"))
            return
        }

        val lastKnown = getBestLastKnownLocation(lm)
        val now = System.currentTimeMillis()
        // If we already have a fresh fix (< 2 minutes old and reasonable accuracy), return right away
        if (lastKnown != null && (now - lastKnown.time) < 120_000L && lastKnown.accuracy <= 200f) {
            result.success(
                mapOf(
                    "status" to "ok",
                    "lat" to lastKnown.latitude,
                    "lng" to lastKnown.longitude,
                    "accuracy" to lastKnown.accuracy.toDouble()
                )
            )
            return
        }

        var replied = false
        fun finishWith(payload: Map<String, Any?>) {
            mainHandler.post {
                if (!replied) {
                    replied = true
                    result.success(payload)
                }
            }
        }

        // Choose fastest reliable provider
        val provider: String? = when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                lm.allProviders.contains(LocationManager.FUSED_PROVIDER) -> LocationManager.FUSED_PROVIDER
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
            else -> null
        }

        if (provider == null) {
            if (lastKnown != null) {
                finishWith(
                    mapOf(
                        "status" to "ok",
                        "lat" to lastKnown.latitude,
                        "lng" to lastKnown.longitude,
                        "accuracy" to lastKnown.accuracy.toDouble()
                    )
                )
            } else {
                finishWith(mapOf("status" to "service_disabled"))
            }
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val cancellationSignal = CancellationSignal()
            val timeoutRunnable = Runnable {
                cancellationSignal.cancel()
                if (lastKnown != null) {
                    finishWith(
                        mapOf(
                            "status" to "ok",
                            "lat" to lastKnown.latitude,
                            "lng" to lastKnown.longitude,
                            "accuracy" to lastKnown.accuracy.toDouble()
                        )
                    )
                } else {
                    finishWith(mapOf("status" to "timeout"))
                }
            }
            mainHandler.postDelayed(timeoutRunnable, 7500L)

            try {
                lm.getCurrentLocation(
                    provider,
                    cancellationSignal,
                    mainExecutor
                ) { location ->
                    mainHandler.removeCallbacks(timeoutRunnable)
                    if (location != null) {
                        finishWith(
                            mapOf(
                                "status" to "ok",
                                "lat" to location.latitude,
                                "lng" to location.longitude,
                                "accuracy" to location.accuracy.toDouble()
                            )
                        )
                    } else if (lastKnown != null) {
                        finishWith(
                            mapOf(
                                "status" to "ok",
                                "lat" to lastKnown.latitude,
                                "lng" to lastKnown.longitude,
                                "accuracy" to lastKnown.accuracy.toDouble()
                            )
                        )
                    } else {
                        finishWith(mapOf("status" to "timeout"))
                    }
                }
            } catch (_: Exception) {
                mainHandler.removeCallbacks(timeoutRunnable)
                if (lastKnown != null) {
                    finishWith(
                        mapOf(
                            "status" to "ok",
                            "lat" to lastKnown.latitude,
                            "lng" to lastKnown.longitude,
                            "accuracy" to lastKnown.accuracy.toDouble()
                        )
                    )
                } else {
                    finishWith(mapOf("status" to "error"))
                }
            }
        } else {
            val listener = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    try {
                        lm.removeUpdates(this)
                    } catch (_: Exception) {
                    }
                    finishWith(
                        mapOf(
                            "status" to "ok",
                            "lat" to location.latitude,
                            "lng" to location.longitude,
                            "accuracy" to location.accuracy.toDouble()
                        )
                    )
                }

                @Deprecated("Deprecated in Java")
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                override fun onProviderEnabled(provider: String) {}
                override fun onProviderDisabled(provider: String) {}
            }

            val timeoutRunnable = Runnable {
                try {
                    lm.removeUpdates(listener)
                } catch (_: Exception) {
                }
                if (lastKnown != null) {
                    finishWith(
                        mapOf(
                            "status" to "ok",
                            "lat" to lastKnown.latitude,
                            "lng" to lastKnown.longitude,
                            "accuracy" to lastKnown.accuracy.toDouble()
                        )
                    )
                } else {
                    finishWith(mapOf("status" to "timeout"))
                }
            }
            mainHandler.postDelayed(timeoutRunnable, 7500L)

            try {
                @Suppress("DEPRECATION")
                lm.requestLocationUpdates(provider, 0L, 0f, listener, Looper.getMainLooper())
            } catch (_: Exception) {
                mainHandler.removeCallbacks(timeoutRunnable)
                if (lastKnown != null) {
                    finishWith(
                        mapOf(
                            "status" to "ok",
                            "lat" to lastKnown.latitude,
                            "lng" to lastKnown.longitude,
                            "accuracy" to lastKnown.accuracy.toDouble()
                        )
                    )
                } else {
                    finishWith(mapOf("status" to "error"))
                }
            }
        }
    }

    private fun openDialer(rawNumber: String): Boolean {
        val clean = rawNumber.replace(Regex("[^0-9+#*]"), "")
        if (clean.isEmpty()) return false
        return try {
            val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$clean"))
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun launchMaps(
        lat: Double?,
        lng: Double?,
        query: String,
        label: String?,
        navigate: Boolean
    ): Boolean {
        val primaryUri: String
        val webFallbackUri: String

        if (lat != null && lng != null && navigate) {
            primaryUri = "google.navigation:q=$lat,$lng"
            webFallbackUri = "https://www.google.com/maps/dir/?api=1&destination=$lat,$lng"
        } else if (lat != null && lng != null && !label.isNullOrBlank()) {
            val encodedLabel = Uri.encode(label)
            primaryUri = "geo:$lat,$lng?q=$lat,$lng($encodedLabel)"
            webFallbackUri = "https://www.google.com/maps/search/?api=1&query=$lat,$lng"
        } else if (lat != null && lng != null) {
            val encodedQuery = Uri.encode(query)
            primaryUri = "geo:$lat,$lng?q=$encodedQuery"
            webFallbackUri = "https://www.google.com/maps/search/?api=1&query=$encodedQuery&center=$lat,$lng"
        } else {
            val encodedQuery = Uri.encode("$query near me")
            primaryUri = "geo:0,0?q=$encodedQuery"
            webFallbackUri = "https://www.google.com/maps/search/?api=1&query=$encodedQuery"
        }

        // 1. Try Google Maps app directly
        try {
            val mapsIntent = Intent(Intent.ACTION_VIEW, Uri.parse(primaryUri)).apply {
                setPackage("com.google.android.apps.maps")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(mapsIntent)
            return true
        } catch (_: ActivityNotFoundException) {
        } catch (_: Exception) {
        }

        // 2. Try any installed maps app via generic geo: URI
        try {
            val genericGeo = if (lat != null && lng != null && navigate) {
                "geo:$lat,$lng?q=$lat,$lng"
            } else {
                primaryUri
            }
            val geoIntent = Intent(Intent.ACTION_VIEW, Uri.parse(genericGeo)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(geoIntent)
            return true
        } catch (_: Exception) {
        }

        // 3. Fallback to Google Maps web URL in default browser
        return try {
            val webIntent = Intent(Intent.ACTION_VIEW, Uri.parse(webFallbackUri)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(webIntent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
