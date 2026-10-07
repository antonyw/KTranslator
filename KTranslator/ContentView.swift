//
//  ContentView.swift
//  KTranslator
//

import SwiftUI

struct ContentView: View {
    @ObservedObject private var langManager = LanguageManager.shared
    
    var body: some View {
        TranslationPanelView()
            .environment(\.locale, langManager.locale)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
