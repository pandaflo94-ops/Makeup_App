// swift-tools-version: 5.8

// This is a Swift Playgrounds app package. It opens in Xcode on a Mac
// and in the Swift Playgrounds app on an iPad or Mac.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Princess Vanity",
    platforms: [
        .iOS("16.0")
    ],
    products: [
        .iOSApplication(
            name: "Princess Vanity",
            targets: ["AppModule"],
            bundleIdentifier: "com.lexi.PrincessVanity",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .heart),
            accentColor: .presetColor(.pink),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight(.when(deviceFamilies: [.pad])),
                .landscapeLeft(.when(deviceFamilies: [.pad])),
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            capabilities: [
                .camera(purposeString: "The magic mirror uses the front camera so you can see your princess makeup on your face.")
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ]
)
