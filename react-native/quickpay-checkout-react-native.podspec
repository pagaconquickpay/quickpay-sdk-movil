require "json"
package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "quickpay-checkout-react-native"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = "https://docs.pagaconquickpay.com"
  s.license      = { :type => "MIT", :file => "LICENSE" }
  s.author       = "QuickPay"
  s.platforms    = { :ios => "13.0" }
  # React Native la enlaza desde node_modules y no usa `source`; apunta al mismo paquete del release.
  s.source       = { :http => "https://github.com/pagaconquickpay/quickpay-sdk-movil/releases/download/react-native-v#{s.version}/quickpay-checkout-react-native-#{s.version}.tgz" }
  s.source_files = "ios/**/*.{swift,m}"
  s.frameworks   = "AuthenticationServices"
  s.swift_version = "5.0"
  s.dependency "React-Core"
end
