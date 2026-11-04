//
//  OrbittrackerApp.swift
//  Orbittracker
//
//  Created by Lucas Lange on 04.11.26.
//

import Features
import GlobeRenderer
import SwiftUI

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
