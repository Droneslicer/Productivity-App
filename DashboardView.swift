import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var profile: UserStore
    @EnvironmentObject var store: SubjectStore
    @EnvironmentObject var studyStore: StudyStore
    @EnvironmentObject var attendanceStore: AttendanceStore
    @EnvironmentObject var eventStore: EventStore
    @EnvironmentObject var gradeStore: GradeStore
    @State private var showingAddAttendance = false
    @State private var editingAttendanceItem: AttendanceItem?

    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
    }

    var todayAttendance: [AttendanceItem] {
        attendanceStore.itemsFor(date: Date())
    }

    var todayEvents: [CalendarEvent] {
        eventStore.eventsFor(date: Date())
    }

    var upcomingAssessments: [Assessment] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: 7, to: start) ?? Date()
        return gradeStore.assessments
            .filter { $0.date >= start && $0.date <= end }
            .sorted { $0.date < $1.date }
    }

    var warningItems: [String] {
        var warnings: [String] = []
        warnings.append(contentsOf: store.subjects.filter { !$0.hasDP }.map { "\($0.name) needs DP attention" })
        warnings.append(contentsOf: attendanceStore.atRiskSubjects().map { "\($0.subject) attendance is \($0.percentage)%" })
        return Array(warnings.prefix(4))
    }

    var weeklyData: [(String, Int, Color)] {
        let colors: [Color] = [.blue, .green, .orange, .purple, .pink, .red]
        let data = store.subjects.map { ($0.name, studyStore.minutesThisWeek(forSubject: $0.id)) }
            .filter { $0.1 > 0 }
        var result: [(String, Int, Color)] = []
        for (i, item) in data.enumerated() {
            result.append((item.0, item.1, colors[i % colors.count]))
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Date(), style: .date).font(.caption).foregroundStyle(.secondary)
                        Text("\(greeting), \(profile.name.isEmpty ? "there" : profile.name)")
                            .font(.largeTitle.bold())
                    }.padding(.horizontal)

                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Overall DP").font(.headline)
                                Text("\(store.totalSubjects) subjects tracked").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            ZStack {
                                Circle().stroke(Color.white.opacity(0.1), lineWidth: 7)
                                Circle()
                                    .trim(from: 0, to: max(store.overallProgress / 100, 0.01))
                                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text("\(Int(store.overallProgress))%")
                                    .font(.system(size: 16, weight: .bold))
                            }.frame(width: 80, height: 80)
                        }
                        HStack(spacing: 12) {
                            statCard(val: "\(store.totalSubjects)", lab: "Subjects")
                            statCard(val: "\(store.subjectsWithDP)", lab: "DP Achieved")
                            statCard(val: "\(studyStore.totalMinutesToday())m", lab: "Today")
                        }
                    }
                    .padding()
                    .background(.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal)

                    attendanceSection
                    todayActionSection

                    Text("Study Time This Week").font(.title3.bold()).padding(.horizontal)

                    if !weeklyData.isEmpty {
                        StudyPieChart(data: weeklyData)
                            .frame(height: 220)
                            .padding(.horizontal)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "chart.pie").font(.system(size: 36)).foregroundStyle(.secondary)
                            Text("No study sessions this week").font(.subheadline).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity).padding()
                    }

                    Text("Your Subjects").font(.title3.bold()).padding(.horizontal)

                    if store.subjects.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "book.closed").font(.system(size: 36)).foregroundStyle(.secondary)
                            Text("No subjects yet").font(.subheadline).foregroundStyle(.secondary)
                            Text("Go to Subjects tab to add one").font(.caption).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity).padding(.top, 12)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(store.subjects) { sub in
                                HStack(spacing: 12) {
                                    Circle().fill(sub.hasDP ? Color.green : Color.blue).frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(sub.name).font(.subheadline.bold())
                                        Text("\(Int(sub.currentDPMark))% DP mark").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    DPBadgeView(hasDP: sub.hasDP, mark: sub.currentDPMark)
                                }
                                .padding()
                                .background(Color.white.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }.padding(.horizontal)
                    }
                }.padding(.vertical)
            }
            .background(Color(white: 0.06))
            .navigationBarHidden(true)
        }
        .onAppear { attendanceStore.generateTodayItems(from: store.subjects) }
        .sheet(isPresented: $showingAddAttendance) { AddAttendanceView() }
        .sheet(item: $editingAttendanceItem) { item in AddAttendanceView(item: item) }
    }

    private var attendanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today's Attendance").font(.title3.bold())
                    Text("\(todayAttendance.filter { $0.attended }.count) of \(todayAttendance.count) completed")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { showingAddAttendance = true } label: {
                    Label("Add", systemImage: "plus").font(.subheadline).foregroundStyle(.blue)
                }
            }

            if todayAttendance.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "checklist").font(.system(size: 34)).foregroundStyle(.secondary)
                    Text("No sessions recorded today").font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            } else {
                VStack(spacing: 10) {
                    ForEach(todayAttendance) { item in
                        AttendanceRow(item: item) {
                            attendanceStore.toggleAttendance(id: item.id)
                        } onEdit: {
                            editingAttendanceItem = item
                        } onDelete: {
                            attendanceStore.deleteItem(id: item.id)
                        }
                    }
                }
            }
        }
        .padding()
        .background(.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }

    private var todayActionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today").font(.title3.bold())
            if todayEvents.isEmpty && upcomingAssessments.isEmpty && warningItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "sparkles").font(.system(size: 32)).foregroundStyle(.secondary)
                    Text("No calendar items or alerts today").font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            } else {
                ForEach(todayEvents) { event in
                    ActionItemRow(icon: "calendar", title: event.title, detail: event.subjectName.isEmpty ? "Calendar" : event.subjectName, color: .blue)
                }
                ForEach(upcomingAssessments.prefix(3)) { assessment in
                    ActionItemRow(icon: "doc.text", title: assessment.name, detail: assessment.subjectName.isEmpty ? "Upcoming assessment" : assessment.subjectName, color: .purple)
                }
                ForEach(warningItems, id: \.self) { warning in
                    ActionItemRow(icon: "exclamationmark.triangle.fill", title: warning, detail: "Check your progress", color: .orange)
                }
            }
            NavigationLink(destination: StudyTimerPickerView()) {
                Label("Start Study Timer", systemImage: "timer")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.blue.opacity(0.2))
                    .foregroundStyle(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding()
        .background(.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }

    private func statCard(val: String, lab: String) -> some View {
        VStack(spacing: 4) {
            Text(val).font(.title2.bold())
            Text(lab).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct AttendanceRow: View {
    let item: AttendanceItem
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.attended ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.attended ? .green : .secondary)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.subheadline.bold())
                HStack(spacing: 6) {
                    Text(item.date, style: .time).font(.caption).foregroundStyle(.secondary)
                    Text("-").font(.caption).foregroundStyle(.secondary)
                    Text(item.kind).font(.caption).foregroundStyle(.secondary)
                    if !item.subjectName.isEmpty {
                        Text("-").font(.caption).foregroundStyle(.secondary)
                        Text(item.subjectName).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .font(.subheadline)
                    .foregroundStyle(.blue)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct ActionItemRow: View {
    let icon: String
    let title: String
    let detail: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.14))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.bold())
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct StudyTimerPickerView: View {
    @EnvironmentObject var store: SubjectStore

    var body: some View {
        ZStack { Color(white: 0.06).ignoresSafeArea()
            if store.subjects.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "book.closed").font(.system(size: 36)).foregroundStyle(.secondary)
                    Text("Add a subject first").font(.subheadline).foregroundStyle(.secondary)
                }
            } else {
                List {
                    ForEach(store.subjects) { subject in
                        NavigationLink(destination: StudyTimerView(subjectId: subject.id, subjectName: subject.name)) {
                            Text(subject.name)
                        }
                        .listRowBackground(Color.white.opacity(0.08))
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("Study Timer")
    }
}

struct AddAttendanceView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var subjectStore: SubjectStore
    @EnvironmentObject var attendanceStore: AttendanceStore
    @EnvironmentObject var eventStore: EventStore
    let item: AttendanceItem?
    @State private var title = ""
    @State private var kind = "Class"
    @State private var selectedSubjectId: UUID?
    @State private var date = Date()
    @State private var attended = false
    @State private var addToCalendar = false
    let kinds = ["Class", "Lab", "Tutorial", "Practical", "Seminar", "Other"]

    init(item: AttendanceItem? = nil) {
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _kind = State(initialValue: item?.kind ?? "Class")
        _selectedSubjectId = State(initialValue: item?.subjectId)
        _date = State(initialValue: item?.date ?? Date())
        _attended = State(initialValue: item?.attended ?? false)
    }

    var selectedSubject: Subject? {
        subjectStore.subjects.first { $0.id == selectedSubjectId }
    }

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Session") {
                        TextField("Name", text: $title)
                        Picker("Type", selection: $kind) {
                            ForEach(kinds, id: \.self) { Text($0).tag($0) }
                        }
                        Picker("Subject", selection: $selectedSubjectId) {
                            Text("None").tag(nil as UUID?)
                            ForEach(subjectStore.subjects) { subject in
                                Text(subject.name).tag(Optional(subject.id))
                            }
                        }
                        DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        Toggle("Attended", isOn: $attended)
                        Toggle("Add to Calendar", isOn: $addToCalendar)
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle(item == nil ? "Add Attendance" : "Edit Attendance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        var savedItem = AttendanceItem(
                            id: item?.id ?? UUID(),
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            kind: kind,
                            subjectId: selectedSubject?.id,
                            subjectName: selectedSubject?.name ?? "",
                            date: date,
                            attended: attended,
                            recurringSessionId: item?.recurringSessionId,
                            calendarEventId: item?.calendarEventId
                        )

                        if addToCalendar && savedItem.calendarEventId == nil {
                            let event = CalendarEvent(
                                title: "\(kind): \(savedItem.title)",
                                date: date,
                                color: "#22C55E",
                                notes: "Linked attendance item",
                                subjectId: savedItem.subjectId,
                                subjectName: savedItem.subjectName,
                                attendanceItemId: savedItem.id
                            )
                            eventStore.addEvent(event)
                            savedItem.calendarEventId = event.id
                        }

                        if item == nil {
                            attendanceStore.addItem(savedItem)
                        } else {
                            attendanceStore.updateItem(savedItem)
                        }
                        dismiss()
                    }
                    .bold()
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct StudyPieChart: View {
    let data: [(label: String, value: Int, color: Color)]
    @State private var selectedIndex: Int? = nil

    var total: Int { data.reduce(0) { $0 + $1.value } }

    private func angle(for value: Int) -> Double {
        return (Double(value) / Double(max(total, 1))) * 360
    }

    var body: some View {
        HStack(spacing: 24) {
            ZStack {
                ForEach(0..<data.count, id: \.self) { i in
                    PieSliceShape(
                        startAngle: data[0..<i].reduce(0) { $0 + angle(for: $1.value) },
                        angle: angle(for: data[i].value),
                        selected: selectedIndex == i
                    )
                    .fill(data[i].color)
                    .animation(.easeInOut, value: selectedIndex)
                    .onTapGesture { selectedIndex = (selectedIndex == i) ? nil : i }
                }
            }
            .frame(width: 160, height: 160)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(0..<data.count, id: \.self) { i in
                    HStack(spacing: 8) {
                        Circle().fill(data[i].color).frame(width: 12, height: 12)
                        Text(data[i].label).font(.caption)
                        Spacer()
                        Text("\(data[i].value)m").font(.caption.bold())
                    }
                    .padding(6)
                    .background(selectedIndex == i ? Color.white.opacity(0.1) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .onTapGesture { selectedIndex = (selectedIndex == i) ? nil : i }
                }
            }
        }
    }
}

struct PieSliceShape: Shape {
    var startAngle: Double
    var angle: Double
    var selected: Bool

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2 * (selected ? 0.95 : 0.9)
        var p = Path()
        p.move(to: center)
        p.addArc(center: center, radius: radius,
                 startAngle: .degrees(startAngle - 90),
                 endAngle: .degrees(startAngle + angle - 90), clockwise: false)
        p.closeSubpath()
        return p
    }
}

struct DPBadgeView: View {
    let hasDP: Bool
    let mark: Double
    var body: some View {
        Text(hasDP ? "DP OK" : "No DP")
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(hasDP ? Color.green.opacity(0.2) : Color.red.opacity(0.2))
            .foregroundStyle(hasDP ? .green : .red)
            .clipShape(Capsule())
    }
}
