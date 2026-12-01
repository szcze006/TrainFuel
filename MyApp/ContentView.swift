// xcode: set sdk=iOS

import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Combine

// MARK: - COLORS

extension Color {
    static let trainBlue = Color(red: 0.08, green: 0.35, blue: 0.95)
    static let trainLightBlue = Color(red: 0.92, green: 0.96, blue: 1.0)
    static let trainBackground = Color(red: 0.97, green: 0.98, blue: 1.0)
}


// MARK: - MEAL MODEL


struct FoodEntry: Identifiable, Codable {
    let id: UUID
    let name: String
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    let date: Date

    init(
        id: UUID = UUID(),
        name: String,
        calories: Int,
        protein: Int,
        carbs: Int,
        fat: Int,
        date: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.date = date
    }
}



// MARK: - MEAL STORE

final class MealStore: ObservableObject {
    
    // Holds the last 30 days plus any older days opened in the calendar
    @Published var foods: [FoodEntry] = []

    // Stays nil until Firestore answers, which needs a connection
    @Published var totalMealCount: Int?

    @Published private var daysLoading: Set<Date> = []

    private let db = Firestore.firestore()
    private var recentMealsListener: ListenerRegistration?
    private var loadedDays: Set<Date> = []

    private let recentMealsStart = Calendar.current.date(
        byAdding: .day,
        value: -30,
        to: Calendar.current.startOfDay(for: Date())
    ) ?? .distantPast

    init() {
        listenForRecentMeals()
        loadTotalMealCount()
    }

    deinit {
        recentMealsListener?.remove()
    }

    private var mealsCollection: CollectionReference? {
        guard let uid = Auth.auth().currentUser?.uid else {
            return nil
        }

        return db.collection("users")
            .document(uid)
            .collection("meals")
    }

    func isLoadingMeals(on date: Date) -> Bool {
        daysLoading.contains(Calendar.current.startOfDay(for: date))
    }

    func meals(on date: Date) -> [FoodEntry] {
        foods.filter {
            Calendar.current.isDate($0.date, inSameDayAs: date)
        }
    }
    
    func totalCalories(on date: Date) -> Int {
        meals(on: date).reduce(0) { $0 + $1.calories }
    }
    
    func totalProtein(on date: Date) -> Int {
        meals(on: date).reduce(0) { $0 + $1.protein }
    }
    
    func totalCarbs(on date: Date) -> Int {
        meals(on: date).reduce(0) { $0 + $1.carbs }
    }
    
    func totalFat(on date: Date) -> Int {
        meals(on: date).reduce(0) { $0 + $1.fat }
    }
    
    
    // MARK: - Add Meal
    
    func addMeal(_ meal: FoodEntry) {
        
        // Immediately show the meal in the app
        foods.append(meal)
        
        // Make sure the user is logged in
        guard let uid = Auth.auth().currentUser?.uid else {
            print("No logged-in user.")
            return
        }

        totalMealCount? += 1

        // Data that will be stored in Firestore
        let mealData: [String: Any] = [
            "name": meal.name,
            "calories": meal.calories,
            "protein": meal.protein,
            "carbs": meal.carbs,
            "fat": meal.fat,
            "date": Timestamp(date: meal.date)
        ]
        
        // users → UID → meals → meal ID
        db.collection("users")
            .document(uid)
            .collection("meals")
            .document(meal.id.uuidString)
            .setData(mealData) { error in
                
                if let error = error {
                    print("Error saving meal: \(error.localizedDescription)")
                } else {
                    print("Meal successfully saved to Firestore.")
                }
            }
    }
    
    // Update the original document, preserving its ID and date.
    func updateSprint5Meal(_ meal: FoodEntry, completion: @escaping (Bool) -> Void) {
        guard let collection = mealsCollection else { completion(false); return }
        collection.document(meal.id.uuidString).updateData([
            "name": meal.name, "calories": meal.calories,
            "protein": meal.protein, "carbs": meal.carbs, "fat": meal.fat
        ]) { [weak self] error in
            DispatchQueue.main.async {
                if error == nil, let self, let index = self.foods.firstIndex(where: { $0.id == meal.id }) {
                    self.foods[index] = meal
                }
                completion(error == nil)
            }
        }
    }

    // MARK: - Delete Meal
    
    func deleteMeals(at offsets: IndexSet) {
        
        guard let uid = Auth.auth().currentUser?.uid else {
            return
        }
        
        for index in offsets {
            
            let meal = foods[index]
            
            db.collection("users")
                .document(uid)
                .collection("meals")
                .document(meal.id.uuidString)
                .delete { error in
                    
                    if let error = error {
                        print("Error deleting meal: \(error.localizedDescription)")
                    } else {
                        print("Meal deleted from Firestore.")
                    }
                }
        }
        
        foods.remove(atOffsets: offsets)
        totalMealCount? -= offsets.count
    }

    // MARK: - Load Meals


    // Shows saved meals straight away, then updates from the server
    private func listenForRecentMeals() {

        guard let mealsCollection = mealsCollection else {
            print("No logged-in user.")
            return
        }

        recentMealsListener = mealsCollection
            .whereField(
                "date",
                isGreaterThanOrEqualTo: Timestamp(date: recentMealsStart)
            )
            .addSnapshotListener { [weak self] snapshot, error in

                if let error = error {
                    print("Error loading meals: \(error.localizedDescription)")
                    return
                }

                guard let self = self, let documents = snapshot?.documents else {
                    return
                }

                let recentMeals = documents.compactMap { Self.meal(from: $0) }

                DispatchQueue.main.async {
                    // Keep older days already opened in the calendar
                    let olderMeals = self.foods.filter {
                        $0.date < self.recentMealsStart
                    }

                    self.foods = recentMeals + olderMeals
                }
            }
    }

    // Month data is loaded only on demand when the calendar opens.
    private var loadedMonths: Set<Date> = []
    func loadMonthMeals(for date: Date) {
        guard let interval = Calendar.current.dateInterval(of: .month, for: date),
              let collection = mealsCollection else { return }
        let month = interval.start
        guard !loadedMonths.contains(month) else { return }
        loadedMonths.insert(month)
        collection.whereField("date", isGreaterThanOrEqualTo: Timestamp(date: interval.start))
            .whereField("date", isLessThan: Timestamp(date: interval.end))
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                if error != nil {
                    DispatchQueue.main.async { self.loadedMonths.remove(month) }
                    return
                }
                let loaded = snapshot?.documents.compactMap { Self.meal(from: $0) } ?? []
                DispatchQueue.main.async {
                    let ids = Set(loaded.map(\.id))
                    self.foods.removeAll { ids.contains($0.id) }
                    self.foods.append(contentsOf: loaded)
                }
            }
    }

    // Fetches one day older than the last 30 days, for the calendar
    func loadMeals(on date: Date) {

        let dayStart = Calendar.current.startOfDay(for: date)

        guard
            dayStart < recentMealsStart,
            !loadedDays.contains(dayStart),
            !daysLoading.contains(dayStart),
            let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: dayStart),
            let mealsCollection = mealsCollection
        else {
            return
        }

        daysLoading.insert(dayStart)

        mealsCollection
            .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: dayStart))
            .whereField("date", isLessThan: Timestamp(date: dayEnd))
            .getDocuments { [weak self] snapshot, error in

                guard let self = self else {
                    return
                }

                if let error = error {
                    print("Error loading meals: \(error.localizedDescription)")
                }

                let dayMeals = snapshot?.documents.compactMap { Self.meal(from: $0) }

                DispatchQueue.main.async {
                    self.daysLoading.remove(dayStart)

                    guard let dayMeals = dayMeals else {
                        return
                    }

                    let existingIDs = Set(self.foods.map { $0.id })
                    self.foods += dayMeals.filter { !existingIDs.contains($0.id) }
                    self.loadedDays.insert(dayStart)
                }
            }
    }

    // Counts on the server so meals don't have to be downloaded
    private func loadTotalMealCount() {

        guard let mealsCollection = mealsCollection else {
            return
        }

        mealsCollection.count.getAggregation(source: .server) { [weak self] snapshot, error in

            if let error = error {
                print("Error counting meals: \(error.localizedDescription)")
                return
            }

            let count = snapshot?.count.intValue

            DispatchQueue.main.async {
                self?.totalMealCount = count
            }
        }
    }

    private static func meal(from document: QueryDocumentSnapshot) -> FoodEntry? {

        let data = document.data()

        guard
            let name = data["name"] as? String,
            let calories = data["calories"] as? Int,
            let protein = data["protein"] as? Int,
            let carbs = data["carbs"] as? Int,
            let fat = data["fat"] as? Int
        else {
            return nil
        }

        // Read the saved date from Firebase.
        let mealDate: Date

        if let timestamp = data["date"] as? Timestamp {
            mealDate = timestamp.dateValue()
        } else {
            // Don't count older records with missing dates as today's meals.
            mealDate = .distantPast
        }

        return FoodEntry(
            id: UUID(uuidString: document.documentID) ?? UUID(),
            name: name,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            date: mealDate
        )
    }
}
// MARK: - WORKOUT MODEL
struct WorkoutEntry: Identifiable, Codable {
    var id = UUID()
    let name: String
    let type: String
    let duration: Int
    let date: Date
    var exercises: [LoggedExercise] = []

    // For example: "2 exercises · 5 sets"
    var exerciseSummary: String? {
        guard !exercises.isEmpty else {
            return nil
        }

        let setCount = exercises.reduce(0) { $0 + $1.sets.count }
        let exerciseText = exercises.count == 1 ? "exercise" : "exercises"
        let setText = setCount == 1 ? "set" : "sets"

        return "\(exercises.count) \(exerciseText) · \(setCount) \(setText)"
    }
}

// MARK: - WORKOUT STORE

final class WorkoutStore: ObservableObject {

    private static let pageSize = 50

    // Holds the newest workouts plus any older ones loaded for the calendar or Progress
    @Published var workouts: [WorkoutEntry] = []
    @Published private(set) var hasMoreWorkouts = false
    @Published private(set) var isLoadingMoreWorkouts = false

    // Used by the Weekly Trends card
    @Published private(set) var hasLoadedWorkouts = false
    @Published private(set) var historyLoadFailed = false
    @Published private var historyStart: Date?
    private var isLoadingHistory = false

    @Published private var daysLoading: Set<Date> = []

    private let db = Firestore.firestore()
    private var recentWorkoutsListener: ListenerRegistration?
    private var workoutLimit = WorkoutStore.pageSize
    private var oldestListedDate: Date?
    private var loadedDays: Set<Date> = []

    init() {
        listenForRecentWorkouts()
    }

    deinit {
        recentWorkoutsListener?.remove()
    }

    private var workoutsCollection: CollectionReference? {
        guard let uid = Auth.auth().currentUser?.uid else {
            return nil
        }

        return db.collection("users")
            .document(uid)
            .collection("workouts")
    }

    func isLoadingWorkouts(on date: Date) -> Bool {
        daysLoading.contains(Calendar.current.startOfDay(for: date))
    }

    // MARK: - Add Workout

    func addWorkout(
        name: String,
        type: String,
        duration: Int,
        date: Date = Date(),
        exercises: [LoggedExercise] = []
    ) {

        guard let uid = Auth.auth().currentUser?.uid else {
            print("No logged-in user.")
            return
        }

        let workout = WorkoutEntry(
            name: name,
            type: type,
            duration: duration,
            date: date,
            exercises: exercises
        )

        // Show immediately in the app
        workouts.append(workout)

        var workoutData: [String: Any] = [
            "name": workout.name,
            "type": workout.type,
            "duration": workout.duration,
            "date": FirebaseFirestore.Timestamp(date: workout.date)
        ]

        if !workout.exercises.isEmpty {
            workoutData["exercises"] = workout.exercises.map { $0.firestoreData }
        }

        db.collection("users")
            .document(uid)
            .collection("workouts")
            .document(workout.id.uuidString)
            .setData(workoutData) { error in

                if let error = error {
                    print(
                        "Error saving workout: \(error.localizedDescription)"
                    )
                } else {
                    print("Workout successfully saved to Firestore.")
                }
            }
    }

    // MARK: - Update Workout

    func updateWorkout(_ workout: WorkoutEntry) {

        guard let workoutsCollection = workoutsCollection else {
            print("No logged-in user.")
            return
        }

        // Show immediately in the app
        if let index = workouts.firstIndex(where: { $0.id == workout.id }) {
            workouts[index] = workout
        }

        var workoutData: [String: Any] = [
            "name": workout.name,
            "type": workout.type,
            "duration": workout.duration,
            "date": FirebaseFirestore.Timestamp(date: workout.date)
        ]

        // Remove the field when there are no exercises
        if workout.exercises.isEmpty {
            workoutData["exercises"] = FieldValue.delete()
        } else {
            workoutData["exercises"] = workout.exercises.map { $0.firestoreData }
        }

        workoutsCollection
            .document(workout.id.uuidString)
            .updateData(workoutData) { error in

                if let error = error {
                    print(
                        "Error updating workout: \(error.localizedDescription)"
                    )
                } else {
                    print("Workout updated in Firestore.")
                }
            }
    }

    // MARK: - Delete Workout

    // Uses the ID because screens sort and filter the list differently
    func deleteWorkout(id: UUID) {

        guard let workoutsCollection = workoutsCollection else {
            print("No logged-in user.")
            return
        }

        workouts.removeAll { $0.id == id }

        workoutsCollection
            .document(id.uuidString)
            .delete { error in

                if let error = error {
                    print(
                        "Error deleting workout: \(error.localizedDescription)"
                    )
                } else {
                    print("Workout deleted from Firestore.")
                }
            }
    }

    // MARK: - Load Workouts

