import SwiftUI

// Sprint 3: deterministic templates; educational guidance, not individualized medical advice.
struct PlannedExercise: Identifiable {
    let id: String
    let prescription: String
    // Only lifts change with the goal. Jumps, drills and timed exercises don't.
    let isLift: Bool
    init(_ id: String, _ prescription: String, isLift: Bool = false) {
        self.id = id; self.prescription = prescription; self.isLift = isLift
    }
}
struct PlannedSession: Identifiable {
    let id: String
    let focus: String
    let minutes: Int
    let exercises: [PlannedExercise]
    init(_ id: String, _ focus: String, _ minutes: Int, _ exercises: [PlannedExercise]) {
        self.id = id; self.focus = focus; self.minutes = minutes; self.exercises = exercises
    }
}

// MARK: - Logging a planned session

struct PlannedSetsAndReps {
    let sets: Int
    let reps: Int
    let isEachLeg: Bool
}

extension PlannedExercise {

    // Reads "3 x 8", "3 x 8-12", "3 x 8/leg" and "4 x 4 reps". A tip can follow a comma.
    // Returns nil for anything else, such as "3 x 25 sec", instead of guessing.
    var setsAndReps: PlannedSetsAndReps? {
        let textBeforeTip = prescription.components(separatedBy: ",")[0]
        let parts = textBeforeTip.components(separatedBy: " x ")

        guard parts.count == 2, let sets = Int(parts[0]) else {
            return nil
        }

        var repsText = parts[1]
        let isEachLeg = repsText.hasSuffix("/leg")

        if isEachLeg {
            repsText.removeLast("/leg".count)
        } else if repsText.hasSuffix(" reps") {
            repsText.removeLast(" reps".count)
        }

        // A range has two numbers, and the first one is used
        let repsParts = repsText.components(separatedBy: "-")
        let repsNumbers = repsParts.compactMap { Int($0) }

        guard
            repsNumbers.count == repsParts.count,
            repsNumbers.count <= 2,
            let reps = repsNumbers.first,
            ExerciseLimits.sets.contains(sets),
            ExerciseLimits.reps.contains(reps)
        else {
            return nil
        }

        return PlannedSetsAndReps(sets: sets, reps: reps, isEachLeg: isEachLeg)
    }
}

// Holds a filled-in workout until the user saves or cancels it.
struct PlannedWorkoutItem: Identifiable {
    let id = UUID()
    let workout: WorkoutEntry
    let note: String

    init(session: PlannedSession, sport: String, previousWorkouts: [WorkoutEntry]) {

        let exercises = session.exercises.compactMap { planned -> LoggedExercise? in
            guard let details = planned.setsAndReps else {
                return nil
            }

            let name = details.isEachLeg ? "\(planned.id) (each leg)" : planned.id
            let weightKg = LoggedExercise.lastWeightKg(for: name, in: previousWorkouts)

            return LoggedExercise(
                name: name,
                sets: (0..<details.sets).map { _ in
                    LoggedSet(reps: details.reps, weightKg: weightKg)
                }
            )
        }

        workout = WorkoutEntry(
            name: session.id,
            type: sport,
            duration: session.minutes,
            date: Date(),
            exercises: exercises
        )

        note = Self.note(
            for: exercises,
            leftOutExercises: exercises.count < session.exercises.count
        )
    }

    private static func note(
        for exercises: [LoggedExercise],
        leftOutExercises: Bool
    ) -> String {
        var sentences = ["Filled in from your plan. Check that the details match what you did."]

        if exercises.contains(where: { $0.sets.first?.weightKg != nil }) {
            sentences.append("Weights are from the last time you logged each exercise.")
        }

        if leftOutExercises {
            sentences.append("Timed and some other exercises aren't included.")
        }

        return sentences.joined(separator: " ")
    }
}

