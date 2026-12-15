//
//  AppRootView.swift
//  工资记账
//

import SwiftUI
import SwiftData

/// 应用锁容器：未解锁时不展示任何账目内容。
struct AppRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsList: [LedgerSettings]
    @AppStorage("lastActiveAt") private var lastActiveAt: Double = 0

    @State private var store: LedgerStore?
    @State private var unlocked = false

    private var isLockEnabled: Bool {
        guard let s = settingsList.first else { return false }
        return s.passcodeHash != nil && s.passcodeSalt != nil
    }

    var body: some View {
        Group {
            if let store {
                if unlocked || !isLockEnabled {
                    MainTabView()
                        .environmentObject(store)
                } else {
                    LockView { unlocked = true }
                }
            } else {
                ProgressView()
            }
        }
        .task {
            // 只在首次进入时创建 Store 并保证设置记录存在，避免在 body 里产生副作用。
            if store == nil {
                store = LedgerStore(modelContext: modelContext)
            }
            ensureSettings()
            if !isLockEnabled {
                unlocked = true
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                lastActiveAt = Date().timeIntervalSince1970
                unlocked = false
            } else if newPhase == .active && isLockEnabled {
                let elapsed = Date().timeIntervalSince1970 - lastActiveAt
                if elapsed > 60 || lastActiveAt == 0 {
                    unlocked = false
                }
            }
        }
    }

    @Environment(\.scenePhase) private var scenePhase

    private func ensureSettings() {
        guard settingsList.isEmpty else { return }
        modelContext.insert(LedgerSettings())
        try? modelContext.save()
    }
}
