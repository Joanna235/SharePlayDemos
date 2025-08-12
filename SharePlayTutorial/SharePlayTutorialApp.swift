//
//  SharePlayTutorialApp.swift
//  SharePlayTutorial
//
//  Created by Joanna  Lin  on 2025-08-09.
//



import SwiftUI
import RealityKitContent

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: ContentViewModel())
        }
        .windowStyle(.volumetric) // visionOS
    }
}

