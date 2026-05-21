import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @Query private var prefs: [UserPreferences]

    @State private var step: Int = 0
    @State private var name: String = ""
    @State private var goal: Int = 5

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.blush.opacity(0.4), Theme.lavender.opacity(0.4), Theme.peach.opacity(0.3)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 64))
                    .foregroundStyle(Theme.primaryGradient)

                if step == 0 { welcomeView }
                else if step == 1 { nameView }
                else { goalView }

                Spacer()

                PrimaryButton(title: step < 2 ? "Continue" : "Begin") {
                    next()
                }
                .padding(.horizontal)

                if step > 0 {
                    Button("Back") { step -= 1 }
                        .foregroundStyle(.secondary)
                        .font(.bloomCaption)
                }
            }
            .padding()
        }
    }

    @ViewBuilder var welcomeView: some View {
        VStack(spacing: 12) {
            Text("Welcome to P'sGym!").font(.bloomDisplay)
            Text("Your calm, feminine companion for lean strength and consistent habits.")
                .font(.bloomBody)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
        }
    }

    @ViewBuilder var nameView: some View {
        VStack(spacing: 12) {
            Text("What can we call you?").font(.bloomTitle)
            TextField("Your name", text: $name)
                .textFieldStyle(.roundedBorder)
                .font(.bloomBody)
                .padding(.horizontal)
        }
    }

    @ViewBuilder var goalView: some View {
        VStack(spacing: 14) {
            Text("Weekly gym goal").font(.bloomTitle)
            Text("How many days a week do you want to train?")
                .font(.bloomCaption)
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                ForEach(3...6, id: \.self) { n in
                    Button {
                        goal = n
                    } label: {
                        Text("\(n)")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .frame(width: 56, height: 56)
                            .background(
                                Circle().fill(goal == n ? Theme.lavenderDeep : Color(.tertiarySystemFill))
                            )
                            .foregroundStyle(goal == n ? .white : .primary)
                    }
                }
            }
        }
    }

    private func next() {
        if step < 2 {
            step += 1
        } else {
            let p = prefs.first ?? UserPreferences()
            if prefs.isEmpty { context.insert(p) }
            p.name = name
            p.weeklyGoal = goal
            p.hasOnboarded = true
            try? context.save()
        }
    }
}

#Preview {
    OnboardingView()
        .modelContainer(AppContainer.makeContainer(inMemory: true))
}
