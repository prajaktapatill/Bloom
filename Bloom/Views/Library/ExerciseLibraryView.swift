import SwiftUI
import SwiftData

struct ExerciseLibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]
    @State private var selectedGroup: ExerciseGroup = .lowerBody
    @State private var selectedCategory: ExerciseCategory? = nil
    @State private var search: String = ""
    @State private var showAdd: Bool = false
    @State private var favoritesOnly: Bool = false

    var visibleCategories: [ExerciseCategory] {
        ExerciseCategory.allCases.filter { $0.group == selectedGroup }
    }

    var filtered: [Exercise] {
        var list = allExercises
        list = list.filter { $0.category.group == selectedGroup }
        if let cat = selectedCategory { list = list.filter { $0.category == cat } }
        if favoritesOnly { list = list.filter(\.isFavorite) }
        if !search.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(search) }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                groupPicker
                categoryPicker
                List {
                    ForEach(filtered) { ex in
                        NavigationLink {
                            ExerciseDetailView(exercise: ex)
                        } label: {
                            ExerciseLibraryRow(
                                name: ex.name,
                                category: ex.category.rawValue,
                                isFavorite: ex.isFavorite,
                                isRecommended: ex.isRecommended,
                                onFavorite: { ex.isFavorite.toggle(); try? context.save() }
                            )
                        }
                    }
                    if filtered.isEmpty {
                        EmptyStateView(icon: "magnifyingglass",
                                       title: "No exercises",
                                       message: "Try a different filter or search.")
                            .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { favoritesOnly.toggle() } label: {
                        Image(systemName: favoritesOnly ? "heart.fill" : "heart")
                            .foregroundStyle(favoritesOnly ? Theme.blushDeep : .secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddCustomExerciseSheet()
            }
        }
    }

    var groupPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ExerciseGroup.allCases) { g in
                    Button {
                        selectedGroup = g
                        selectedCategory = nil
                    } label: {
                        Text(g.rawValue)
                            .font(.bloomHeadline)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(
                                Capsule().fill(selectedGroup == g ? Theme.lavenderDeep : Color(.tertiarySystemFill))
                            )
                            .foregroundStyle(selectedGroup == g ? .white : .primary)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 6)
        }
    }

    var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                Button {
                    selectedCategory = nil
                } label: {
                    Text("All")
                        .font(.bloomLabel)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(
                            Capsule().fill(selectedCategory == nil ? Theme.blushDeep.opacity(0.2) : Color(.tertiarySystemFill))
                        )
                        .foregroundStyle(selectedCategory == nil ? Theme.blushDeep : .secondary)
                }
                ForEach(visibleCategories) { c in
                    Button {
                        selectedCategory = (selectedCategory == c) ? nil : c
                    } label: {
                        Text(c.rawValue)
                            .font(.bloomLabel)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(
                                Capsule().fill(selectedCategory == c ? Theme.blushDeep.opacity(0.2) : Color(.tertiarySystemFill))
                            )
                            .foregroundStyle(selectedCategory == c ? Theme.blushDeep : .secondary)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 6)
        }
    }
}

struct ExerciseDetailView: View {
    @Bindable var exercise: Exercise
    @Environment(\.modelContext) private var context

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.lavenderDeep.opacity(0.15))
                            .frame(width: 64, height: 64)
                        Image(systemName: exercise.category.symbol)
                            .font(.title)
                            .foregroundStyle(Theme.lavenderDeep)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(exercise.name).font(.bloomTitle)
                        Pill(text: exercise.category.rawValue, color: Theme.lavenderDeep)
                        if exercise.isRecommended {
                            Pill(text: "★ Recommended for you", color: Theme.peach)
                        }
                    }
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader("Form tips")
                    Text(exercise.formTips.isEmpty ? "No form tips yet." : exercise.formTips)
                        .font(.bloomBody)
                        .foregroundStyle(exercise.formTips.isEmpty ? .secondary : .primary)
                }
                .bloomCard()

                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader("Default")
                    HStack {
                        Text("Sets"); Spacer()
                        Stepper("\(exercise.defaultSets)", value: $exercise.defaultSets, in: 1...6)
                    }
                    HStack {
                        Text("Reps"); Spacer()
                        Stepper("\(exercise.defaultReps)", value: $exercise.defaultReps, in: 0...50)
                    }
                }
                .bloomCard()

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader("Personal notes")
                    TextField("Notes…", text: $exercise.notes, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(10)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .bloomCard()
            }
            .padding()
        }
        .navigationTitle("Exercise")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: exercise.notes) { _, _ in try? context.save() }
        .onChange(of: exercise.defaultSets) { _, _ in try? context.save() }
        .onChange(of: exercise.defaultReps) { _, _ in try? context.save() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { exercise.isFavorite.toggle(); try? context.save() } label: {
                    Image(systemName: exercise.isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(exercise.isFavorite ? Theme.blushDeep : .secondary)
                }
            }
        }
    }
}

struct AddCustomExerciseSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var category: ExerciseCategory = .glutes
    @State private var tips: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Exercise name", text: $name)
                }
                Section("Category") {
                    Picker("Category", selection: $category) {
                        ForEach(ExerciseCategory.allCases) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }
                }
                Section("Form tips") {
                    TextField("Optional", text: $tips, axis: .vertical).lineLimit(3...6)
                }
            }
            .navigationTitle("Custom Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let ex = Exercise(name: name, category: category, formTips: tips, isCustom: true)
                        context.insert(ex)
                        try? context.save()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