// Pure functions make the recommendations easy to unit test.
enum SportCoach {
    static func templates(_ sport: String) -> [PlannedSession] {
        switch sport {
        case "Soccer": return [
            PlannedSession("Soccer Speed & Agility", "Acceleration and direction changes", 40, [.init("Dynamic warm-up", "8 min"), .init("Short accelerations", "6 x 15 m, full recovery"), .init("Cone changes of direction", "4 x 4 reps"), .init("Cooldown walk", "5 min")]),
            PlannedSession("Soccer Strength", "Lower-body strength and stability", 45, [.init("Goblet squat", "3 x 8", isLift: true), .init("Reverse lunge", "3 x 8/leg", isLift: true), .init("Calf raise", "3 x 12", isLift: true), .init("Side plank", "3 x 25 sec/side")]),
            PlannedSession("Soccer Endurance", "Aerobic conditioning", 35, [.init("Easy warm-up", "8 min"), .init("Conversational run", "20 min"), .init("Walk and stretch", "7 min")])]
        case "Basketball": return [
            PlannedSession("Basketball Agility", "Lateral movement and quick feet", 40, [.init("Dynamic warm-up", "8 min"), .init("Defensive slides", "5 x 20 sec"), .init("Shuttle runs", "5 reps"), .init("Cooldown", "5 min")]),
            PlannedSession("Basketball Power", "Landing mechanics and strength", 45, [.init("Step-ups", "3 x 8/leg", isLift: true), .init("Squat jumps", "3 x 5, controlled landings"), .init("Dumbbell row", "3 x 10", isLift: true), .init("Dead bug", "3 x 10")]),
            PlannedSession("Basketball Conditioning", "Repeated efforts", 35, [.init("Warm-up", "8 min"), .init("Court intervals", "8 x 20 sec with 60 sec easy"), .init("Cooldown", "5 min")])]
        case "Football": return [
            PlannedSession("Football Acceleration", "Short-distance speed", 40, [.init("Dynamic warm-up", "10 min"), .init("10 m starts", "6 reps, full recovery"), .init("20 m accelerations", "4 reps"), .init("Cooldown", "5 min")]),
            PlannedSession("Football Strength", "Total-body strength", 50, [.init("Squat variation", "3 x 6-8", isLift: true), .init("Push-ups", "3 x 8-12", isLift: true), .init("Dumbbell row", "3 x 10", isLift: true), .init("Farmer carry", "3 x 30 sec")]),
            PlannedSession("Football Mobility", "Recovery and movement quality", 30, [.init("Mobility circuit", "10 min"), .init("Easy cycling", "15 min"), .init("Stretching", "5 min")])]
        case "Running": return [
            PlannedSession("Running Easy Run", "Aerobic base", 35, [.init("Brisk walk", "5 min"), .init("Conversational run", "20-25 min"), .init("Walk cooldown", "5 min")]),
            PlannedSession("Running Strength", "Supporting muscles and stability", 40, [.init("Split squat", "3 x 8/leg", isLift: true), .init("Glute bridge", "3 x 12", isLift: true), .init("Calf raise", "3 x 12", isLift: true), .init("Plank", "3 x 30 sec")]),
            PlannedSession("Running Intervals", "Controlled pace changes", 35, [.init("Easy jog", "10 min"), .init("Moderate intervals", "5 x 1 min with 2 min easy"), .init("Cooldown jog", "5 min")])]
        case "Volleyball": return [
            PlannedSession("Volleyball Jump Skills", "Controlled takeoff and landing", 40, [.init("Dynamic warm-up", "8 min"), .init("Landing practice", "3 x 5"), .init("Low jump practice", "3 x 5"), .init("Lateral shuffle", "4 x 20 sec")]),
            PlannedSession("Volleyball Strength", "Leg and shoulder stability", 45, [.init("Goblet squat", "3 x 8", isLift: true), .init("Single-leg RDL", "3 x 8/leg", isLift: true), .init("Band external rotation", "3 x 12"), .init("Side plank", "3 x 25 sec")]),
            PlannedSession("Volleyball Footwork", "Approach and court movement", 35, [.init("Warm-up", "8 min"), .init("Approach footwork", "5 x 4 reps"), .init("Side-to-side shuffle", "5 x 20 sec"), .init("Cooldown", "5 min")])]
        default: return [PlannedSession("General Fitness", "Movement and consistency", 30, [.init("Brisk walk", "15 min"), .init("Bodyweight squat", "3 x 10", isLift: true), .init("Push-ups", "3 x 8", isLift: true)])]
        }
    }
    static func weeklyPlan(_ sport: String, goal: String, days: Int) -> [PlannedSession] {
        let dayCount = max(1, min(days, 7))
        if sport == "Weight Training" {
            return weightTrainingPlan(goal: goal, days: dayCount)
        }

        let sessions = orderedSessions(sport, goal: goal)
        let startsWithLifts = sessions[0].exercises.contains { $0.isLift }

        return (0..<dayCount).map { day in
            // Avoids the same strength session on Sunday and Monday
            if day == 6 && startsWithLifts && sessions.count > 1 {
                return sessions[1]
            }
            return sessions[day % sessions.count]
        }
    }

    // MARK: - Goals for other sports

