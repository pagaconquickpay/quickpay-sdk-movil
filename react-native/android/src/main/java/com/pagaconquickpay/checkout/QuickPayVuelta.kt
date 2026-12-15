package com.pagaconquickpay.checkout

import java.net.URI
import java.net.URISyntaxException

/**
 * Validaciones y la vuelta «sin dueño» (resultado tardío). JVM puro: se prueba sin Android.
 */
object QuickPayVuelta {
    private val esquemaRegex = Regex("^[a-z][a-z0-9+.\\-]*$")

    /** La url de pago tiene que ser https con host. */
    @JvmStatic
    fun urlValida(url: String): Boolean = try {
        val u = URI(url)
        u.scheme == "https" && !u.host.isNullOrEmpty()
    } catch (e: URISyntaxException) {
        false
    }

    /** Esquema de la app: minúsculas, empieza por letra, sin http/https. */
    @JvmStatic
    fun esquemaValido(esquema: String): Boolean =
        esquemaRegex.matches(esquema) && esquema != "http" && esquema != "https"

    /** `true` si [url] tiene la forma `<algo>://quickpay...`. */
    @JvmStatic
    fun esVuelta(url: String): Boolean = try {
        URI(url).host.equals("quickpay", ignoreCase = true)
    } catch (e: URISyntaxException) {
        false
    }

    private var pendiente: String? = null
    private var pendienteEn: Long = 0L

    /**
     * Quien quiera enterarse de un resultado tardío (el plugin de Flutter o React Native). Recibe
     * la URL y devuelve `true` si la entregó; si no, queda guardada para [tomarPendiente].
     */
    @Volatile
    var oyente: ((String) -> Boolean)? = null

    /** Guarda (o entrega al [oyente]) una vuelta que llegó sin flujo esperando. */
    @JvmStatic
    fun entregarTardio(url: String) {
        val o = oyente
        if (o != null && o(url)) return
        guardar(url)
    }

    /** Guarda la vuelta para [tomarPendiente] (una sola: la más reciente), con su hora. */
    @JvmStatic
    fun guardar(url: String, ahora: Long = System.currentTimeMillis()) {
        synchronized(this) {
            pendiente = url
            pendienteEn = ahora
        }
    }

    /** Borra la vuelta guardada solo si sigue siendo [url] (ya se entregó por otro camino). */
    @JvmStatic
    fun borrarSi(url: String) {
        synchronized(this) { if (pendiente == url) pendiente = null }
    }

    /** Toma y borra la vuelta guardada, si hay una. */
    @JvmStatic
    fun tomarPendiente(): String? = tomarPendienteDesde(0L)

    /**
     * Toma y borra la vuelta guardada solo si llegó en o después de [desde] (milisegundos): un
     * flujo de pago no debe llevarse la vuelta de un pago anterior.
     */
    @JvmStatic
    fun tomarPendienteDesde(desde: Long): String? = synchronized(this) {
        val p = pendiente
        if (p == null || pendienteEn < desde) return@synchronized null
        pendiente = null
        p
    }
}
