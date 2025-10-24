import SwiftUI
import CoreData

struct ActiveWorkoutView: View {
    let workout: Workout
    @Binding var currentExerciseIndex: Int
    @Binding var totalWorkoutTime: Int
    @Binding var currentExerciseTime: Int
    let onWorkoutComplete: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingCompleteAlert = false
    @State private var showingSkipAlert = false
    
    private var exercises: [Exercise] {
        guard let exercises = workout.exercises?.allObjects as? [Exercise] else { return [] }
        return exercises.sorted { $0.order < $1.order }
    }
    
    private var currentExercise: Exercise? {
        guard currentExerciseIndex < exercises.count else { return nil }
        return exercises[currentExerciseIndex]
    }
    
    private var totalVolume: Double {
        var volume = 0.0
        for exercise in exercises {
            if let sets = exercise.sets?.allObjects as? [ExerciseSet] {
                for set in sets {
                    if set.completed {
                        volume += set.actualWeight * Double(set.actualReps)
                    }
                }
            }
        }
        return volume
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Заголовок с таймерами
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Общее время")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(formatTime(totalWorkoutTime))
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Упражнение")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(formatTime(currentExerciseTime))
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                }
                
                HStack {
                    VStack(alignment: .leading) {
                        Text("Общий объем")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(Int(totalVolume)) кг")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                    }
                    
                    Spacer()
                    
                    Text("\(currentExerciseIndex + 1) из \(exercises.count)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            
            if let exercise = currentExercise {
                // Прогресс-бар
                ProgressView(value: Double(currentExerciseIndex), total: Double(exercises.count))
                    .progressViewStyle(LinearProgressViewStyle())
                    .padding(.horizontal)
                
                // Текущее упражнение
                ExerciseExecutionView(
                    exercise: exercise,
                    onExerciseComplete: completeCurrentExercise,
                    onSkipExercise: skipCurrentExercise
                )
            } else {
                // Тренировка завершена
                VStack(spacing: 20) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.green)
                    
                    Text("Тренировка завершена!")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Общий объем: \(Int(totalVolume)) кг")
                        .font(.title3)
                        .foregroundColor(.blue)
                    
                    Button("Завершить тренировку") {
                        onWorkoutComplete()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .padding()
            }
        }
        .navigationTitle(workout.name ?? "Тренировка")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Завершить") {
                    showingCompleteAlert = true
                }
                .foregroundColor(.red)
            }
        }
        .alert("Завершить тренировку?", isPresented: $showingCompleteAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Завершить", role: .destructive) {
                onWorkoutComplete()
            }
        } message: {
            Text("Вы уверены, что хотите завершить тренировку? Все данные будут сохранены.")
        }
    }
    
    private func completeCurrentExercise() {
        if currentExerciseIndex < exercises.count - 1 {
            currentExerciseIndex += 1
            // Сброс таймера упражнения
        } else {
            // Последнее упражнение завершено
        }
    }
    
    private func skipCurrentExercise() {
        if currentExerciseIndex < exercises.count - 1 {
            currentExerciseIndex += 1
        } else {
            // Последнее упражнение пропущено
        }
    }
    
    private func formatTime(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%d:%02d", minutes, secs)
        }
    }
}

struct ExerciseExecutionView: View {
    let exercise: Exercise
    let onExerciseComplete: () -> Void
    let onSkipExercise: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingSkipAlert = false
    
    private var sets: [ExerciseSet] {
        guard let sets = exercise.sets?.allObjects as? [ExerciseSet] else { return [] }
        return sets.sorted { $0.order < $1.order }
    }
    
    private var completedSets: Int {
        sets.filter { $0.completed }.count
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Информация об упражнении
                VStack(alignment: .leading, spacing: 8) {
                    Text(exercise.name ?? "Без названия")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    if let category = exercise.category {
                        Text(category)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Text("\(completedSets) из \(sets.count) подходов выполнено")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                // Список подходов
                VStack(spacing: 12) {
                    ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                        SetExecutionRow(
                            set: set,
                            setNumber: index + 1,
                            onToggle: {
                                toggleSet(set)
                            },
                            onUpdate: { reps, weight in
                                updateSet(set, reps: reps, weight: weight)
                            }
                        )
                    }
                }
                
                // Кнопки действий
                HStack(spacing: 16) {
                    Button("Пропустить упражнение") {
                        showingSkipAlert = true
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.orange)
                    
                    Spacer()
                    
                    Button("Завершить упражнение") {
                        onExerciseComplete()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(completedSets == 0)
                }
                .padding(.top)
            }
            .padding()
        }
        .alert("Пропустить упражнение?", isPresented: $showingSkipAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Пропустить", role: .destructive) {
                onSkipExercise()
            }
        } message: {
            Text("Вы уверены, что хотите пропустить это упражнение?")
        }
    }
    
    private func toggleSet(_ set: ExerciseSet) {
        set.completed.toggle()
        try? viewContext.save()
    }
    
    private func updateSet(_ set: ExerciseSet, reps: Int, weight: Double) {
        set.actualReps = Int16(reps)
        set.actualWeight = weight
        try? viewContext.save()
    }
}

struct SetExecutionRow: View {
    let set: ExerciseSet
    let setNumber: Int
    let onToggle: () -> Void
    let onUpdate: (Int, Double) -> Void
    
    @State private var reps = 0
    @State private var weight = 0.0
    
    var body: some View {
        HStack(spacing: 12) {
            // Номер подхода
            Text("\(setNumber)")
                .font(.headline)
                .frame(width: 30, height: 30)
                .background(set.completed ? Color.blue : Color.gray.opacity(0.3))
                .foregroundColor(set.completed ? .white : .primary)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text("План: \(set.plannedReps) × \(Int(set.plannedWeight)) кг")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack {
                    Stepper("Повторы: \(reps)", value: $reps, in: 0...100)
                        .onChange(of: reps) { newValue in
                            onUpdate(newValue, weight)
                        }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Вес (кг)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Stepper("\(Int(weight))", value: $weight, in: 0...500, step: 1)
                            .onChange(of: weight) { newValue in
                                onUpdate(reps, newValue)
                            }
                    }
                }
            }
            
            Button(action: onToggle) {
                Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(set.completed ? .green : .gray)
            }
        }
        .padding()
        .background(set.completed ? Color.green.opacity(0.1) : Color(.systemGray6))
        .cornerRadius(8)
        .onAppear {
            reps = Int(set.actualReps)
            weight = set.actualWeight
        }
    }
}

#Preview {
    ActiveWorkoutView(
        workout: Workout(),
        currentExerciseIndex: .constant(0),
        totalWorkoutTime: .constant(1800),
        currentExerciseTime: .constant(300),
        onWorkoutComplete: {}
    )
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}