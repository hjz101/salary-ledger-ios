//
//  Store.swift
//  工资记账
//

import Foundation
import SwiftData
import SwiftUI

/// 账目查询与汇总的单一入口，避免把筛选逻辑散落在各个 View 里。
@MainActor
final class LedgerStore: ObservableObject {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: 基础查询

    func allRecords() -> [DayRecord] {
        let descriptor = FetchDescriptor<DayRecord>(
            sortBy: [SortDescriptor(\DayRecord.date, order: .reverse),
                     SortDescriptor(\DayRecord.createdAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func records(on day: Date) -> [DayRecord] {
        let start = DateUtils.startOfDay(day)
        let end = DateUtils.date(start, addingDays: 1)
        let predicate = #Predicate<DayRecord> { $0.date >= start && $0.date < end }
        let descriptor = FetchDescriptor<DayRecord>(
            predicate: predicate,
            sortBy: [SortDescriptor(\DayRecord.createdAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func records(in month: Date) -> [DayRecord] {
        let start = DateUtils.monthStart(month)
        let end = DateUtils.nextMonth(start)
        let predicate = #Predicate<DayRecord> { $0.date >= start && $0.date < end }
        let descriptor = FetchDescriptor<DayRecord>(
            predicate: predicate,
            sortBy: [SortDescriptor(\DayRecord.date, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    // MARK: 汇总

    struct Summary {
        var income: Int64 = 0
        var expense: Int64 = 0
        var net: Int64 { income - expense }
    }

    func summary(of records: [DayRecord]) -> Summary {
        var s = Summary()
        for r in records {
            switch r.kind {
            case .income: s.income += r.amountCents
            case .expense: s.expense += r.amountCents
            }
        }
        return s
    }

    func summary(on day: Date) -> Summary {
        summary(of: records(on: day))
    }

    func summary(in month: Date) -> Summary {
        summary(of: records(in: month))
    }

    // MARK: 每日序列（统计页用）

    struct DailyPoint: Identifiable {
        var id: String { dateKey(date) }
        let date: Date
        let income: Int64
        let expense: Int64
    }

    func dailySeries(in month: Date) -> [DailyPoint] {
        let records = records(in: month)
        let calendar = Calendar.current
        let count = DateUtils.days(in: month)
        let start = DateUtils.monthStart(month)
        var result: [DailyPoint] = []
        for offset in 0..<count {
            let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
            result.append(DailyPoint(date: day, income: 0, expense: 0))
        }
        var indexByKey: [String: Int] = [:]
        for (i, point) in result.enumerated() { indexByKey[point.id] = i }
        for r in records {
            guard let i = indexByKey[dateKey(r.date)] else { continue }
            switch r.kind {
            case .income: result[i].income += r.amountCents
            case .expense: result[i].expense += r.amountCents
            }
        }
        return result
    }

    // MARK: 分类汇总（统计页用）

    struct CategoryTotal: Identifiable {
        var id: String { category }
        let category: String
        let total: Int64
    }

    func expenseByCategory(in month: Date) -> [CategoryTotal] {
        var map: [String: Int64] = [:]
        for r in records(in: month) where r.kind == .expense {
            let key = r.category.isEmpty ? "未分类" : r.category
            map[key, default: 0] += r.amountCents
        }
        return map.map { CategoryTotal(category: $0.key, total: $0.value) }
            .sorted { $0.total > $1.total }
    }

    // MARK: 增删改

    func add(date: Date, kind: RecordKind, amountCents: Int64, category: String, note: String) {
        let record = DayRecord(
            date: date,
            kind: kind,
            amountCents: amountCents,
            category: category,
            note: note
        )
        modelContext.insert(record)
        save()
    }

    func delete(_ record: DayRecord) {
        modelContext.delete(record)
        save()
    }

    func update(_ record: DayRecord, date: Date, kind: RecordKind, amountCents: Int64, category: String, note: String) {
        record.date = DateUtils.startOfDay(date)
        record.kind = kind
        record.amountCents = amountCents
        record.category = category
        record.note = note
        save()
    }

    func save() {
        try? modelContext.save()
    }
}