    // Shows saved workouts straight away, then updates from the server
    private func listenForRecentWorkouts() {

        guard let workoutsCollection = workoutsCollection else {
            print("No logged-in user.")
            return
        }

        recentWorkoutsListener?.remove()

        recentWorkoutsListener = workoutsCollection
            .order(by: "date", descending: true)
            .limit(to: workoutLimit)
            .addSnapshotListener { [weak self] snapshot, error in

                guard let self = self else {
                    return
                }

                if let error = error {
                    print(
                        "Error loading workouts: \(error.localizedDescription)"
                    )
                }

                guard let documents = snapshot?.documents else {
                    DispatchQueue.main.async {
                        self.isLoadingMoreWorkouts = false

                        if !self.hasLoadedWorkouts {
                            self.historyLoadFailed = true
                        }
                    }
                    return
                }

                let recentWorkouts = documents.compactMap {
                    Self.workout(from: $0)
                }
                let recentIDs = Set(recentWorkouts.map { $0.id })
                let oldestRecentDate = recentWorkouts.last?.date
                let isFullPage = documents.count == self.workoutLimit

                DispatchQueue.main.async {
                    // Keep older workouts already loaded
                    let olderWorkouts = self.workouts.filter {
                        !recentIDs.contains($0.id) &&
                        $0.date < oldestRecentDate ?? .distantPast
                    }

                    self.workouts = recentWorkouts + olderWorkouts
                    self.oldestListedDate = oldestRecentDate
                    self.hasMoreWorkouts = isFullPage
                    self.isLoadingMoreWorkouts = false

                    if !self.hasLoadedWorkouts {
                        self.hasLoadedWorkouts = true
                        self.historyLoadFailed = false
                    }
                }
            }
    }

    func loadMoreWorkouts() {

        guard hasMoreWorkouts, !isLoadingMoreWorkouts else {
            return
        }

        isLoadingMoreWorkouts = true
        workoutLimit += Self.pageSize
        listenForRecentWorkouts()
    }

    // Fetches one day older than the listed workouts, for the calendar
    func loadWorkouts(on date: Date) {

        let dayStart = Calendar.current.startOfDay(for: date)

        guard
            hasMoreWorkouts,
            let oldestListedDate = oldestListedDate,
            dayStart < oldestListedDate,
            !loadedDays.contains(dayStart),
            !daysLoading.contains(dayStart),
            let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: dayStart),
            let workoutsCollection = workoutsCollection
        else {
            return
        }

        daysLoading.insert(dayStart)

        workoutsCollection
            .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: dayStart))
            .whereField("date", isLessThan: Timestamp(date: dayEnd))
            .getDocuments { [weak self] snapshot, error in

                guard let self = self else {
                    return
                }

                if let error = error {
                    print(
                        "Error loading workouts: \(error.localizedDescription)"
                    )
                }

                let dayWorkouts = snapshot?.documents.compactMap {
                    Self.workout(from: $0)
                }

                DispatchQueue.main.async {
                    self.daysLoading.remove(dayStart)

                    guard let dayWorkouts = dayWorkouts else {
                        return
                    }

                    let existingIDs = Set(self.workouts.map { $0.id })
                    self.workouts += dayWorkouts.filter {
                        !existingIDs.contains($0.id)
                    }
                    self.loadedDays.insert(dayStart)
                }
            }
    }

    // True when every workout from this date onwards has been loaded
    func hasHistory(since start: Date) -> Bool {

        guard hasLoadedWorkouts else {
            return false
        }

        if !hasMoreWorkouts {
            return true
        }

        if let oldestListedDate = oldestListedDate, oldestListedDate < start {
            return true
        }

        if let historyStart = historyStart, historyStart <= start {
            return true
        }

        return false
    }

    // Loads the workouts between this date and the oldest listed one
    func loadHistory(since start: Date) {

        guard !isLoadingHistory, !hasHistory(since: start) else {
            return
        }

        guard hasLoadedWorkouts else {

            // The first load failed, so try it again
            if historyLoadFailed {
                historyLoadFailed = false
                listenForRecentWorkouts()
            }
            return
        }

        guard let workoutsCollection = workoutsCollection else {
            historyLoadFailed = true
            return
        }

        isLoadingHistory = true
        historyLoadFailed = false

        // Ask the server because the copy on the phone may be incomplete
        workoutsCollection
            .whereField("date", isGreaterThanOrEqualTo: Timestamp(date: start))
            .whereField("date", isLessThanOrEqualTo: Timestamp(date: oldestListedDate ?? Date()))
            .getDocuments(source: .server) { [weak self] snapshot, error in

                guard let self = self else {
                    return
                }

                if let error = error {
                    print(
                        "Error loading workout history: \(error.localizedDescription)"
                    )
                }

                let olderWorkouts = snapshot?.documents.compactMap {
                    Self.workout(from: $0)
                }

                DispatchQueue.main.async {
                    self.isLoadingHistory = false

                    guard let olderWorkouts = olderWorkouts else {
                        self.historyLoadFailed = true
                        return
                    }

                    let existingIDs = Set(self.workouts.map { $0.id })
                    self.workouts += olderWorkouts.filter {
                        !existingIDs.contains($0.id)
                    }
                    self.historyStart = start
                }
            }
    }

    private static func workout(
        from document: QueryDocumentSnapshot
    ) -> WorkoutEntry? {

        let data = document.data()

        guard
            let name = data["name"] as? String,
            let type = data["type"] as? String,
            let duration = data["duration"] as? Int,
            let timestamp =
                data["date"]
                as? FirebaseFirestore.Timestamp
        else {
            return nil
        }

        // Older workouts don't have this field
        let exerciseData = data["exercises"] as? [[String: Any]] ?? []

        return WorkoutEntry(
            id: UUID(
                uuidString: document.documentID
            ) ?? UUID(),
            name: name,
            type: type,
            duration: duration,
            date: timestamp.dateValue(),
            exercises: exerciseData.compactMap { LoggedExercise(data: $0) }
        )
    }
}


// MARK: - TRAINING NOTE STORE


final class NoteStore: ObservableObject {

    // Keyed by "yyyy-MM-dd", one note per day
    @Published var notes: [String: String] = [:]
    @Published private var noteKeysLoading: Set<String> = []

    private let db = Firestore.firestore()
    private var pendingSaves: [String: DispatchWorkItem] = [:]
    private var loadedNoteKeys: Set<String> = []

    init() {
        // Old single note shared by every day; no longer used
        UserDefaults.standard.removeObject(forKey: "sprint3.calendar.notes")
    }

    static func dateKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    func note(for day: Date) -> String {
        notes[Self.dateKey(day)] ?? ""
    }

    func isLoadingNote(for day: Date) -> Bool {
        noteKeysLoading.contains(Self.dateKey(day))
    }

    // MARK: - Save Note

    func saveNote(_ text: String, for day: Date) {

        let key = Self.dateKey(day)

        // Show immediately in the app
        notes[key] = text.isEmpty ? nil : text

        // Wait until typing pauses before writing to Firestore
        pendingSaves[key]?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.writeNote(text, key: key)
        }
        pendingSaves[key] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private func writeNote(_ text: String, key: String) {

        pendingSaves[key] = nil

        guard let uid = Auth.auth().currentUser?.uid else {
            print("No logged-in user.")
            return
        }

        let document = db.collection("users")
            .document(uid)
            .collection("trainingNotes")
            .document(key)

        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            document.delete { error in
                if let error = error {
                    print("Error deleting note: \(error.localizedDescription)")
                }
            }
        } else {
            document.setData([
                "text": text,
                "updatedAt": FirebaseFirestore.Timestamp(date: Date())
            ]) { error in
                if let error = error {
                    print("Error saving note: \(error.localizedDescription)")
                } else {
                    print("Note successfully saved to Firestore.")
                }
            }
        }
    }

    // MARK: - Load Notes

    // Notes are only shown in the calendar, so fetch the selected day
    func loadNote(for day: Date) {

        let key = Self.dateKey(day)

        guard
            !loadedNoteKeys.contains(key),
            !noteKeysLoading.contains(key),
            let uid = Auth.auth().currentUser?.uid
        else {
            return
        }

        noteKeysLoading.insert(key)

        db.collection("users")
            .document(uid)
            .collection("trainingNotes")
            .document(key)
            .getDocument { [weak self] document, error in

                if let error = error {
                    print(
                        "Error loading note: \(error.localizedDescription)"
                    )
                }

                let didLoad = error == nil
                let text = document?.data()?["text"] as? String

                DispatchQueue.main.async {
                    guard let self = self else {
                        return
                    }

                    self.noteKeysLoading.remove(key)

                    if didLoad {
                        self.loadedNoteKeys.insert(key)
                    }

                    // Keep anything typed before the load finished
                    if self.notes[key] == nil {
                        self.notes[key] = text
                    }
                }
            }
    }
}

// MARK: - DAILY LOG MODEL


// Fields stay nil until the user records them for that day
struct DailyLog {
    static let defaultSoreness = 2
    static let defaultSleepHours = 8

    var waterML: Int?
    var soreness: Int?
    var sleepHours: Int?

    init(data: [String: Any] = [:]) {
        waterML = data["waterML"] as? Int
        soreness = data["soreness"] as? Int
        sleepHours = data["sleepHours"] as? Int
    }
}


// MARK: - DAILY LOG STORE


final class DailyLogStore: ObservableObject {

    // Keyed by "yyyy-MM-dd", one log per day
    @Published private(set) var logs: [String: DailyLog] = [:]
    @Published private(set) var hasLoadedToday = false

    @Published private var keysLoading: Set<String> = []

    private let db = Firestore.firestore()
    private var todayListener: ListenerRegistration?
    private var todayKey = ""
    private var loadedKeys: Set<String> = []
    private var pendingFields: [String: [String: Any]] = [:]
    private var pendingSaves: [String: DispatchWorkItem] = [:]

    init() {
        // Old values stored on the device; no longer used
        for key in [
            "sprint3.water.date",
            "sprint3.water.ml",
            "sprint3.water.goal",
            "sprint3.soreness",
            "sprint3.sleep"
        ] {
            UserDefaults.standard.removeObject(forKey: key)
        }

        refreshToday()
    }

    deinit {
        todayListener?.remove()
    }

    private func logReference(for key: String) -> DocumentReference? {
        guard let uid = Auth.auth().currentUser?.uid else {
            return nil
        }

        return db.collection("users")
            .document(uid)
            .collection("dailyLogs")
            .document(key)
    }

    var todayLog: DailyLog {
        log(for: Date())
    }

    func log(for day: Date) -> DailyLog {
        logs[NoteStore.dateKey(day)] ?? DailyLog()
    }

    func isLoadingLog(for day: Date) -> Bool {
        keysLoading.contains(NoteStore.dateKey(day))
    }

    // MARK: - Update Today

    func addWater(_ amount: Int) {
        let waterML = max(0, (todayLog.waterML ?? 0) + amount)
        updateToday(field: "waterML", value: waterML) { $0.waterML = waterML }
    }

    func setSoreness(_ soreness: Int) {
        updateToday(field: "soreness", value: soreness) { $0.soreness = soreness }
    }

    func setSleepHours(_ hours: Int) {
        updateToday(field: "sleepHours", value: hours) { $0.sleepHours = hours }
    }

    private func updateToday(
        field: String,
        value: Int,
        change: (inout DailyLog) -> Void
    ) {

        refreshToday()

        // Saving before the load finishes could replace the stored value
        guard hasLoadedToday else {
            return
        }

        let key = todayKey

        // Show immediately in the app
        var log = logs[key] ?? DailyLog()
        change(&log)
        logs[key] = log

        pendingFields[key, default: [:]][field] = value

        // Wait until tapping pauses before writing to Firestore
        pendingSaves[key]?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.writePendingFields(key: key)
        }
        pendingSaves[key] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    // Called when the app leaves the screen, so a recent tap isn't lost
    func savePendingChanges() {
        for key in Array(pendingSaves.keys) {
            writePendingFields(key: key)
        }
    }

