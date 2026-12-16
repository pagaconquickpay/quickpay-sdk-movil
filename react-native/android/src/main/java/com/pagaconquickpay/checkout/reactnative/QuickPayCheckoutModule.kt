package com.pagaconquickpay.checkout.reactnative

import android.app.Activity
import android.content.Intent
import com.facebook.react.bridge.ActivityEventListener
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReactContextBaseJavaModule
import com.facebook.react.bridge.ReactMethod
import com.facebook.react.modules.core.DeviceEventManagerModule
import com.pagaconquickpay.checkout.QuickPayCheckoutActivity
import com.pagaconquickpay.checkout.QuickPayVuelta

/**
 * Puente React Native ↔ [QuickPayCheckoutActivity] (la misma lógica del SDK de Android). Devuelve
 * a JS la URL de vuelta cruda (o null si se cerró la hoja); la interpreta `desdeUrl` en TS.
 */
class QuickPayCheckoutModule(private val contexto: ReactApplicationContext) :
    ReactContextBaseJavaModule(contexto), ActivityEventListener {

    private var pendiente: Promise? = null
    private var oyentes = 0
    private val oyentePropio: (String) -> Boolean = { entregarTardio(it) }

    init {
        contexto.addActivityEventListener(this)
        QuickPayVuelta.oyente = oyentePropio
    }

    override fun getName() = "QuickPayCheckout"

    /** [sesionPrivada] solo aplica en iOS; aquí se recibe para que la firma sea la misma. */
    @Suppress("UNUSED_PARAMETER")
    @ReactMethod
    fun pagar(url: String, esquema: String, sesionPrivada: Boolean, promesa: Promise) {
        if (!QuickPayVuelta.urlValida(url)) {
            promesa.reject("argumento_invalido", "La url de pago debe ser https.")
            return
        }
        if (!QuickPayVuelta.esquemaValido(esquema)) {
            promesa.reject("argumento_invalido", "Esquema inválido.")
            return
        }
        if (pendiente != null || QuickPayCheckoutActivity.enCurso()) {
            promesa.reject("en_curso", "Ya hay un pago abierto.")
            return
        }
        val actividad = contexto.currentActivity
        if (actividad == null) {
            promesa.reject("sin_actividad", "No hay una actividad en primer plano.")
            return
        }
        pendiente = promesa
        @Suppress("DEPRECATION")
        actividad.startActivityForResult(QuickPayCheckoutActivity.intentPagar(actividad, url, esquema), CODIGO)
    }

    @ReactMethod
    fun cerrar(promesa: Promise) {
        QuickPayCheckoutActivity.cerrar()
        promesa.resolve(null)
    }

    @ReactMethod
    fun tomarPendiente(promesa: Promise) = promesa.resolve(QuickPayVuelta.tomarPendiente())

    // Requeridos por NativeEventEmitter.
    @ReactMethod
    fun addListener(@Suppress("UNUSED_PARAMETER") evento: String) {
        oyentes++
    }

    @ReactMethod
    fun removeListeners(cuantos: Double) {
        oyentes = maxOf(0, oyentes - cuantos.toInt())
    }

    override fun onActivityResult(activity: Activity, requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != CODIGO) return
        val p = pendiente
        pendiente = null
        val url = if (resultCode == Activity.RESULT_OK) data?.dataString else null
        when {
            p == null -> if (url != null) QuickPayVuelta.entregarTardio(url)
            resultCode == QuickPayCheckoutActivity.RESULTADO_SIN_NAVEGADOR ->
                p.reject("sin_navegador", "No hay un navegador para abrir la página de pago.")
            else -> p.resolve(url)
        }
    }

    override fun onNewIntent(intent: Intent) {}

    private fun entregarTardio(url: String): Boolean {
        if (oyentes == 0 || !contexto.hasActiveReactInstance()) return false
        contexto.getJSModule(DeviceEventManagerModule.RCTDeviceEventEmitter::class.java)
            .emit("QuickPayResultadoTardio", url)
        return true
    }

    override fun invalidate() {
        if (QuickPayVuelta.oyente === oyentePropio) QuickPayVuelta.oyente = null
        contexto.removeActivityEventListener(this)
        super.invalidate()
    }

    companion object {
        private const val CODIGO = 0x5152
    }
}
