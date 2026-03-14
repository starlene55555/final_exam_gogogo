import SwiftUI

@main
struct demoApp: App {
    // 這裡呼叫我們在 GameView.swift 建立的入口視圖
    var body: some Scene {
        WindowGroup {
            MainEntryView()
        }
    }
}
