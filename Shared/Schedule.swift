import Foundation

struct Bell: Codable, Identifiable {
    var id: Int
    var start: Int
    var end: Int
}
struct SavedSchedule: Codable {
    var byDay: [String: [String]] = [:]
    var bells: [Bell] = [
        Bell(id: 1, start: 510, end: 550), Bell(id: 2, start: 560, end: 600),
        Bell(id: 3, start: 615, end: 655), Bell(id: 4, start: 670, end: 710),
        Bell(id: 5, start: 725, end: 765), Bell(id: 6, start: 785, end: 825),
        Bell(id: 7, start: 840, end: 880)
    ]
}
struct Lesson: Identifiable {
    let id: Int
    let name: String
    let start: Date
    let end: Date
}

enum SchoolData {
    static let defaultGroup = "group.ru.uroki.test.shared"
    static let subjects = ["Русский", "Разговоры о важном", "Горизонты", "Литература", "История", "Английский", "Математика", "География", "Биология", "ИЗО", "Музыка", "Труды", "Внеурочка", "Алгебра", "Геометрия", "Химия", "Физика", "Информатика", "Обществознание", "ОБЗР", "Физкультура"]
    // AltStore may remap the app group. Only use an entitlement-backed shared store.
    static var group: String {
        if let mapping = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String: String], let actual = mapping[defaultGroup] { return actual }
        return defaultGroup
    }
    static var sharedAvailable: Bool { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil }
    static func load() -> SavedSchedule {
        guard sharedAvailable, let d = UserDefaults(suiteName: group)?.data(forKey: "schedule"), let decoded = try? JSONDecoder().decode(SavedSchedule.self, from: d) else { return SavedSchedule() }
        return decoded
    }
    static func save(_ schedule: SavedSchedule) -> Bool {
        guard sharedAvailable, let d = try? JSONEncoder().encode(schedule), let defaults = UserDefaults(suiteName: group) else { return false }
        defaults.set(d, forKey: "schedule")
        return true
    }
    static func key(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar.current; f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    static func lessons(_ schedule: SavedSchedule, day: Date) -> [Lesson] {
        let names = schedule.byDay[key(day)] ?? []
        let startOfDay = Calendar.current.startOfDay(for: day)
        return names.prefix(schedule.bells.count).enumerated().map { index, name in
            let bell = schedule.bells[index]
            return Lesson(id: index, name: name, start: Calendar.current.date(byAdding: .minute, value: bell.start, to: startOfDay)!, end: Calendar.current.date(byAdding: .minute, value: bell.end, to: startOfDay)!)
        }
    }
    static func highlighted(_ schedule: SavedSchedule, at date: Date) -> (String, Lesson?) {
        let today = lessons(schedule, day: date)
        if let ongoing = today.first(where: { $0.start <= date && date < $0.end }) { return ("СЕЙЧАС ИДЁТ", ongoing) }
        if let next = today.first(where: { date < $0.start }) { return ("СЛЕДУЮЩИЙ УРОК", next) }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: date)!
        if let next = lessons(schedule, day: tomorrow).first { return ("ЗАВТРА", next) }
        return ("РАСПИСАНИЕ", nil)
    }
}
