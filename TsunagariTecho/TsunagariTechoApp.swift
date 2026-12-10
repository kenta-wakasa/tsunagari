import SwiftUI

@main
struct TsunagariTechoApp: App {
    @StateObject private var store = PeopleStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task { store.load() }
        }
    }
}
