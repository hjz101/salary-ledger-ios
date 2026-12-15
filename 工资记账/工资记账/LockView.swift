//
//  LockView.swift
//  工资记账
//

import SwiftUI
import SwiftData

struct LockView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsList: [LedgerSettings]
    @State private var passcode = ""
    @State private var error: String?
    let onUnlock: () -> Void

    private var settings: LedgerSettings? { settingsList.first }

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "lock.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.accent)
            Text("工资记账已锁定").font(.title2.bold())
            SecureField("4 位密码", text: $passcode)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .textFieldStyle(.roundedBorder)
                .frame(width: 180)
            if let error {
                Text(error).foregroundStyle(.red).font(.footnote)
            }
            Button("解锁") { unlock() }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private func unlock() {
        guard let s = settings,
              let salt = s.passcodeSalt,
              let hash = s.passcodeHash else {
            onUnlock()
            return
        }
        if Passcode.verify(passcode, salt: salt, hash: hash) {
            passcode = ""
            error = nil
            onUnlock()
        } else {
            error = "密码错误，请重试。"
            passcode = ""
        }
    }
}
