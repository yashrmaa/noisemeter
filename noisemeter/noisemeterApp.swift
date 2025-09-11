//
//  noisemeterApp.swift
//  noisemeter
//
//  Created by Yash on 9/11/25.
//

import SwiftUI

@main
struct noisemeterApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