    // Puts the session that best fits the goal first, and keeps the others in order.
    private static func orderedSessions(_ sport: String, goal: String) -> [PlannedSession] {
        var sessions = templates(sport).map { adjustedSession($0, goal: goal) }

        if let firstName = firstSessionName(sport, goal: goal),
           let index = sessions.firstIndex(where: { $0.id == firstName }) {
            let firstSession = sessions.remove(at: index)
            sessions.insert(firstSession, at: 0)
        }

        return sessions
    }

    // Returns nil when the goal keeps the usual order.
    private static func firstSessionName(_ sport: String, goal: String) -> String? {
        switch (goal, sport) {
        case ("Build Muscle", "Basketball"): return "Basketball Power"
        case ("Build Muscle", "Soccer"), ("Build Muscle", "Football"),
             ("Build Muscle", "Running"), ("Build Muscle", "Volleyball"):
            return "\(sport) Strength"
        case ("Lose Fat", "Soccer"): return "Soccer Endurance"
        case ("Lose Fat", "Basketball"): return "Basketball Conditioning"
        case ("Lose Fat", "Football"): return "Football Strength"
        case ("Lose Fat", "Running"): return "Running Easy Run"
        case ("Lose Fat", "Volleyball"): return "Volleyball Footwork"
        default: return nil
        }
    }

    // Changes the lifts and time to match the goal. Sessions without lifts stay the same.
    private static func adjustedSession(_ session: PlannedSession, goal: String) -> PlannedSession {
        guard session.exercises.contains(where: { $0.isLift }) else {
            return session
        }

        let setsAndReps: String
        let minutesChange: Int

        switch goal {
        case "Build Muscle":
            (setsAndReps, minutesChange) = ("3 x 8-12", 0)
        case "Lose Fat":
            // 10 minutes longer for the easy cardio
            (setsAndReps, minutesChange) = ("3 x 8-12", 10)
        case "Maintain Weight":
            // General Fitness is already short
            (setsAndReps, minutesChange) = ("2 x 8-12", session.id == "General Fitness" ? -5 : -10)
        default:
            // Improve Performance, or no recognized goal
            return session
        }

        var exercises = session.exercises.map { exercise -> PlannedExercise in
            guard exercise.isLift else {
                return exercise
            }

            let eachLeg = exercise.prescription.hasSuffix("/leg") ? "/leg" : ""
            return PlannedExercise(exercise.id, setsAndReps + eachLeg, isLift: true)
        }

        if goal == "Lose Fat" {
            exercises.append(PlannedExercise("Easy cardio", "10 min"))
        }

        return PlannedSession(session.id, session.focus, session.minutes + minutesChange, exercises)
    }

    // MARK: - Weight Training

    // The calendar places sessions on back-to-back days, so the order spaces out the main muscle groups.
    private static func weightTrainingPlan(goal: String, days: Int) -> [PlannedSession] {
        func lifting(_ name: String, _ focus: String, main: [String], extra: [String]) -> PlannedSession {
            liftingSession(name, focus, main: main, extra: extra, goal: goal)
        }

        let fullBody = lifting("Full Body", "Total-body strength",
                               main: ["Goblet squat", "Dumbbell bench press"],
                               extra: ["Dumbbell row", "Romanian deadlift"])
        let upper = lifting("Upper", "Chest, back and shoulders",
                            main: ["Dumbbell bench press", "Seated cable row"],
                            extra: ["Dumbbell shoulder press", "Lat pulldown"])
        let push = lifting("Push", "Chest, shoulders and triceps",
                           main: ["Dumbbell bench press", "Dumbbell shoulder press"],
                           extra: ["Incline push-up", "Triceps pressdown"])
        let pull = lifting("Pull", "Back and biceps",
                           main: ["Lat pulldown", "Seated cable row"],
                           extra: ["Face pull", "Biceps curl"])
        let legs = lifting("Legs", "Quads, hamstrings, glutes and calves",
                           main: ["Leg press", "Romanian deadlift"],
                           extra: ["Leg curl", "Calf raise"])
        let mobility = PlannedSession("Mobility", "Easy movement and recovery", 25, [
            .init("Easy walk", "10 min"),
            .init("Mobility exercises", "10 min"),
            .init("Gentle stretching", "5 min")
        ])

        switch days {
        case 1: return [fullBody]
        case 2: return [upper, legs]
        case 3: return [push, pull, legs]
        case 4: return [upper, legs, upper, legs]
        case 5: return [push, pull, legs, upper, legs]
        case 6: return [push, pull, legs, upper, legs, mobility]
        default: return [push, pull, legs, upper, legs, mobility, mobility]
        }
    }

