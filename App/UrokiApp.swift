import SwiftUI
import WidgetKit

@main
struct UrokiApp: App {
    var body: some Scene { WindowGroup { ScheduleView() } }
}
struct ScheduleView: View {
    @State private var schedule = SchoolData.load()
    @State private var offset = 1
    @State private var selected: [String] = []
    @State private var failure = false
    private var day: Date { Calendar.current.date(byAdding: .day, value: offset, to: Date())! }
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 10) {
                if !SchoolData.sharedAvailable {
                    Text("Общее хранилище недоступно. Расписание и виджет не смогут обмениваться данными — проверь подпись приложения и расширения.")
                        .font(.footnote).foregroundColor(.red)
                }
                Picker("День", selection: $offset) { Text("Сегодня").tag(0); Text("Завтра").tag(1) }
                    .pickerStyle(.segmented)
                    .onChange(of: offset) { _ in loadDay() }
                Text(day.formatted(date: .long, time: .omitted)).font(.subheadline).foregroundColor(.secondary)
                Text("Выбирай уроки по порядку. Один предмет можно нажать несколько раз.").font(.footnote)
                if selected.isEmpty { Text("Пока ничего не выбрано").foregroundColor(.secondary) }
                else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack { ForEach(Array(selected.enumerated()), id: \.offset) { index, name in
                            Text("\(index + 1). \(name)").font(.caption).padding(7).background(Color.gray.opacity(0.15)).cornerRadius(9)
                        } }
                    }
                }
                List {
                    ForEach(SchoolData.subjects, id: \.self) { name in
                        Button { if selected.count < schedule.bells.count { selected.append(name) } } label: {
                            HStack { Text(name); Spacer(); Image(systemName: "plus.circle") }
                        }
                    }
                }.listStyle(.plain)
                HStack {
                    Button("Убрать последний") { if !selected.isEmpty { selected.removeLast() } }
                    Spacer()
                    Button("Готово") { saveDay() }.buttonStyle(.borderedProminent)
                }
            }.padding().navigationTitle("Уроки")
        }
        .onAppear { loadDay() }
        .alert("Не удалось сохранить", isPresented: $failure) { Button("Понятно", role: .cancel) {} } message: { Text("Общее хранилище недоступно. Проверь подпись приложения и виджета.") }
    }
    func loadDay() { schedule = SchoolData.load(); selected = schedule.byDay[SchoolData.key(day)] ?? [] }
    func saveDay() {
        schedule.byDay[SchoolData.key(day)] = selected
        if SchoolData.save(schedule) { WidgetCenter.shared.reloadAllTimelines() } else { failure = true }
    }
}
