package com.pagaconquickpay.checkout.reactnative

import com.facebook.react.ReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.uimanager.ViewManager

class QuickPayCheckoutPackage : ReactPackage {
    override fun createNativeModules(contexto: ReactApplicationContext): List<NativeModule> =
        listOf(QuickPayCheckoutModule(contexto))

    override fun createViewManagers(contexto: ReactApplicationContext): List<ViewManager<*, *>> = emptyList()
}
