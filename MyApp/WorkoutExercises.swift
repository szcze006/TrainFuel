import SwiftUI

// MARK: - EXERCISE MODELS

struct LoggedSet: Identifiable, Codable, Equatable {
    var id = UUID()
    var reps: Int
    // Always saved in kg. nil means no weight was entered.
    var weightKg: Double?
}

struct LoggedExercise: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var sets: [LoggedSet]

    // True when every set has the same reps and weight
    var setsAreTheSame: Bool {
        guard let first = sets.first else {
            return true
        }

        return sets.allSatisfy {
            $0.reps == first.reps && $0.weightKg == first.weightKg
        }
    }

    // For example: "3 × 8 at 60 kg" or "10 × 20 kg, 8 × 22.5 kg"
    func summary(unit: WeightUnit) -> String {
        guard let first = sets.first else {
            return "No sets"
        }

        if setsAreTheSame {
            let setsAndReps = "\(sets.count) × \(first.reps)"

            guard let weightKg = first.weightKg else {
                return setsAndReps
            }

            return "\(setsAndReps) at \(unit.text(fromKg: weightKg)) \(unit.rawValue)"
        }

        return sets.map { set in
            guard let weightKg = set.weightKg else {
                return "\(set.reps) reps"
            }

            return "\(set.reps) × \(unit.text(fromKg: weightKg)) \(unit.rawValue)"
        }
        .joined(separator: ", ")
    }

    // Newest first, without repeated names
    static func recent(
        from workouts: [WorkoutEntry],
        limit: Int = 6
    ) -> [LoggedExercise] {
        var usedNames: Set<String> = []
        var recentExercises: [LoggedExercise] = []

        for workout in workouts.sorted(by: { $0.date > $1.date }) {
            for exercise in workout.exercises {
                let isNewName = usedNames.insert(exercise.name.lowercased()).inserted

                if isNewName {
                    recentExercises.append(exercise)
                }

                if recentExercises.count == limit {
                    return recentExercises
                }
            }
        }

        return recentExercises
    }

    // Returns nil if the last time had different weights, or no weight
    static func lastWeightKg(
        for name: String,
        in workouts: [WorkoutEntry]
    ) -> Double? {
        let searchName = name.lowercased()

        for workout in workouts.sorted(by: { $0.date > $1.date }) {
            let sets = workout.exercises
                .filter { $0.name.lowercased() == searchName }
                .flatMap { $0.sets }

            if let firstSet = sets.first {
                let weightsMatch = sets.allSatisfy { $0.weightKg == firstSet.weightKg }
                return weightsMatch ? firstSet.weightKg : nil
            }
        }

        return nil
    }
}

enum ExerciseLimits {
    static let exercises = 20
    static let sets = 1...20
    static let reps = 1...100
    static let maxWeightKg = 500.0
}

// MARK: - FIRESTORE FORMAT

extension LoggedSet {

    var firestoreData: [String: Any] {
        var data: [String: Any] = [
            "id": id.uuidString,
            "reps": reps
        ]

        if let weightKg = weightKg {
            data["weightKg"] = weightKg
        }

        return data
    }

    init?(data: [String: Any]) {
        guard let reps = data["reps"] as? Int else {
            return nil
        }

        let savedID = (data["id"] as? String).flatMap { UUID(uuidString: $0) }

        self.init(
            id: savedID ?? UUID(),
            reps: reps,
            weightKg: data["weightKg"] as? Double
        )
    }
}

extension LoggedExercise {

    var firestoreData: [String: Any] {
        [
            "id": id.uuidString,
            "name": name,
            "sets": sets.map { $0.firestoreData }
        ]
    }

    init?(data: [String: Any]) {
        guard
            let name = data["name"] as? String,
            let setData = data["sets"] as? [[String: Any]]
        else {
            return nil
        }

        let savedID = (data["id"] as? String).flatMap { UUID(uuidString: $0) }
        let sets = setData.compactMap { LoggedSet(data: $0) }

        guard !sets.isEmpty else {
            return nil
        }

        self.init(id: savedID ?? UUID(), name: name, sets: sets)
    }
}

// MARK: - WEIGHT UNITS

enum WeightUnit: String {
    case kg
    case lb

    private static let poundsPerKg = 2.20462

    // Uses the decimal separator for the phone's region
    private static let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    init(measurementUnits: String) {
        self = measurementUnits == "Imperial" ? .lb : .kg
    }

    // How much the - and + buttons change the weight
    var step: Double {
        self == .kg ? 2.5 : 5
    }

    var limitText: String {
        self == .kg ? "500 kg" : "about 1,102 lb"
    }

    var maxValue: Double {
        fromKg(ExerciseLimits.maxWeightKg)
    }

    func fromKg(_ weightKg: Double) -> Double {
        self == .kg ? weightKg : weightKg * Self.poundsPerKg
    }

    func toKg(_ value: Double) -> Double {
        self == .kg ? value : value / Self.poundsPerKg
    }

    func text(fromKg weightKg: Double) -> String {
        text(for: fromKg(weightKg))
    }

