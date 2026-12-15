require "json"
package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "quickpay-checkout-react-native"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = "https://docs.pagaconquickpay.com"
  s.license      = { :type => "MIT", :file => "LICENSE" }
  s.author       = { "QuickPay" => "soporte@pagaconquickpay.com" }
  s.platforms    = { :ios => "13.0" }
  s.source       = { :path => "." }
  s.source_files = "ios/**/*.{swift,m}"
  s.frameworks   = "AuthenticationServices"
  s.swift_version = "5.0"
  s.dependency "React-Core"
end
