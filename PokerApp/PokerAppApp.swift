//
//  PokerAppApp.swift
//  PokerApp
//
//  Created by Yogesh Thambidurai on 9/30/25.
//

import SwiftUI

@main
struct PokerAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        #if os(macOS)
        .windowResizability(.automatic)
        .defaultSize(width: 1000, height: 700)
        .windowStyle(.titleBar)
        #endif
    }
}
