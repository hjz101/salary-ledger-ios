//
//  TodayView.swift
//  工资记账
//

import SwiftUI
import SwiftData

struct TodayView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var selectedDate = Date()
    @State private var showingAdd = false
    @State private var editingRecord: DayRecord?

    private var records: [DayRecord] { store.records(on: selectedDate) }
    private var summary: LedgerStore.Summary { store.summary(of: records) }

    var body: some View {
        List {
            Section {
                DatePicker("日期", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.compact)
            }

            Section("当天汇总") {
                HStack {
                    StatTile(title: "收入", cents: summary.income, color: .green)
                    StatTile(title: "支出", cents: summary.expense, color: .red)
                    StatTile(title: "结余", cents: summary.net, color: .blue)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
            }

            Section("明细") {
                if records.isEmpty {
                    Text("这天还没有记录，点右上角 + 添加。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(records) { record in
                        RecordRow(record: record)
                            .contentShape(Rectangle())
                            .onTapGesture { editingRecord = record }
                    }
                    .onDelete { indexSet in
                        for i in indexSet { store.delete(records[i]) }
                    }
                }
            }
        }
        .navigationTitle("工资记账")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingAdd = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAdd) {
            RecordEditView(date: selectedDate) { date, kind, cents, category, note in
                store.add(date: date, kind: kind, amountCents: cents, category: category, note: note)
                selectedDate = DateUtils.startOfDay(date)
            }
        }
        .sheet(item: $editingRecord) { record in
            RecordEditView(record: record) { date, kind, cents, category, note in
                store.update(record, date: date, kind: kind, amountCents: cents, category: category, note: note)
                selectedDate = DateUtils.startOfDay(date)
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let cents: Int64
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(AmountUtils.format(cents)).font(.system(.body, design: .rounded)).bold().foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }
}

struct RecordRow: View {
    let record: DayRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.kind.symbol)
                .foregroundStyle(record.kind == .income ? .green : .red)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(record.category.isEmpty ? "未分类" : record.category)
                if !record.note.isEmpty {
                    Text(record.note).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer()
            Text(AmountUtils.format(record.amountCents, sign: true))
                .font(.system(.body, design: .rounded).monospacedDigit())
                .foregroundStyle(record.kind == .income ? .green : .red)
        }
        .padding(.vertical, 2)
    }
}
