package com.pagaconquickpay.quickpay_checkout

import android.app.Activity
import android.content.Intent
import android.os.Handler
import android.os.Looper
import com.pagaconquickpay.checkout.QuickPayCheckoutActivity
import com.pagaconquickpay.checkout.QuickPayVuelta
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Puente Flutter ↔ [QuickPayCheckoutActivity]. Devuelve a Dart la URL de vuelta cruda (o null si
 * se cerró la hoja); la interpreta `ResultadoPago.desdeUrl` en Dart.
 */
class QuickPayCheckoutPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler,
    ActivityAware,
    PluginRegistry.ActivityResultListener {

    private var canal: MethodChannel? = null
    private var binding: ActivityPluginBinding? = null
    private var pendiente: MethodChannel.Result? = null
    private val principal = Handler(Looper.getMainLooper())
    private val oyentePropio: (String) -> Boolean = { entregarTardio(it) }

    override fun onAttachedToEngine(b: FlutterPlugin.FlutterPluginBinding) {
        canal = MethodChannel(b.binaryMessenger, CANAL).also { it.setMethodCallHandler(this) }
        QuickPayVuelta.oyente = oyentePropio
    }

    override fun onDetachedFromEngine(b: FlutterPlugin.FlutterPluginBinding) {
        canal?.setMethodCallHandler(null)
        canal = null
        // Solo si sigue siendo el nuestro: otro motor de Flutter pudo registrarse después.
        if (QuickPayVuelta.oyente === oyentePropio) QuickPayVuelta.oyente = null
    }

    override fun onMethodCall(llamada: MethodCall, r: MethodChannel.Result) {
        when (llamada.method) {
            "pagar" -> pagar(llamada, r)
            "cerrar" -> {
                QuickPayCheckoutActivity.cerrar()
                r.success(null)
            }
            "tomarPendiente" -> r.success(QuickPayVuelta.tomarPendiente())
            else -> r.notImplemented()
        }
    }

    private fun pagar(llamada: MethodCall, r: MethodChannel.Result) {
        val url = llamada.argument<String>("url")
        val esquema = llamada.argument<String>("esquema")
        if (url == null || !QuickPayVuelta.urlValida(url)) {
            r.error("argumento_invalido", "La url de pago debe ser https.", null)
            return
        }
        if (esquema == null || !QuickPayVuelta.esquemaValido(esquema)) {
            r.error("argumento_invalido", "Esquema inválido.", null)
            return
        }
        if (pendiente != null || QuickPayCheckoutActivity.enCurso()) {
            r.error("en_curso", "Ya hay un pago abierto.", null)
            return
        }
        val actividad = binding?.activity
        if (actividad == null) {
            r.error("sin_actividad", "El plugin no está unido a una actividad.", null)
            return
        }
        pendiente = r
        @Suppress("DEPRECATION")
        actividad.startActivityForResult(
            QuickPayCheckoutActivity.intentPagar(actividad, url, esquema),
            CODIGO,
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != CODIGO) return false
        val r = pendiente
        pendiente = null
        val url = if (resultCode == Activity.RESULT_OK) data?.dataString else null
        if (r == null) {
            // Nadie espera en Dart (la app se reinició mientras pagaban): resultado tardío.
            if (url != null) QuickPayVuelta.entregarTardio(url)
            return true
        }
        when (resultCode) {
            QuickPayCheckoutActivity.RESULTADO_SIN_NAVEGADOR ->
                r.error("sin_navegador", "No hay un navegador para abrir la página de pago.", null)
            else -> r.success(url)
        }
        return true
    }

    /**
     * Ofrece a Dart una vuelta sin dueño. Se guarda PRIMERO (para que `tomarPendiente` la vea aunque
     * Dart esté arrancando) y se borra solo si Dart confirma que la entregó al stream.
     */
    private fun entregarTardio(url: String): Boolean {
        val c = canal ?: return false
        QuickPayVuelta.guardar(url)
        principal.post {
            c.invokeMethod("resultadoTardio", url, object : MethodChannel.Result {
                override fun success(res: Any?) {
                    if (res == true) QuickPayVuelta.borrarSi(url)
                }
                override fun error(code: String, msg: String?, det: Any?) {}
                override fun notImplemented() {}
            })
        }
        return true
    }

    override fun onAttachedToActivity(b: ActivityPluginBinding) {
        binding = b
        b.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(b: ActivityPluginBinding) = onAttachedToActivity(b)

    override fun onDetachedFromActivity() {
        binding?.removeActivityResultListener(this)
        binding = null
    }

    companion object {
        private const val CANAL = "com.pagaconquickpay/checkout"
        private const val CODIGO = 0x5151
    }
}
