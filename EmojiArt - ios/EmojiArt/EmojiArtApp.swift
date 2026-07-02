//
//  EmojiArtApp.swift
//  EmojiArt
//
//  Created by Edidiong Ekong on 01/03/2023.
//

import SwiftUI

@main
struct EmojiArtApp: App {
    // L12 mark these as @StateObject since they are "sources of truth"
    // L14 remove @StateObject var document: EmojiArtDocument
    @StateObject var paletteStore = PaletteStore(named: "Default")
    
    var body: some Scene {
        // L14 changed from WindowGroup to DocumentGroup
        // L14 newDocument: argument is closure which creates a new, blank document
        // L14 second closure creates a View for a new scene for a given ViewModel
        // Lar (which is loaded up out of a file with ReferenceFileDocument protocol)
        // DocumentGroup(viewer:) read-only
        DocumentGroup(newDocument: { EmojiArtDocument() }) { config in
            EmojiArtDocumentView(document: config.document)
                .environmentObject(paletteStore)
        }
    }
}
