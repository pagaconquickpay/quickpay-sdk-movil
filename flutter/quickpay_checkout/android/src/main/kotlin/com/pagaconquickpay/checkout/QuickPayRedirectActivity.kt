package com.pagaconquickpay.checkout

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * Recibe `<esquema>://quickpay?...` cuando la página de pago termina. Su intent-filter lo arma el
 * manifiesto de la biblioteca con el marcador `quickpayEsquema` que pone la app (ver README).
 *
 * Es exportada (el navegador tiene que poder abrirla), así que CUALQUIER app del teléfono podría
 * mandarle una URL inventada. Por eso el resultado es solo para la interfaz: la confirmación del
 * cobro es el webhook o `GET /links/:id` desde el servidor del comercio.
 */
class QuickPayRedirectActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val url = intent?.dataString
        if (url != null && QuickPayVuelta.esVuelta(url)) {
            val flujo = QuickPayCheckoutActivity.actual()
            if (flujo != null) {
                flujo.recibir(url)
                // Desde aquí si estamos en la tarea de la app: Android deja quitar la pestaña a quien está arriba.
                flujo.volverSobreLaHoja(if (taskId == flujo.taskId) this else flujo)
            } else {
                // Nadie espera: el sistema cerró la app mientras la persona pagaba en el banco.
                QuickPayVuelta.entregarTardio(url)
                cerrarHojaHuerfana()
            }
        }
        finish()
    }

    /**
     * Tras la muerte del proceso la Custom Tab sigue encima de la actividad de pago (que aún no se
     * ha recreado). La lanzamos con CLEAR_TOP en la tarea de la app: cierra la pestaña y la
     * actividad restaurada toma la vuelta guardada. Si no hay flujo en esa tarea, la actividad
     * nueva se cierra sola (no trae url).
     */
    private fun cerrarHojaHuerfana() {
        try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return
            // La tarea de la app, no una que haya abierto el navegador solo para esta actividad.
            val tarea = am.appTasks.firstOrNull {
                val base = it.taskInfo?.baseActivity
                base != null && base.packageName == packageName && base.className != QuickPayRedirectActivity::class.java.name
            } ?: return
            tarea.startActivity(
                this,
                Intent(this, QuickPayCheckoutActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                null,
            )
        } catch (_: RuntimeException) {
            // La persona cerrará la pestaña a mano; la vuelta ya quedó guardada.
        }
    }
}
