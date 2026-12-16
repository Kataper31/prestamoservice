package com.flores.prestamorapido_app

import android.Manifest.permission.*
import android.content.pm.PackageManager
import android.location.*
import android.os.*
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterFragmentActivity() {
    private val handler = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null
    private var listener: LocationListener? = null
    private val manager by lazy { getSystemService(LocationManager::class.java) }
    private val timeout = Runnable { finishQuery("No se obtuvo la dirección. Comprueba la señal y la conexión.") }
    private fun allowed(permission: String) = checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    private val permission = registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) {
        if (pending != null) locate()
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "rapido/ubicacion").setMethodCallHandler { call, result ->
            when {
                call.method != "direccion" -> result.notImplemented()
                pending != null -> result.error("ocupado", "Ya hay una consulta en curso.", null)
                else -> {
                    pending = result
                    if (allowed(ACCESS_COARSE_LOCATION)) locate()
                    else permission.launch(arrayOf(ACCESS_COARSE_LOCATION, ACCESS_FINE_LOCATION))
                }
            }
        }
    }

    private fun stopUpdates() {
        listener?.let { runCatching { manager.removeUpdates(it) } }
        listener = null
    }

    private fun finishQuery(message: String? = null, value: Map<String, Any>? = null) {
        handler.removeCallbacks(timeout)
        stopUpdates()
        val result = pending ?: return
        pending = null
        if (message != null) result.error("ubicacion", message, null) else result.success(value)
    }

    @Suppress("DEPRECATION")
    @android.annotation.SuppressLint("MissingPermission")
    private fun locate() {
        if (!allowed(ACCESS_COARSE_LOCATION)) return finishQuery("Permiso denegado. Puedes activarlo en Ajustes o escribir la dirección.")
        val request = pending ?: return
        handler.postDelayed(timeout, 25000)
        val callback = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (listener !== this || pending !== request) return
                if (SystemClock.elapsedRealtimeNanos() - location.elapsedRealtimeNanos > 30000000000L) return
                stopUpdates()
                Thread {
                    val address = runCatching {
                        Geocoder(this@MainActivity, Locale("es","PE"))
                            .getFromLocation(location.latitude, location.longitude, 1)
                            ?.firstOrNull()?.getAddressLine(0)
                    }.getOrNull()
                    handler.post {
                        if (pending === request) {
                            if (address.isNullOrBlank()) finishQuery("No se encontró una dirección. Escríbela manualmente.")
                            else finishQuery(value = mapOf("texto" to address, "metros" to location.accuracy.toDouble()))
                        }
                    }
                }.start()
            }
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
        }
        listener = callback
        val sources = mutableListOf(LocationManager.NETWORK_PROVIDER)
        if (allowed(ACCESS_FINE_LOCATION)) sources.add(LocationManager.GPS_PROVIDER)
        var started = false
        for (provider in sources) runCatching {
            if (manager.isProviderEnabled(provider)) {
                manager.requestLocationUpdates(provider, 1000L, 0f, callback, Looper.getMainLooper())
                started = true
            }
        }
        if (!started) finishQuery("Activa la ubicación del teléfono o escribe la dirección.")
    }

    override fun onStop() {
        if (listener != null) finishQuery("Consulta interrumpida. Vuelve a intentarlo.")
        super.onStop()
    }

    override fun onDestroy() {
        finishQuery("Consulta cancelada.")
        super.onDestroy()
    }
}
