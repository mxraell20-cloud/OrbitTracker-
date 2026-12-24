//
//  OrbittrackerApp.swift
//  Orbittracker
//
//  Created by Lucas Lange on 04.11.26.
//

// Unsere eigenen Module aus dem Swift Package `OrbittrackerKit`.
// Features enthält die Bildschirme, GlobeRenderer den 3D-Globus.
import Features
import GlobeRenderer
import SwiftUI

/// Startpunkt der App.
///
/// - iOS ruft sie beim Öffnen der App als Erstes auf (`@main`).
/// - Öffnet ein Fenster und zeigt darin `MainScreen`.
///
/// Der eigentliche Code liegt im Package `OrbittrackerKit`. Diese Datei ist nur die Tür hinein.
@main
struct OrbittrackerApp: App {
    /// Beschreibt die Fenster der App. `WindowGroup` ist ein normales App-Fenster.
    var body: some Scene {
        WindowGroup {
            MainScreen()
        }
    }
}

// Vorschau in Xcode: zeigt Hauptbildschirm und Globus im Canvas neben dem Code.
#Preview {
   MainScreen()
    GlobeView()
    
}
