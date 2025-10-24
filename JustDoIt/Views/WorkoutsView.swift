import SwiftUI
import CoreData

struct WorkoutsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Workout.createdAt, ascending: false)],
        animation: .default)
    private var workouts: FetchedResults<Workout>
    
    @State private var showingAddWorkout = false
    @State private var selectedWorkout: Workout?
    @State private var showingEditWorkout = false
    
    var body: some View {
        NavigationView {
            VStack {
                if workouts.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "dumbbell")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        
                        Text("Нет тренировок")
                            .font(.title2)
                            .fontWeight(.medium)
                        
                        Text("Создайте свою первую тренировку")
                            .font(.body)
                            .foregroundColor(.secondary)
                        
                        Button("Создать тренировку") {
                            showingAddWorkout = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(workouts, id: \.id) { workout in
                            WorkoutRowView(workout: workout) {
                                selectedWorkout = workout
                                showingEditWorkout = true
                            }
                        }
                        .onDelete(perform: deleteWorkouts)
                    }
                }
            }
            .navigationTitle("Мои тренировки")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingAddWorkout = true
                    }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddWorkout) {
                AddWorkoutView()
            }
            .sheet(isPresented: $showingEditWorkout) {
                if let workout = selectedWorkout {
                    EditWorkoutView(workout: workout)
                }
            }
        }
    }
    
    private func deleteWorkouts(offsets: IndexSet) {
        withAnimation {
            offsets.map { workouts[$0] }.forEach(viewContext.delete)
            
            do {
                try viewContext.save()
            } catch {
                print("Error deleting workout: \(error)")
            }
        }
    }
}

struct WorkoutRowView: View {
    let workout: Workout
    let onEdit: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.name ?? "Без названия")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    if let notes = workout.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    
                    Text("Упражнений: \(workout.exercises?.count ?? 0)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .foregroundColor(.blue)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    WorkoutsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}