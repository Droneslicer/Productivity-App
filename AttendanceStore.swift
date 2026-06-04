import Foundation
import Combine

class AttendanceStore: ObservableObject {
    @Published var items: [AttendanceItem] = [] {
        didSet { save() }
    }

    init() { load() }

    func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: "attendanceItems")
        }
    }

    func load() {
        if let data = UserDefaults.standard.data(forKey: "attendanceItems"),
           let saved = try? JSONDecoder().decode([AttendanceItem].self, from: data) {
            items = saved
        }
    }

    func addItem(_ item: AttendanceItem) {
        items.append(item)
    }

    func updateItem(_ item: AttendanceItem) {
        if let i = items.firstIndex(where: { $0.id == item.id }) {
            items[i] = item
        }
    }

    func toggleAttendance(id: UUID) {
        if let i = items.firstIndex(where: { $0.id == id }) {
            items[i].attended.toggle()
        }
    }

    func deleteItem(id: UUID) {
        items.removeAll { $0.id == id }
    }

    func itemsFor(date: Date) -> [AttendanceItem] {
        items
            .filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            .sorted {
                if Calendar.current.compare($0.date, to: $1.date, toGranularity: .minute) == .orderedSame {
                    return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
                }
                return $0.date < $1.date
            }
    }

    func generateTodayItems(from subjects: [Subject]) {
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)

        for subject in subjects {
            for session in subject.recurringSessions where session.weekday == weekday {
                let alreadyExists = items.contains {
                    $0.recurringSessionId == session.id && calendar.isDate($0.date, inSameDayAs: now)
                }
                guard !alreadyExists else { continue }

                let sessionDate = calendar.date(
                    bySettingHour: session.hour,
                    minute: session.minute,
                    second: 0,
                    of: now
                ) ?? now

                items.append(
                    AttendanceItem(
                        title: session.title,
                        kind: session.kind,
                        subjectId: subject.id,
                        subjectName: subject.name,
                        date: sessionDate,
                        attended: false,
                        recurringSessionId: session.id
                    )
                )
            }
        }
    }

    var attendedCount: Int {
        items.filter { $0.attended }.count
    }

    var missedCount: Int {
        items.filter { !$0.attended }.count
    }

    var attendancePercentage: Int {
        guard !items.isEmpty else { return 0 }
        return Int((Double(attendedCount) / Double(items.count) * 100).rounded())
    }

    var kindBreakdown: [(kind: String, attended: Int, missed: Int, total: Int, percentage: Int)] {
        let grouped = Dictionary(grouping: items, by: { $0.kind })
        return grouped.map { kind, values in
            let attended = values.filter { $0.attended }.count
            let missed = values.count - attended
            let percentage = values.isEmpty ? 0 : Int((Double(attended) / Double(values.count) * 100).rounded())
            return (kind: kind, attended: attended, missed: missed, total: values.count, percentage: percentage)
        }
        .sorted { $0.kind.localizedCaseInsensitiveCompare($1.kind) == .orderedAscending }
    }

    var subjectBreakdown: [(subject: String, attended: Int, missed: Int, total: Int, percentage: Int)] {
        let linked = items.filter { !$0.subjectName.isEmpty }
        let grouped = Dictionary(grouping: linked, by: { $0.subjectName })
        return grouped.map { subject, values in
            let attended = values.filter { $0.attended }.count
            let missed = values.count - attended
            let percentage = values.isEmpty ? 0 : Int((Double(attended) / Double(values.count) * 100).rounded())
            return (subject: subject, attended: attended, missed: missed, total: values.count, percentage: percentage)
        }
        .sorted { $0.subject.localizedCaseInsensitiveCompare($1.subject) == .orderedAscending }
    }

    var weeklyAttendancePercentage: Int {
        percentageFor(daysBack: 6)
    }

    var monthlyAttendancePercentage: Int {
        percentageFor(daysBack: 29)
    }

    func atRiskSubjects(threshold: Int = 75) -> [(subject: String, percentage: Int, missed: Int)] {
        subjectBreakdown
            .filter { $0.total > 0 && $0.percentage < threshold }
            .map { (subject: $0.subject, percentage: $0.percentage, missed: $0.missed) }
            .sorted { $0.percentage < $1.percentage }
    }

    private func percentageFor(daysBack: Int) -> Int {
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date()
        let scoped = items.filter { $0.date >= calendar.startOfDay(for: start) }
        guard !scoped.isEmpty else { return 0 }
        let attended = scoped.filter { $0.attended }.count
        return Int((Double(attended) / Double(scoped.count) * 100).rounded())
    }
}