    private func writePendingFields(key: String) {

        pendingSaves[key]?.cancel()
        pendingSaves[key] = nil

        guard
            var data = pendingFields.removeValue(forKey: key),
            let document = logReference(for: key)
        else {
            return
        }

        data["updatedAt"] = FirebaseFirestore.Timestamp(date: Date())

        document.setData(data, merge: true) { error in
            if let error = error {
                print("Error saving daily log: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Load Logs

    // Also moves to the new day's log if the app stayed open past midnight
    func refreshToday() {

        let key = NoteStore.dateKey(Date())

        guard key != todayKey, let document = logReference(for: key) else {
            return
        }

        if !todayKey.isEmpty {
            loadedKeys.insert(todayKey)
        }

        todayListener?.remove()
        todayKey = key
        hasLoadedToday = false

        todayListener = document.addSnapshotListener { [weak self] snapshot, error in

            if let error = error {
                print("Error loading daily log: \(error.localizedDescription)")
            }

            let log = snapshot.map { DailyLog(data: $0.data() ?? [:]) }

            DispatchQueue.main.async {
                guard let self = self else {
                    return
                }

                self.hasLoadedToday = true

                // Keep changes still waiting to be saved
                if let log = log, self.pendingSaves[key] == nil {
                    self.logs[key] = log
                }
            }
        }
    }

    // Fetches a past day for the calendar
    func loadLog(for day: Date) {

        let key = NoteStore.dateKey(day)

        guard
            key < todayKey,
            !loadedKeys.contains(key),
            !keysLoading.contains(key),
            let document = logReference(for: key)
        else {
            return
        }

        keysLoading.insert(key)

        document.getDocument { [weak self] snapshot, error in

            if let error = error {
                print("Error loading daily log: \(error.localizedDescription)")
            }

            let log = snapshot.map { DailyLog(data: $0.data() ?? [:]) }
            let didLoad = error == nil

            DispatchQueue.main.async {
                guard let self = self else {
                    return
                }

                self.keysLoading.remove(key)

                if didLoad {
                    self.logs[key] = log
                    self.loadedKeys.insert(key)
                }
            }
        }
    }
}


// MARK: - FITNESS PROFILE


struct FitnessProfile: Codable {
    var sport: String = ""
    var goal: String = ""
    var trainingDays: Int = 4
    var calorieGoal: Int = 2500
    var proteinGoal: Int = 180
    var carbsGoal: Int = 300
    var fatGoal: Int = 80

    // Personal details for TFUEL-54
    // Zero means the user has not entered this measurement.
    var age: Int = 0
    var heightCm: Double = 0
    var weightKg: Double = 0
    var activityLevel: String = "Moderately Active"
    var metabolicEquationSex: String = "Prefer not to say"
    var measurementUnits: String = "Metric"
    var waterGoal: Int = 2500

    var isComplete: Bool {
        !sport.isEmpty && !goal.isEmpty
    }

    var hasValidPersonalDetails: Bool {
        (18...100).contains(age) &&
        (100...250).contains(heightCm) &&
        (30...350).contains(weightKg)
    }
}

struct NutritionTargets {
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
}

enum NutritionCalculator {

    static func calculate(
        profile: FitnessProfile
    ) -> NutritionTargets? {

        guard profile.hasValidPersonalDetails else {
            return nil
        }

        let weight = profile.weightKg
        let height = profile.heightCm
        let age = Double(profile.age)

        // Mifflin–St Jeor equation.
        let sexAdjustment: Double

        switch profile.metabolicEquationSex {
        case "Male":
            sexAdjustment = 5
        case "Female":
            sexAdjustment = -161
        default:
            // Neutral midpoint when the user prefers not to say.
            sexAdjustment = -78
        }

        let bmr =
            (10 * weight) +
            (6.25 * height) -
            (5 * age) +
            sexAdjustment

        let activityMultiplier: Double

        switch profile.activityLevel {
        case "Sedentary":
            activityMultiplier = 1.2
        case "Lightly Active":
            activityMultiplier = 1.375
        case "Moderately Active":
            activityMultiplier = 1.55
        case "Very Active":
            activityMultiplier = 1.725
        case "Extra Active":
            activityMultiplier = 1.9
        default:
            activityMultiplier = 1.55
        }

        let maintenanceCalories = bmr * activityMultiplier

        let calorieAdjustment: Double

        switch profile.goal {
        case "Build Muscle":
            calorieAdjustment = 1.10
        case "Lose Fat":
            calorieAdjustment = 0.85
        case "Maintain Weight":
            calorieAdjustment = 1.0
        case "Improve Performance":
            calorieAdjustment = 1.05
        default:
            calorieAdjustment = 1.0
        }

        let calories = max(
            1200,
            Int((maintenanceCalories * calorieAdjustment).rounded())
        )

        // Protein targets in grams per kilogram of body weight.
        let proteinMultiplier: Double

        switch profile.goal {
        case "Build Muscle":
            proteinMultiplier = 2.0
        case "Lose Fat":
            proteinMultiplier = 2.0
        case "Maintain Weight":
            proteinMultiplier = 1.6
        case "Improve Performance":
            proteinMultiplier = 1.8
        default:
            proteinMultiplier = 1.6
        }

        let protein = Int(
            (weight * proteinMultiplier).rounded()
        )

        let macros = carbsAndFat(
            calories: calories,
            protein: protein
        )

        return NutritionTargets(
            calories: calories,
            protein: protein,
            carbs: macros.carbs,
            fat: macros.fat
        )
    }

    // Split remaining calories 2:1 between carbs and fat.
    static func carbsAndFat(
        calories: Int,
        protein: Int
    ) -> (carbs: Int, fat: Int) {

        let remainingCalories = max(
            0,
            calories - (protein * 4)
        )

        let carbs = Int(
            (Double(remainingCalories) * (2.0 / 3.0) / 4).rounded()
        )

        let fat = Int(
            (Double(remainingCalories) * (1.0 / 3.0) / 9).rounded()
        )

        return (carbs, fat)
    }
}

// MARK: - PROFILE STORE

final class ProfileStore: ObservableObject {

    @Published var profile: FitnessProfile {
        didSet {
            saveProfileToFirebase()
        }
    }
    @Published private(set) var hasLoadedProfile = false

    func updateNutritionTargets() {
        guard let targets = NutritionCalculator.calculate(
            profile: profile
        ) else {
            return
        }

        var updatedProfile = profile
        updatedProfile.calorieGoal = targets.calories
        updatedProfile.proteinGoal = targets.protein
        updatedProfile.carbsGoal = targets.carbs
        updatedProfile.fatGoal = targets.fat

        profile = updatedProfile
    }

    private let db = Firestore.firestore()

    init() {
        profile = FitnessProfile()
        loadProfileFromFirebase()
    }

    private var userID: String? {
        Auth.auth().currentUser?.uid
    }

    private var profileReference: DocumentReference? {
        guard let uid = userID else {
            return nil
        }

        return db
            .collection("users")
            .document(uid)
            .collection("profile")
            .document("profile")
    }

    // MARK: - Save Profile

    private func saveProfileToFirebase() {

        guard let profileReference = profileReference else {
            print("No logged-in user. Profile was not saved.")
            return
        }

        let profileData: [String: Any] = [
            "sport": profile.sport,
            "goal": profile.goal,
            "trainingDays": profile.trainingDays,
            "calorieGoal": profile.calorieGoal,
            "proteinGoal": profile.proteinGoal,
            "carbsGoal": profile.carbsGoal,
            "fatGoal": profile.fatGoal,
            
            "age": profile.age,
            "heightCm": profile.heightCm,
            "weightKg": profile.weightKg,
            "activityLevel": profile.activityLevel,
            "metabolicEquationSex": profile.metabolicEquationSex,
            "measurementUnits": profile.measurementUnits,
            "waterGoal": profile.waterGoal

        ]

        profileReference.setData(profileData) { error in

            if let error = error {
                print(
                    "Error saving profile: \(error.localizedDescription)"
                )
            } else {
                print("Profile successfully saved to Firestore.")
            }
        }
    }

    // MARK: - Load Profile

    private func loadProfileFromFirebase() {

        guard let profileReference = profileReference else {
            print("No logged-in user. Cannot load profile.")
            hasLoadedProfile = true
            return
        }

        profileReference.getDocument { document, error in

            if let error = error {
                print(
                    "Error loading profile: \(error.localizedDescription)"
                )
                DispatchQueue.main.async {
                    self.hasLoadedProfile = true
                }
                return
            }

            guard
                let document = document,
                document.exists,
                let data = document.data()
            else {
                print("No profile found in Firestore.")
                DispatchQueue.main.async {
                    self.hasLoadedProfile = true
                }
                return
            }

            let loadedProfile = FitnessProfile(
                sport: data["sport"] as? String ?? "",
                goal: data["goal"] as? String ?? "",
                trainingDays: data["trainingDays"] as? Int ?? 4,
                calorieGoal: data["calorieGoal"] as? Int ?? 2500,
                proteinGoal: data["proteinGoal"] as? Int ?? 180,
                carbsGoal: data["carbsGoal"] as? Int ?? 300,
                fatGoal: data["fatGoal"] as? Int ?? 80,
                
                age: data["age"] as? Int ?? 0,
                heightCm: data["heightCm"] as? Double ?? 0,
                weightKg: data["weightKg"] as? Double ?? 0,
                activityLevel: data["activityLevel"] as? String ?? "Moderately Active",
                metabolicEquationSex: data["metabolicEquationSex"] as? String ?? "Prefer not to say",
                
                measurementUnits: data["measurementUnits"] as? String ?? "Metric",
                waterGoal: data["waterGoal"] as? Int ?? 2500

            )

            DispatchQueue.main.async {
                self.profile = loadedProfile
                self.hasLoadedProfile = true
                print("Profile successfully loaded from Firestore.")
            }
        }
    }

    // MARK: - Recommendations

    var recommendationTitle: String {
        switch profile.sport {
        case "Soccer":
            return "Soccer Fuel Plan"

        case "Basketball":
            return "Basketball Fuel Plan"

        case "Football":
            return "Football Fuel Plan"

        case "Running":
            return "Running Fuel Plan"

        case "Volleyball":
            return "Volleyball Fuel Plan"

        case "Weight Training":
            return "Strength Fuel Plan"

        default:
            return "Your Fuel Plan"
        }
    }

    var recommendation: String {

        switch profile.sport {

        case "Weight Training":

            switch profile.goal {

            case "Build Muscle":
                return "Focus on reaching your calorie and protein goals. Include carbohydrates around your workouts to support training and recovery."

            case "Lose Fat":
                return "Keep protein high while staying within your calorie goal. Build meals around lean protein and filling foods."

            case "Improve Performance":
                return "Fuel your workouts with enough carbohydrates and keep protein consistent throughout the day."

            default:
                return "Stay consistent with your calories and protein while supporting your workouts with balanced meals."
            }

        case "Soccer":
            return "Prioritize carbohydrates before practices and games for energy. After training, combine protein and carbohydrates to support recovery."

        case "Basketball":
            return "Eat enough carbohydrates before training for repeated bursts of energy. Include protein after sessions to support recovery."

        case "Football":
            return "Focus on enough total calories, carbohydrates, and protein to support strength, power, and recovery."

        case "Running":
            return "Carbohydrates are important for running performance. Fuel before longer sessions and include protein afterward for recovery."

        case "Volleyball":
            return "Use carbohydrates for training energy and spread protein throughout the day to support recovery."

        default:
            return "Build balanced meals around your training goals and stay consistent with your nutrition."
        }
    }
    
    var hydrationRecommendation: String {
        switch profile.sport {
        case "Soccer":
            return "Hydration Tip: Drink water throughout the day and make sure you are hydrated before practices and games."

        case "Basketball":
            return "Hydration Tip: Keep water available during training and replace fluids after intense sessions."

        case "Football":
            return "Hydration Tip: Hydration is especially important during long practices and hot weather."

        case "Running":
            return "Hydration Tip: Drink consistently throughout the day and pay extra attention to fluids during longer runs."

        case "Volleyball":
            return "Hydration Tip: Stay hydrated before practice and drink fluids during longer training sessions."

        case "Weight Training":
            return "Hydration Tip: Drink water before, during, and after your workout to support training and recovery."

        default:
            return "Hydration Tip: Drink water consistently throughout the day, especially around exercise."
        }
    }
}


// MARK: - ROOT


struct ContentView: View {

    @State private var user = Auth.auth().currentUser
    @State private var verificationCompleted = false

    var body: some View {
        Group {
            if let currentUser = user {
                if currentUser.isEmailVerified ||
                    verificationCompleted ||
                    currentUser.providerData.contains(where: {
                        $0.providerID == "apple.com"
                    }) {
                    MainTabView(user: $user)
                } else {
                    EmailVerificationView(
                        user: $user,
                        onVerified: {
                            verificationCompleted = true
                            user = Auth.auth().currentUser
                        }
                    )
                }
            } else {
                WelcomeView(user: $user)
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            user = Auth.auth().currentUser
        }
    }
}



// MARK: - WELCOME

struct WelcomeView: View {

    @Binding var user: User?

    @State private var showLogin = false
    @State private var showSignup = false

    var body: some View {

        NavigationStack {

            ZStack {

                LinearGradient(
                    colors: [
                        Color.trainBlue,
                        Color.blue.opacity(0.65)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 22) {

                    Spacer()

                    Image(systemName: "bolt.heart.fill")
                        .font(.system(size: 76))
                        .foregroundStyle(Color.white)

                    Text("TrainFUEL")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(Color.white)

                    Text("Fuel your goals. Train your way.")
                        .font(.headline)
                        .foregroundStyle(Color.white.opacity(0.85))

                    Spacer()

                    Button {
                        showSignup = true
                    } label: {
                        Text("Create Account")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.white)
                            .foregroundStyle(Color.trainBlue)
                            .clipShape(
                                RoundedRectangle(cornerRadius: 16)
                            )
                    }

                    Button {
                        showLogin = true
                    } label: {
                        Text("I Already Have an Account")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundStyle(Color.white)
                            .overlay {
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.white, lineWidth: 2)
                            }
                    }
                }
                .padding(30)
                .padding(.bottom, 30)
            }

            .navigationDestination(isPresented: $showLogin) {
                LoginView(user: $user)
            }

            .navigationDestination(isPresented: $showSignup) {
                SignUpView(user: $user)
            }
        }
    }
}


// MARK: - LOGIN

struct LoginView: View {

    @Binding var user: User?

    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    @State private var isLoading = false
    @State private var showResetAlert = false
    @State private var resetMessage = ""

    var body: some View {

        VStack(spacing: 20) {

            Spacer()

            Image(systemName: "bolt.fill")
                .font(.system(size: 52))
                .foregroundStyle(Color.trainBlue)

            Text("Welcome Back")
                .font(.largeTitle.bold())

            Text("Sign in to continue to TrainFUEL")
                .foregroundStyle(Color.secondary)

            TextField("Email", text: $email)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.emailAddress)
                .padding()
                .background(Color.trainLightBlue)
                .clipShape(RoundedRectangle(cornerRadius: 14))

            SecureField("Password", text: $password)
                .padding()
                .background(Color.trainLightBlue)
                .clipShape(RoundedRectangle(cornerRadius: 14))

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Color.red)
            }

            Button {
                login()
            } label: {

                if isLoading {
                    ProgressView()
                        .tint(Color.white)
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Log In")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
            .background(Color.trainBlue)
            .foregroundStyle(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .disabled(isLoading || email.isEmpty || password.isEmpty)
            
            Button("Forgot Password?") {
                sendPasswordReset()
            }
            .font(.subheadline)
            .foregroundStyle(Color.trainBlue)
            .disabled(isLoading || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Spacer()
        }
        .padding(25)
        .navigationTitle("Log In")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Password Reset", isPresented: $showResetAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(resetMessage)
        }
    }

    private func login() {

        errorMessage = ""
        isLoading = true

        Auth.auth().signIn(
            withEmail: email,
            password: password
        ) { result, error in

            isLoading = false

            if let error = error as NSError? {
                switch AuthErrorCode(rawValue: error.code) {
                case .wrongPassword, .invalidCredential:
                    errorMessage = "Email or password is incorrect."
                case .invalidEmail:
                    errorMessage = "Please enter a valid email address."
                case .userDisabled:
                    errorMessage = "This account has been disabled. Contact support."
                case .networkError:
                    errorMessage = "Network error. Check your internet connection."
                case .tooManyRequests:
                    errorMessage = "Too many attempts. Please try again later."
                default:
                    errorMessage = "Unable to log in. Please try again."
                }
                return
            }

            user = result?.user
        }
    }
    
    private func sendPasswordReset() {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        errorMessage = ""

        guard !trimmedEmail.isEmpty else {
            errorMessage = "Please enter your email address first."
            return
        }

        isLoading = true

        Auth.auth().sendPasswordReset(withEmail: trimmedEmail) { error in
            isLoading = false

            if let error = error {
                errorMessage = "Unable to send reset email. Check the email address and try again."
                print("Password reset error: \(error.localizedDescription)")
                return
            }

            resetMessage = "If an account exists for this email, a password reset email has been sent."
            showResetAlert = true
        }
    }
}


// MARK: - SIGN UP

struct SignUpView: View {

    @Binding var user: User?

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    @State private var isLoading = false


    var body: some View {

        ScrollView {

            VStack(spacing: 20) {

                Image(systemName: "figure.run.circle.fill")
                    .font(.system(size: 68))
                    .foregroundStyle(Color.trainBlue)
                    .padding(.top, 30)

                Text("Create Your Account")
                    .font(.largeTitle.bold())

                Text("Start building your nutrition plan.")
                    .foregroundStyle(Color.secondary)

                TextField("Name", text: $name)
                    .padding()
                    .background(Color.trainLightBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                TextField("Email", text: $email)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .padding()
                    .background(Color.trainLightBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                SecureField("Password", text: $password)
                    .padding()
                    .background(Color.trainLightBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                Text("Password must contain at least 6 characters.")
                    .font(.caption)
                    .foregroundStyle(Color.secondary)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                }

                Button {
                    createAccount()
                } label: {

                    if isLoading {
                        ProgressView()
                            .tint(Color.white)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Create Account")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(Color.trainBlue)
                .foregroundStyle(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .disabled(isLoading)
            }
            .padding(25)
        }
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
        
        
    }
    

    private func createAccount() {

        errorMessage = ""

        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter your name."
            return
        }

        guard !email.isEmpty else {
            errorMessage = "Please enter your email."
            return
        }

        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return
        }

        isLoading = true

        Auth.auth().createUser(
            withEmail: email,
            password: password
        ) { result, error in

            if let error = error as NSError? {
                isLoading = false

                switch AuthErrorCode(rawValue: error.code) {
                case .emailAlreadyInUse:
                    errorMessage = "An account with this email already exists."
                case .invalidEmail:
                    errorMessage = "Please enter a valid email address."
                case .weakPassword:
                    errorMessage = "Please choose a stronger password."
                case .networkError:
                    errorMessage = "Network error. Check your internet connection."
                case .tooManyRequests:
                    errorMessage = "Too many attempts. Please try again later."
                default:
                    errorMessage = "Unable to create your account. Please try again."
                }

                return
            }

            guard let firebaseUser = result?.user else {
                isLoading = false
                errorMessage = "Account could not be created."
                return
            }

            let request = firebaseUser.createProfileChangeRequest()
            request.displayName = name

            request.commitChanges { error in

                if error != nil {
                    DispatchQueue.main.async {
                        isLoading = false
                        errorMessage = "Your account was created, but your profile could not be saved. Please try signing in again."
                    }
                    return
                }

                firebaseUser.sendEmailVerification { error in
                    DispatchQueue.main.async {
                        isLoading = false

                        if error != nil {
                            errorMessage = "Your account was created, but we couldn't send the verification email. Please try signing in to resend it."
                            return
                        }

                        user = Auth.auth().currentUser
                    }
                }
            }
        }
    }
}

// MARK: - EMAIL VERIFICATION VIEW
struct EmailVerificationView: View {

    @Binding var user: User?
    var onVerified: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    @State private var message = ""
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 22) {

            Image(systemName: "envelope.badge.shield.half.filled")
                .font(.system(size: 68))
                .foregroundStyle(Color.trainBlue)

            Text("Verify Your Email")
                .font(.largeTitle.bold())

            Text("We've sent a verification link to:")
                .foregroundStyle(.secondary)

            Text(user?.email ?? "your email address")
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)

            Text("Verify your email using the link we sent. Then return here to continue to TrainFUEL.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            if !message.isEmpty {
                Text(message)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.trainBlue)
            }

            Button {
                checkVerification()
            } label: {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("I've Verified My Email")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
            .background(Color.trainBlue)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .disabled(isLoading)

            Button("Resend Verification Email") {
                resendVerification()
            }
            .foregroundStyle(Color.trainBlue)
            .disabled(isLoading)

            Button("Sign Out", role: .destructive) {
                do {
                    try Auth.auth().signOut()
                    user = nil
                } catch {
                    message = "Unable to sign out. Please try again."
                }
            }
        }
        .padding(28)
        .onAppear {
            checkVerification()
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                checkVerification()
            }
        }
    }

    private func checkVerification() {
        guard let currentUser = Auth.auth().currentUser else {
            user = nil
            return
        }

        isLoading = true

        currentUser.reload { error in
            DispatchQueue.main.async {
                isLoading = false

                if error != nil {
                    message = "Couldn't check verification status. Check your connection and try again."
                    return
                }

                guard let refreshedUser = Auth.auth().currentUser else {
                    user = nil
                    return
                }

                
                user = refreshedUser
                print("Email verified:", refreshedUser.isEmailVerified)

                if refreshedUser.isEmailVerified {
                    message = "Email verified! Opening TrainFUEL..."
                    onVerified()
                } else {
                    message = "Your email isn't verified yet. Open the verification link in your inbox, then try again."
                }

            }
        }
    }

    private func resendVerification() {
        guard let currentUser = Auth.auth().currentUser else {
            user = nil
            return
        }

        isLoading = true

        currentUser.sendEmailVerification { error in
            DispatchQueue.main.async {
                isLoading = false

                if error != nil {
                    message = "Couldn't send the email. Check your connection and try again."
                } else {
                    message = "Verification email sent. Check your inbox and spam folder."
                }
            }
        }
    }
}

// MARK: - MAIN APP

struct MainTabView: View {

    @Binding var user: User?

    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var mealStore = MealStore()
    @StateObject private var profileStore = ProfileStore()
    @StateObject private var workoutStore = WorkoutStore()
    @StateObject private var noteStore = NoteStore()
    @StateObject private var dailyLogStore = DailyLogStore()

    var body: some View {

        Group {

            if !profileStore.hasLoadedProfile {

                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else if profileStore.profile.isComplete {

                TabView {

                    DashboardView(
                        mealStore: mealStore,
                        profileStore: profileStore
                    )
                    .tabItem {
                        Label("Home", systemImage: "house.fill")
                    }

                    NutritionView(
                        mealStore: mealStore,
                        profileStore: profileStore
                    )
                        .tabItem {
                            Label("Nutrition", systemImage: "fork.knife")
                        }
                    TrainingPlanView(profileStore: profileStore, workoutStore: workoutStore, mealStore: mealStore, noteStore: noteStore, dailyLogStore: dailyLogStore)
                        .tabItem { Label("Plan", systemImage: "calendar") }

                    FitnessView(
                        workoutStore: workoutStore,
                        measurementUnits: profileStore.profile.measurementUnits
                    )
                        .tabItem {
                            Label("Fitness", systemImage: "figure.run")
                        }

                    PerformanceHubView(
                        profileStore: profileStore,
                        workoutStore: workoutStore,
                        mealStore: mealStore,
                        noteStore: noteStore,
                        dailyLogStore: dailyLogStore
                    )
                    .tabItem {
                        Label("Performance", systemImage: "chart.bar.fill")
                    }

                    ProgressScreen(
                        mealStore: mealStore,
                        profileStore: profileStore,
                        workoutStore: workoutStore
                    )
                    .tabItem {
                        Label(
                            "Progress",
                            systemImage: "chart.line.uptrend.xyaxis"
                        )
                    }

                    ProfileView(
                        user: $user,
                        mealStore: mealStore,
                        profileStore: profileStore
                    )
                    .tabItem {
                        Label("Profile", systemImage: "person.fill")
                    }
                }
                .tint(Color.trainBlue)

            } else {

                SetupProfileView(profileStore: profileStore)
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                dailyLogStore.refreshToday()
            } else {
                dailyLogStore.savePendingChanges()
            }
        }
    }
}


// MARK: - PROFILE SETUP


struct SetupProfileView: View {

    @ObservedObject var profileStore: ProfileStore

    @State private var currentPage = 0
    @State private var validationError: String?

    @State private var sport = "Weight Training"
    @State private var goal = "Build Muscle"
    @State private var trainingDays = 4

    // Fallback targets; replaced by NutritionCalculator in saveProfile().
    @State private var calorieGoal = 2500
    @State private var proteinGoal = 180

    @State private var age = 0
    @State private var heightCm = 0.0
    @State private var weightKg = 0.0
    @State private var activityLevel = "Moderately Active"
    @State private var metabolicEquationSex = "Prefer not to say"
    @State private var measurementUnits = "Metric"

    private let sports = [
        "Weight Training", "Soccer", "Basketball",
        "Football", "Running", "Volleyball", "Other"
    ]

    private let goals = [
        "Build Muscle", "Lose Fat",
        "Maintain Weight", "Improve Performance"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {

                VStack(alignment: .leading, spacing: 6) {
                    Text(currentPage == 0 ? "Personal Details" : "Training Profile")
                        .font(.largeTitle.bold())

                    Text(currentPage == 0
                         ? "Tell us about yourself."
                         : "Tell us about your training goals.")

                    Text("Step \(currentPage + 1) of 2")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.trainBlue)

                    ProgressView(value: Double(currentPage + 1), total: 2)
                        .tint(Color.trainBlue)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Group {
                    if currentPage == 0 {
                        personalDetailsPage
                    } else {
                        trainingProfilePage
                    }
                }
                .frame(maxHeight: .infinity)

                if let validationError {
                    Text(validationError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 12) {
                    if currentPage == 1 {
                        Button("Back") {
                            validationError = nil
                            currentPage = 0
                        }
                        .buttonStyle(.bordered)
                    }

                    Button {
                        if currentPage == 0 {
                            if validatePersonalDetails() {
                                validationError = nil
                                currentPage = 1
                            }
                        } else {
                            saveProfile()
                        }
                    } label: {
                        Text(currentPage == 0 ? "Continue" : "Create My Plan")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.trainBlue)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                    }
                }
            }
            .padding()
            .background(Color.trainBackground)
            .navigationTitle("Setup")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Page 1: Personal Details

    private var personalDetailsPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                Text("Your Measurements")
                    .font(.headline)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Age")
                        .font(.subheadline.weight(.semibold))

                    TextField("Age in years", value: $age, format: .number)
                        .keyboardType(.numberPad)
                        .padding()
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Picker("Units", selection: $measurementUnits) {
                    Text("Metric (cm, kg)").tag("Metric")
                    Text("Imperial (ft, lb)").tag("Imperial")
                }
                .pickerStyle(.menu)
                .padding()
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                if measurementUnits == "Metric" {
                    measurementField(
                        title: "Height (cm)",
                        placeholder: "Height in centimeters",
                        value: $heightCm
                    )

                    measurementField(
                        title: "Weight (kg)",
                        placeholder: "Weight in kilograms",
                        value: $weightKg
                    )
                } else {
                    imperialHeightFields

                    measurementField(
                        title: "Weight (lb)",
                        placeholder: "Weight in pounds",
                        value: Binding(
                            get: { weightKg * 2.20462 },
                            set: { weightKg = $0 / 2.20462 }
                        )
                    )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Activity Level")
                        .font(.subheadline.weight(.semibold))

                    Text("Consider your overall daily movement, including work and exercise.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("Select activity level", selection: $activityLevel) {
                        Text("Sedentary").tag("Sedentary")
                        Text("Lightly Active").tag("Lightly Active")
                        Text("Moderately Active").tag("Moderately Active")
                        Text("Very Active").tag("Very Active")
                        Text("Extra Active").tag("Extra Active")
                    }
                    .pickerStyle(.menu)
                    .padding()
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Sex for Calorie Equation")
                        .font(.subheadline.weight(.semibold))

                    Picker("Calculation preference", selection: $metabolicEquationSex) {
                        Text("Male").tag("Male")
                        Text("Female").tag("Female")
                        Text("Prefer not to say").tag("Prefer not to say")
                    }
                    .pickerStyle(.menu)
                    .padding()
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Text("Your measurements help estimate your nutrition needs. You can update them later.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Page 2: Training Profile

    private var trainingProfilePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {

                VStack(alignment: .leading, spacing: 10) {
                    Text("Primary Sport")
                        .font(.headline)

                    Picker("Primary Sport", selection: $sport) {
                        ForEach(sports, id: \.self) { item in
                            Text(item).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.trainLightBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Main Goal")
                        .font(.headline)

                    Picker("Main Goal", selection: $goal) {
                        ForEach(goals, id: \.self) { item in
                            Text(item).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.trainLightBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Training Schedule")
                        .font(.headline)

                    Stepper(
                        "\(trainingDays) days per week",
                        value: $trainingDays,
                        in: 1...7
                    )
                    .padding()
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Text("TrainFUEL will use your details and goals to personalize your nutrition recommendations.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Reusable Measurement Field

    private func measurementField(
        title: String,
        placeholder: String,
        value: Binding<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            TextField(placeholder, value: value, format: .number)
                .keyboardType(.decimalPad)
                .padding()
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    // MARK: - Imperial Height

    private var imperialHeightFields: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Height")
                .font(.subheadline.weight(.semibold))

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Feet")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    TextField(
                        "Feet",
                        value: Binding<Int>(
                            get: { Int(heightCm / 2.54) / 12 },
                            set: { feet in
                                let inches = Int(heightCm / 2.54) % 12
                                heightCm = Double(feet * 12 + inches) * 2.54
                            }
                        ),
                        format: .number
                    )
                    .keyboardType(.numberPad)
                    .padding()
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Inches")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    TextField(
                        "Inches",
                        value: Binding<Int>(
                            get: { Int(heightCm / 2.54) % 12 },
                            set: { inches in
                                let feet = Int(heightCm / 2.54) / 12
                                heightCm = Double(feet * 12 + inches) * 2.54
                            }
                        ),
                        format: .number
                    )
                    .keyboardType(.numberPad)
                    .padding()
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    // MARK: - Validation

    private func validatePersonalDetails() -> Bool {
        guard (18...100).contains(age) else {
            validationError = "Enter an age between 18 and 100."
            return false
        }

        guard heightCm.isFinite, (100...250).contains(heightCm) else {
            validationError = "Enter a valid height between 100 and 250 cm, or the equivalent in feet and inches."
            return false
        }

        guard weightKg.isFinite, (30...350).contains(weightKg) else {
            validationError = "Enter a valid weight between 30 and 350 kg, or the equivalent in pounds."
            return false
        }

        return true
    }

    // MARK: - Save Profile

    private func saveProfile() {
        guard validatePersonalDetails() else {
            currentPage = 0
            return
        }

        var newProfile = FitnessProfile(
            sport: sport,
            goal: goal,
            trainingDays: trainingDays,
            calorieGoal: calorieGoal,
            proteinGoal: proteinGoal,
            carbsGoal: 300,
            fatGoal: 80,
            age: age,
            heightCm: heightCm,
            weightKg: weightKg,
            activityLevel: activityLevel,
            metabolicEquationSex: metabolicEquationSex,
            measurementUnits: measurementUnits
        )

        if let targets = NutritionCalculator.calculate(
            profile: newProfile
        ) {
            newProfile.calorieGoal = targets.calories
            newProfile.proteinGoal = targets.protein
            newProfile.carbsGoal = targets.carbs
            newProfile.fatGoal = targets.fat
        }

        profileStore.profile = newProfile
    }
}



// MARK: - DASHBOARD

struct DashboardView: View {

    @ObservedObject var mealStore: MealStore
    @ObservedObject var profileStore: ProfileStore

    var calorieGoal: Int {
        profileStore.profile.calorieGoal
    }

    var proteinGoal: Int {
        profileStore.profile.proteinGoal
    }
    var todayCalories: Int {
        mealStore.totalCalories(on: Date())
    }

    var todayProtein: Int {
        mealStore.totalProtein(on: Date())
    }

    var todayCarbs: Int {
        mealStore.totalCarbs(on: Date())
    }

    var todayFat: Int {
        mealStore.totalFat(on: Date())
    }

    var todayMeals: [FoodEntry] {
        mealStore.meals(on: Date())
    }

    var caloriePercentage: Int {

        guard calorieGoal > 0 else {
            return 0
        }

        return Int(
            Double(todayCalories)
            / Double(calorieGoal)
            * 100
        )
    }

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(alignment: .leading, spacing: 22) {

                    VStack(alignment: .leading, spacing: 5) {

                        Text("Welcome back,")
                            .foregroundStyle(Color.secondary)

                        Text(
                            Auth.auth().currentUser?.displayName
                            ?? "Athlete"
                        )
                        .font(.largeTitle.bold())

                        Text(
                            "\(profileStore.profile.sport) • \(profileStore.profile.goal)"
                        )
                        .foregroundStyle(Color.trainBlue)
                        .fontWeight(.semibold)
                    }

                    VStack(alignment: .leading, spacing: 16) {

                        Text("Daily Nutrition")
                            .font(.title2.bold())

                        HStack {

                            VStack(alignment: .leading, spacing: 4) {

                                Text("\(todayCalories)")
                                    .font(
                                        .system(
                                            size: 34,
                                            weight: .bold
                                        )
                                    )
                                    .foregroundStyle(Color.trainBlue)

                                Text("of \(calorieGoal) calories")
                                    .foregroundStyle(Color.secondary)

                                Text(
                                    "\(max(calorieGoal - todayCalories, 0)) remaining"
                                )
                                .font(.caption)
                                .foregroundStyle(Color.secondary)
                            }

                            Spacer()

                            ZStack {

                                Circle()
                                    .stroke(
                                        Color.gray.opacity(0.2),
                                        lineWidth: 10
                                    )

                                Circle()
                                    .trim(
                                        from: 0,
                                        to: min(
                                            Double(todayCalories)
                                            / Double(calorieGoal),
                                            1
                                        )
                                    )
                                    .stroke(
                                        Color.trainBlue,
                                        style: StrokeStyle(
                                            lineWidth: 10,
                                            lineCap: .round
                                        )
                                    )
                                    .rotationEffect(.degrees(-90))

                                Text("\(caloriePercentage)%")
                                    .font(.headline.bold())
                            }
                            .frame(width: 90, height: 90)
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(
                        color: Color.black.opacity(0.05),
                        radius: 8
                    )

                    Text("Macros")
                        .font(.title2.bold())

                    HStack(spacing: 10) {

                        MacroCard(
                            title: "Protein",
                            amount: "\(todayProtein)g",
                            goal: "\(proteinGoal)g"
                        )

                        MacroCard(
                            title: "Carbs",
                            amount: "\(todayCarbs)g",
                            goal: "Tracked"
                        )

                        MacroCard(
                            title: "Fat",
                            amount: "\(todayFat)g",
                            goal: "Tracked"
                        )
                    }

                    VStack(alignment: .leading, spacing: 12) {

                        Label(
                            "Today's Recommendation",
                            systemImage: "lightbulb.fill"
                        )
                        .font(.headline)
                        .foregroundStyle(Color.trainBlue)

                        Text(profileStore.recommendationTitle)
                            .font(.title3.bold())

                        Text(profileStore.recommendation)
                            .foregroundStyle(Color.secondary)
                        
                        Text(profileStore.hydrationRecommendation)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(Color.trainBlue)

                        Divider()

                        Label(
                            "\(profileStore.profile.trainingDays) training days per week",
                            systemImage: "calendar"
                        )
                        .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color.trainLightBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    VStack(alignment: .leading, spacing: 12) {

                        Label(
                            "Today's Meals",
                            systemImage: "fork.knife"
                        )
                        .font(.headline)
                        .foregroundStyle(Color.trainBlue)

                        if todayMeals.isEmpty {

                            Text("No meals logged yet")
                                .font(.title3.bold())

                            Text(
                                "Go to Nutrition and add your first meal."
                            )
                            .foregroundStyle(Color.secondary)

                        } else {

                            Text(
                                "\(todayMeals.count) meal\(todayMeals.count == 1 ? "" : "s") logged"
                            )
                            .font(.title3.bold())

                            Text(
                                "\(todayCalories) calories and \(todayProtein)g protein logged today."
                            )
                            .foregroundStyle(Color.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .padding()
            }
            .background(Color.trainBackground)
            .navigationTitle("TrainFUEL")
        }
    }
}


// MARK: - MACRO CARD

struct MacroCard: View {

    let title: String
    let amount: String
    let goal: String

    var body: some View {

        VStack(spacing: 6) {

            Text(title)
                .font(.caption)
                .foregroundStyle(Color.secondary)

            Text(amount)
                .font(.title3.bold())
                .foregroundStyle(Color.trainBlue)

            Text(goal)
                .font(.caption2)
                .foregroundStyle(Color.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(
            color: Color.black.opacity(0.05),
            radius: 6
        )
    }
}

struct NutritionProgressRow: View {

    let title: String
    let consumed: Int
    let target: Int
    let unit: String

    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(Double(consumed) / Double(target), 1.0)
    }

    private var remaining: Int {
        max(target - consumed, 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            HStack {
                Text(title)
                    .font(.headline)

                Spacer()

                Text("\(consumed) / \(target) \(unit)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: progress)
                .tint(Color.trainBlue)

            HStack {
                if consumed >= target {
                    Text("Target reached")
                        .foregroundStyle(.green)
                } else {
                    Text("\(remaining) \(unit) remaining")
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\(Int(progress * 100))%")
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(0.05), radius: 5)
    }
}


// MARK: - NUTRITION

struct NutritionView: View {

    @ObservedObject var mealStore: MealStore
    @ObservedObject var profileStore: ProfileStore

    @State private var showAddMeal = false
    @State private var showMealTools = false
    private var macroCalories: (protein: Int, carbs: Int, fat: Int) {
        (mealStore.totalProtein(on: Date()) * 4,
         mealStore.totalCarbs(on: Date()) * 4,
         mealStore.totalFat(on: Date()) * 9)
    }
    private var todayMeals: [FoodEntry] {
        mealStore.meals(on: Date())
    }

    var body: some View {

        NavigationStack {

            VStack(spacing: 12) {

                // Totals and meals share one list so the whole screen scrolls
                // and the meals can't get squeezed out by the cards above.
                List {

                    VStack(spacing: 12) {

                        NutritionProgressRow(
                            title: "Calories",
                            consumed: mealStore.totalCalories(on: Date()),
                            target: profileStore.profile.calorieGoal,
                            unit: "kcal"
                        )

                        NutritionProgressRow(
                            title: "Protein",
                            consumed: mealStore.totalProtein(on: Date()),
                            target: profileStore.profile.proteinGoal,
                            unit: "g"
                        )

                        NutritionProgressRow(
                            title: "Carbohydrates",
                            consumed: mealStore.totalCarbs(on: Date()),
                            target: profileStore.profile.carbsGoal,
                            unit: "g"
                        )

                        NutritionProgressRow(
                            title: "Fat",
                            consumed: mealStore.totalFat(on: Date()),
                            target: profileStore.profile.fatGoal,
                            unit: "g"
                        )

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Where today's calories come from").font(.headline)
                            HStack {
                                Label("Protein: \(macroCalories.protein) kcal", systemImage: "circle.fill")
                                Spacer()
                                Text("Carbs: \(macroCalories.carbs) kcal")
                            }.font(.caption)
                            Text("Fat: \(macroCalories.fat) kcal").font(.caption)
                            Text("Calculated from macros (4/4/9 kcal per gram); labels may differ.")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding().frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))

                        Text(
                            profileStore.profile.hasValidPersonalDetails
                            ? "Targets are estimates based on your profile, not medical advice."
                            : "Default targets shown. Add your age, height and weight in Edit Training Plan for personalized estimates."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                    Sprint5NutritionAnalytics(mealStore: mealStore, profileStore: profileStore)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)

                    Button {
                        showMealTools = true
                    } label: {
                        Label("Meal Tools & History", systemImage: "fork.knife")
                            .font(.headline)
                            .foregroundStyle(Color.trainBlue)
                    }
                    if todayMeals.isEmpty {

                        VStack(spacing: 12) {

                            Image(systemName: "fork.knife.circle")
                                .font(.system(size: 70))
                                .foregroundStyle(Color.trainBlue)

                            Text("No Meals Yet")
                                .font(.title2.bold())

                            Text(
                                "Add your first meal to start tracking today's nutrition."
                            )
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Color.secondary)
                            .padding(.horizontal, 35)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 24)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)

                    } else {

                        Section("Today's Meals") {

                            ForEach(todayMeals) { food in

                                VStack(alignment: .leading, spacing: 8) {

                                    HStack {

                                        Text(food.name)
                                            .fontWeight(.semibold)

                                        Spacer()

                                        Text("\(food.calories) cal")
                                            .foregroundStyle(Color.trainBlue)
                                            .fontWeight(.semibold)
                                    }

                                    HStack(spacing: 14) {

                                        Text("\(food.protein)g protein")
                                        Text("\(food.carbs)g carbs")
                                        Text("\(food.fat)g fat")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(Color.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                            .onDelete { offsets in
                                let selectedMeals = offsets.map { todayMeals[$0] }

                                let allIndices = IndexSet(
                                    selectedMeals.compactMap { selectedMeal in
                                        mealStore.foods.firstIndex {
                                            $0.id == selectedMeal.id
                                        }
                                    }
                                )

                                mealStore.deleteMeals(at: allIndices)
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)

                Button {
                    showAddMeal = true
                } label: {

                    Label(
                        "Add Meal",
                        systemImage: "plus.circle.fill"
                    )
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.trainBlue)
                    .foregroundStyle(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                }
                .padding()
            }
            .background(Color.trainBackground)
            .navigationTitle("Nutrition")
            .sheet(isPresented: $showMealTools) {
                Sprint5MealTools(mealStore: mealStore, profileStore: profileStore)
            }
            .sheet(isPresented: $showAddMeal) {
                AddMealView(mealStore: mealStore)
            }
        }
    }
}


// MARK: - STAT BOX

struct StatBox: View {

    let title: String
    let value: String

    var body: some View {

        VStack(spacing: 5) {

            Text(value)
                .font(.title2.bold())
                .foregroundStyle(Color.trainBlue)

            Text(title)
                .font(.caption)
                .foregroundStyle(Color.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}


// MARK: - ADD MEAL

struct AddMealView: View {

    @Environment(\.dismiss) private var dismiss

    @ObservedObject var mealStore: MealStore
    @State private var showBarcodeScanner = false

    @State private var name = ""
    @State private var calories = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    var formIsValid: Bool {

        !name.trimmingCharacters(in: .whitespaces).isEmpty
        && Int(calories) != nil
        && Int(protein) != nil
        && Int(carbs) != nil
        && Int(fat) != nil
    }

    var body: some View {

        NavigationStack {

            Form {

                MealScanSection(onEstimate: applyEstimate)
                Section("Barcode lookup") {
                    Button("Scan packaged food barcode") { showBarcodeScanner = true }
                }

                Section("Meal Information") {

                    TextField("Food or meal name", text: $name)

                    TextField("Calories", text: $calories)
                        .keyboardType(.numberPad)

                    TextField("Protein (g)", text: $protein)
                        .keyboardType(.numberPad)

                    TextField("Carbs (g)", text: $carbs)
                        .keyboardType(.numberPad)

                    TextField("Fat (g)", text: $fat)
                        .keyboardType(.numberPad)
                }

                Section {

                    Button {
                        addFood()
                    } label: {

                        HStack {

                            Spacer()

                            Label(
                                "Add to Today",
                                systemImage: "plus.circle.fill"
                            )
                            .fontWeight(.bold)

                            Spacer()
                        }
                    }
                    .disabled(!formIsValid)
                }
            }
            .sheet(isPresented: $showBarcodeScanner) {
                NavigationStack {
                    TrainFuelBarcodeEntry { food, grams in
                        let n = food.nutrients(forGrams: grams)
                        name = food.name
                        calories = String(Int(n.calories.rounded()))
                        protein = String(Int(n.protein.rounded()))
                        carbs = String(Int(n.carbs.rounded()))
                        fat = String(Int(n.fat.rounded()))
                        showBarcodeScanner = false
                    }
                    .toolbar { ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showBarcodeScanner = false }
                    } }
                }
            }
            .navigationTitle("Add Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .cancellationAction) {

                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func applyEstimate(_ estimate: MealEstimate) {

        name = estimate.name
        calories = String(estimate.calories)
        protein = String(estimate.protein)
        carbs = String(estimate.carbs)
        fat = String(estimate.fat)
    }

    private func addFood() {

        guard
            let calorieAmount = Int(calories),
            let proteinAmount = Int(protein),
            let carbAmount = Int(carbs),
            let fatAmount = Int(fat)
        else {
            return
        }

        let meal = FoodEntry(
            name: name.trimmingCharacters(in: .whitespaces),
            calories: calorieAmount,
            protein: proteinAmount,
            carbs: carbAmount,
            fat: fatAmount
        )

        mealStore.addMeal(meal)

        dismiss()
    }
}

// MARK: - PROGRESS

struct ProgressScreen: View {

    @ObservedObject var mealStore: MealStore
    @ObservedObject var profileStore: ProfileStore
    @ObservedObject var workoutStore: WorkoutStore

    private var currentWeekWorkouts: [WorkoutEntry] {
        workoutStore.workouts.filter {
            Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .weekOfYear)
        }
    }

    var calorieProgress: Int {

        guard profileStore.profile.calorieGoal > 0 else {
            return 0
        }

        return Int(
            min(
                Double(mealStore.totalCalories(on: Date()))
                / Double(profileStore.profile.calorieGoal),
                1
            ) * 100
        )
    }

    var proteinProgress: Int {

        guard profileStore.profile.proteinGoal > 0 else {
            return 0
        }

        return Int(
            min(
                Double(mealStore.totalProtein(on: Date()))
                / Double(profileStore.profile.proteinGoal),
                1
            ) * 100
        )
    }

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 20) {

                    Image(
                        systemName:
                            "chart.line.uptrend.xyaxis.circle.fill"
                    )
                    .font(.system(size: 80))
                    .foregroundStyle(Color.trainBlue)

                    Text("Today's Progress")
                        .font(.largeTitle.bold())

                    Text(
                        "\(profileStore.profile.sport) • \(profileStore.profile.goal)"
                    )
                    .foregroundStyle(Color.secondary)

                    HStack {

                        ProgressCard(
                            title: "Meals",
                            value: "\(mealStore.meals(on: Date()).count)"
                        )

                        ProgressCard(
                            title: "Calories",
                            value: "\(calorieProgress)%"
                        )
                    }

                    HStack {

                        ProgressCard(
                            title: "Protein",
                            value: "\(proteinProgress)%"
                        )

                        ProgressCard(
                            title: "Training",
                            value: "\(profileStore.profile.trainingDays)x/week"
                        )
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {

                        Text("Training Summary")
                            .font(.title2.bold())

                        SummaryRow(
                            title: "Workouts This Week",
                            value: "\(currentWeekWorkouts.count)"
                        )

                        Divider()

                        SummaryRow(
                            title: "Training Time This Week",
                            value: "\(currentWeekWorkouts.reduce(0) { $0 + $1.duration }) min"
                        )
                    }
                    .padding(20)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    WeeklyTrendsCard(
                        workoutStore: workoutStore,
                        weeklyGoal: profileStore.profile.trainingDays
                    )

                    VStack(alignment: .leading, spacing: 12) {

                        Text("Daily Summary")
                            .font(.title2.bold())

                        SummaryRow(
                            title: "Calories",
                            value:
                                "\(mealStore.totalCalories(on: Date())) / \(profileStore.profile.calorieGoal)"
                        )

                        Divider()

                        SummaryRow(
                            title: "Protein",
                            value:
                                "\(mealStore.totalProtein(on: Date()))g / \(profileStore.profile.proteinGoal)g"
                        )

                        Divider()

                        SummaryRow(
                            title: "Carbs",
                            value: "\(mealStore.totalCarbs(on: Date()))g"
                        )

                        Divider()

                        SummaryRow(
                            title: "Fat",
                            value: "\(mealStore.totalFat(on: Date()))g"
                        )
                    }
                    .padding(20)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .padding()
            }
            .background(Color.trainBackground)
            .navigationTitle("Progress")
        }
    }
}


// MARK: - PROGRESS CARD

struct ProgressCard: View {

    let title: String
    let value: String

    var body: some View {

        VStack(spacing: 8) {

            Text(title)
                .foregroundStyle(Color.secondary)

            Text(value)
                .font(.title3.bold())
                .foregroundStyle(Color.trainBlue)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}


// MARK: - SUMMARY ROW

struct SummaryRow: View {

    let title: String
    let value: String

    var body: some View {

        HStack {

            Text(title)

            Spacer()

            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(Color.trainBlue)
        }
    }
}


// MARK: - PROFILE

struct ProfileView: View {

    @Binding var user: User?

    @ObservedObject var mealStore: MealStore
    @ObservedObject var profileStore: ProfileStore

    @State private var showEditProfile = false

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 16) {

                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Color.trainBlue)

                    Text(
                        Auth.auth().currentUser?.displayName
                        ?? "TrainFUEL Athlete"
                    )
                    .font(.title.bold())

                    Text(
                        Auth.auth().currentUser?.email
                        ?? ""
                    )
                    .foregroundStyle(Color.secondary)

                    VStack(spacing: 0) {

                        ProfileRow(
                            title: "Primary Sport",
                            value: profileStore.profile.sport
                        )

                        Divider()

                        ProfileRow(
                            title: "Goal",
                            value: profileStore.profile.goal
                        )

                        Divider()

                        ProfileRow(
                            title: "Training",
                            value:
                                "\(profileStore.profile.trainingDays) days/week"
                        )

                        Divider()

                        ProfileRow(
                            title: "Daily Calories",
                            value:
                                "\(profileStore.profile.calorieGoal)"
                        )

                        Divider()

                        ProfileRow(
                            title: "Protein Goal",
                            value:
                                "\(profileStore.profile.proteinGoal)g"
                        )

                        Divider()

                        ProfileRow(
                            title: "Meals Logged",
                            value: mealStore.totalMealCount.map { "\($0)" } ?? "—"
                        )
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    Button {
                        showEditProfile = true
                    } label: {

                        Label(
                            "Edit Training Plan",
                            systemImage: "slider.horizontal.3"
                        )
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.trainBlue)
                        .foregroundStyle(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button(role: .destructive) {
                        logout()
                    } label: {

                        Text("Log Out")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding()
            }
            .background(Color.trainBackground)
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showEditProfile) {
                EditProfileView(profileStore: profileStore)
            }
        }
    }

    private func logout() {

        do {
            try Auth.auth().signOut()
            user = nil
        } catch {
            print(
                "Logout error: \(error.localizedDescription)"
            )
        }
    }
}


// MARK: - EDIT PROFILE

struct EditProfileView: View {

    @Environment(\.dismiss) private var dismiss

    @ObservedObject var profileStore: ProfileStore

    @State private var sport: String
    @State private var goal: String
    @State private var trainingDays: Int
    @State private var calorieGoal: Int
    @State private var proteinGoal: Int
    
    @State private var age: Int
    @State private var heightCm: Double
    @State private var weightKg: Double
    @State private var activityLevel: String
    @State private var metabolicEquationSex: String
    @State private var validationError: String?
    
    @State private var measurementUnits: String
    @State private var heightFeet: Int
    @State private var heightInches: Int
    @State private var weightPounds: Double


    let sports = [
        "Weight Training",
        "Soccer",
        "Basketball",
        "Football",
        "Running",
        "Volleyball",
        "Other"
    ]

    let goals = [
        "Build Muscle",
        "Lose Fat",
        "Maintain Weight",
        "Improve Performance"
    ]

    init(profileStore: ProfileStore) {

        self.profileStore = profileStore

        _sport = State(
            initialValue: profileStore.profile.sport
        )

        _goal = State(
            initialValue: profileStore.profile.goal
        )

        _trainingDays = State(
            initialValue: profileStore.profile.trainingDays
        )

        _calorieGoal = State(
            initialValue: profileStore.profile.calorieGoal
        )

        _proteinGoal = State(
            initialValue: profileStore.profile.proteinGoal
        )
        
        // Profiles without an age store 0; start the stepper at its minimum.
        _age = State(initialValue: max(18, profileStore.profile.age))
        _heightCm = State(initialValue: profileStore.profile.heightCm)
        _weightKg = State(initialValue: profileStore.profile.weightKg)
        _activityLevel = State(
            initialValue: profileStore.profile.activityLevel
        )
        _metabolicEquationSex = State(
            initialValue: profileStore.profile.metabolicEquationSex
        )
        _measurementUnits = State(
            initialValue: profileStore.profile.measurementUnits
        )

        let totalInches = profileStore.profile.heightCm / 2.54
        _heightFeet = State(initialValue: Int(totalInches) / 12)
        _heightInches = State(initialValue: Int(totalInches) % 12)

        _weightPounds = State(
            initialValue: profileStore.profile.weightKg * 2.20462
        )

    }

    var body: some View {

        NavigationStack {

            Form {
                if let validationError = validationError {
                    Section {
                        Text(validationError)
                            .foregroundStyle(.red)
                    }
                }
                
                Section("Personal Details") {
                    Picker(
                        "Units",
                        selection: Binding(
                            get: { measurementUnits },
                            set: { changeUnits(to: $0) }
                        )
                    ) {
                        Text("Metric (cm, kg)").tag("Metric")
                        Text("Imperial (ft, lb)").tag("Imperial")
                    }
                    Stepper("Age: \(age)", value: $age, in: 18...100)

                    if measurementUnits == "Metric" {
                        HStack {
                            Text("Height (cm)")
                            Spacer()
                            TextField(
                                "Height",
                                value: $heightCm,
                                format: .number.precision(.fractionLength(1))
                            )
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        }

                        HStack {
                            Text("Weight (kg)")
                            Spacer()
                            TextField(
                                "Weight",
                                value: $weightKg,
                                format: .number.precision(.fractionLength(1))
                            )
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        }
                    } else {
                        HStack {
                            Text("Height")
                            Spacer()

                            Picker("Feet", selection: $heightFeet) {
                                ForEach(3...8, id: \.self) { feet in
                                    Text("\(feet) ft").tag(feet)
                                }
                            }
                            .labelsHidden()

                            Picker("Inches", selection: $heightInches) {
                                ForEach(0...11, id: \.self) { inches in
                                    Text("\(inches) in").tag(inches)
                                }
                            }
                            .labelsHidden()
                        }

                        HStack {
                            Text("Weight (lb)")
                            Spacer()
                            TextField(
                                "Weight",
                                value: $weightPounds,
                                format: .number.precision(.fractionLength(1))
                            )
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        }
                    }

                    Picker("Activity Level", selection: $activityLevel) {
                        Text("Sedentary").tag("Sedentary")
                        Text("Lightly Active").tag("Lightly Active")
                        Text("Moderately Active").tag("Moderately Active")
                        Text("Very Active").tag("Very Active")
                        Text("Extra Active").tag("Extra Active")
                    }

                    Picker(
                        "Equation Setting",
                        selection: $metabolicEquationSex
                    ) {
                        Text("Male").tag("Male")
                        Text("Female").tag("Female")
                        Text("Prefer not to say").tag("Prefer not to say")
                    }

                    Text(
                        "The equation setting is used to estimate energy needs. " +
                        "These calculations are estimates, not medical advice."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }


                Section("Training") {

                    Picker(
                        "Primary Sport",
                        selection: $sport
                    ) {
                        ForEach(sports, id: \.self) {
                            Text($0)
                        }
                    }

                    Picker(
                        "Goal",
                        selection: $goal
                    ) {
                        ForEach(goals, id: \.self) {
                            Text($0)
                        }
                    }

                    Stepper(
                        "Training: \(trainingDays) days/week",
                        value: $trainingDays,
                        in: 1...7
                    )
                }

                Section("Nutrition Goals") {

                    Stepper(
                        "\(calorieGoal) calories",
                        value: $calorieGoal,
                        in: 1200...8000,
                        step: 100
                    )

                    Stepper(
                        "\(proteinGoal)g protein",
                        value: $proteinGoal,
                        in: 50...500,
                        step: 5
                    )
                }

                Section {

                    Button("Save Changes") {
                        save()
                    }
                    .fontWeight(.bold)
                }
            }
            .navigationTitle("Edit Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .cancellationAction) {

                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func save() {

        // Imperial inputs are only converted when switching units,
        // so convert them here before validating and saving.
        if measurementUnits == "Imperial" {
            let totalInches = heightFeet * 12 + heightInches

            // Keep the original cm value if the height wasn't changed,
            // avoiding rounding loss from whole inches.
            if totalInches != Int(heightCm / 2.54) {
                heightCm = Double(totalInches) * 2.54
            }

            weightKg = weightPounds / 2.20462
        }

        guard (18...100).contains(age) else {
            validationError = "Age must be between 18 and 100."
            return
        }

        guard heightCm.isFinite,
              (100...250).contains(heightCm) else {
            validationError = "Height must be between 100 and 250 cm."
            return
        }

        guard weightKg.isFinite, (30...350).contains(weightKg) else {
            validationError = "Weight must be between 30 and 350 kg."
            return
        }

        validationError = nil

        var updatedProfile = FitnessProfile(
            sport: sport,
            goal: goal,
            trainingDays: trainingDays,
            calorieGoal: calorieGoal,
            proteinGoal: proteinGoal,
            carbsGoal: profileStore.profile.carbsGoal,
            fatGoal: profileStore.profile.fatGoal,
            age: age,
            heightCm: heightCm,
            weightKg: weightKg,
            activityLevel: activityLevel,
            metabolicEquationSex: metabolicEquationSex,
            measurementUnits: measurementUnits,
            waterGoal: profileStore.profile.waterGoal
        )

        // Recalculate targets only when a calculation input changed,
        // so manual calorie/protein adjustments are otherwise kept.
        let current = profileStore.profile
        let inputsChanged =
            age != current.age ||
            abs(heightCm - current.heightCm) > 0.05 ||
            abs(weightKg - current.weightKg) > 0.05 ||
            activityLevel != current.activityLevel ||
            metabolicEquationSex != current.metabolicEquationSex ||
            goal != current.goal

        if inputsChanged,
           let targets = NutritionCalculator.calculate(
               profile: updatedProfile
           ) {
            updatedProfile.calorieGoal = targets.calories
            updatedProfile.proteinGoal = targets.protein
            updatedProfile.carbsGoal = targets.carbs
            updatedProfile.fatGoal = targets.fat
        } else if calorieGoal != current.calorieGoal ||
                    proteinGoal != current.proteinGoal {
            // Manual calorie/protein change: keep carbs and fat consistent.
            let macros = NutritionCalculator.carbsAndFat(
                calories: calorieGoal,
                protein: proteinGoal
            )
            updatedProfile.carbsGoal = macros.carbs
            updatedProfile.fatGoal = macros.fat
        }

        profileStore.profile = updatedProfile

        dismiss()
    }
    private func changeUnits(to newUnits: String) {
        guard newUnits != measurementUnits else { return }

        if newUnits == "Imperial" {
            let totalInches = heightCm / 2.54
            heightFeet = Int(totalInches) / 12
            heightInches = Int(totalInches) % 12
            weightPounds = weightKg * 2.20462
        } else {
            heightCm = Double(heightFeet * 12 + heightInches) * 2.54
            weightKg = weightPounds / 2.20462
        }

        measurementUnits = newUnits
    }
}


// MARK: - PROFILE ROW

struct ProfileRow: View {

    let title: String
    let value: String

    var body: some View {

        HStack {

            Text(title)

            Spacer()

            Text(value)
                .foregroundStyle(Color.secondary)
        }
        .padding()
    }
}

// MARK: - FITNESS

// MARK: - FITNESS

struct FitnessView: View {
    
    @ObservedObject var workoutStore: WorkoutStore
    let measurementUnits: String

    @State private var showAddWorkout = false
    @State private var selectedWorkout: WorkoutEntry?

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(alignment: .leading, spacing: 20) {

                    // MARK: Header

                    VStack(alignment: .leading, spacing: 8) {

                        Image(systemName: "figure.run.circle.fill")
                            .font(.system(size: 70))
                            .foregroundStyle(Color.trainBlue)

                        Text("Fitness")
                            .font(.largeTitle.bold())

                        Text("Track your workouts and training.")
                            .foregroundStyle(Color.secondary)
                    }

                    // MARK: Today's Workout

                    VStack(alignment: .leading, spacing: 12) {

                        Label(
                            "Today's Workout",
                            systemImage: "figure.run"
                        )
                        .font(.headline)
                        .foregroundStyle(Color.trainBlue)

                        let todaysWorkouts = workoutStore.workouts.filter {
                            Calendar.current.isDateInToday($0.date)
                        }

                        if todaysWorkouts.isEmpty {

                            Text("No workout logged yet")
                                .font(.title3.bold())

                            Text(
                                "Log your workout to keep track of your training."
                            )
                            .foregroundStyle(Color.secondary)

                        } else {

                            ForEach(todaysWorkouts) { workout in

                                editableRow(workout)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color.white)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 18)
                    )

                    // MARK: All Workouts

                    VStack(alignment: .leading, spacing: 12) {

                        Label(
                            "Your Workouts",
                            systemImage: "list.bullet"
                        )
                        .font(.headline)
                        .foregroundStyle(Color.trainBlue)

                        if workoutStore.workouts.isEmpty {

                            Text("No workouts logged yet.")
                                .foregroundStyle(Color.secondary)

                        } else {

                            Text("Tap a workout to edit or delete it.")
                                .font(.caption)
                                .foregroundStyle(Color.secondary)

                            ForEach(workoutStore.workouts.sorted {
                                $0.date > $1.date
                            }) { workout in

                                editableRow(workout)
                            }

                            if workoutStore.isLoadingMoreWorkouts {

                                ProgressView()
                                    .frame(maxWidth: .infinity)

                            } else if workoutStore.hasMoreWorkouts {

                                Button("Load More") {
                                    workoutStore.loadMoreWorkouts()
                                }
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.trainBlue)
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color.white)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 18)
                    )
                }
                .padding()
            }
            // Keeps the button on screen and adds room below the list for it
            .safeAreaInset(edge: .bottom, spacing: 0) {
                logWorkoutButton
            }
            .background(Color.trainBackground)
            .navigationTitle("Fitness")
            .sheet(isPresented: $showAddWorkout) {
                WorkoutFormView(
                    workoutStore: workoutStore,
                    measurementUnits: measurementUnits
                )
            }
            .sheet(item: $selectedWorkout) { workout in
                WorkoutFormView(
                    workoutStore: workoutStore,
                    measurementUnits: measurementUnits,
                    workoutToEdit: workout
                )
            }
        }
    }

    private var logWorkoutButton: some View {

        Button {
            showAddWorkout = true
        } label: {

            Label(
                "Log Workout",
                systemImage: "plus.circle.fill"
            )
            .fontWeight(.bold)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.trainBlue)
            .foregroundStyle(Color.white)
            .clipShape(
                RoundedRectangle(cornerRadius: 15)
            )
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Color.trainBackground)
    }

    private func editableRow(_ workout: WorkoutEntry) -> some View {

        Button {
            selectedWorkout = workout
        } label: {
            WorkoutRow(workout: workout)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens this workout to edit or delete")
    }
}

struct WorkoutRow: View {

    let workout: WorkoutEntry

    var body: some View {

        HStack(spacing: 15) {

            Image(systemName: iconForWorkout)
                .font(.title2)
                .foregroundStyle(Color.trainBlue)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {

                Text(workout.name)
                    .font(.headline)

                Text(workout.type)
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)

                Text(
                    "\(workout.duration) minutes"
                )
                .font(.caption)
                .foregroundStyle(Color.secondary)

                if let exerciseSummary = workout.exerciseSummary {

                    Text(exerciseSummary)
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
            }

            Spacer()

            Text(
                workout.date.formatted(
                    date: .abbreviated,
                    time: .shortened
                )
            )
            .font(.caption)
            .foregroundStyle(Color.secondary)
        }
        .padding(.vertical, 6)
    }

    private var iconForWorkout: String {

        switch workout.type {

        case "Strength", "Weight Training":
            return "dumbbell.fill"

        case "Cardio":
            return "heart.fill"

        case "Running":
            return "figure.run"

        case "Sports":
            return "sportscourt.fill"

        case "Mobility":
            return "figure.flexibility"

        default:
            return "figure.mixed.cardio"
        }
    }
}
// MARK: - WORKOUT FORM

// Adds a new workout, or edits one when workoutToEdit is set.
// startingWorkout fills in a new workout, but doesn't edit a saved one.
struct WorkoutFormView: View {

    @Environment(\.dismiss) private var dismiss

    @ObservedObject var workoutStore: WorkoutStore

    private let workoutToEdit: WorkoutEntry?
    private let startingType: String?
    private let startingNote: String?
    private let onSave: () -> Void
    private let weightUnit: WeightUnit

    @State private var workoutName: String
    @State private var workoutType: String
    @State private var duration: String
    @State private var workoutDate: Date
    @State private var exercises: [LoggedExercise]
    @State private var exerciseFormItem: ExerciseFormItem?
    @State private var showDeleteAlert = false

    private static let defaultTypes = [
        "Strength",
        "Cardio",
        "Running",
        "Sports",
        "Mobility",
        "Other"
    ]

    init(
        workoutStore: WorkoutStore,
        measurementUnits: String,
        workoutToEdit: WorkoutEntry? = nil,
        startingWorkout: WorkoutEntry? = nil,
        startingNote: String? = nil,
        onSave: @escaping () -> Void = {}
    ) {
        let details = workoutToEdit ?? startingWorkout

        self.workoutStore = workoutStore
        self.workoutToEdit = workoutToEdit
        self.startingType = details?.type
        self.startingNote = startingNote
        self.onSave = onSave
        self.weightUnit = WeightUnit(measurementUnits: measurementUnits)

        _workoutName = State(initialValue: details?.name ?? "")
        _workoutType = State(initialValue: details?.type ?? "Strength")
        _duration = State(
            initialValue: details.map { String($0.duration) } ?? ""
        )
        _workoutDate = State(initialValue: details?.date ?? Date())
        _exercises = State(initialValue: details?.exercises ?? [])
    }

    // Keeps types from sport plans, such as "Soccer", in the list
    private var workoutTypes: [String] {
        guard
            let startingType = startingType,
            !Self.defaultTypes.contains(startingType)
        else {
            return Self.defaultTypes
        }

        return [startingType] + Self.defaultTypes
    }

    private var trimmedName: String {
        workoutName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var validDuration: Int? {
        guard
            let minutes = Int(duration),
            (1...600).contains(minutes)
        else {
            return nil
        }

        return minutes
    }

    var body: some View {

        NavigationStack {

            Form {

                if let startingNote = startingNote {

                    Section {

                        Label(startingNote, systemImage: "info.circle")
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                }

                Section {

                    TextField(
                        "Workout Name",
                        text: $workoutName
                    )

                    Picker(
                        "Workout Type",
                        selection: $workoutType
                    ) {
                        ForEach(workoutTypes, id: \.self) {
                            Text($0)
                        }
                    }

                    TextField(
                        "Duration (minutes)",
                        text: $duration
                    )
                    .keyboardType(.numberPad)

                    DatePicker(
                        "Date",
                        selection: $workoutDate,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                } header: {
                    Text("Workout Information")
                } footer: {
                    Text("Enter a name and a duration from 1 to 600 minutes.")
                }

                exercisesSection

                Section {

                    Button(
                        workoutToEdit == nil ? "Save Workout" : "Save Changes"
                    ) {
                        save()
                    }
                    .fontWeight(.bold)
                    .disabled(trimmedName.isEmpty || validDuration == nil)
                }

                if workoutToEdit != nil {

                    Section {

                        Button("Delete Workout", role: .destructive) {
                            showDeleteAlert = true
                        }
                    }
                }
            }
            .navigationTitle(
                workoutToEdit == nil ? "Log Workout" : "Edit Workout"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(
                    placement: .cancellationAction
                ) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Delete Workout?", isPresented: $showDeleteAlert) {

                Button("Delete", role: .destructive) {
                    deleteWorkout()
                }

                Button("Cancel", role: .cancel) { }

            } message: {
                Text("This can't be undone.")
            }
            .sheet(item: $exerciseFormItem) { item in
                ExerciseFormView(
                    exercise: item.exercise,
                    recentExercises: LoggedExercise.recent(from: workoutStore.workouts),
                    unit: weightUnit,
                    onSave: saveExercise
                )
            }
        }
        // Stops a swipe from closing the form and losing changes
        .interactiveDismissDisabled()
    }

    private var exercisesSection: some View {

        Section {

            ForEach(exercises) { exercise in

                Button {
                    exerciseFormItem = ExerciseFormItem(exercise: exercise)
                } label: {

                    VStack(alignment: .leading, spacing: 4) {

                        Text(exercise.name)
                            .font(.headline)

                        Text(exercise.summary(unit: weightUnit))
                            .font(.subheadline)
                            .foregroundStyle(Color.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens this exercise to edit")
            }
            .onDelete { offsets in
                exercises.remove(atOffsets: offsets)
            }

            Button {
                exerciseFormItem = ExerciseFormItem(exercise: nil)
            } label: {
                Label("Add Exercise", systemImage: "plus")
            }
            .disabled(exercises.count >= ExerciseLimits.exercises)

        } header: {
            Text("Exercises (Optional)")
        } footer: {
            if exercises.count >= ExerciseLimits.exercises {
                Text("You can add up to \(ExerciseLimits.exercises) exercises.")
            } else if !exercises.isEmpty {
                Text("Tap an exercise to edit it, or swipe left to delete it.")
            }
        }
    }

    // Updates the form only. Firestore changes when the workout is saved.
    private func saveExercise(_ exercise: LoggedExercise) {

        if let index = exercises.firstIndex(where: { $0.id == exercise.id }) {
            exercises[index] = exercise
        } else if exercises.count < ExerciseLimits.exercises {
            exercises.append(exercise)
        }
    }

    private func save() {

        guard !trimmedName.isEmpty, let minutes = validDuration else {
            return
        }

        // Extra check so a future time is never saved
        let date = min(workoutDate, Date())

        if let workoutToEdit = workoutToEdit {
            workoutStore.updateWorkout(
                WorkoutEntry(
                    id: workoutToEdit.id,
                    name: trimmedName,
                    type: workoutType,
                    duration: minutes,
                    date: date,
                    exercises: exercises
                )
            )
        } else {
            workoutStore.addWorkout(
                name: trimmedName,
                type: workoutType,
                duration: minutes,
                date: date,
                exercises: exercises
            )
        }

        onSave()
        dismiss()
    }

    private func deleteWorkout() {

        if let workoutToEdit = workoutToEdit {
            workoutStore.deleteWorkout(id: workoutToEdit.id)
        }

        dismiss()
    }
}

// MARK: - PREVIEW

#Preview {
    ContentView()
}


// MARK: - SPRINT 5 NUTRITION ANALYTICS
struct Sprint5NutritionAnalytics: View {
    @ObservedObject var mealStore: MealStore
    @ObservedObject var profileStore: ProfileStore
    @State private var proteinMode = false

    private var days: [Date] {
        let calendar = Calendar.current
        return (0...6).reversed().compactMap {
            calendar.date(byAdding: .day, value: -$0, to: calendar.startOfDay(for: Date()))
        }
    }
    private func amount(_ day: Date) -> Int {
        max(0, proteinMode ? mealStore.totalProtein(on: day) : mealStore.totalCalories(on: day))
    }
    private var goal: Int {
        max(1, proteinMode ? profileStore.profile.proteinGoal : profileStore.profile.calorieGoal)
    }
    private var loggedDays: [Date] { days.filter { !mealStore.meals(on: $0).isEmpty } }
    private var average: Int {
        loggedDays.isEmpty ? 0 : loggedDays.reduce(0) { $0 + amount($1) } / loggedDays.count
    }
    private var scale: Double { Double(max(goal, days.map { amount($0) }.max() ?? 0)) }
    private var unit: String { proteinMode ? "g" : "kcal" }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Weekly Nutrition", systemImage: "chart.bar.xaxis").font(.headline)
            Text("Last seven days, including today").font(.caption).foregroundStyle(.secondary)
            Picker("Nutrient", selection: $proteinMode) {
                Text("Calories").tag(false)
                Text("Protein").tag(true)
            }.pickerStyle(.segmented)
            HStack {
                StatBox(title: "Logged-day avg", value: "\(average) \(unit)")
                StatBox(title: "Days logged", value: "\(loggedDays.count)/7")
                StatBox(title: "Target reached", value: "\(loggedDays.filter { amount($0) >= goal }.count)/7")
            }
            GeometryReader { geometry in
                ZStack(alignment: .bottom) {
                    HStack(alignment: .bottom, spacing: 5) {
                        ForEach(days, id: \.self) { day in
                            VStack(spacing: 3) {
                                Text("\(amount(day))").font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.6)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.trainBlue.opacity(mealStore.meals(on: day).isEmpty ? 0.15 : 0.85))
                                    .frame(height: max(2, (geometry.size.height - 20) * CGFloat(Double(amount(day)) / scale)))
                            }.frame(maxWidth: .infinity)
                            .accessibilityLabel(day.formatted(date: .abbreviated, time: .omitted))
                            .accessibilityValue("\(amount(day)) \(unit)")
                        }
                    }
                    Path { path in
                        let y = geometry.size.height - (geometry.size.height - 20) * CGFloat(Double(goal) / scale)
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                    }.stroke(Color.secondary, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .allowsHitTesting(false)
                }
            }.frame(height: 135)
            HStack(spacing: 5) {
                ForEach(days, id: \.self) { day in
                    Text(day.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.caption2).frame(maxWidth: .infinity)
                }
            }
            Text("Dashed line: current target of \(goal) \(unit). Unlogged days are not included in the average.")
                .font(.caption2).foregroundStyle(.secondary)
        }.padding().background(Color.white, in: RoundedRectangle(cornerRadius: 14))
    }
}


// MARK: - SPRINT 5 MEAL TOOLS

struct Sprint5MealTools: View {
    @ObservedObject var mealStore: MealStore
    @ObservedObject var profileStore: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @State private var favorites: [FoodEntry] = []
    @State private var query = ""
    @State private var todayOnly = false
    @State private var editing: FoodEntry?
    @State private var feedback = ""
    private var storageKey: String? {
        Auth.auth().currentUser.map { "trainfuel.sprint5.favorites." + $0.uid }
    }
    private var history: [FoodEntry] {
        mealStore.foods.filter { food in
            food.date >= (Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? .distantPast)
            && (!todayOnly || Calendar.current.isDateInToday(food.date))
            && (query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || food.name.localizedCaseInsensitiveContains(query.trimmingCharacters(in: .whitespacesAndNewlines)))
        }.sorted { $0.date > $1.date }
    }
    private var remainingCalories: Int {
        max(0, profileStore.profile.calorieGoal - mealStore.totalCalories(on: Date()))
    }
    private var remainingProtein: Int {
        max(0, profileStore.profile.proteinGoal - mealStore.totalProtein(on: Date()))
    }
    private var remainingCarbs: Int {
        max(0, profileStore.profile.carbsGoal - mealStore.totalCarbs(on: Date()))
    }
    private var remainingFat: Int {
        max(0, profileStore.profile.fatGoal - mealStore.totalFat(on: Date()))
    }
    private var suggestions: [FoodEntry] {
        let options = [
            FoodEntry(name: "Greek yogurt and berries", calories: 200, protein: 20, carbs: 25, fat: 2),
            FoodEntry(name: "Chicken and rice bowl", calories: 480, protein: 42, carbs: 55, fat: 10),
            FoodEntry(name: "Eggs and whole grain toast", calories: 350, protein: 20, carbs: 30, fat: 16),
            FoodEntry(name: "Salmon and potatoes", calories: 520, protein: 38, carbs: 42, fat: 22),
            FoodEntry(name: "Banana", calories: 105, protein: 1, carbs: 27, fat: 0),
            FoodEntry(name: "Cottage cheese", calories: 120, protein: 15, carbs: 6, fat: 4)
        ]
        return Array(options.filter { $0.calories <= remainingCalories }.sorted { score($0) > score($1) }.prefix(3))
    }
    private func score(_ food: FoodEntry) -> Double {
        let protein = Double(min(food.protein, remainingProtein)) / Double(max(1, remainingProtein))
        let carbs = Double(min(food.carbs, remainingCarbs)) / Double(max(1, remainingCarbs))
        let fat = Double(min(food.fat, remainingFat)) / Double(max(1, remainingFat))
        return protein * 2 + carbs + fat
    }
    private func saveFavorites() {
        guard let key = storageKey, let data = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
    private func favorite(_ food: FoodEntry) {
        guard storageKey != nil else { return }
        if !favorites.contains(where: { $0.name == food.name && $0.calories == food.calories && $0.protein == food.protein && $0.carbs == food.carbs && $0.fat == food.fat }) {
            favorites.append(food)
            saveFavorites()
        }
        feedback = "Saved \(food.name)"
    }
    private func log(_ food: FoodEntry) {
        guard Auth.auth().currentUser != nil else { feedback = "Sign in to log meals."; return }
        mealStore.addMeal(FoodEntry(name: food.name, calories: food.calories, protein: food.protein, carbs: food.carbs, fat: food.fat))
        feedback = "Added \(food.name) to today"
    }
    private func mealLabel(_ food: FoodEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(food.name).font(.subheadline.bold())
            Text("\(food.calories) kcal · P \(food.protein)g · C \(food.carbs)g · F \(food.fat)g")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    var body: some View {
        NavigationStack {
            List {
                if !feedback.isEmpty {
                    Text(feedback).font(.caption).foregroundStyle(Color.trainBlue)
                }
                Section("Favorite Meals") {
                    if favorites.isEmpty {
                        Text("Save a meal from your history using the star button.").foregroundStyle(.secondary)
                    }
                    ForEach(favorites) { food in
                        HStack {
                            mealLabel(food)
                            Spacer()
                            Button { log(food) } label: {
                                Image(systemName: "plus.circle.fill").font(.title2)
                            }.buttonStyle(.borderless).accessibilityLabel("Log \(food.name) again")
                        }
                    }.onDelete { offsets in
                        favorites.remove(atOffsets: offsets)
                        saveFavorites()
                    }
                    Text("Favorites are saved on this device for your account.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Smart Meal Suggestions") {
                    Text("\(remainingCalories) kcal · \(remainingProtein)g protein · \(remainingCarbs)g carbs · \(remainingFat)g fat remaining")
                        .font(.caption).foregroundStyle(.secondary)
                    if suggestions.isEmpty {
                        Text("No sample meals fit your remaining calorie target.").foregroundStyle(.secondary)
                    }
                    ForEach(suggestions, id: \.name) { food in
                        HStack {
                            mealLabel(food)
                            Spacer()
                            Button { log(food) } label: {
                                Image(systemName: "plus.circle")
                            }.buttonStyle(.borderless).accessibilityLabel("Log suggested \(food.name)")
                        }
                    }
                    Text("Rule-based suggestions with estimated portions and macros; adjust entries as needed.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Meal History") {
                    TextField("Search meals by name", text: $query)
                    Toggle("Today only", isOn: $todayOnly)
                    if history.isEmpty {
                        Text("No matching meals in the last 30 days.").foregroundStyle(.secondary)
                    }
                    ForEach(history) { food in
                        HStack {
                            VStack(alignment: .leading) {
                                mealLabel(food)
                                Text(food.date.formatted(date: .abbreviated, time: .omitted)).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { favorite(food) } label: {
                                Image(systemName: "star").foregroundStyle(Color.trainBlue)
                            }.buttonStyle(.borderless).accessibilityLabel("Favorite \(food.name)")
                            Button { editing = food } label: {
                                Image(systemName: "pencil").foregroundStyle(Color.trainBlue)
                            }.buttonStyle(.borderless).accessibilityLabel("Edit \(food.name)")
                        }
                    }
                }
            }
            .navigationTitle("Meal Tools")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .sheet(item: $editing) { food in
                Sprint5EditMeal(mealStore: mealStore, food: food)
            }
            .onAppear {
                if let key = storageKey, let data = UserDefaults.standard.data(forKey: key),
                   let saved = try? JSONDecoder().decode([FoodEntry].self, from: data) {
                    favorites = saved
                } else { favorites = [] }
            }
        }
    }
}

struct Sprint5EditMeal: View {
    @ObservedObject var mealStore: MealStore
    let food: FoodEntry
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var calories: String
    @State private var protein: String
    @State private var carbs: String
    @State private var fat: String
    @State private var saving = false
    @State private var failed = false

    init(mealStore: MealStore, food: FoodEntry) {
        self.mealStore = mealStore
        self.food = food
        _name = State(initialValue: food.name)
        _calories = State(initialValue: String(food.calories))
        _protein = State(initialValue: String(food.protein))
        _carbs = State(initialValue: String(food.carbs))
        _fat = State(initialValue: String(food.fat))
    }
    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        [calories, protein, carbs, fat].allSatisfy { (Int($0) ?? -1) >= 0 }
    }
    var body: some View {
        NavigationStack {
            Form {
                TextField("Meal name", text: $name)
                TextField("Calories", text: $calories).keyboardType(.numberPad)
                TextField("Protein (g)", text: $protein).keyboardType(.numberPad)
                TextField("Carbs (g)", text: $carbs).keyboardType(.numberPad)
                TextField("Fat (g)", text: $fat).keyboardType(.numberPad)
                if failed { Text("Could not save. Check your connection and try again.").foregroundStyle(.red) }
                Button(saving ? "Saving…" : "Save Changes") {
                    guard let c = Int(calories), let p = Int(protein), let cb = Int(carbs), let f = Int(fat), valid else { return }
                    saving = true
                    failed = false
                    let updated = FoodEntry(id: food.id, name: name.trimmingCharacters(in: .whitespacesAndNewlines), calories: c, protein: p, carbs: cb, fat: f, date: food.date)
                    mealStore.updateSprint5Meal(updated) { success in
                        saving = false
                        if success { dismiss() } else { failed = true }
                    }
                }.disabled(!valid || saving)
            }
            .navigationTitle("Edit Meal")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(saving) } }
        }
    }
}
