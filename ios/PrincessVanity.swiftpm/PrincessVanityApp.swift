import SwiftUI

@main
struct PrincessVanityApp: App {
    var body: some Scene {
        WindowGroup {
            VanityView()
                .preferredColorScheme(.light)
                .statusBarHidden()
        }
    }
}
