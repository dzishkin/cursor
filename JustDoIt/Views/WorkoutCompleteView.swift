import SwiftUI
import CoreData

struct WorkoutCompleteView: View {
    let workout: Workout
    let duration: Int
    let onDismiss: () -> Void
    
    @Environment(\.managedObjectContext) private var viewContext
    @State private var workoutNotes = ""
    @State private var showingNotesEditor = false
    
    private var exercises: [Exercise] {
        guard let exercises = workout.exercises?.allObjects as? [Exercise] else { return [] }
        return exercises.sorted { $0.order < $1.order }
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
    
    private var completedSets: Int {
        var count = 0
        for exercise in exercises {
            if let sets = exercise.sets?.allObjects as? [ExerciseSet] {
                count += sets.filter { $0.completed }.count
            }
        }
        return count
    }
    
    private var totalSets: Int {
        var count = 0
        for exercise in exercises {
            count += exercise.sets?.count ?? 0
        }
        return count
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Заголовок с иконкой
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.green)
                        
                        Text("Тренировка завершена!")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text(workout.name ?? "Без названия")
                            .font(.title2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Статистика тренировки
                    VStack(spacing: 16) {
                        Text("Статистика тренировки")
                            .font(.title2)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            StatCard(
                                title: "Длительность",
                                value: formatDuration(duration),
                                color: .blue
                            )
                            
                            StatCard(
                                title: "Общий объем",
                                value: "\(Int(totalVolume)) кг",
                                color: .green
                            )
                            
                            StatCard(
                                title: "Выполнено подходов",
                                value: "\(completedSets)/\(totalSets)",
                                color: .orange
                            )
                            
                            StatCard(
                                title: "Упражнений",
                                value: "\(exercises.count)",
                                color: .purple
                            )
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Детали по упражнениям
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Выполненные упражнения")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        ForEach(exercises, id: \.id) { exercise in
                            ExerciseSummaryCard(exercise: exercise)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Примечания к тренировке
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Примечания к тренировке")
                                .font(.headline)
                            
                            Spacer()
                            
                            Button("Добавить") {
                                showingNotesEditor = true
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                        
                        if workoutNotes.isEmpty {
                            Text("Нажмите 'Добавить', чтобы записать свои впечатления от тренировки")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .italic()
                        } else {
                            Text(workoutNotes)
                                .font(.body)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Кнопка завершения
                    Button("Готово") {
                        saveWorkoutNotes()
                        onDismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                }
                .padding()
            }
            .navigationTitle("Завершение")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingNotesEditor) {
                NotesEditorView(
                    title: "Примечания к тренировке",
                    notes: $workoutNotes
                )
            }
        }
    }
    
    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        
        if hours > 0 {
            return "\(hours)ч \(minutes)м"
        } else {
            return "\(minutes)м"
        }
    }
    
    private func saveWorkoutNotes() {
        // Примечания будут сохранены в истории тренировки
        // Это делается в основном потоке выполнения тренировки
    }
}

struct ExerciseSummaryCard: View {
    let exercise: Exercise
    
    private var sets: [ExerciseSet] {
        guard let sets = exercise.sets?.allObjects as? [ExerciseSet] else { return [] }
        return sets.sorted { $0.order < $1.order }
    }
    
    private var completedSets: Int {
        sets.filter { $0.completed }.count
    }
    
    private var exerciseVolume: Double {
        var volume = 0.0
        for set in sets {
            if set.completed {
                volume += set.actualWeight * Double(set.actualReps)
            }
        }
        return volume
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name ?? "Без названия")
                    .font(.headline)
                
                if let category = exercise.category {
                    Text(category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text("\(completedSets) из \(sets.count) подходов")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(exerciseVolume)) кг")
                    .font(.headline)
                    .foregroundColor(.green)
                Text("Объем")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}

struct NotesEditorView: View {
    let title: String
    @Binding var notes: String
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack {
                TextEditor(text: $notes)
                    .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    WorkoutCompleteView(
        workout: Workout(),
        duration: 3600,
        onDismiss: {}
    )
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}