//
//  ContentView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import SwiftUI

struct ContentView: View {
    @Binding var pendingImportCode: String?

    var body: some View {
        HomeView(pendingImportCode: $pendingImportCode)
    }
}

#Preview {
    @Previewable @State var code: String? = nil
    ContentView(pendingImportCode: $code)
}

//#Preview {
//    ContentView()
//}
