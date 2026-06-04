import Foundation

class StudyStore: ObservableObject {
    @Published var sessions: [StudySession] = [] { didSet { save() } }
    init() { load() }

    private func key() -> String { "study_data" }

    private func save() {
        if let d = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(d, forKey: key())
        }
    }

    private func load() {
        if let d = UserDefaults.standard.data(forKey: key()),
           let s = try? JSONDecoder().decode([StudySession].self, from: d) {
            sessions = s
        }
    }

    func addSession(_ s: StudySession) {
        sessions.append(s)
    }

    func sessionsFor(subjectId: UUID) -> [StudySession] {
        sessions.filter { $0.subjectId == subjectId }
    }

    func sessionsThisWeek() -> [StudySession] {
        let cal = Calendar.current
        let now = Date()
        guard let startOfWeek = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else { return [] }
        guard let endOfWeek = cal.date(byAdding: .day, value: 7, to: startOfWeek) else { return [] }
        return sessions.filter { $0.startTime >= startOfWeek && $0.startTime < endOfWeek }
    }

    func minutesThisWeek(forSubject: UUID) -> Int {
        return sessionsThisWeek()
            .filter { $0.subjectId == forSubject }
            .reduce(0) { $0 + $1.durationMinutes }
    }

    func totalMinutesToday() -> Int {
        let cal = Calendar.current
        return sessions
            .filter { cal.isDateInToday($0.startTime) }
            .reduce(0) { $0 + $1.durationMinutes }
    }

    func weeklyBreakdown() -> [(subjectName: String, minutes: Int)] {
        var map: [String: Int] = [:]
        for s in sessionsThisWeek() {
            map[s.subjectName, default: 0] += s.durationMinutes
        }
        return map.map { (subjectName: $0.key, minutes: $0.value) }.sorted { $0.minutes > $1.minutes }
    }

    func clearHistory() {
        sessions.removeAll()
    }
}