    private static func liftingSession(
        _ name: String,
        _ focus: String,
        main: [String],
        extra: [String],
        goal: String
    ) -> PlannedSession {
        let mainSets: String
        let extraSets: String
        let minutes: Int

        switch goal {
        case "Improve Performance":
            (mainSets, extraSets, minutes) = ("4 x 4-6", "3 x 8-10", 55)
        case "Build Muscle":
            (mainSets, extraSets, minutes) = ("3 x 8-12", "3 x 8-12", 45)
        case "Lose Fat":
            // Same lifting as Build Muscle, plus 10 minutes of cardio.
            (mainSets, extraSets, minutes) = ("3 x 8-12", "3 x 8-12", 55)
        default:
            // Maintain Weight, or no recognized goal.
            (mainSets, extraSets, minutes) = ("2 x 8-12", "2 x 8-12", 35)
        }

        var exercises = [PlannedExercise("Warm-up and lighter practice sets", "8 min")]
        exercises += main.map { PlannedExercise($0, "\(mainSets), stop with about 2 good reps left") }
        exercises += extra.map { PlannedExercise($0, extraSets) }
        if goal == "Lose Fat" {
            exercises.append(PlannedExercise("Easy cardio", "10 min"))
        }

        return PlannedSession(name, focus, minutes, exercises)
    }

    static func trainingNote(_ sport: String, goal: String) -> String? {
        if sport == "Weight Training" {
            guard goal == "Improve Performance" else { return nil }
            return "If you can't do 4-6 reps of a main lift with good form, use a lighter weight and do 8-10 reps."
        }

        let firstText = firstSessionName(sport, goal: goal).map { "\($0) comes first. " } ?? ""

        switch goal {
        case "Build Muscle":
            return "Build Muscle: \(firstText)Lifts use 3 x 8-12."
        case "Lose Fat":
            return "Lose Fat: \(firstText)Lifts use 3 x 8-12, followed by 10 min of easy cardio."
        case "Maintain Weight":
            return "Maintain Weight: Lifts use 2 x 8-12, and sessions with lifts are shorter."
        case "Improve Performance":
            return "Improve Performance: This is the standard plan."
        default:
            return nil
        }
    }

    static func fueling(_ sport: String) -> [String] {
        let shared = ["Include protein and carbohydrates in meals after training.", "Drink fluids regularly; replace extra losses during long or hot sessions."]
        switch sport {
        case "Soccer": return ["Before a long practice, choose a familiar carbohydrate-rich meal or snack.", "After extended field sessions, replenish carbohydrates and fluids."] + shared
        case "Basketball": return ["Fuel repeated court efforts with carbohydrates across the day.", "Pack an easy snack between practices or games."] + shared
        case "Football": return ["Eat enough overall to support demanding strength and field sessions.", "Include protein-containing foods across meals."] + shared
        case "Running": return ["For longer runs, plan carbohydrate fueling appropriate to duration.", "Practice race-day foods during training, not for the first time on race day."] + shared
        case "Volleyball": return ["Have a familiar snack before long practices or tournaments.", "Eat regular meals to support repeated jumping and court sessions."] + shared
        default: return shared
        }
    }
    static func recovery(_ sport: String, soreness: Int, sleep: Int) -> String {
        if soreness >= 4 || sleep <= 5 { return "Consider an easier session or rest today. Prioritize sleep and recovery." }
        if soreness == 3 || sleep <= 6 { return "Keep intensity moderate and focus on technique and warm-up." }
        return "If you feel ready, follow your plan and adjust effort to how you feel."
    }
}