    func text(for value: Double) -> String {
        Self.formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    func value(from text: String) -> Double? {
        Self.formatter.number(from: text)?.doubleValue
    }
}

// MARK: - SET DRAFT

// Holds what the user has entered until they tap Done.
struct SetDraft: Identifiable {
    var id: UUID
    var reps: Int
    var weightText: String

    private let savedWeightKg: Double?
    private let savedWeightText: String

    init(
        id: UUID = UUID(),
        reps: Int,
        weightKg: Double?,
        unit: WeightUnit
    ) {
        let text = weightKg.map { unit.text(fromKg: $0) } ?? ""

        self.id = id
        self.reps = reps
        self.weightText = text
        self.savedWeightKg = weightKg
        self.savedWeightText = text
    }

    func copy(id: UUID = UUID()) -> SetDraft {
        var copy = self
        copy.id = id
        return copy
    }

    // Returns nil if the reps or weight aren't valid
    func loggedSet(id: UUID, unit: WeightUnit) -> LoggedSet? {
        guard ExerciseLimits.reps.contains(reps) else {
            return nil
        }

        let text = weightText.trimmingCharacters(in: .whitespaces)

        if text.isEmpty {
            return LoggedSet(id: id, reps: reps, weightKg: nil)
        }

        // Keep the exact kg value if the weight wasn't changed
        if let savedWeightKg = savedWeightKg, text == savedWeightText {
            return LoggedSet(id: id, reps: reps, weightKg: savedWeightKg)
        }

        guard let value = unit.value(from: text) else {
            return nil
        }

        let weightKg = unit.toKg(value)

        // The small allowance is for rounding when converting from lb
        guard weightKg > 0, weightKg <= ExerciseLimits.maxWeightKg + 0.0001 else {
            return nil
        }

        return LoggedSet(id: id, reps: reps, weightKg: weightKg)
    }
}

// MARK: - EXERCISE FORM

// Opens the form for a new exercise when exercise is nil.
struct ExerciseFormItem: Identifiable {
    let id = UUID()
    let exercise: LoggedExercise?
}

struct ExerciseFormView: View {

    @Environment(\.dismiss) private var dismiss

    private let exercise: LoggedExercise?
    private let recentExercises: [LoggedExercise]
    private let unit: WeightUnit
    private let onSave: (LoggedExercise) -> Void

    @State private var name: String
    @State private var usesOneEntry: Bool
    @State private var setCount: Int
    @State private var quickEntry: SetDraft
    @State private var separateSets: [SetDraft]
    @State private var showOneEntryAlert = false

