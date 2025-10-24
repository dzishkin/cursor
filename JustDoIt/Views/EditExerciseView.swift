import SwiftUI
import CoreData

struct EditExerciseView: View {
    let exercise: Exercise
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var exerciseName: String
    @State private var exerciseCategory: String
    @State private var exerciseDescription: String
    @State private var exerciseNotes: String
    @State private var showingDeleteAlert = false
    
    private let categories = ["Грудь", "Спина", "Плечи", "Руки", "Ноги", "Пресс", "Кардио", "Другое"]
    
    init(exercise: Exercise) {
        self.exercise = exercise
        self._exerciseName = State(initialValue: exercise.name ?? "")
        self._exerciseCategory = State(initialValue: exercise.category ?? "")
        self._exerciseDescription = State(initialValue: exercise.description ?? "")
        self._exerciseNotes = State(initialValue: exercise.notes ?? "")
    }
    
    private var sets: [ExerciseSet] {
        guard let sets = exercise.sets?.allObjects as? [ExerciseSet] else { return [] }
        return sets.sorted { $0.order < $1.order }
    }
    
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
                
                Section("Подходы") {
                    ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                        SetEditRow(
                            set: set,
                            setNumber: index + 1,
                            onUpdate: { reps, weight in
                                updateSet(set, reps: reps, weight: weight)
                            }
                        )
                    }
                    
                    Button("Добавить подход") {
                        addSet()
                    }
                    .foregroundColor(.blue)
                }
                
                Section {
                    Button("Удалить упражнение") {
                        showingDeleteAlert = true
                    }
                    .foregroundColor(.red)
                }
            }
            .navigationTitle("Редактировать упражнение")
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
            .alert("Удалить упражнение?", isPresented: $showingDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить", role: .destructive) {
                    deleteExercise()
                }
            } message: {
                Text("Это действие нельзя отменить.")
            }
        }
    }
    
    private func updateSet(_ set: ExerciseSet, reps: Int, weight: Double) {
        set.plannedReps = Int16(reps)
        set.plannedWeight = weight
        set.actualReps = Int16(reps)
        set.actualWeight = weight
        
        do {
            try viewContext.save()
        } catch {
            print("Error updating set: \(error)")
        }
    }
    
    private func addSet() {
        let newSet = ExerciseSet(context: viewContext)
        newSet.id = UUID()
        newSet.order = Int16(sets.count)
        newSet.plannedReps = 10
        newSet.plannedWeight = 50.0
        newSet.actualReps = 10
        newSet.actualWeight = 50.0
        newSet.completed = false
        newSet.exercise = exercise
        
        do {
            try viewContext.save()
        } catch {
            print("Error adding set: \(error)")
        }
    }
    
    private func saveExercise() {
        exercise.name = exerciseName
        exercise.category = exerciseCategory
        exercise.description = exerciseDescription.isEmpty ? nil : exerciseDescription
        exercise.notes = exerciseNotes.isEmpty ? nil : exerciseNotes
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error saving exercise: \(error)")
        }
    }
    
    private func deleteExercise() {
        viewContext.delete(exercise)
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            print("Error deleting exercise: \(error)")
        }
    }
}

struct SetEditRow: View {
    let set: ExerciseSet
    let setNumber: Int
    let onUpdate: (Int, Double) -> Void
    
    @State private var reps = 0
    @State private var weight = 0.0
    
    var body: some View {
        HStack {
            Text("\(setNumber)")
                .font(.headline)
                .frame(width: 30, height: 30)
                .background(Color.blue.opacity(0.2))
                .foregroundColor(.blue)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Повторения")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Stepper("\(reps)", value: $reps, in: 0...100)
                            .onChange(of: reps) { newValue in
                                onUpdate(newValue, weight)
                            }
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
        }
        .padding(.vertical, 4)
        .onAppear {
            reps = Int(set.plannedReps)
            weight = set.plannedWeight
        }
    }
}

#Preview {
    EditExerciseView(exercise: Exercise())
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}