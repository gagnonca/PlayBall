//
//  PlayBallApp.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/16/25.
//

import SwiftUI
import SwiftData

@main
struct PlayBallApp: App {
    @State private var pendingImportCode: String?
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView(pendingImportCode: $pendingImportCode)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    Coach.shared.retryPendingSyncs()
                    Coach.shared.syncAllSharedTeams()
                }
                .onOpenURL { url in
                    guard url.scheme == "playball" else { return }
                    switch url.host {
                    case "import-team":
                        // playball://import-team?code=XXXXXX
                        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                           let code = components.queryItems?.first(where: { $0.name == "code" })?.value {
                            pendingImportCode = code
                        }
                    case "toggle-clock":
                        // Sent by Live Activity play/pause button
                        NotificationCenter.default.post(name: .playBallToggleClock, object: nil)
                    default:
                        break
                    }
                }
        }
    }
}
