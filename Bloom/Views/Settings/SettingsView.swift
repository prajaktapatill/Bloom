import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var prefsList: [UserPreferences]

    @State private var exportURL: URL?
    @State private var showShareSheet = false
    @State private var showImporter = false
    @State private var importStatus: ImportStatus?

    enum ImportStatus: Identifiable {
        case success(Int)
        case failure(String)
        var id: String {
            switch self {
            case .success(let n): return "ok-\(n)"
            case .failure(let m): return "err-\(m)"
            }
        }
    }

    private var prefs: UserPreferences {
        prefsList.first ?? {
            let p = UserPreferences(hasOnboarded: true)
            context.insert(p)
            try? context.save()
            return p
        }()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.title)
                            .foregroundStyle(Theme.primaryGradient)
                        TextField("Your name", text: bind(\UserPreferences.name))
                    }
                }

                Section("Weekly goal") {
                    Stepper("\(prefs.weeklyGoal) sessions / week",
                            value: bind(\UserPreferences.weeklyGoal), in: 1...7)
                }

                Section("Appearance") {
                    Picker("Theme", selection: bind(\UserPreferences.preferredTheme)) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                }

                Section("Reminders") {
                    Toggle("Daily reminder", isOn: bind(\UserPreferences.remindersEnabled))
                    if prefs.remindersEnabled {
                        DatePicker(
                            "Time",
                            selection: Binding(
                                get: {
                                    Calendar.current.date(from: DateComponents(
                                        hour: prefs.reminderHour, minute: prefs.reminderMinute)) ?? .now
                                },
                                set: { newDate in
                                    let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                                    prefs.reminderHour = comps.hour ?? 8
                                    prefs.reminderMinute = comps.minute ?? 0
                                    try? context.save()
                                }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                    }
                }

                Section("Health") {
                    Toggle("Sync with Apple Health", isOn: bind(\UserPreferences.healthKitEnabled))
                    Text("Workouts will be saved to Health app (optional).")
                        .font(.bloomCaption).foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        do {
                            exportURL = try BloomBackupService.writeToTempFile(context: context)
                            showShareSheet = true
                        } catch {
                            importStatus = .failure("Couldn't export: \(error.localizedDescription)")
                        }
                    } label: {
                        Label("Export data (back up)", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("Import data (restore)", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Manual backup")
                } footer: {
                    Text("Save a JSON file to Files / iCloud so your sessions, mood logs, and custom exercises survive any reinstall. Import to restore — already-existing sessions are skipped.")
                }

                Section {
                    if let date = AutoBackup.lastBackupDate {
                        HStack {
                            Label("Last auto-backup", systemImage: "checkmark.shield")
                                .foregroundStyle(Theme.sage)
                            Spacer()
                            Text(date.formatted(.relative(presentation: .named)))
                                .font(.bloomCaption).foregroundStyle(.secondary)
                        }
                        Button {
                            do {
                                let count = try AutoBackup.restore(into: context)
                                importStatus = .success(count)
                            } catch {
                                importStatus = .failure(error.localizedDescription)
                            }
                        } label: {
                            Label("Restore from auto-backup", systemImage: "arrow.uturn.backward")
                        }
                    } else {
                        Text("Auto-backup not yet created.")
                            .font(.bloomCaption).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Auto-backup")
                } footer: {
                    Text("A JSON snapshot is saved automatically every time you open the app. It lives inside the app and survives every Xcode reinstall.")
                }

                Section {
                    NavigationLink {
                        NotesMoodView()
                    } label: {
                        Label("Mood & Notes", systemImage: "heart.text.square")
                    }
                }

                Section("About") {
                    HStack { Text("Version"); Spacer(); Text("1.0").foregroundStyle(.secondary) }
                    Link(destination: URL(string: "https://anthropic.com")!) {
                        Label("Privacy", systemImage: "lock")
                    }
                }
            }
            .navigationTitle("More")
            .sheet(isPresented: $showShareSheet, onDismiss: { exportURL = nil }) {
                if let url = exportURL {
                    BloomShareSheet(items: [url])
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json, .data],
                allowsMultipleSelection: false
            ) { result in
                handleImportResult(result)
            }
            .alert(item: $importStatus) { status in
                switch status {
                case .success(let count):
                    return Alert(
                        title: Text("Restored ✓"),
                        message: Text("Imported \(count) new session\(count == 1 ? "" : "s"). Existing data was preserved."),
                        dismissButton: .default(Text("OK"))
                    )
                case .failure(let msg):
                    return Alert(
                        title: Text("Couldn't import"),
                        message: Text(msg),
                        dismissButton: .default(Text("OK"))
                    )
                }
            }
        }
    }

    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let needsRelease = url.startAccessingSecurityScopedResource()
            defer { if needsRelease { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let count = try BloomBackupService.importData(data, context: context)
                importStatus = .success(count)
            } catch {
                importStatus = .failure(error.localizedDescription)
            }
        case .failure(let err):
            importStatus = .failure(err.localizedDescription)
        }
    }

    private func bind<T>(_ keyPath: ReferenceWritableKeyPath<UserPreferences, T>) -> Binding<T> {
        Binding(
            get: { prefs[keyPath: keyPath] },
            set: { new in
                prefs[keyPath: keyPath] = new
                try? context.save()
            }
        )
    }
}

// MARK: - ShareSheet wrapper

struct BloomShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
