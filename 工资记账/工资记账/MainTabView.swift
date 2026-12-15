//
//  MainTabView.swift
//  工资记账
//

import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack { TodayView() }
                .tabItem { Label("今天", systemImage: "calendar.day.timeline.left") }

            NavigationStack { MonthView() }
                .tabItem { Label("本月", systemImage: "calendar") }

            NavigationStack { StatsView() }
                .tabItem { Label("统计", systemImage: "chart.bar") }

            NavigationStack { SettingsView() }
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
    }
}
