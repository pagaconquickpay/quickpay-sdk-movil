Pod::Spec.new do |s|
  s.name             = 'quickpay_checkout'
  s.version          = '0.2.0'
  s.summary          = 'QuickPay Checkout: cobra dentro de tu app con ASWebAuthenticationSession.'
  s.description      = 'Abre la página de pago de QuickPay en la hoja segura del sistema. Nunca WebView.'
  s.homepage         = 'https://docs.pagaconquickpay.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'QuickPay' => 'soporte@pagaconquickpay.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'quickpay_checkout/Sources/quickpay_checkout/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'
  s.frameworks = 'AuthenticationServices'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
