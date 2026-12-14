import SwiftUI

struct ContentView: View {
    @EnvironmentObject var countdownStore: CountdownStore
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            CountdownListView()
                .tabItem {
                    Label("倒计时", systemImage: "timer")
                }
                .tag(0)

            FileManagerView()
                .tabItem {
                    Label("文件", systemImage: "folder")
                }
                .tag(1)
        }
        .onAppear {
            countdownStore.requestNotificationPermission()
        }
    }
}
