import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \WorkoutHistory.completedAt, ascending: false)],
        animation: .default)
    private var workoutHistory: FetchedResults<WorkoutHistory>
    
    @State private var showingExportSheet = false
    @State private var showingDeleteAlert = false
    @State private var exportFormat: ExportFormat = .excel
    @State private var isExporting = false
    
    private enum ExportFormat: String, CaseIterable {
        case excel = "Excel (.xlsx)"
        case csv = "CSV (.csv)"
    }
    
    var body: some View {
        NavigationView {
            List {
                Section("Экспорт данных") {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(.blue)
                        Text("Экспортировать историю тренировок")
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        showingExportSheet = true
                    }
                    
                    Picker("Формат файла", selection: $exportFormat) {
                        ForEach(ExportFormat.allCases, id: \.self) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                Section("Управление данными") {
                    HStack {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                        Text("Удалить все данные")
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        showingDeleteAlert = true
                    }
                }
                
                Section("О приложении") {
                    HStack {
                        Text("Версия")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Всего тренировок")
                        Spacer()
                        Text("\(workoutHistory.count)")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Настройки")
            .sheet(isPresented: $showingExportSheet) {
                ExportView(
                    workouts: Array(workoutHistory),
                    format: exportFormat,
                    isExporting: $isExporting
                )
            }
            .alert("Удалить все данные?", isPresented: $showingDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить", role: .destructive) {
                    deleteAllData()
                }
            } message: {
                Text("Это действие нельзя отменить. Все тренировки, упражнения и история будут удалены.")
            }
        }
    }
    
    private func deleteAllData() {
        // Удаляем всю историю тренировок
        for workout in workoutHistory {
            viewContext.delete(workout)
        }
        
        // Удаляем все тренировки
        let workoutRequest: NSFetchRequest<Workout> = Workout.fetchRequest()
        if let workouts = try? viewContext.fetch(workoutRequest) {
            for workout in workouts {
                viewContext.delete(workout)
            }
        }
        
        // Удаляем все упражнения
        let exerciseRequest: NSFetchRequest<Exercise> = Exercise.fetchRequest()
        if let exercises = try? viewContext.fetch(exerciseRequest) {
            for exercise in exercises {
                viewContext.delete(exercise)
            }
        }
        
        // Удаляем все подходы
        let setRequest: NSFetchRequest<ExerciseSet> = ExerciseSet.fetchRequest()
        if let sets = try? viewContext.fetch(setRequest) {
            for set in sets {
                viewContext.delete(set)
            }
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error deleting all data: \(error)")
        }
    }
}

struct ExportView: View {
    let workouts: [WorkoutHistory]
    let format: SettingsView.ExportFormat
    @Binding var isExporting: Bool
    @Environment(\.dismiss) private var dismiss
    
    @State private var showingDocumentPicker = false
    @State private var exportData: Data?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                
                Text("Экспорт данных")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Выберите формат файла и место сохранения")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Будут экспортированы:")
                        .font(.headline)
                    
                    Text("• \(workouts.count) тренировок")
                    Text("• Все упражнения и подходы")
                    Text("• Объемы и метрики")
                    Text("• Примечания")
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                Button("Экспортировать") {
                    exportData()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isExporting)
                
                if isExporting {
                    ProgressView("Экспорт...")
                        .font(.caption)
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Экспорт")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
            }
            .fileExporter(
                isPresented: $showingDocumentPicker,
                document: ExportDocument(data: exportData ?? Data()),
                contentType: format == .excel ? .data : .commaSeparatedText,
                defaultFilename: "JustDoIt_Export_\(formatDate(Date()))"
            ) { result in
                switch result {
                case .success:
                    dismiss()
                case .failure(let error):
                    print("Export error: \(error)")
                }
            }
        }
        .onAppear {
            exportData = generateExportData()
        }
    }
    
    private func exportData() {
        isExporting = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let data = generateExportData()
            
            DispatchQueue.main.async {
                self.exportData = data
                self.isExporting = false
                self.showingDocumentPicker = true
            }
        }
    }
    
    private func generateExportData() -> Data {
        if format == .excel {
            return generateExcelData()
        } else {
            return generateCSVData()
        }
    }
    
    private func generateCSVData() -> Data {
        var csvContent = "Дата,Название тренировки,Длительность (мин),Общий объем (кг),Примечания к тренировке,Упражнение,Категория,Подход,Плановые повторения,Плановый вес,Фактические повторения,Фактический вес,Выполнен,Примечания к упражнению\n"
        
        for workout in workouts {
            let workoutDate = workout.completedAt?.formatted(date: .abbreviated, time: .shortened) ?? ""
            let workoutName = workout.workout?.name ?? "Без названия"
            let duration = Int(workout.duration) / 60
            let totalVolume = Int(workout.totalVolume)
            let workoutNotes = workout.notes ?? ""
            
            if let exercises = workout.exercises?.allObjects as? [Exercise] {
                let sortedExercises = exercises.sorted { $0.order < $1.order }
                
                for exercise in sortedExercises {
                    let exerciseName = exercise.name ?? "Без названия"
                    let category = exercise.category ?? ""
                    let exerciseNotes = exercise.notes ?? ""
                    
                    if let sets = exercise.sets?.allObjects as? [ExerciseSet] {
                        let sortedSets = sets.sorted { $0.order < $1.order }
                        
                        for (index, set) in sortedSets.enumerated() {
                            let setNumber = index + 1
                            let plannedReps = set.plannedReps
                            let plannedWeight = Int(set.plannedWeight)
                            let actualReps = set.actualReps
                            let actualWeight = Int(set.actualWeight)
                            let completed = set.completed ? "Да" : "Нет"
                            let setNotes = set.notes ?? ""
                            
                            csvContent += "\"\(workoutDate)\",\"\(workoutName)\",\(duration),\(totalVolume),\"\(workoutNotes)\",\"\(exerciseName)\",\"\(category)\",\(setNumber),\(plannedReps),\(plannedWeight),\(actualReps),\(actualWeight),\"\(completed)\",\"\(setNotes)\"\n"
                        }
                    }
                }
            }
        }
        
        return csvContent.data(using: .utf8) ?? Data()
    }
    
    private func generateExcelData() -> Data {
        // Для Excel файлов нужна специальная библиотека
        // В реальном приложении здесь бы использовалась библиотека типа xlsxwriter
        // Для демонстрации возвращаем CSV данные
        return generateCSVData()
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: date)
    }
}

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data, .commaSeparatedText] }
    
    var data: Data
    
    init(data: Data) {
        self.data = data
    }
    
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        return FileWrapper(regularFileWithContents: data)
    }
}

#Preview {
    SettingsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}