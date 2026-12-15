package com.pagaconquickpay.checkout

import android.app.Activity
import android.content.Context
import android.content.Intent
import androidx.activity.result.contract.ActivityResultContract

/** Lo que necesita la hoja: la `url` del enlace (la creó TU servidor) y el esquema de tu app. */
data class SolicitudPago(val url: String, val esquema: String)

/**
 * Contrato para `registerForActivityResult`:
 *
 * ```
 * val pagar = registerForActivityResult(PagarConQuickPay()) { r -> mostrar(r) }
 * pagar.launch(SolicitudPago(url, "miapp"))
 * ```
 *
 * `launch` lanza IllegalArgumentException si la url no es https o el esquema no es válido.
 */
class PagarConQuickPay : ActivityResultContract<SolicitudPago, ResultadoPago>() {
    override fun createIntent(context: Context, input: SolicitudPago): Intent =
        QuickPayCheckoutActivity.intentPagar(context, input.url, input.esquema)

    override fun parseResult(resultCode: Int, intent: Intent?): ResultadoPago =
        QuickPayCheckout.interpretar(resultCode, intent)
}

/** Utilidades del SDK. */
object QuickPayCheckout {
    /** Cierra la hoja de pago si está abierta (el resultado será CANCELADO). */
    @JvmStatic
    fun cerrar(): Boolean = QuickPayCheckoutActivity.cerrar()

    /** `true` si hay una hoja de pago abierta. */
    @JvmStatic
    fun enCurso(): Boolean = QuickPayCheckoutActivity.enCurso()

    /**
     * Resultado que llegó cuando ya nadie lo esperaba (el sistema cerró la app mientras la
     * persona pagaba en el banco). Llámalo al arrancar. Toma y borra.
     */
    @JvmStatic
    fun resultadoPendiente(esquema: String): ResultadoPago? =
        QuickPayVuelta.tomarPendiente()?.let { ResultadoPago.desdeUrl(it, esquema) }

    /** Convierte el resultado de la actividad en [ResultadoPago]. */
    @JvmStatic
    fun interpretar(resultCode: Int, intent: Intent?): ResultadoPago {
        val esquema = intent?.getStringExtra(QuickPayCheckoutActivity.EXTRA_ESQUEMA) ?: ""
        return when (resultCode) {
            Activity.RESULT_OK -> ResultadoPago.desdeUrl(intent?.dataString, esquema)
            QuickPayCheckoutActivity.RESULTADO_SIN_NAVEGADOR ->
                ResultadoPago(EstadoPago.CANCELADO, error = "sin_navegador")
            else -> ResultadoPago.CANCELADO
        }
    }
}
