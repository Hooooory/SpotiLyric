import SwiftUI

@main
struct SpotiLyricApp: App {
    @StateObject private var model: AppModel

    init() {
        let model = AppModel()
        _model = StateObject(wrappedValue: model)
        Task { @MainActor in
            SpotLogger.info("App launched")
            MenuBarController.shared.configure(model: model)
            model.start()
        }
    }

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(model)
        }
    }
}
