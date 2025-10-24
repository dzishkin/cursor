import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentPage = 0
    
    private let pages = [
        OnboardingPage(
            title: "Добро пожаловать в JustDoIt!",
            subtitle: "Ваш персональный помощник для силовых тренировок",
            image: "dumbbell.fill",
            color: .blue
        ),
        OnboardingPage(
            title: "Создавайте тренировки",
            subtitle: "Планируйте свои тренировки, добавляйте упражнения и настраивайте подходы",
            image: "list.bullet.rectangle",
            color: .green
        ),
        OnboardingPage(
            title: "Отслеживайте прогресс",
            subtitle: "Выполняйте тренировки с таймерами и записывайте фактические результаты",
            image: "chart.line.uptrend.xyaxis",
            color: .orange
        ),
        OnboardingPage(
            title: "Анализируйте статистику",
            subtitle: "Следите за ростом объемов, весов и общим прогрессом",
            image: "chart.bar.fill",
            color: .purple
        ),
        OnboardingPage(
            title: "Готовы начать?",
            subtitle: "Создайте свою первую тренировку и начните путь к достижению целей!",
            image: "checkmark.circle.fill",
            color: .red
        )
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // Индикатор страниц
            HStack {
                ForEach(0..<pages.count, id: \.self) { index in
                    Circle()
                        .fill(index == currentPage ? Color.primary : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                        .animation(.easeInOut, value: currentPage)
                }
            }
            .padding(.top, 20)
            
            // Контент страниц
            TabView(selection: $currentPage) {
                ForEach(0..<pages.count, id: \.self) { index in
                    OnboardingPageView(page: pages[index])
                        .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentPage)
            
            // Кнопки навигации
            HStack {
                if currentPage > 0 {
                    Button("Назад") {
                        withAnimation {
                            currentPage -= 1
                        }
                    }
                    .buttonStyle(.bordered)
                }
                
                Spacer()
                
                if currentPage < pages.count - 1 {
                    Button("Далее") {
                        withAnimation {
                            currentPage += 1
                        }
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Начать") {
                        isPresented = false
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding(.horizontal, 30)
            .padding(.bottom, 50)
        }
        .background(Color(.systemBackground))
    }
}

struct OnboardingPage {
    let title: String
    let subtitle: String
    let image: String
    let color: Color
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Иконка
            Image(systemName: page.image)
                .font(.system(size: 100))
                .foregroundColor(page.color)
                .symbolEffect(.bounce, value: page.title)
            
            // Текст
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text(page.subtitle)
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            
            Spacer()
        }
        .padding(.horizontal, 30)
    }
}

#Preview {
    OnboardingView(isPresented: .constant(true))
}