    init(
        exercise: LoggedExercise?,
        recentExercises: [LoggedExercise],
        unit: WeightUnit,
        onSave: @escaping (LoggedExercise) -> Void
    ) {
        self.exercise = exercise
        self.recentExercises = recentExercises
        self.unit = unit
        self.onSave = onSave

        let firstSet = exercise?.sets.first
        let hasOneEntry = exercise?.setsAreTheSame ?? true
        let savedSets = exercise?.sets ?? []

        _name = State(initialValue: exercise?.name ?? "")
        _usesOneEntry = State(initialValue: hasOneEntry)
        _setCount = State(initialValue: exercise?.sets.count ?? 3)
        _quickEntry = State(
            initialValue: SetDraft(
                reps: firstSet?.reps ?? 8,
                weightKg: firstSet?.weightKg,
                unit: unit
            )
        )
        _separateSets = State(
            initialValue: hasOneEntry ? [] : savedSets.map {
                SetDraft(id: $0.id, reps: $0.reps, weightKg: $0.weightKg, unit: unit)
            }
        )
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // nil when any set isn't valid
    private var validSets: [LoggedSet]? {

        let sets: [LoggedSet?]

        if usesOneEntry {
            // Saves one quick entry as separate sets
            sets = (0..<setCount).map { index in
                quickEntry.loggedSet(id: setID(at: index), unit: unit)
            }
        } else {
            sets = separateSets.map { $0.loggedSet(id: $0.id, unit: unit) }
        }

        let checkedSets = sets.compactMap { $0 }

        guard
            checkedSets.count == sets.count,
            ExerciseLimits.sets.contains(checkedSets.count)
        else {
            return nil
        }

        return checkedSets
    }

    var body: some View {

        NavigationStack {

            Form {

                // Only for new exercises, so a tap can't replace saved details
                if exercise == nil && !recentExercises.isEmpty {
                    recentSection
                }

                Section {
                    TextField("Exercise Name", text: $name)
                } footer: {
                    if trimmedName.isEmpty {
                        Text("Enter a name.")
                    }
                }

                if usesOneEntry {
                    quickEntrySection
                } else {
                    separateSetsSection
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle(exercise == nil ? "Add Exercise" : "Edit Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        save()
                    }
                    .disabled(trimmedName.isEmpty || validSets == nil)
                }
            }
            .alert("Use one entry for all sets?", isPresented: $showOneEntryAlert) {

                Button("Replace", role: .destructive) {
                    switchToOneEntry()
                }

                Button("Cancel", role: .cancel) { }

            } message: {
                Text("The first set's reps and weight will replace the others.")
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: Recent exercises

    private var recentSection: some View {

        Section("Recent") {

            ScrollView(.horizontal, showsIndicators: false) {

                HStack {

                    ForEach(recentExercises) { recentExercise in

                        Button(recentExercise.name) {
                            fillIn(from: recentExercise)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityHint("Fills in the details from last time")
                    }
                }
            }
        }
    }

    // MARK: Quick entry

    private var quickEntrySection: some View {

        Section {

            Stepper("Sets: \(setCount)", value: $setCount, in: ExerciseLimits.sets)

            Stepper("Reps: \(quickEntry.reps)", value: $quickEntry.reps, in: ExerciseLimits.reps)

            WeightEntryRow(text: $quickEntry.weightText, unit: unit)

            Button("Sets were different") {
                switchToSeparateSets()
            }

        } footer: {
            weightMessage
        }
    }

    // MARK: Separate sets

    private var separateSetsSection: some View {

        Section {

            ForEach(Array(separateSets.enumerated()), id: \.element.id) { index, set in

                let draft = binding(for: set)

                VStack(alignment: .leading, spacing: 10) {

                    Text("Set \(index + 1)")
                        .font(.headline)

                    Stepper("Reps: \(set.reps)", value: draft.reps, in: ExerciseLimits.reps)

                    WeightEntryRow(text: draft.weightText, unit: unit)
                }
                .deleteDisabled(separateSets.count == 1)
            }
            .onDelete { offsets in
                separateSets.remove(atOffsets: offsets)
            }

            Button("Add Set") {
                if let lastSet = separateSets.last {
                    separateSets.append(lastSet.copy())
                }
            }
            .disabled(separateSets.count >= ExerciseLimits.sets.upperBound)

            Button("Use one entry for all sets") {
                showOneEntryAlert = true
            }

        } header: {
            Text("Sets")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Swipe left on a set to delete it. You need 1 to 20 sets.")
                weightMessage
            }
        }
    }

    private var weightMessage: some View {
        Text("Leave the weight blank, or enter a number above 0, up to \(unit.limitText).")
            .foregroundStyle(validSets == nil ? Color.red : Color.secondary)
    }

    // Finds the set by ID, so deleting a set while typing is safe
    private func binding(for set: SetDraft) -> Binding<SetDraft> {
        Binding(
            get: {
                separateSets.first { $0.id == set.id } ?? set
            },
            set: { newValue in
                if let index = separateSets.firstIndex(where: { $0.id == set.id }) {
                    separateSets[index] = newValue
                }
            }
        )
    }

    // MARK: Actions

    // Keeps the saved IDs when editing an exercise
    private func setID(at index: Int) -> UUID {
        guard let sets = exercise?.sets, sets.indices.contains(index) else {
            return UUID()
        }

        return sets[index].id
    }

    private func fillIn(from recentExercise: LoggedExercise) {

        guard let firstSet = recentExercise.sets.first else {
            return
        }

        name = recentExercise.name
        usesOneEntry = recentExercise.setsAreTheSame
        setCount = recentExercise.sets.count
        quickEntry = SetDraft(
            reps: firstSet.reps,
            weightKg: firstSet.weightKg,
            unit: unit
        )

        // These get new IDs because they're new sets
        separateSets = usesOneEntry ? [] : recentExercise.sets.map {
            SetDraft(reps: $0.reps, weightKg: $0.weightKg, unit: unit)
        }
    }

    private func switchToSeparateSets() {
        separateSets = (0..<setCount).map { index in
            quickEntry.copy(id: setID(at: index))
        }
        usesOneEntry = false
    }

    private func switchToOneEntry() {

        guard let firstSet = separateSets.first else {
            return
        }

        quickEntry = firstSet.copy()
        setCount = separateSets.count
        usesOneEntry = true
    }

    private func save() {

        guard !trimmedName.isEmpty, let sets = validSets else {
            return
        }

        onSave(
            LoggedExercise(
                id: exercise?.id ?? UUID(),
                name: trimmedName,
                sets: sets
            )
        )

        dismiss()
    }
}

// MARK: - WEIGHT ENTRY

struct WeightEntryRow: View {

    @Binding var text: String
    let unit: WeightUnit

    var body: some View {

        HStack {

            Text("Weight")

            TextField("Optional", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .accessibilityLabel("Weight in \(unit.rawValue), optional")

            Text(unit.rawValue)
                .foregroundStyle(Color.secondary)

            Stepper(
                "Change weight",
                onIncrement: { changeWeight(by: unit.step) },
                onDecrement: { changeWeight(by: -unit.step) }
            )
            .labelsHidden()
        }
    }

    // Going down to 0 clears the weight
    private func changeWeight(by amount: Double) {
        let newValue = min((unit.value(from: text) ?? 0) + amount, unit.maxValue)
        text = newValue > 0 ? unit.text(for: newValue) : ""
    }
}
