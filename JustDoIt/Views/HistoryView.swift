import SwiftUI
import CoreData

struct HistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \WorkoutHistory.completedAt, ascending: false)],
        animation: .default)
    private var workoutHistory: FetchedResults<WorkoutHistory>
    
    @State private var selectedWorkout: WorkoutHistory?
    @State private var showingWorkoutDetails = false
    
    var body: some View {
        NavigationView {
            VStack {
                if workoutHistory.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "clock")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        
                        Text("Нет истории тренировок")
                            .font(.title2)
                            .fontWeight(.medium)
                        
                        Text("Выполните первую тренировку, чтобы увидеть историю")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(workoutHistory, id: \.id) { workout in
                            WorkoutHistoryRow(workout: workout) {
                                selectedWorkout = workout
                                showingWorkoutDetails = true
                            }
                        }
                        .onDelete(perform: deleteWorkouts)
                    }
                }
            }
            .navigationTitle("История тренировок")
            .sheet(isPresented: $showingWorkoutDetails) {
                if let workout = selectedWorkout {
                    WorkoutDetailsView(workout: workout)
                }
            }
        }
    }
    
    private func deleteWorkouts(offsets: IndexSet) {
        withAnimation {
            offsets.map { workoutHistory[$0] }.forEach(viewContext.delete)
            
            do {
                try viewContext.save()
            } catch {
                print("Error deleting workout: \(error)")
            }
        }
    }
}

struct WorkoutHistoryRow: View {
    let workout: WorkoutHistory
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.workout?.name ?? "Без названия")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if let completedAt = workout.completedAt {
                            Text(formatDate(completedAt))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(formatDuration(Int(workout.duration)))
                            .font(.caption)
                            .foregroundColor(.blue)
                        
                        Text("\(Int(workout.totalVolume)) кг")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
                
                if let notes = workout.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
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
}

struct WorkoutDetailsView: View {
    let workout: WorkoutHistory
    @Environment(\.dismiss) private var dismiss
    
    private var exercises: [Exercise] {
        guard let exercises = workout.exercises?.allObjects as? [Exercise] else { return [] }
        return exercises.sorted { $0.order < $1.order }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Заголовок
                    VStack(alignment: .leading, spacing: 8) {
                        Text(workout.workout?.name ?? "Без названия")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        if let completedAt = workout.completedAt {
                            Text(formatDate(completedAt))
                                .font(.title3)
                                .foregroundColor(.secondary)
                        }
                        
                        HStack(spacing: 20) {
                            VStack(alignment: .leading) {
                                Text("Длительность")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(formatDuration(Int(workout.duration)))
                                    .font(.headline)
                                    .foregroundColor(.blue)
                            }
                            
                            VStack(alignment: .leading) {
                                Text("Общий объем")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(Int(workout.totalVolume)) кг")
                                    .font(.headline)
                                    .foregroundColor(.green)
                            }
                            
                            Spacer()
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Примечания к тренировке
                    if let notes = workout.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Примечания")
                                .font(.headline)
                            Text(notes)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    
                    // Список упражнений
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Выполненные упражнения")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        ForEach(exercises, id: \.id) { exercise in
                            ExerciseHistoryCard(exercise: exercise)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Детали тренировки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .short
        return formatter.string(from: date)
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
}

struct ExerciseHistoryCard: View {
    let exercise: Exercise
    
    private var sets: [ExerciseSet] {
        guard let sets = exercise.sets?.allObjects as? [ExerciseSet] else { return [] }
        return sets.sorted { $0.order < $1.order }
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
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exercise.name ?? "Без названия")
                        .font(.headline)
                    
                    if let category = exercise.category {
                        Text(category)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("\(Int(exerciseVolume)) кг")
                        .font(.headline)
                        .foregroundColor(.green)
                    Text("Объем")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Список подходов
            VStack(spacing: 8) {
                ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                    HStack {
                        Text("\(index + 1)")
                            .font(.caption)
                            .frame(width: 20, height: 20)
                            .background(set.completed ? Color.green : Color.gray.opacity(0.3))
                            .foregroundColor(set.completed ? .white : .primary)
                            .clipShape(Circle())
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("План: \(set.plannedReps) × \(Int(set.plannedWeight)) кг")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if set.completed {
                                Text("Факт: \(set.actualReps) × \(Int(set.actualWeight)) кг")
                                    .font(.caption)
                                    .foregroundColor(.primary)
                            } else {
                                Text("Пропущен")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                        
                        Spacer()
                        
                        if set.completed {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "xmark.circle")
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            
            // Примечания к упражнению
            if let notes = exercise.notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    HistoryView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}