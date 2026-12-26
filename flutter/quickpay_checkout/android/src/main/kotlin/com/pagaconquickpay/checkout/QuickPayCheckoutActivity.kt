package com.pagaconquickpay.checkout

import android.app.Activity
import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.browser.customtabs.CustomTabsIntent
import java.lang.ref.WeakReference

/**
 * Actividad invisible que abre la página de pago en una Custom Tab y espera la vuelta.
 *
 * Vive en la MISMA tarea que la app (modo de lanzamiento estándar) y abre la Custom Tab encima.
 * Así, si la persona sale a la app del banco y vuelve (por recientes o por el ícono), encuentra
 * la hoja de pago donde la dejó. No usamos singleTask a propósito: las apps Flutter traen
 * `taskAffinity=""` en su actividad principal y con singleTask esta actividad caería en otra
 * tarea y el sistema devolvería «cancelado» al instante (falla conocida de otros SDK de login).
 *
 * Cómo termina:
 *  - Llega `<esquema>://quickpay?...` a [QuickPayRedirectActivity] → nos avisa con [recibir],
 *    cerramos la Custom Tab ([volverSobreLaHoja]) y devolvemos RESULT_OK con la URL.
 *  - La persona cierra la pestaña → al volver a primer plano sin URL → RESULT_CANCELED.
 *  - La app pide cerrar ([cerrarHoja]) → cerramos la pestaña → RESULT_CANCELED.
 *
 * Nunca WebView: la Custom Tab es el navegador del sistema y la app no puede leer su contenido.
 */
class QuickPayCheckoutActivity : Activity() {

