import SwiftUI
import UIKit

@main
struct ShiftPayApp: App {
    @StateObject private var appearance = AppearanceStore.shared
    @StateObject private var store = StoreManager.shared
    @StateObject private var data = ShiftStore.shared
    @StateObject private var toast = ToastCenter.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appearance)
                .environmentObject(store)
                .environmentObject(data)
                .environmentObject(toast)
                .tint(Theme.accent)
                .preferredColorScheme(appearance.colorScheme)
        }
    }
}
