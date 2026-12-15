//  FastSalaryApp.swift
//  工资记账
//
//  Created by YG on 2026/12/15.
//

import SwiftUI
import SwiftData

@main
struct FastSalaryApp: App {
    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
        .modelContainer(
            for: [
                DayRecord.self,
                LedgerSettings.self
            ],
            isAutomaticSaveEnabled: true
        )
    }
}
