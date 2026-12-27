import MiagoKit
import SwiftData
import SwiftUI

enum AppTab: String, Hashable, CaseIterable, Sendable {
    case today
    case health
    case care
    case journey
}

struct RootView: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @State private var selectedTab: AppTab = .today

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Today", systemImage: "house.fill", value: AppTab.today) {
                Text(verbatim: "Today").miagoScreenBackground()
            }
            Tab("Health", systemImage: "heart.text.square.fill", value: AppTab.health) {
                Text(verbatim: "Health").miagoScreenBackground()
            }
            Tab("Care", systemImage: "checklist", value: AppTab.care) {
                Text(verbatim: "Care").miagoScreenBackground()
            }
            Tab("Journey", systemImage: "pawprint.fill", value: AppTab.journey) {
                Text(verbatim: "Journey").miagoScreenBackground()
            }
        }
    }
}
