package com.ejemplo.tienda

import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import com.pagaconquickpay.checkout.PagarConQuickPay
import com.pagaconquickpay.checkout.QuickPayCheckout
import com.pagaconquickpay.checkout.SolicitudPago

class MainActivity : ComponentActivity() {
    private lateinit var texto: TextView

    private val pagar = registerForActivityResult(PagarConQuickPay()) { r ->
        texto.text = "resultado=${r.estado.valor} ref=${r.referencia} link=${r.linkId}"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        texto = TextView(this).apply { text = "sin resultado" }
        val caja = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER }
        caja.addView(texto)
        fun boton(titulo: String, alTocar: () -> Unit) = caja.addView(Button(this).apply {
            text = titulo; isAllCaps = false; setOnClickListener { texto.text = "esperando"; alTocar() }
        })
        boton("Pagar pagado") { pagar.launch(SolicitudPago(url = "https://localhost:8443/pagado", esquema = "quickpayprueba")) }
        boton("Pagar rechazado") { pagar.launch(SolicitudPago(url = "https://localhost:8443/rechazado", esquema = "quickpayprueba")) }
        boton("Pagar y cerrar sola") {
            pagar.launch(SolicitudPago(url = "https://localhost:8443/pagado", esquema = "quickpayprueba"))
            Handler(Looper.getMainLooper()).postDelayed({ QuickPayCheckout.cerrar() }, 40000)
        }
        setContentView(caja)
    }
}
