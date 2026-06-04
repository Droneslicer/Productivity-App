import Foundation
import Combine
import SwiftUI

class SubjectStore: ObservableObject {
    @Published var subjects: [Subject] = [] {
        didSet { save() }
    }

    init() { load() }

    // MARK: - Persistence
    func save() {
        if let data = try? JSONEncoder().encode(subjects) {
            UserDefaults.standard.set(data, forKey: "subjects")
        }
    }

    func load() {
        if let data = UserDefaults.standard.data(forKey: "subjects"),
           let saved = try? JSONDecoder().decode([Subject].self, from: data) {
            subjects = saved
        }
    }

    // MARK: - Subject Operations
    func addSubject(_ subject: Subject) {
        subjects.append(subject)
    }

    func deleteSubject(at offsets: IndexSet) {
        subjects.remove(atOffsets: offsets)
    }

    func updateSubject(_ subject: Subject) {
        if let i = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[i] = subject
        }
    }

    func subject(id: UUID?) -> Subject? {
        guard let id else { return nil }
        return subjects.first { $0.id == id }
    }

    // MARK: - Recurring Sessions
    func addRecurringSession(_ session: RecurringSession, toSubject subjectID: UUID) {
        if let i = subjects.firstIndex(where: { $0.id == subjectID }) {
            subjects[i].recurringSessions.append(session)
        }
    }

    func updateRecurringSession(_ session: RecurringSession, inSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }),
           let ri = subjects[si].recurringSessions.firstIndex(where: { $0.id == session.id }) {
            subjects[si].recurringSessions[ri] = session
        }
    }

    func deleteRecurringSession(sessionID: UUID, fromSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }) {
            subjects[si].recurringSessions.removeAll { $0.id == sessionID }
        }
    }

    // MARK: - Component Operations
    func addComponent(_ component: GradeComponent, toSubject subjectID: UUID) {
        if let i = subjects.firstIndex(where: { $0.id == subjectID }) {
            subjects[i].components.append(component)
        }
    }

    func deleteComponent(componentID: UUID, fromSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }),
           let ci = subjects[si].components.firstIndex(where: { $0.id == componentID }) {
            subjects[si].components.remove(at: ci)
        }
    }

    func updateComponent(_ component: GradeComponent, inSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }),
           let ci = subjects[si].components.firstIndex(where: { $0.id == component.id }) {
            subjects[si].components[ci] = component
        }
    }

    // MARK: - Score Operations
    func addScore(_ score: ScoreEntry, toComponent componentID: UUID, inSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }),
           let ci = subjects[si].components.firstIndex(where: { $0.id == componentID }) {
            subjects[si].components[ci].entries.append(score)
        }
    }

    func deleteScore(scoreID: UUID, fromComponent componentID: UUID, inSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }),
           let ci = subjects[si].components.firstIndex(where: { $0.id == componentID }),
           let ei = subjects[si].components[ci].entries.firstIndex(where: { $0.id == scoreID }) {
            subjects[si].components[ci].entries.remove(at: ei)
        }
    }

    func updateScore(_ score: ScoreEntry, inComponent componentID: UUID, inSubject subjectID: UUID) {
        if let si = subjects.firstIndex(where: { $0.id == subjectID }),
           let ci = subjects[si].components.firstIndex(where: { $0.id == componentID }),
           let ei = subjects[si].components[ci].entries.firstIndex(where: { $0.id == score.id }) {
            subjects[si].components[ci].entries[ei] = score
        }
    }

    // MARK: - Computed Helpers
    var totalSubjects: Int {
        subjects.count
    }

    var subjectsWithDP: Int {
        subjects.filter { $0.hasDP }.count
    }

    var overallProgress: Double {
        guard !subjects.isEmpty else { return 0 }
        return subjects.reduce(0) { $0 + $1.currentDPMark } / Double(subjects.count)
    }
}

