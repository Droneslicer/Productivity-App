import Foundation
import Combine
import SwiftUI

class EventStore: ObservableObject {
    @Published var events: [CalendarEvent] = [] {
        didSet { save() }
    }

    init() { load() }

    // MARK: - Persistence
    func save() {
        if let data = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(data, forKey: "events")
        }
    }

    func load() {
        if let data = UserDefaults.standard.data(forKey: "events"),
           let saved = try? JSONDecoder().decode([CalendarEvent].self, from: data) {
            events = saved
        }
    }

    // MARK: - CRUD
    func addEvent(_ event: CalendarEvent) {
        events.append(event)
    }

    func updateEvent(_ event: CalendarEvent) {
        if let i = events.firstIndex(where: { $0.id == event.id }) {
            events[i] = event
        }
    }

    func deleteEvent(id: UUID) {
        events.removeAll(where: { $0.id == id })
    }

    // MARK: - Querying
    func eventsFor(date: Date) -> [CalendarEvent] {
        events.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    func hasAnyEventOn(date: Date) -> Bool {
        events.contains(where: { Calendar.current.isDate($0.date, inSameDayAs: date) })
    }

    func eventCountOn(date: Date) -> Int {
        events.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.count
    }
}
