import SwiftUI

@main
struct JITTestClientApp: App {
    @StateObject private var model = TestModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .onOpenURL { url in
                    model.handle(url)
                }
        }
    }
}
