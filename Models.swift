import Foundation

// MARK: - Score Entry
struct ScoreEntry: Identifiable, Codable {
    let id: UUID
    var score: Double
    var label: String

    init(id: UUID = UUID(), score: Double, label: String) {
        self.id = id
        self.score = score
        self.label = label
    }
}

// MARK: - Grade Component
struct GradeComponent: Identifiable, Codable {
    let id: UUID
    var name: String
    var weight: Double
    var totalCount: Int
    var bestCount: Int
    var entries: [ScoreEntry]

    init(id: UUID = UUID(), name: String, weight: Double, totalCount: Int, bestCount: Int, entries: [ScoreEntry] = []) {
        self.id = id
        self.name = name
        self.weight = weight
        self.totalCount = totalCount
        self.bestCount = bestCount
        self.entries = entries
    }

    var componentMark: Double {
        guard !entries.isEmpty else { return 0 }
        let sorted = entries.map { $0.score }.sorted(by: >)
        let taking = Array(sorted.prefix(bestCount))
        return taking.reduce(0, +) / Double(taking.count)
    }

    var dpContribution: Double {
        componentMark * weight
    }

    var remaining: Int {
        max(0, totalCount - entries.count)
    }

    var isComplete: Bool {
        entries.count >= totalCount
    }
}

// MARK: - Subject
struct Subject: Identifiable, Codable {
    let id: UUID
    var name: String
    var dpThreshold: Double
    var components: [GradeComponent]
    var recurringSessions: [RecurringSession]

    init(id: UUID = UUID(), name: String, dpThreshold: Double, components: [GradeComponent] = [], recurringSessions: [RecurringSession] = []) {
        self.id = id
        self.name = name
        self.dpThreshold = dpThreshold
        self.components = components
        self.recurringSessions = recurringSessions
    }

    enum CodingKeys: String, CodingKey {
        case id, name, dpThreshold, components, recurringSessions
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        dpThreshold = try container.decode(Double.self, forKey: .dpThreshold)
        components = try container.decode([GradeComponent].self, forKey: .components)
        recurringSessions = try container.decodeIfPresent([RecurringSession].self, forKey: .recurringSessions) ?? []
    }

    var currentDPMark: Double {
        components.reduce(0) { $0 + $1.dpContribution }
    }

    var hasDP: Bool {
        currentDPMark >= dpThreshold
    }

    var totalWeight: Double {
        components.reduce(0) { $0 + $1.weight } * 100
    }

    var pendingComponents: Int {
        components.filter { !$0.isComplete }.count
    }

    var progressToDP: Double {
        guard dpThreshold > 0 else { return 0 }
        return min(currentDPMark / dpThreshold, 1.0)
    }
}

// MARK: - Recurring Session
struct RecurringSession: Identifiable, Codable {
    let id: UUID
    var title: String
    var kind: String
    var weekday: Int
    var hour: Int
    var minute: Int

    init(id: UUID = UUID(), title: String, kind: String, weekday: Int, hour: Int, minute: Int) {
        self.id = id
        self.title = title
        self.kind = kind
        self.weekday = weekday
        self.hour = hour
        self.minute = minute
    }

    var timeText: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

// MARK: - Calendar Event
struct CalendarEvent: Identifiable, Codable {
    let id: UUID
    var title: String
    var date: Date
    var color: String
    var notes: String?
    var subjectId: UUID?
    var subjectName: String
    var attendanceItemId: UUID?

    init(id: UUID = UUID(), title: String, date: Date, color: String = "#3B82F6", notes: String? = nil, subjectId: UUID? = nil, subjectName: String = "", attendanceItemId: UUID? = nil) {
        self.id = id
        self.title = title
        self.date = date
        self.color = color
        self.notes = notes
        self.subjectId = subjectId
        self.subjectName = subjectName
        self.attendanceItemId = attendanceItemId
    }
}

// MARK: - Attendance Item
struct AttendanceItem: Identifiable, Codable {
    let id: UUID
    var title: String
    var kind: String
    var subjectId: UUID?
    var subjectName: String
    var date: Date
    var attended: Bool
    var recurringSessionId: UUID?
    var calendarEventId: UUID?

    init(id: UUID = UUID(), title: String, kind: String, subjectId: UUID? = nil, subjectName: String = "", date: Date = Date(), attended: Bool = false, recurringSessionId: UUID? = nil, calendarEventId: UUID? = nil) {
        self.id = id
        self.title = title
        self.kind = kind
        self.subjectId = subjectId
        self.subjectName = subjectName
        self.date = date
        self.attended = attended
        self.recurringSessionId = recurringSessionId
        self.calendarEventId = calendarEventId
    }
}

// MARK: - Study Session
struct StudySession: Identifiable, Codable {
    let id: UUID
    var subjectId: UUID?
    var subjectName: String
    var startTime: Date
    var endTime: Date
    var durationMinutes: Int
    var weekKey: String

    init(id: UUID = UUID(), subjectId: UUID? = nil, subjectName: String, startTime: Date, endTime: Date, durationMinutes: Int) {
        self.id = id
        self.subjectId = subjectId
        self.subjectName = subjectName
        self.startTime = startTime
        self.endTime = endTime
        self.durationMinutes = durationMinutes

        let cal = Calendar.current
        let startOfWeek = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: startTime)) ?? startTime
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        self.weekKey = fmt.string(from: startOfWeek)
    }
}

// MARK: - Assessment
struct Assessment: Identifiable, Codable {
    let id: UUID
    var subjectId: UUID?
    var subjectName: String
    var name: String
    var score: Double
    var maxScore: Double
    var weight: Double
    var date: Date
    var linkedToDP: Bool

    init(id: UUID = UUID(), subjectId: UUID? = nil, subjectName: String = "", name: String, score: Double, maxScore: Double = 100, weight: Double = 0, date: Date = Date(), linkedToDP: Bool = false) {
        self.id = id
        self.subjectId = subjectId
        self.subjectName = subjectName
        self.name = name
        self.score = score
        self.maxScore = maxScore
        self.weight = weight
        self.date = date
        self.linkedToDP = linkedToDP
    }

    var percentage: Double {
        guard maxScore > 0 else { return 0 }
        return (score / maxScore) * 100
    }
}

// MARK: - Friend
struct Friend: Identifiable, Codable {
    let id: UUID
    var name: String
    var email: String

    init(id: UUID = UUID(), name: String, email: String) {
        self.id = id
        self.name = name
        self.email = email
    }
}

// MARK: - Pomodoro Settings
struct PomodoroSettings: Codable {
    var workMinutes: Int = 25
    var shortBreakMinutes: Int = 5
    var longBreakMinutes: Int = 15
    var roundsUntilLongBreak: Int = 4
}
