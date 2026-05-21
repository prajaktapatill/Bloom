import SwiftUI
import SwiftData

@main
struct BloomApp: App {
    let container: ModelContainer

    init() {
        self.container = AppContainer.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
        }
    }
}

struct RootView: View {
    @Query private var prefs: [UserPreferences]
    @Environment(\.modelContext) private var context

    var body: some View {
        Group {
            if let p = prefs.first, p.hasOnboarded {
                MainTabView()
                    .preferredColorScheme(colorSchemeFromPref(p.preferredTheme))
            } else {
                OnboardingView()
            }
        }
        .tint(Theme.lavenderDeep)
    }

    private func colorSchemeFromPref(_ raw: String) -> ColorScheme? {
        switch raw {
        case "light": return .light
        case "dark":  return .dark
        default:       return nil
        }
    }
}

struct MainTabView: View {
    @State private var selection: Tab = .dashboard

    enum Tab { case dashboard, plans, library, history, settings }

    var body: some View {
        TabView(selection: $selection) {
            DashboardView()
                .tabItem { Label("Today", systemImage: "sparkles") }
                .tag(Tab.dashboard)

            WorkoutPlansView()
                .tabItem { Label("Plans", systemImage: "calendar") }
                .tag(Tab.plans)

            ExerciseLibraryView()
                .tabItem { Label("Library", systemImage: "books.vertical") }
                .tag(Tab.library)

            HistoryView()
                .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
                .tag(Tab.history)

            SettingsView()
                .tabItem { Label("More", systemImage: "person.crop.circle") }
                .tag(Tab.settings)
        }
        .tint(Theme.lavenderDeep)
    }
}
