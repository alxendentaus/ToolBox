import SwiftUI

@main
struct ToolBoxApp: App {
    @StateObject private var countdownStore = CountdownStore()
    @StateObject private var fileStore = FileStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(countdownStore)
                .environmentObject(fileStore)
        }
    }
}