struct TrainingPlanView: View {
    @ObservedObject var profileStore: ProfileStore
    @ObservedObject var workoutStore: WorkoutStore
    @ObservedObject var mealStore: MealStore
    @ObservedObject var noteStore: NoteStore
    @ObservedObject var dailyLogStore: DailyLogStore
    @State private var selectedSection = 0
    @State private var completedName: String? = nil
    @State private var plannedWorkout: PlannedWorkoutItem?
    @State private var savedWorkoutName: String?
    private var sport: String { profileStore.profile.sport }
    private var soreness: Int { dailyLogStore.todayLog.soreness ?? DailyLog.defaultSoreness }
    private var sleep: Int { dailyLogStore.todayLog.sleepHours ?? DailyLog.defaultSleepHours }
    private var goal: String { profileStore.profile.goal }
    private var plan: [PlannedSession] { SportCoach.weeklyPlan(sport, goal: goal, days: profileStore.profile.trainingDays) }
    private var weekWorkouts: [WorkoutEntry] {
        let calendar = Calendar.current
        return workoutStore.workouts.filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .weekOfYear) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Your \(sport) Coach").font(.largeTitle.bold())
                        Text("\(profileStore.profile.trainingDays) sessions/week · \(profileStore.profile.goal)").foregroundStyle(.secondary)
                        Text("\(weekWorkouts.count) workouts logged this week").font(.subheadline).foregroundStyle(.blue)
                    }
                    Picker("Coach section", selection: $selectedSection) {
                        Text("Training").tag(0)
                        Text("Fueling").tag(1)
                        Text("Recovery").tag(2)
                        Text("Calendar").tag(3)
                    }.pickerStyle(.segmented)
                    if selectedSection == 0 { trainingContent }
                    else if selectedSection == 1 { fuelingContent }
                    else if selectedSection == 2 { recoveryContent }
                    else { TrainingCalendarView(profileStore: profileStore, workoutStore: workoutStore, mealStore: mealStore, noteStore: noteStore, dailyLogStore: dailyLogStore) }
                    Text("Starter recommendations for general education. Adapt exercise difficulty to your ability and seek qualified guidance for injuries or medical nutrition needs.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding()
            }
            .navigationTitle("TrainFuel Plan")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Workout logged", isPresented: Binding(get: { completedName != nil }, set: { if !$0 { completedName = nil } })) {
                Button("OK") { completedName = nil }
            } message: { Text("Your workout was added to the Fitness and Progress history.") }
            // Waits until the form closes before showing "Workout logged"
            .sheet(item: $plannedWorkout, onDismiss: showSavedMessage) { item in
                WorkoutFormView(
                    workoutStore: workoutStore,
                    measurementUnits: profileStore.profile.measurementUnits,
                    startingWorkout: item.workout,
                    startingNote: item.note,
                    onSave: { savedWorkoutName = item.workout.name }
                )
            }
        }
    }
    // Does nothing after Cancel, because there's no saved name
    private func showSavedMessage() {
        completedName = savedWorkoutName
        savedWorkoutName = nil
    }
    private var trainingContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Suggested Weekly Sessions").font(.title3.bold())
            if let note = SportCoach.trainingNote(sport, goal: goal) {
                Label(note, systemImage: "info.circle")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(Array(plan.enumerated()), id: \.offset) { index, session in
                VStack(alignment: .leading, spacing: 10) {
                    Text("Session \(index + 1): \(session.id)").font(.headline)
                    Text("\(session.focus) · ~\(session.minutes) min").font(.subheadline).foregroundStyle(.secondary)
                    ForEach(session.exercises) { exercise in
                        HStack(alignment: .top) {
                            Text(exercise.id)
                            Spacer(minLength: 8)
                            Text(exercise.prescription).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                        }.font(.subheadline)
                    }
                    Button {
                        plannedWorkout = PlannedWorkoutItem(
                            session: session,
                            sport: sport,
                            previousWorkouts: workoutStore.workouts
                        )
                    } label: {
                        Label("Log Completed Workout", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                }.padding().background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }
    private var fuelingContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Fueling for \(sport)").font(.title3.bold())
            Text("Current goals: \(profileStore.profile.calorieGoal) kcal and \(profileStore.profile.proteinGoal) g protein/day")
                .font(.subheadline).foregroundStyle(.secondary)
            ForEach(SportCoach.fueling(sport), id: \.self) { tip in
                Label(tip, systemImage: "fork.knife.circle").padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }
            Text("Targets above are your saved profile goals, not newly calculated medical prescriptions.").font(.caption).foregroundStyle(.secondary)
        }
    }
    private var recoveryContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Daily Recovery Check-in").font(.title3.bold())
            VStack(alignment: .leading) {
                Text("Muscle soreness: \(soreness)/5")
                Slider(value: Binding(get: { Double(soreness) }, set: { dailyLogStore.setSoreness(Int($0)) }), in: 1...5, step: 1)
                Text("Sleep last night: \(sleep) hours")
                Stepper("Hours slept", value: Binding(get: { sleep }, set: { dailyLogStore.setSleepHours($0) }), in: 0...14)
            }
            .disabled(!dailyLogStore.hasLoadedToday)
            .padding().background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            Label(SportCoach.recovery(sport, soreness: soreness, sleep: sleep), systemImage: "heart.text.square")
                .padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            Text("This check-in is saved to your account for today.").font(.caption).foregroundStyle(.secondary)
        }
    }
}
