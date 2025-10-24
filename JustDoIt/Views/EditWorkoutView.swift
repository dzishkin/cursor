import SwiftUI
import CoreData

struct EditWorkoutView: View {
    let workout: Workout
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var workoutName: String
    @State private var workoutNotes: String
    @State private var showingAddExercise = false
    @State private var selectedExercise: Exercise?
    
    init(workout: Workout) {
        self.workout = workout
        self._workoutName = State(initialValue: workout.name ?? "")
        self._workoutNotes = State(initialValue: workout.notes ?? "")
    }
    
    private var exercises: [Exercise] {
        guard let exercises = workout.exercises?.allObjects as? [Exercise] else { return [] }
        return exercises.sorted { $0.order < $1.order }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Информация о тренировке") {
                    TextField("Название тренировки", text: $workoutName)
                    
                    VStack(alignment: .leading) {
                        Text("Примечания")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextEditor(text: $workoutNotes)
                            .frame(minHeight: 80)
                    }
                }
                
                Section("Упражнения") {
                    if exercises.isEmpty {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                Image(systemName: "plus.circle")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                Text("Добавить упражнение")
                                    .font(.caption)
                                    .foregroundColor(.blue)
                            }
                            Spacer()
                        }
                        .padding()
                        .onTapGesture {
                            showingAddExercise = true
                        }
                    } else {
                        ForEach(exercises, id: \.id) { exercise in
                            ExerciseRowView(exercise: exercise) {
                                selectedExercise = exercise
                            }
                        }
                        .onDelete(perform: deleteExercises)
                        
                        Button("Добавить упражнение") {
                            showingAddExercise = true
                        }
                        .foregroundColor(.blue)
                    }
                }
            }
            .navigationTitle("Редактировать тренировку")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        saveWorkout()
                    }
                    .disabled(workoutName.isEmpty)
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                AddExerciseView { exercise in
                    addExercise(exercise)
                }
            }
            .sheet(item: $selectedExercise) { exercise in
                EditExerciseView(exercise: exercise)
            }
        }
    }
    
    private func addExercise(_ exercise: Exercise) {
        exercise.workout = workout
        exercise.order = Int16(exercises.count)
        
        do {
            try viewContext.save()
        } catch {
            print("Error adding exercise: \(error)")
        }
    }
    
    private func deleteExercises(offsets: IndexSet) {
        withAnimation {
            let exercisesToDelete = offsets.map { exercises[$0] }
            for exercise in exercisesToDelete {
                viewContext.delete(exercise)
            }
            
            // Обновляем порядок оставшихся упражнений
            for (index, exercise) in exercises.enumerated() {
                if !exercisesToDelete.contains(exercise) {
                    exercise.order = Int16(index)
                }
            }
            
            do {
                try viewContext.save()
            } catch {
                print("Error deleting exercises: \(error)")
            }
        }
    }
    
    private func saveWorkout() {
        workout.name = workoutName
        workout.notes = workoutNotes.isEmpty ? nil : workoutNotes
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving workout: \(error)")
        }
    }
}

#Preview {
    EditWorkoutView(workout: Workout())
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}