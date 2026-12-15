//
//  StatsView.swift
//  工资记账
//

import SwiftUI
import SwiftData

struct StatsView: View {
    @EnvironmentObject private var store: LedgerStore
    @Query private var settingsList: [LedgerSettings]
    @State private var month = DateUtils.monthStart(.now)

    private var budgetCents: Int64 { settingsList.first?.monthlyBudgetCents ?? 0 }
    private var summary: LedgerStore.Summary { store.summary(in: month) }
    private var points: [LedgerStore.DailyPoint] { store.dailySeries(in: month) }
    private var categories: [LedgerStore.CategoryTotal] { store.expenseByCategory(in: month) }

    private var monthFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月"
        f.locale = Locale(identifier: "zh_CN")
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

            Section("预算") {
                if budgetCents > 0 {
                    let used = min(1.0, Double(summary.expense) / Double(budgetCents))
                    ProgressView(value: used) {
                        HStack {
                            Text("已用 \(AmountUtils.format(summary.expense)) / \(AmountUtils.format(budgetCents))")
                            Spacer()
                            Text("\(Int(used * 100))%")
                        }
                        .font(.caption)
                    }
                    .tint(summary.expense > budgetCents ? .red : .accentColor)
                    if summary.expense > budgetCents {
                        Label("已超出月预算 \(AmountUtils.format(summary.expense - budgetCents))", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } else {
                    Text("还没设置月预算，去“设置”页添加。")
                        .foregroundStyle(.secondary)
                }
            }

            Section("每日收支") {
                DailyBarChart(points: points)
                    .frame(height: 180)
            }

            Section("支出分类") {
                if categories.isEmpty {
                    Text("本月还没有支出记录。").foregroundStyle(.secondary)
                } else {
                    ForEach(categories) { item in
                        HStack {
                            Text(item.category)
                            Spacer()
                            Text(AmountUtils.format(item.total))
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .navigationTitle("统计")
    }
}

/// 纯 SwiftUI 实现的每日收支柱状图，无第三方依赖。
struct DailyBarChart: View {
    let points: [LedgerStore.DailyPoint]

    var body: some View {
        GeometryReader { geo in
            let maxValue = max(1, points.flatMap { [abs($0.income), abs($0.expense)] }.max() ?? 1)
            let usableWidth = geo.size.width
            let barWidth = max(1.5, usableWidth / CGFloat(points.count) * 0.35)
            let step = usableWidth / CGFloat(max(points.count, 1))

            ZStack(alignment: .bottom) {
                ForEach(Array(points.enumerated()), id: \.element.id) { index, point in
                    let x = CGFloat(index) * step + step / 2
                    let incomeH = CGFloat(point.income) / CGFloat(maxValue) * (geo.size.height - 24)
                    let expenseH = CGFloat(point.expense) / CGFloat(maxValue) * (geo.size.height - 24)
                    HStack(spacing: 1) {
                        Rectangle()
                            .fill(Color.green.opacity(0.8))
                            .frame(width: barWidth, height: incomeH)
                        Rectangle()
                            .fill(Color.red.opacity(0.8))
                            .frame(width: barWidth, height: expenseH)
                    }
                    .position(x: x, y: geo.size.height - 12 - max(incomeH, expenseH) / 2)
                }
            }
        }
    }
}
