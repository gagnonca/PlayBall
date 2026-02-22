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

    var body: some Scene {
        WindowGroup {
            ContentView(pendingImportCode: $pendingImportCode)
                .environment(\.teamTheme, .default)
                .onOpenURL { url in
                    // playball://import-team?code=XXXXXX
                    guard url.scheme == "playball",
                          url.host == "import-team",
                          let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                          let code = components.queryItems?.first(where: { $0.name == "code" })?.value
                    else { return }
                    pendingImportCode = code
                }
        }
    }
}
