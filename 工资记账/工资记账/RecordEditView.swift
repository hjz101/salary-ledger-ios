//
//  RecordEditView.swift
//  工资记账
//

import SwiftUI
import SwiftData

struct RecordEditView: View {
    @Environment(\.dismiss) private var dismiss

    private let existing: DayRecord?
    @State private var date: Date
    @State private var kind: RecordKind
    @State private var amountText: String
    @State private var category: String
    @State private var note: String
    @State private var error: String?

    private let onSave: (Date, RecordKind, Int64, String, String) -> Void

    init(
        date: Date = .now,
        record: DayRecord? = nil,
        onSave: @escaping (Date, RecordKind, Int64, String, String) -> Void
    ) {
        self.existing = record
        self.onSave = onSave
        _date = State(initialValue: record?.date ?? DateUtils.startOfDay(date))
        _kind = State(initialValue: record?.kind ?? .expense)
        _amountText = State(initialValue: record.map { AmountUtils.format($0.amountCents) } ?? "")
        _category = State(initialValue: record?.category ?? "")
        _note = State(initialValue: record?.note ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("类型", selection: $kind) {
                        ForEach(RecordKind.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    HStack {
                        Text("金额")
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("可选") {
                    TextField("分类（如：工资 / 餐费）", text: $category)
                    TextField("备注", text: $note)
                }

                if let error {
                    Section { Text(error).foregroundStyle(.red).font(.footnote) }
                }
            }
            .navigationTitle(existing == nil ? "新增记录" : "编辑记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                }
            }
        }
    }

    private func save() {
        guard let cents = AmountUtils.parseCents(amountText) else {
            error = "金额需为正数，最多两位小数。"
            return
        }
        onSave(date, kind, cents, category.trimmingCharacters(in: .whitespaces), note)
        dismiss()
    }
}
