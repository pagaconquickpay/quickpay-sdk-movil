package com.pagaconquickpay.checkout

import java.net.URI
import java.net.URISyntaxException
import java.net.URLDecoder

/** Cómo terminó la página de pago, según lo que ella misma informó al volver a la app. */
enum class EstadoPago(val valor: String) {
    /** La página dice que se cobró. Confírmalo en tu servidor antes de entregar. */
    PAGADO("pagado"),
    RECHAZADO("rechazado"),
    VENCIDO("vencido"),
    /** La persona cerró la hoja (o la app la cerró con [QuickPayCheckout.cerrar]). */
    CANCELADO("cancelado"),
    /** Estado fuera de la lista cerrada: consulta tu servidor. */
    DESCONOCIDO("desconocido"),
}

/**
 * Resultado del pago. Solo para la interfaz: la confirmación del cobro es el webhook o
 * `GET /switch/v1/links/:id` desde tu servidor.
 *
 * [error] trae un código (`sin_navegador`) cuando la hoja no se pudo abrir; en ese caso
 * [estado] es CANCELADO.
 */
data class ResultadoPago(
    val estado: EstadoPago,
    val referencia: String? = null,
    val linkId: String? = null,
    val error: String? = null,
) {
    companion object {
        /** Largo máximo aceptado para referencia y link_id; lo que pase se descarta. */
        const val LARGO_MAXIMO = 128

        @JvmField
        val CANCELADO = ResultadoPago(EstadoPago.CANCELADO)
        private val DESCONOCIDO = ResultadoPago(EstadoPago.DESCONOCIDO)

        private val estados = mapOf(
            "pagado" to EstadoPago.PAGADO,
            "rechazado" to EstadoPago.RECHAZADO,
            "vencido" to EstadoPago.VENCIDO,
            "cancelado" to EstadoPago.CANCELADO,
        )

        /**
         * Interpreta `<esquema>://quickpay?estado=…&referencia=…&link_id=…`. `null` = la hoja se
         * cerró sin volver (cancelado). Otro esquema u otro host, o un estado fuera de la lista
         * cerrada = DESCONOCIDO.
         */
        @JvmStatic
        fun desdeUrl(url: String?, esquema: String): ResultadoPago {
            if (url == null) return CANCELADO
            val uri = try {
                URI(url)
            } catch (e: URISyntaxException) {
                return DESCONOCIDO
            }
            if (!esquema.equals(uri.scheme, ignoreCase = true) ||
                !"quickpay".equals(uri.host, ignoreCase = true)
            ) {
                return DESCONOCIDO
            }
            val params = try {
                parametros(uri.rawQuery)
            } catch (e: IllegalArgumentException) {
                return DESCONOCIDO
            }
            return ResultadoPago(
                estado = estados[params["estado"]] ?: EstadoPago.DESCONOCIDO,
                referencia = limpio(params["referencia"]),
                linkId = limpio(params["link_id"]),
            )
        }

        /** Primer valor de cada parámetro, ya decodificado. */
        private fun parametros(query: String?): Map<String, String> {
            val r = LinkedHashMap<String, String>()
            if (query.isNullOrEmpty()) return r
            for (par in query.split('&')) {
                if (par.isEmpty()) continue
                val i = par.indexOf('=')
                val k = URLDecoder.decode(if (i < 0) par else par.substring(0, i), "UTF-8")
                val v = if (i < 0) "" else URLDecoder.decode(par.substring(i + 1), "UTF-8")
                if (!r.containsKey(k)) r[k] = v
            }
            return r
        }

        private fun limpio(v: String?): String? {
            val t = v?.trim() ?: return null
            if (t.isEmpty() || t.length > LARGO_MAXIMO) return null
            // Caracteres de control: nadie legítimo los manda y se verían raros en pantalla.
            if (t.any { it.code < 0x20 || it.code == 0x7f }) return null
            return t
        }
    }
}
