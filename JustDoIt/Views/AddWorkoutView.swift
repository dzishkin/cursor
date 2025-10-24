import SwiftUI
import CoreData

struct AddWorkoutView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var workoutName = ""
    @State private var workoutNotes = ""
    @State private var showingAddExercise = false
    @State private var selectedExercise: Exercise?
    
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
            .navigationTitle("Новая тренировка")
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
                    .disabled(workoutName.isEmpty || exercises.isEmpty)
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
    
    @State private var exercises: [Exercise] = []
    
    private func addExercise(_ exercise: Exercise) {
        exercises.append(exercise)
    }
    
    private func deleteExercises(offsets: IndexSet) {
        exercises.remove(atOffsets: offsets)
    }
    
    private func saveWorkout() {
        let workout = Workout(context: viewContext)
        workout.id = UUID()
        workout.name = workoutName
        workout.notes = workoutNotes.isEmpty ? nil : workoutNotes
        workout.createdAt = Date()
        
        // Добавляем упражнения к тренировке
        for (index, exercise) in exercises.enumerated() {
            exercise.workout = workout
            exercise.order = Int16(index)
        }
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving workout: \(error)")
        }
    }
}

struct ExerciseRowView: View {
    let exercise: Exercise
    let onEdit: () -> Void
    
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
                
                Text("Подходов: \(exercise.sets?.count ?? 0)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .foregroundColor(.blue)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    AddWorkoutView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}