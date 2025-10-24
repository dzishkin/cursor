import SwiftUI
import CoreData

struct AddExerciseView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    let onSave: (Exercise) -> Void
    
    @State private var exerciseName = ""
    @State private var exerciseCategory = ""
    @State private var exerciseDescription = ""
    @State private var exerciseNotes = ""
    @State private var numberOfSets = 3
    @State private var plannedReps = 10
    @State private var plannedWeight = 50.0
    
    private let categories = ["Грудь", "Спина", "Плечи", "Руки", "Ноги", "Пресс", "Кардио", "Другое"]
    
    var body: some View {
        NavigationView {
            Form {
                Section("Информация об упражнении") {
                    TextField("Название упражнения", text: $exerciseName)
                    
                    Picker("Категория", selection: $exerciseCategory) {
                        Text("Выберите категорию").tag("")
                        ForEach(categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Описание")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextEditor(text: $exerciseDescription)
                            .frame(minHeight: 60)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Примечания")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextEditor(text: $exerciseNotes)
                            .frame(minHeight: 60)
                    }
                }
                
                Section("Плановые параметры") {
                    Stepper("Количество подходов: \(numberOfSets)", value: $numberOfSets, in: 1...10)
                    
                    Stepper("Повторений в подходе: \(plannedReps)", value: $plannedReps, in: 1...50)
                    
                    VStack(alignment: .leading) {
                        Text("Вес (кг): \(Int(plannedWeight))")
                        Slider(value: $plannedWeight, in: 0...200, step: 1)
                    }
                }
            }
            .navigationTitle("Новое упражнение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        saveExercise()
                    }
                    .disabled(exerciseName.isEmpty || exerciseCategory.isEmpty)
                }
            }
        }
    }
    
    private func saveExercise() {
        let exercise = Exercise(context: viewContext)
        exercise.id = UUID()
        exercise.name = exerciseName
        exercise.category = exerciseCategory
        exercise.description = exerciseDescription.isEmpty ? nil : exerciseDescription
        exercise.notes = exerciseNotes.isEmpty ? nil : exerciseNotes
        exercise.createdAt = Date()
        
        // Создаем подходы для упражнения
        for i in 0..<numberOfSets {
            let set = ExerciseSet(context: viewContext)
            set.id = UUID()
            set.order = Int16(i)
            set.plannedReps = Int16(plannedReps)
            set.plannedWeight = plannedWeight
            set.actualReps = Int16(plannedReps)
            set.actualWeight = plannedWeight
            set.completed = false
            set.exercise = exercise
        }
        
        do {
            try viewContext.save()
            onSave(exercise)
            dismiss()
        } catch {
            print("Error saving exercise: \(error)")
        }
    }
}

#Preview {
    AddExerciseView { _ in }
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}