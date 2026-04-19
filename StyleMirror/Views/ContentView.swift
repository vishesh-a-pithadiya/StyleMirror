import SwiftUI

struct ContentView: View {
    @StateObject private var storage = StorageService.shared
    @State private var selectedTab: AppTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "circle.fill", value: .home) {
                HomeView()
            }
            Tab("Saved", systemImage: "heart", value: .saved) {
                SavedView()
            }
            Tab("Settings", systemImage: "gearshape", value: .settings) {
                SettingsView()
            }
        }
        .tint(SM.Colors.text)
        .environmentObject(storage)
    }
}
