import SwiftUI
import WidgetKit

struct ScheduleEntry: TimelineEntry { let date: Date; let schedule: SavedSchedule; let available: Bool }
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ScheduleEntry { ScheduleEntry(date: Date(), schedule: SavedSchedule(), available: true) }
    func getSnapshot(in context: Context, completion: @escaping (ScheduleEntry) -> Void) { completion(ScheduleEntry(date: Date(), schedule: SchoolData.load(), available: SchoolData.sharedAvailable)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ScheduleEntry>) -> Void) {
        let now = Date(), schedule = SchoolData.load(), available = SchoolData.sharedAvailable
        var dates = [now]
        for offset in 0...1 {
            guard let day = Calendar.current.date(byAdding: .day, value: offset, to: now) else { continue }
            for lesson in SchoolData.lessons(schedule, day: day) {
                if lesson.start > now { dates.append(lesson.start) }
                if lesson.end > now { dates.append(lesson.end) }
            }
            let midnight = Calendar.current.startOfDay(for: day)
            if midnight > now { dates.append(midnight) }
        }
        let unique = Array(Set(dates)).sorted()
        let entries = unique.map { ScheduleEntry(date: $0, schedule: schedule, available: available) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
struct ScheduleWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: ScheduleEntry
    var body: some View {
        let result = SchoolData.highlighted(entry.schedule, at: entry.date)
        let day = result.0 == "ЗАВТРА" ? (Calendar.current.date(byAdding: .day, value: 1, to: entry.date) ?? entry.date) : entry.date
        let lessons = SchoolData.lessons(entry.schedule, day: day)
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Text(entry.available ? result.0 : "НЕТ ДОСТУПА").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary)
                Text(entry.available ? (result.1?.name ?? "Уроков нет") : "Проверь приложение").font(.system(size: 16, weight: .bold)).lineLimit(2)
                if let lesson = result.1, entry.available {
                    Text("\(lesson.start.formatted(date: .omitted, time: .shortened)) – \(lesson.end.formatted(date: .omitted, time: .shortened))").font(.caption)
                }
                Spacer(minLength: 0)
            }.frame(maxWidth: .infinity, alignment: .leading)
            if family == .systemMedium && entry.available {
                VStack(alignment: .leading, spacing: 3) {
                    Text(result.0 == "ЗАВТРА" ? "Завтра" : "Сегодня").font(.caption.bold())
                    ForEach(lessons.prefix(7)) { lesson in
                        HStack(spacing: 4) { Text("\(lesson.id + 1)").foregroundColor(.secondary); Text(lesson.name).lineLimit(1); Spacer(minLength: 0) }.font(.system(size: 10))
                    }
                    Spacer(minLength: 0)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).foregroundColor(.white).widgetSurface()
    }
}
extension View {
    @ViewBuilder func widgetSurface() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) { Color(white: 0.12) }
        } else { self.background(Color(white: 0.12)) }
    }
}
@main
struct UrokiWidget: Widget {
    let kind = "UrokiWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in ScheduleWidgetView(entry: entry) }
            .configurationDisplayName("Уроки")
            .description("Показывает текущий или следующий урок.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
