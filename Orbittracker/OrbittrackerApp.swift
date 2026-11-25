//
//  OrbittrackerApp.swift
//  Orbittracker
//
//  Created by Lucas Lange on 04.11.26.
//

import Features
import GlobeRenderer
import SwiftUI

/// Startpunkt der App.
///
/// - iOS ruft sie beim Öffnen der App als Erstes auf (`@main`).
/// - Öffnet ein Fenster und zeigt darin `RootView`.
@main
struct OrbittrackerApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

#Preview {
   RootView()
    GlobeView()
    
}
