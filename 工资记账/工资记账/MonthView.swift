//
//  MonthView.swift
//  工资记账
//

import SwiftUI
import SwiftData

struct MonthView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var month = DateUtils.monthStart(.now)
    @State private var editingRecord: DayRecord?

    private var summary: LedgerStore.Summary { store.summary(in: month) }

    private var monthFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月"
        f.locale = Locale(identifier: "zh_CN")
        f.timeZone = .current
        return f
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Button { month = DateUtils.previousMonth(month) } label: {
                        Image(systemName: "chevron.left")
                    }
                    Spacer()
                    Text(monthFormatter.string(from: month)).bold()
                    Spacer()
                    Button { month = DateUtils.nextMonth(month) } label: {
                        Image(systemName: "chevron.right")
                    }
                }
            }

            Section("本月汇总") {
                HStack {
                    StatTile(title: "收入", cents: summary.income, color: .green)
                    StatTile(title: "支出", cents: summary.expense, color: .red)
                    StatTile(title: "结余", cents: summary.net, color: .blue)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
            }

            Section("本月明细") {
                let records = store.records(in: month)
                if records.isEmpty {
                    Text("本月还没有记录。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(records) { record in
                        HStack {
                            Text(shortDate(record.date)).font(.caption).foregroundStyle(.secondary)
                            RecordRow(record: record)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { editingRecord = record }
                    }
                    .onDelete { indexSet in
                        for i in indexSet { store.delete(records[i]) }
                    }
                }
            }
        }
        .navigationTitle("月度账本")
        .sheet(item: $editingRecord) { record in
            RecordEditView(record: record) { date, kind, cents, category, note in
                store.update(record, date: date, kind: kind, amountCents: cents, category: category, note: note)
                month = DateUtils.monthStart(date)
            }
        }
    }

    private func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM/dd"
        f.timeZone = .current
        return f.string(from: date)
    }
}
