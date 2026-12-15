//
//  Models.swift
//  工资记账
//

import Foundation
import SwiftData

// MARK: - 模型

/// 某一天的一笔收入或支出。
/// 金额统一以「整数分」存储，避免 Double 浮点误差。
@Model
final class DayRecord {
    /// 所属日期（只用到年月日，时间部分统一存 00:00:00）
    var date: Date
    /// 收入或支出
    var kindRaw: String
    /// 金额（单位：分）
    var amountCents: Int64
    /// 分类名，例如 工资/餐费/交通
    var category: String
    /// 备注
    var note: String
    /// 创建时间
    var createdAt: Date

    init(
        date: Date = .now,
        kind: RecordKind = .expense,
        amountCents: Int64 = 0,
        category: String = "",
        note: String = "",
        createdAt: Date = .now
    ) {
        self.date = DateUtils.startOfDay(date)
        self.kindRaw = kind.rawValue
        self.amountCents = amountCents
        self.category = category
        self.note = note
        self.createdAt = createdAt
    }

    @Transient var kind: RecordKind {
        get { RecordKind(rawValue: kindRaw) ?? .expense }
        set { kindRaw = newValue.rawValue }
    }
}

/// 全局设置：月预算 + 应用锁密码。
/// 密码不存明文，只存 SHA256 摘要 + 盐。
@Model
final class LedgerSettings {
    var monthlyBudgetCents: Int64
    var passcodeSalt: String?
    var passcodeHash: String?

    init(
        monthlyBudgetCents: Int64 = 0,
        passcodeSalt: String? = nil,
        passcodeHash: String? = nil
    ) {
        self.monthlyBudgetCents = monthlyBudgetCents
        self.passcodeSalt = passcodeSalt
        self.passcodeHash = passcodeHash
    }
}

// MARK: - 枚举

enum RecordKind: String, Codable, CaseIterable, Identifiable {
    case income = "income"
    case expense = "expense"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .income: return "收入"
        case .expense: return "支出"
        }
    }

    var symbol: String {
        switch self {
        case .income: return "arrow.up.circle.fill"
        case .expense: return "arrow.down.circle.fill"
        }
    }
}

// MARK: - 金额工具

enum DateUtils {
    static func startOfDay(_ date: Date) -> Date {
        var calendar = Calendar.current
        calendar.timeZone = .current
        return calendar.startOfDay(for: date)
    }

    static func monthStart(_ date: Date) -> Date {
        var calendar = Calendar.current
        calendar.timeZone = .current
        let comps = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: comps) ?? startOfDay(date)
    }

    static func nextMonth(_ date: Date) -> Date {
        var calendar = Calendar.current
        calendar.timeZone = .current
        return calendar.date(byAdding: .month, value: 1, to: monthStart(date)) ?? date
    }

    static func previousMonth(_ date: Date) -> Date {
        var calendar = Calendar.current
        calendar.timeZone = .current
        return calendar.date(byAdding: .month, value: -1, to: monthStart(date)) ?? date
    }

    static func days(in month: Date) -> Int {
        var calendar = Calendar.current
        calendar.timeZone = .current
        let range = calendar.range(of: .day, in: .month, for: month) ?? 1..<31
        return range.count
    }

    static func date(_ date: Date, addingDays days: Int) -> Date {
        var calendar = Calendar.current
        calendar.timeZone = .current
        return calendar.date(byAdding: .day, value: days, to: date) ?? date
    }
}

enum AmountUtils {
    /// "12.34" -> 1234（分）。非法输入返回 nil。
    static func parseCents(_ text: String) -> Int64? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let decimal = Decimal(string: trimmed, locale: Locale(identifier: "en_US_POSIX")),
              decimal >= 0 else { return nil }
        // 最多两位小数
        let scaled = decimal * 100
        guard scaled == scaled.rounded() else { return nil }
        let n = NSDecimalNumber(decimal: scaled).int64Value
        return n > 0 ? n : nil
    }

    /// 1234 -> "12.34"
    static func format(_ cents: Int64, sign: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale.current
        let value = NSDecimalNumber(decimal: Decimal(cents) / 100)
        let body = formatter.string(from: value) ?? "0.00"
        if sign {
            return cents >= 0 ? "+" + body : "-" + body
        }
        return body
    }
}

/// 把 Date 转成 "yyyy-MM-dd"（按当前时区），用于 CSV。
func dateKey(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = .current
    return formatter.string(from: date)
}
