import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var eventStore: EventStore
    @State private var currentMonth = Date()
    @State private var selectedDate = Date()
    @State private var showingAddEvent = false
    let calendar = Calendar.current

    var monthDays: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))
        else { return [] }
        let firstWeekday = calendar.component(.weekday, from: firstDay) - 1
        var days: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDay) { days.append(date) }
        }
        return days
    }

    var monthTitle: String {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
        return f.string(from: currentMonth)
    }

    var selectedEvents: [CalendarEvent] { eventStore.eventsFor(date: selectedDate) }

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        HStack {
                            Button { currentMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth } label: {
                                Image(systemName: "chevron.left").font(.title3.bold()).foregroundStyle(.blue)
                            }
                            Spacer()
                            Text(monthTitle).font(.title3.bold())
                            Spacer()
                            Button { currentMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth } label: {
                                Image(systemName: "chevron.right").font(.title3.bold()).foregroundStyle(.blue)
                            }
                        }.padding(.horizontal)

                        HStack { ForEach(["Sun","Mon","Tue","Wed","Thu","Fri","Sat"], id: \.self) { d in
                            Text(d).font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                        }}.padding(.horizontal)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                            ForEach(monthDays.indices, id: \.self) { index in
                                if let date = monthDays[index] {
                                    let isSel = calendar.isDate(date, inSameDayAs: selectedDate)
                                    let isToday = calendar.isDateInToday(date)
                                    let hasEvents = !eventStore.eventsFor(date: date).isEmpty
                                    Button { selectedDate = date } label: {
                                        ZStack {
                                            Text("\(calendar.component(.day, from: date))")
                                                .font(.system(size: 15, weight: isToday ? .bold : .regular))
                                                .frame(width: 36, height: 36)
                                                .background(isSel ? Color.blue : isToday ? Color.blue.opacity(0.2) : Color.clear)
                                                .foregroundStyle(isSel ? .white : isToday ? .blue : .primary)
                                                .clipShape(Circle())
                                            if hasEvents { Circle().fill(Color.blue).frame(width: 6, height: 6).offset(y: 12) }
                                        }
                                    }
                                } else { Color.clear.frame(width: 36, height: 36) }
                            }
                        }.padding(.horizontal)

                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(selectedDate, style: .date).font(.headline)
                                Spacer()
                                Button { showingAddEvent = true } label: {
                                    Label("Add", systemImage: "plus").font(.subheadline).foregroundStyle(.blue)
                                }
                            }.padding(.horizontal)

                            if selectedEvents.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "calendar.badge.exclamationmark").font(.system(size: 36)).foregroundStyle(.secondary)
                                    Text("No events").font(.subheadline).foregroundStyle(.secondary)
                                }.frame(maxWidth: .infinity).padding(.top, 20)
                            } else {
                                ForEach(selectedEvents) { event in
                                    HStack(spacing: 12) {
                                        Circle().fill(colorFrom(hex: event.color)).frame(width: 10, height: 10)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(event.title).font(.subheadline.bold())
                                            if let notes = event.notes, !notes.isEmpty { Text(notes).font(.caption).foregroundStyle(.secondary) }
                                        }
                                        Spacer()
                                        Button {
                                            delete(event)
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.subheadline)
                                                .foregroundStyle(.red)
                                                .frame(width: 36, height: 36)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Delete \(event.title)")
                                    }
                                    .padding(.leading)
                                    .padding(.vertical, 10)
                                    .padding(.trailing, 8)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .contentShape(RoundedRectangle(cornerRadius: 16))
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            delete(event)
                                        } label: {
                                            Label("Delete Event", systemImage: "trash")
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }.padding(.top)
                    }.padding(.vertical)
                }
            }.navigationTitle("Calendar")
        }
        .sheet(isPresented: $showingAddEvent) { AddEventView(date: selectedDate) }
    }

    private func delete(_ event: CalendarEvent) {
        withAnimation {
            eventStore.deleteEvent(id: event.id)
        }
    }
}

struct AddEventView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var eventStore: EventStore
    @EnvironmentObject var attendanceStore: AttendanceStore
    @EnvironmentObject var subjectStore: SubjectStore
    let date: Date
    @State private var title = ""
    @State private var notes = ""
    @State private var color = "#3B82F6"
    @State private var trackAttendance = false
    @State private var attendanceKind = "Class"
    @State private var selectedSubjectId: UUID?
    let colors: [(String, Color)] = [("Blue", .blue), ("Green", .green), ("Red", .red), ("Orange", .orange), ("Purple", .purple), ("Pink", .pink)]
    let kinds = ["Class", "Lab", "Tutorial", "Practical", "Seminar", "Other"]

    var selectedSubject: Subject? {
        subjectStore.subjects.first { $0.id == selectedSubjectId }
    }

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Event") {
                        TextField("Title", text: $title)
                    }.listRowBackground(Color.white.opacity(0.08))

                    Section("Notes") {
                        TextField("Notes (optional)", text: $notes)
                    }.listRowBackground(Color.white.opacity(0.08))

                    Section("Color") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                            ForEach(colors, id: \.0) { pair in
                                Circle().fill(pair.1).frame(width: 32, height: 32)
                                    .overlay(Circle().stroke(Color.white, lineWidth: hexFromColor(pair.1) == color ? 3 : 0))
                                    .onTapGesture { color = hexFromColor(pair.1) }
                            }
                        }
                    }.listRowBackground(Color.white.opacity(0.08))

                    Section("Attendance") {
                        Toggle("Track attendance", isOn: $trackAttendance)
                        if trackAttendance {
                            Picker("Type", selection: $attendanceKind) {
                                ForEach(kinds, id: \.self) { Text($0).tag($0) }
                            }
                            Picker("Subject", selection: $selectedSubjectId) {
                                Text("None").tag(nil as UUID?)
                                ForEach(subjectStore.subjects) { subject in
                                    Text(subject.name).tag(Optional(subject.id))
                                }
                            }
                        }
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("Add Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let eventId = UUID()
                        let attendanceId = trackAttendance ? UUID() : nil
                        let subject = selectedSubject
                        eventStore.addEvent(
                            CalendarEvent(
                                id: eventId,
                                title: title,
                                date: date,
                                color: color,
                                notes: notes.isEmpty ? nil : notes,
                                subjectId: subject?.id,
                                subjectName: subject?.name ?? "",
                                attendanceItemId: attendanceId
                            )
                        )
                        if let attendanceId {
                            attendanceStore.addItem(
                                AttendanceItem(
                                    id: attendanceId,
                                    title: title,
                                    kind: attendanceKind,
                                    subjectId: subject?.id,
                                    subjectName: subject?.name ?? "",
                                    date: date,
                                    attended: false,
                                    calendarEventId: eventId
                                )
                            )
                        }
                        dismiss()
                    }.bold().disabled(title.isEmpty)
                }
            }
        }
    }
}

private func colorFrom(hex: String) -> Color {
    var c = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    if c.hasPrefix("#") { c.remove(at: c.startIndex) }
    if c.count != 6 { return .blue }
    var rgb: UInt64 = 0
    Scanner(string: c).scanHexInt64(&rgb)
    return Color(red: Double((rgb >> 16) & 0xFF) / 255, green: Double((rgb >> 8) & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255)
}

private func hexFromColor(_ color: Color) -> String {
    switch color { case .blue: return "#3B82F6"; case .green: return "#22C55E"; case .red: return "#EF4444"
    case .orange: return "#F97316"; case .purple: return "#A855F7"; case .pink: return "#EC4899"
    default: return "#3B82F6" }
}
