import SwiftUI
import CoreData
import Charts

struct StatisticsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \WorkoutHistory.completedAt, ascending: false)],
        animation: .default)
    private var workoutHistory: FetchedResults<WorkoutHistory>
    
    @State private var selectedTimeRange: TimeRange = .month
    @State private var selectedExercises: Set<Exercise> = []
    @State private var showingExerciseSelection = false
    
    private enum TimeRange: String, CaseIterable {
        case week = "Неделя"
        case month = "Месяц"
        case threeMonths = "3 месяца"
        case year = "Год"
        case all = "Все время"
        
        var days: Int {
            switch self {
            case .week: return 7
            case .month: return 30
            case .threeMonths: return 90
            case .year: return 365
            case .all: return Int.max
            }
        }
    }
    
    private var filteredWorkouts: [WorkoutHistory] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -selectedTimeRange.days, to: Date()) ?? Date()
        
        return workoutHistory.filter { workout in
            guard let completedAt = workout.completedAt else { return false }
            return completedAt >= cutoffDate
        }
    }
    
    private var totalVolume: Double {
        filteredWorkouts.reduce(0) { $0 + $1.totalVolume }
    }
    
    private var averageVolume: Double {
        guard !filteredWorkouts.isEmpty else { return 0 }
        return totalVolume / Double(filteredWorkouts.count)
    }
    
    private var totalWorkouts: Int {
        filteredWorkouts.count
    }
    
    private var totalDuration: Int {
        filteredWorkouts.reduce(0) { $0 + Int($1.duration) }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Селектор временного диапазона
                    Picker("Временной диапазон", selection: $selectedTimeRange) {
                        ForEach(TimeRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                    
                    // Общая статистика
                    VStack(spacing: 16) {
                        Text("Общая статистика")
                            .font(.title2)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            StatCard(
                                title: "Тренировок",
                                value: "\(totalWorkouts)",
                                color: .blue
                            )
                            
                            StatCard(
                                title: "Общий объем",
                                value: "\(Int(totalVolume)) кг",
                                color: .green
                            )
                            
                            StatCard(
                                title: "Средний объем",
                                value: "\(Int(averageVolume)) кг",
                                color: .orange
                            )
                            
                            StatCard(
                                title: "Общее время",
                                value: formatDuration(totalDuration),
                                color: .purple
                            )
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // График объема тренировок
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Объем тренировок")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if filteredWorkouts.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "chart.bar")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                Text("Нет данных для отображения")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                            }
                            .frame(height: 200)
                        } else {
                            Chart {
                                ForEach(Array(filteredWorkouts.enumerated()), id: \.element.id) { index, workout in
                                    LineMark(
                                        x: .value("Тренировка", index + 1),
                                        y: .value("Объем", workout.totalVolume)
                                    )
                                    .foregroundStyle(.blue)
                                    
                                    AreaMark(
                                        x: .value("Тренировка", index + 1),
                                        y: .value("Объем", workout.totalVolume)
                                    )
                                    .foregroundStyle(.blue.opacity(0.3))
                                }
                            }
                            .frame(height: 200)
                            .chartXAxis {
                                AxisMarks(values: .stride(by: 1)) { _ in
                                    AxisValueLabel()
                                }
                            }
                            .chartYAxis {
                                AxisMarks { _ in
                                    AxisValueLabel()
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Анализ по упражнениям
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Анализ по упражнениям")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Spacer()
                            
                            Button("Выбрать") {
                                showingExerciseSelection = true
                            }
                            .font(.caption)
                        }
                        
                        if selectedExercises.isEmpty {
                            Text("Выберите упражнения для анализа")
                                .font(.body)
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(Array(selectedExercises), id: \.id) { exercise in
                                ExerciseVolumeChart(exercise: exercise, workouts: filteredWorkouts)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                .padding()
            }
            .navigationTitle("Статистика")
            .sheet(isPresented: $showingExerciseSelection) {
                ExerciseSelectionView(selectedExercises: $selectedExercises)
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
}

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
}

struct ExerciseVolumeChart: View {
    let exercise: Exercise
    let workouts: [WorkoutHistory]
    
    private var exerciseData: [(Int, Double)] {
        var data: [(Int, Double)] = []
        
        for (index, workout) in workouts.enumerated() {
            if let exercises = workout.exercises?.allObjects as? [Exercise] {
                for workoutExercise in exercises {
                    if workoutExercise.name == exercise.name {
                        let volume = calculateExerciseVolume(workoutExercise)
                        data.append((index + 1, volume))
                        break
                    }
                }
            }
        }
        
        return data
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(exercise.name ?? "Без названия")
                .font(.headline)
            
            if exerciseData.isEmpty {
                Text("Нет данных")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(height: 100)
            } else {
                Chart {
                    ForEach(Array(exerciseData.enumerated()), id: \.offset) { index, data in
                        LineMark(
                            x: .value("Тренировка", data.0),
                            y: .value("Объем", data.1)
                        )
                        .foregroundStyle(.green)
                    }
                }
                .frame(height: 100)
                .chartXAxis {
                    AxisMarks(values: .stride(by: 1)) { _ in
                        AxisValueLabel()
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
    
    private func calculateExerciseVolume(_ exercise: Exercise) -> Double {
        var volume = 0.0
        
        if let sets = exercise.sets?.allObjects as? [ExerciseSet] {
            for set in sets {
                if set.completed {
                    volume += set.actualWeight * Double(set.actualReps)
                }
            }
        }
        
        return volume
    }
}

struct ExerciseSelectionView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedExercises: Set<Exercise>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Exercise.name, ascending: true)],
        animation: .default)
    private var allExercises: FetchedResults<Exercise>
    
    var body: some View {
        NavigationView {
            List {
                ForEach(allExercises, id: \.id) { exercise in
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
                        
                        if selectedExercises.contains(exercise) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.blue)
                        } else {
                            Image(systemName: "circle")
                                .foregroundColor(.gray)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if selectedExercises.contains(exercise) {
                            selectedExercises.remove(exercise)
                        } else {
                            selectedExercises.insert(exercise)
                        }
                    }
                }
            }
            .navigationTitle("Выберите упражнения")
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
}

#Preview {
    StatisticsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}