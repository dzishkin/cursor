import SwiftUI
import CoreData

struct WorkoutExecutionView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Workout.createdAt, ascending: false)],
        animation: .default)
    private var workouts: FetchedResults<Workout>
    
    @State private var selectedWorkout: Workout?
    @State private var isWorkoutActive = false
    @State private var currentExerciseIndex = 0
    @State private var workoutStartTime = Date()
    @State private var exerciseStartTime = Date()
    @State private var totalWorkoutTime = 0
    @State private var currentExerciseTime = 0
    @State private var timer: Timer?
    @State private var showingWorkoutSelection = false
    @State private var showingWorkoutComplete = false
    
    var body: some View {
        NavigationView {
            VStack {
                if isWorkoutActive {
                    ActiveWorkoutView(
                        workout: selectedWorkout!,
                        currentExerciseIndex: $currentExerciseIndex,
                        totalWorkoutTime: $totalWorkoutTime,
                        currentExerciseTime: $currentExerciseTime,
                        onWorkoutComplete: completeWorkout
                    )
                } else {
                    VStack(spacing: 30) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                        
                        Text("Выберите тренировку для выполнения")
                            .font(.title2)
                            .fontWeight(.medium)
                            .multilineTextAlignment(.center)
                        
                        if workouts.isEmpty {
                            Text("Сначала создайте тренировку")
                                .font(.body)
                                .foregroundColor(.secondary)
                        } else {
                            Button("Начать тренировку") {
                                showingWorkoutSelection = true
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Выполнение")
            .sheet(isPresented: $showingWorkoutSelection) {
                WorkoutSelectionView(workouts: Array(workouts)) { workout in
                    startWorkout(workout)
                }
            }
            .sheet(isPresented: $showingWorkoutComplete) {
                WorkoutCompleteView(
                    workout: selectedWorkout!,
                    duration: totalWorkoutTime,
                    onDismiss: {
                        showingWorkoutComplete = false
                        resetWorkout()
                    }
                )
            }
        }
    }
    
    private func startWorkout(_ workout: Workout) {
        selectedWorkout = workout
        isWorkoutActive = true
        currentExerciseIndex = 0
        workoutStartTime = Date()
        exerciseStartTime = Date()
        totalWorkoutTime = 0
        currentExerciseTime = 0
        
        startTimer()
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            totalWorkoutTime = Int(Date().timeIntervalSince(workoutStartTime))
            currentExerciseTime = Int(Date().timeIntervalSince(exerciseStartTime))
        }
    }
    
    private func completeWorkout() {
        timer?.invalidate()
        timer = nil
        isWorkoutActive = false
        showingWorkoutComplete = true
        
        // Сохраняем историю тренировки
        saveWorkoutHistory()
    }
    
    private func resetWorkout() {
        selectedWorkout = nil
        currentExerciseIndex = 0
        totalWorkoutTime = 0
        currentExerciseTime = 0
    }
    
    private func saveWorkoutHistory() {
        guard let workout = selectedWorkout else { return }
        
        let history = WorkoutHistory(context: viewContext)
        history.id = UUID()
        history.workout = workout
        history.completedAt = Date()
        history.duration = Int32(totalWorkoutTime)
        history.notes = nil // Можно добавить поле для заметок после тренировки
        
        // Копируем упражнения в историю
        if let exercises = workout.exercises?.allObjects as? [Exercise] {
            for exercise in exercises {
                let historyExercise = Exercise(context: viewContext)
                historyExercise.id = UUID()
                historyExercise.name = exercise.name
                historyExercise.category = exercise.category
                historyExercise.description = exercise.description
                historyExercise.notes = exercise.notes
                historyExercise.workoutHistory = history
                
                // Копируем подходы
                if let sets = exercise.sets?.allObjects as? [ExerciseSet] {
                    for set in sets {
                        let historySet = ExerciseSet(context: viewContext)
                        historySet.id = UUID()
                        historySet.order = set.order
                        historySet.plannedReps = set.plannedReps
                        historySet.plannedWeight = set.plannedWeight
                        historySet.actualReps = set.actualReps
                        historySet.actualWeight = set.actualWeight
                        historySet.completed = set.completed
                        historySet.notes = set.notes
                        historySet.exercise = historyExercise
                    }
                }
            }
        }
        
        // Рассчитываем общий объем
        history.totalVolume = calculateTotalVolume(for: workout)
        
        do {
            try viewContext.save()
        } catch {
            print("Error saving workout history: \(error)")
        }
    }
    
    private func calculateTotalVolume(for workout: Workout) -> Double {
        var totalVolume = 0.0
        
        if let exercises = workout.exercises?.allObjects as? [Exercise] {
            for exercise in exercises {
                if let sets = exercise.sets?.allObjects as? [ExerciseSet] {
                    for set in sets {
                        if set.completed {
                            totalVolume += set.actualWeight * Double(set.actualReps)
                        }
                    }
                }
            }
        }
        
        return totalVolume
    }
}

struct WorkoutSelectionView: View {
    let workouts: [Workout]
    let onSelect: (Workout) -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            List(workouts, id: \.id) { workout in
                Button(action: {
                    onSelect(workout)
                    dismiss()
                }) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.name ?? "Без названия")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text("Упражнений: \(workout.exercises?.count ?? 0)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            .navigationTitle("Выберите тренировку")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    WorkoutExecutionView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}