    private var abierta = false
    private var url: String? = null
    private var esquema: String? = null
    private var vuelta: String? = null
    private var cerrando = false
    private var reanudada = false
    private var restaurada = false
    private var inicio = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        restaurada = savedInstanceState != null
        if (savedInstanceState != null) {
            abierta = savedInstanceState.getBoolean(K_ABIERTA)
            url = savedInstanceState.getString(K_URL)
            esquema = savedInstanceState.getString(K_ESQUEMA)
            vuelta = savedInstanceState.getString(K_VUELTA)
            inicio = savedInstanceState.getLong(K_INICIO)
        } else {
            inicio = System.currentTimeMillis()
            url = intent.getStringExtra(EXTRA_URL)
            esquema = intent.getStringExtra(EXTRA_ESQUEMA)
        }
        val u = url
        if (u == null || !QuickPayVuelta.urlValida(u)) {
            setResult(RESULT_CANCELED)
            finish()
            return
        }
        viva = WeakReference(this)
    }

    override fun onResume() {
        super.onResume()
        reanudada = true
        // Si el sistema cerró la app mientras la persona estaba en el banco, la vuelta quedó
        // guardada sin dueño: este flujo RESTAURADO la toma. Uno nuevo no, para no confundirla
        // con la de un pago anterior.
        val v = vuelta ?: if (abierta && restaurada) QuickPayVuelta.tomarPendienteDesde(inicio) else null
        when {
            v != null -> terminar(RESULT_OK, v)
            cerrando -> terminar(RESULT_CANCELED, null)
            !abierta -> abrirHoja()
            // Volvimos a primer plano sin URL de vuelta: la persona cerró la pestaña.
            else -> terminar(RESULT_CANCELED, null)
        }
    }

    override fun onPause() {
        reanudada = false
        super.onPause()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(K_ABIERTA, abierta)
        outState.putString(K_URL, url)
        outState.putString(K_ESQUEMA, esquema)
        outState.putString(K_VUELTA, vuelta)
        outState.putLong(K_INICIO, inicio)
    }

    override fun onDestroy() {
        if (viva?.get() === this) viva = null
        super.onDestroy()
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        // Ignorado a propósito: algunos navegadores abren la pestaña en otra tarea y devuelven
        // «cancelado» al instante. La decisión se toma en onResume.
    }

    private fun abrirHoja() {
        abierta = true
        val hoja = CustomTabsIntent.Builder()
            .setShowTitle(true)
            .setShareState(CustomTabsIntent.SHARE_STATE_OFF)
            .build()
        hoja.intent.data = Uri.parse(url)
        try {
            // Para resultado: así podemos cerrarla luego con finishActivity(RC_HOJA).
            @Suppress("DEPRECATION")
            startActivityForResult(hoja.intent, RC_HOJA)
        } catch (e: ActivityNotFoundException) {
            terminar(RESULTADO_SIN_NAVEGADOR, null)
        }
    }

    /** La URL de vuelta llegó a [QuickPayRedirectActivity]. */
    internal fun recibir(urlVuelta: String) {
        vuelta = urlVuelta
        // Respaldo: si la actividad se recrea antes de volver a primer plano (su estado ya se
        // guardó sin esta URL), la instancia restaurada la toma de aquí.
        QuickPayVuelta.guardar(urlVuelta)
        if (reanudada) {
            terminar(RESULT_OK, urlVuelta)
            return
        }
        finishActivity(RC_HOJA)
        traerAlFrente()
    }

    /** La app pidió cerrar la hoja (p. ej. su servidor ya vio el cobro confirmado). */
    internal fun cerrarHoja() {
        cerrando = true
        if (reanudada) {
            terminar(RESULT_CANCELED, null)
            return
        }
        finishActivity(RC_HOJA)
        volverSobreLaHoja(this)
    }

    /**
     * Quita la pestaña que quedó encima. `finishActivity` no basta: según la versión, Chrome recibe
     * nuestro intent en una actividad suya que abre la pestaña por su cuenta, y esa ya no es
     * «nuestra» para cerrarla (26-dic-2026: la vuelta llegaba y la página seguía en pantalla).
     * CLEAR_TOP cierra todo lo que esté encima de esta actividad en su tarea; [onResume] termina.
     */
    internal fun volverSobreLaHoja(desde: Activity) {
        if (isFinishing) return
        try {
            desde.startActivity(
                Intent(desde, QuickPayCheckoutActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            )
        } catch (_: RuntimeException) {
            // La persona cerrará la pestaña a mano; el resultado ya está guardado.
        }
    }

    /**
     * Si la vuelta llegó desde otra tarea (p. ej. el banco abrió la página en el navegador
     * normal), trae la tarea de la app al frente para que la persona no quede en el navegador.
     */
    private fun traerAlFrente() {
        val am = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return
        try {
            am.appTasks.firstOrNull { t ->
                val info = t.taskInfo ?: return@firstOrNull false // puede ser null desde el SDK 37
                val id = if (Build.VERSION.SDK_INT >= 29) info.taskId else @Suppress("DEPRECATION") info.id
                id == taskId
            }?.moveToFront()
        } catch (_: RuntimeException) {
            // Sin permiso o tarea ya cerrada: la persona volverá sola a la app.
        }
    }

    private fun terminar(codigo: Int, urlVuelta: String?) {
        if (isFinishing) return
        val datos = Intent()
        if (urlVuelta != null) {
            datos.data = Uri.parse(urlVuelta)
            QuickPayVuelta.borrarSi(urlVuelta)
        }
        datos.putExtra(EXTRA_ESQUEMA, esquema)
        setResult(codigo, datos)
        if (viva?.get() === this) viva = null
        finish()
    }

    companion object {
        const val EXTRA_URL = "com.pagaconquickpay.checkout.URL"
        const val EXTRA_ESQUEMA = "com.pagaconquickpay.checkout.ESQUEMA"

        /** Código de resultado cuando el teléfono no tiene un navegador que abra la página. */
        const val RESULTADO_SIN_NAVEGADOR = RESULT_FIRST_USER

        private const val RC_HOJA = 0x5150
        private const val K_ABIERTA = "abierta"
        private const val K_URL = "url"
        private const val K_ESQUEMA = "esquema"
        private const val K_VUELTA = "vuelta"
        private const val K_INICIO = "inicio"

        @Volatile
        private var viva: WeakReference<QuickPayCheckoutActivity>? = null

        /** El flujo de pago abierto en este proceso, si hay uno. */
        internal fun actual(): QuickPayCheckoutActivity? = viva?.get()?.takeUnless { it.isFinishing }

        /** `true` si hay una hoja de pago abierta en este proceso. */
        @JvmStatic
        fun enCurso(): Boolean = actual() != null

        /** Intent para `startActivityForResult`. Valida url y esquema. */
        @JvmStatic
        fun intentPagar(contexto: Context, url: String, esquema: String): Intent {
            require(QuickPayVuelta.urlValida(url)) { "La url de pago debe ser https." }
            require(QuickPayVuelta.esquemaValido(esquema)) {
                "El esquema va en minúsculas, empieza por letra y no puede ser http ni https."
            }
            return Intent(contexto, QuickPayCheckoutActivity::class.java)
                .putExtra(EXTRA_URL, url)
                .putExtra(EXTRA_ESQUEMA, esquema)
        }

        /** Cierra la hoja abierta, si hay una. El flujo termina como cancelado. */
        @JvmStatic
        fun cerrar(): Boolean {
            val a = actual() ?: return false
            a.runOnUiThread { a.cerrarHoja() }
            return true
        }
    }
}
