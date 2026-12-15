package com.pagaconquickpay.checkout

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class ResultadoPagoTest {

    /** Mismos casos que Flutter, iOS y React Native: ../../pruebas/vectores.json */
    @Test
    fun vectoresComunes() {
        val archivo = listOf("../pruebas/vectores.json", "../../pruebas/vectores.json")
            .map { File(it) }.first { it.exists() }
        val casos = JSONObject(archivo.readText()).getJSONArray("casos")
        assertTrue(casos.length() > 0)
        for (i in 0 until casos.length()) {
            val c = casos.getJSONObject(i)
            val nombre = c.getString("nombre")
            val url = if (c.isNull("url")) null else c.getString("url")
            val r = ResultadoPago.desdeUrl(url, c.getString("esquema"))
            assertEquals(nombre, c.getString("estado"), r.estado.valor)
            assertEquals(nombre, c.opt("referencia").takeUnless { it == JSONObject.NULL }, r.referencia)
            assertEquals(nombre, c.opt("linkId").takeUnless { it == JSONObject.NULL }, r.linkId)
        }
    }

    @Test
    fun validaUrl() {
        assertTrue(QuickPayVuelta.urlValida("https://pay.pagaconquickpay.com/l/lnk_1"))
        assertFalse(QuickPayVuelta.urlValida("http://pay.pagaconquickpay.com/l/lnk_1"))
        assertFalse(QuickPayVuelta.urlValida("javascript:alert(1)"))
        assertFalse(QuickPayVuelta.urlValida("https://"))
        assertFalse(QuickPayVuelta.urlValida("no es url"))
    }

    @Test
    fun validaEsquema() {
        assertTrue(QuickPayVuelta.esquemaValido("miapp"))
        assertTrue(QuickPayVuelta.esquemaValido("com.tienda-app"))
        for (e in listOf("MiApp", "http", "https", "1app", "mi app", "", "mi_app")) {
            assertFalse(e, QuickPayVuelta.esquemaValido(e))
        }
    }

    @Test
    fun esVuelta() {
        assertTrue(QuickPayVuelta.esVuelta("miapp://quickpay?estado=pagado"))
        assertFalse(QuickPayVuelta.esVuelta("miapp://pedido/123"))
    }

    @Test
    fun vueltaTardiaSinOyenteQuedaGuardadaUnaVez() {
        QuickPayVuelta.oyente = null
        QuickPayVuelta.entregarTardio("miapp://quickpay?estado=pagado")
        assertEquals("miapp://quickpay?estado=pagado", QuickPayVuelta.tomarPendiente())
        assertNull(QuickPayVuelta.tomarPendiente())
    }

    @Test
    fun vueltaTardiaConOyenteQueAceptaNoSeGuarda() {
        val recibidas = mutableListOf<String>()
        QuickPayVuelta.oyente = { recibidas.add(it); true }
        QuickPayVuelta.entregarTardio("miapp://quickpay?estado=vencido")
        QuickPayVuelta.oyente = null
        assertEquals(listOf("miapp://quickpay?estado=vencido"), recibidas)
        assertNull(QuickPayVuelta.tomarPendiente())
    }

    @Test
    fun vueltaTardiaConOyenteQueRechazaSeGuarda() {
        QuickPayVuelta.oyente = { false }
        QuickPayVuelta.entregarTardio("miapp://quickpay?estado=rechazado")
        QuickPayVuelta.oyente = null
        assertEquals("miapp://quickpay?estado=rechazado", QuickPayVuelta.tomarPendiente())
    }

    @Test
    fun unFlujoNoSeLlevaLaVueltaDeUnPagoAnterior() {
        QuickPayVuelta.oyente = null
        QuickPayVuelta.guardar("miapp://quickpay?estado=pagado&link_id=A", ahora = 1_000)
        assertNull(QuickPayVuelta.tomarPendienteDesde(2_000))
        assertEquals("miapp://quickpay?estado=pagado&link_id=A", QuickPayVuelta.tomarPendienteDesde(500))
    }

    @Test
    fun borrarSiSoloBorraLaMisma() {
        QuickPayVuelta.guardar("miapp://quickpay?estado=vencido")
        QuickPayVuelta.borrarSi("miapp://quickpay?estado=pagado")
        assertEquals("miapp://quickpay?estado=vencido", QuickPayVuelta.tomarPendiente())
        QuickPayVuelta.guardar("miapp://quickpay?estado=vencido")
        QuickPayVuelta.borrarSi("miapp://quickpay?estado=vencido")
        assertNull(QuickPayVuelta.tomarPendiente())
    }
}
