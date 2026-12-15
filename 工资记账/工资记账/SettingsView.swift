//
//  SettingsView.swift
//  工资记账
//

import SwiftUI
import SwiftData
import CryptoKit

struct SettingsView: View {
    @EnvironmentObject private var store: LedgerStore
    @Query private var settingsList: [LedgerSettings]
    @Environment(\.modelContext) private var modelContext

    @State private var budgetText: String = ""
    @State private var newPasscode: String = ""
    @State private var confirmPasscode: String = ""
    @State private var notice: String?

    private var settings: LedgerSettings? { settingsList.first }

    var body: some View {
        List {
            Section("月预算") {
                HStack {
                    Text("金额")
                    TextField("0.00", text: $budgetText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                    Button("保存") { saveBudget() }
                }
                Text("设为 0 表示不启用预算。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("应用锁（4 位数字）") {
                SecureField("新密码", text: $newPasscode)
                    .keyboardType(.numberPad)
                SecureField("确认密码", text: $confirmPasscode)
                    .keyboardType(.numberPad)
                HStack {
                    Button("设置密码") { setPasscode() }
                    if settings?.passcodeHash != nil {
                        Button("清除密码", role: .destructive) { clearPasscode() }
                    }
                }
            }

            Section("数据导出") {
                Button("导出 CSV") { share(DataExporter.csv(store.allRecords()), filename: "工资记账_\(dateKey(Date())).csv") }
                Button("导出 JSON") { share(DataExporter.json(store.allRecords()), filename: "工资记账_\(dateKey(Date())).json") }
                Text("导出的是全部明细，时间按当前设备时区格式化。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let notice {
                Section { Text(notice).font(.footnote) }
            }
        }
        .navigationTitle("设置")
        .onAppear {
            if budgetText.isEmpty {
                budgetText = AmountUtils.format(settings?.monthlyBudgetCents ?? 0)
            }
        }
    }

    private func saveBudget() {
        guard let cents = AmountUtils.parseCents(budgetText) else {
            notice = "预算金额无效。"
            return
        }
        guard let settings else {
            notice = "设置尚未就绪，请稍后再试。"
            return
        }
        settings.monthlyBudgetCents = cents
        store.save()
        notice = "预算已保存。"
    }

    private func setPasscode() {
        guard let settings else {
            notice = "设置尚未就绪，请稍后再试。"
            return
        }
        guard newPasscode.count == 4, newPasscode.allSatisfy(\.isNumber), newPasscode == confirmPasscode else {
            notice = "两次输入需一致，且为 4 位数字。"
            return
        }
        let salt = UUID().uuidString
        settings.passcodeSalt = salt
        settings.passcodeHash = Passcode.hash(newPasscode, salt: salt)
        store.save()
        newPasscode = ""
        confirmPasscode = ""
        notice = "应用锁已开启。"
    }

    private func clearPasscode() {
        guard let settings else { return }
        settings.passcodeSalt = nil
        settings.passcodeHash = nil
        store.save()
        notice = "应用锁已清除。"
    }

    /// 借系统窗口把自己的文件写到临时目录再分享，避免依赖 UIActivityViewController 的 Data 类型限制。
    private func share(_ data: Data, filename: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? data.write(to: url)
        let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        vc.popoverPresentationController?.sourceView = UIView()
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .rootViewController?
            .present(vc, animated: true)
    }
}

// MARK: - 密码摘要

enum Passcode {
    /// SHA256 + 随机盐，避免明文存储。4 位密码强度有限，适合防“随手打开”，不适合防盗用设备。
    static func hash(_ passcode: String, salt: String) -> String {
        let input = Data((passcode + salt).utf8)
        let digest = SHA256.hash(data: input)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    static func verify(_ passcode: String, salt: String, hash: String) -> Bool {
        self.hash(passcode, salt: salt) == hash
    }
}

// MARK: - 导出

enum DataExporter {
    static func csv(_ records: [DayRecord]) -> Data {
        var lines = ["日期,类型,金额(元),分类,备注\n"]
        let amountF = NumberFormatter()
        amountF.numberStyle = .decimal
        amountF.minimumFractionDigits = 2
        amountF.maximumFractionDigits = 2
        amountF.locale = Locale(identifier: "en_US_POSIX")
        for r in records {
            let amount = NSDecimalNumber(decimal: Decimal(r.amountCents) / 100)
            let amountStr = amountF.string(from: amount) ?? "0.00"
            lines.append("\(dateKey(r.date)),\(r.kind.displayName),\(amountStr),\(escape(r.category)),\(escape(r.note))\n")
        }
        return Data(lines.joined().utf8)
    }

    static func json(_ records: [DayRecord]) -> Data {
        struct Item: Encodable {
            let date: String
            let kind: String
            let amountYuan: String
            let category: String
            let note: String
        }
        let items = records.map {
            Item(
                date: dateKey($0.date),
                kind: $0.kind.rawValue,
                amountYuan: AmountUtils.format($0.amountCents),
                category: $0.category,
                note: $0.note
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(items)) ?? Data("[]".utf8)
    }

    private static func escape(_ field: String) -> String {
        "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
