// swift-tools-version: 5.9
// En la raíz a propósito: Swift Package Manager solo instala un paquete remoto desde la raíz del
// repositorio. El código vive en ios/. Las versiones de iOS son las etiquetas sin prefijo (0.1.0);
// SPM ignora las demás (flutter-v…, android-v…, react-native-v…).
import PackageDescription

let package = Package(
    name: "QuickPayCheckout",
    platforms: [.iOS(.v13), .macOS(.v10_15)],
    products: [
        .library(name: "QuickPayCheckout", targets: ["QuickPayCheckout"]),
    ],
    targets: [
        .target(name: "QuickPayCheckout", path: "ios/Sources/QuickPayCheckout"),
        .testTarget(name: "QuickPayCheckoutTests", dependencies: ["QuickPayCheckout"], path: "ios/Tests/QuickPayCheckoutTests"),
    ]
)
