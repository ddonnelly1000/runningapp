import SwiftUI

struct ContentView: View {
    @EnvironmentObject var runSession: RunSession

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house.fill") }
            HistoryView()
                .tabItem { Label("History", systemImage: "list.bullet") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
        .fullScreenCover(isPresented: .constant(runSession.isRunActive)) {
            ActiveRunView()
        }
    }
}
