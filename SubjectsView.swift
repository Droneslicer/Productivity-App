import SwiftUI

struct SubjectsView: View {
    @EnvironmentObject var store: SubjectStore
    @EnvironmentObject var studyStore: StudyStore
    @State private var showingAddSubject = false

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                if store.subjects.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "book.closed").font(.system(size: 48)).foregroundStyle(.secondary)
                        Text("No subjects yet").font(.title3.bold())
                        Text("Tap + to add your first subject").font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    List {
                        ForEach(store.subjects) { subject in
                            NavigationLink(destination: SubjectDetailView2(subject: subject)) {
                                SubjectRowView(subject: subject)
                            }
                            .listRowBackground(Color.white.opacity(0.08))
                            .listRowSeparatorTint(.white.opacity(0.1))
                        }.onDelete(perform: store.deleteSubject)
                    }.scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Subjects")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button { showingAddSubject = true } label: { Image(systemName: "plus") } }
            }
            .sheet(isPresented: $showingAddSubject) { AddSubjectView2() }
        }
    }
}

struct SubjectRowView: View {
    let subject: Subject
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(subject.name).font(.headline)
                Spacer()
                DPBadge2(hasDP: subject.hasDP, mark: subject.currentDPMark)
            }
            ProgressView(value: subject.progressToDP).tint(subject.hasDP ? .green : .blue)
            HStack {
                Text("\(Int(subject.currentDPMark))% DP").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("Threshold: \(Int(subject.dpThreshold))%").font(.caption).foregroundStyle(.secondary)
            }
        }.padding(.vertical, 8)
    }
}

struct DPBadge2: View {
    let hasDP: Bool
    let mark: Double
    var body: some View {
        Text(hasDP ? "DP OK" : "No DP").font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 4)
            .background(hasDP ? Color.green.opacity(0.2) : Color.red.opacity(0.2))
            .foregroundStyle(hasDP ? .green : .red).clipShape(Capsule())
    }
}

struct AddSubjectView2: View {
    @EnvironmentObject var store: SubjectStore
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var threshold = ""
    @State private var components: [GradeComponent] = []
    @State private var showingAddComp = false
    var totalWeight: Double { components.reduce(0) { $0 + $1.weight } * 100 }
    var isValid: Bool { !name.isEmpty && !threshold.isEmpty && !components.isEmpty && abs(totalWeight - 100) < 0.01 }

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Subject Info") {
                        TextField("Subject name", text: $name)
                        TextField("DP threshold", text: $threshold).keyboardType(.decimalPad)
                    }.listRowBackground(Color.white.opacity(0.08))
                    Section {
                        ForEach(components) { comp in CompSummaryRow2(component: comp) }.onDelete { components.remove(atOffsets: $0) }
                        Button { showingAddComp = true } label: { Label("Add Component", systemImage: "plus.circle") }
                    } header: { HStack { Text("Components"); Spacer(); Text("Total: \(Int(totalWeight))%").foregroundStyle(abs(totalWeight - 100) < 0.01 ? .green : .orange) } }
                    .listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("New Subject")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { let t = Double(threshold) ?? 40; store.addSubject(Subject(name: name, dpThreshold: t, components: components)); dismiss() }.bold().disabled(!isValid)
                }
            }
            .sheet(isPresented: $showingAddComp) { AddCompView2 { c in components.append(c) } }
        }
    }
}

struct CompSummaryRow2: View {
    let component: GradeComponent
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack { Text(component.name).font(.headline); Spacer(); Text("\(Int(component.weight * 100))%").font(.subheadline.bold()).foregroundStyle(.blue) }
            Text("Best \(component.bestCount) of \(component.totalCount)").font(.caption).foregroundStyle(.secondary)
        }.padding(.vertical, 4)
    }
}

struct AddCompView2: View {
    @Environment(\.dismiss) var dismiss
    var onSave: (GradeComponent) -> Void
    @State private var name = ""
    @State private var weight = ""
    @State private var total = ""
    @State private var best = ""
    var valid: Bool { !name.isEmpty && !weight.isEmpty && !total.isEmpty && !best.isEmpty && (Int(best) ?? 0) <= (Int(total) ?? 0) }
    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Component") {
                        TextField("Name", text: $name)
                        TextField("Weight %", text: $weight).keyboardType(.decimalPad)
                    }.listRowBackground(Color.white.opacity(0.08))
                    Section("Scoring") {
                        TextField("Total count", text: $total).keyboardType(.numberPad)
                        TextField("Best count", text: $best).keyboardType(.numberPad)
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("New Component")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") { let w = (Double(weight) ?? 0) / 100; onSave(GradeComponent(name: name, weight: w, totalCount: Int(total) ?? 1, bestCount: Int(best) ?? 1)); dismiss() }.bold().disabled(!valid)
                }
            }
        }
    }
}

struct SubjectDetailView2: View {
    @EnvironmentObject var store: SubjectStore
    @EnvironmentObject var studyStore: StudyStore
    let subject: Subject
    @State private var showingTimer = false
    @State private var showingAddSession = false
    var current: Subject { store.subjects.first(where: { $0.id == subject.id }) ?? subject }

    var body: some View {
        ZStack { Color(white: 0.06).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("DP Mark").font(.caption).foregroundStyle(.secondary)
                                Text("\(String(format: "%.1f", current.currentDPMark))%").font(.system(size: 48, weight: .bold))
                            }
                            Spacer()
                            DPBadge2(hasDP: current.hasDP, mark: current.currentDPMark)
                        }
                        ProgressView(value: current.progressToDP).tint(current.hasDP ? .green : .blue)
                        if !current.hasDP {
                            Text("Need \(String(format: "%.1f", current.dpThreshold - current.currentDPMark))% more").font(.caption).foregroundStyle(.orange)
                        }
                        Button { showingTimer = true } label: {
                            Label("Study Mode", systemImage: "timer").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(Color.blue.opacity(0.2)).foregroundStyle(.blue).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 20)).padding(.horizontal)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Regular Sessions").font(.headline)
                                Text("Classes, labs, tutorials and other repeat sessions").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { showingAddSession = true } label: {
                                Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(.blue)
                            }
                        }

                        if current.recurringSessions.isEmpty {
                            Text("No regular sessions yet")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(current.recurringSessions) { session in
                                RecurringSessionRow(session: session) {
                                    store.deleteRecurringSession(sessionID: session.id, fromSubject: current.id)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal)

                    ForEach(current.components) { comp in CompDetailCard2(subject: current, component: comp) }
                }.padding(.vertical)
            }
        }
        .navigationTitle(current.name)
        .sheet(isPresented: $showingTimer) { StudyTimerView(subjectId: current.id, subjectName: current.name) }
        .sheet(isPresented: $showingAddSession) { AddRecurringSessionView(subject: current) }
    }
}

struct RecurringSessionRow: View {
    let session: RecurringSession
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName(for: session.kind)).foregroundStyle(.blue).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.title).font(.subheadline.bold())
                Text("\(weekdayName(session.weekday)) at \(session.timeText) - \(session.kind)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: onDelete) {
                Image(systemName: "trash").foregroundStyle(.red).frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func iconName(for kind: String) -> String {
        switch kind {
        case "Lab", "Practical": return "flask"
        case "Tutorial": return "person.2"
        case "Seminar": return "bubble.left.and.bubble.right"
        default: return "book"
        }
    }
}

struct AddRecurringSessionView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: SubjectStore
    let subject: Subject
    @State private var title = ""
    @State private var kind = "Class"
    @State private var weekday = Calendar.current.component(.weekday, from: Date())
    @State private var time = Date()
    let kinds = ["Class", "Lab", "Tutorial", "Practical", "Seminar", "Other"]

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Session") {
                        TextField("Name", text: $title)
                        Picker("Type", selection: $kind) {
                            ForEach(kinds, id: \.self) { Text($0).tag($0) }
                        }
                        Picker("Day", selection: $weekday) {
                            ForEach(1...7, id: \.self) { day in
                                Text(weekdayName(day)).tag(day)
                            }
                        }
                        DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("Add Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let hour = Calendar.current.component(.hour, from: time)
                        let minute = Calendar.current.component(.minute, from: time)
                        store.addRecurringSession(
                            RecurringSession(
                                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                                kind: kind,
                                weekday: weekday,
                                hour: hour,
                                minute: minute
                            ),
                            toSubject: subject.id
                        )
                        dismiss()
                    }
                    .bold()
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

func weekdayName(_ weekday: Int) -> String {
    let names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    let index = max(1, min(weekday, 7)) - 1
    return names[index]
}

struct CompDetailCard2: View {
    @EnvironmentObject var store: SubjectStore
    let subject: Subject
    let component: GradeComponent
    @State private var showingAdd = false
    @State private var newLabel = ""
    @State private var newScore = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(component.name).font(.headline)
                    Text("Best \(component.bestCount) of \(component.totalCount) - \(Int(component.weight * 100))%").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(String(format: "%.1f", component.componentMark))%").font(.title3.bold()).foregroundStyle(.blue)
            }
            if !component.entries.isEmpty {
                let sorted = component.entries.sorted { $0.score > $1.score }
                ForEach(sorted.indices, id: \.self) { i in
                    let e = sorted[i]
                    HStack {
                        Image(systemName: i < component.bestCount ? "checkmark.circle.fill" : "circle").foregroundStyle(i < component.bestCount ? .green : .secondary).font(.caption)
                        Text(e.label).font(.subheadline)
                        Spacer()
                        Text("\(String(format: "%.1f", e.score))%").font(.subheadline.bold()).foregroundStyle(i < component.bestCount ? .primary : .secondary)
                    }
                }
            }
            if component.entries.count < component.totalCount {
                Button { newLabel = "\(component.name) \(component.entries.count + 1)"; showingAdd = true } label: {
                    Label("Add score", systemImage: "plus.circle").font(.subheadline).foregroundStyle(.blue)
                }
            }
        }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 20)).padding(.horizontal)
        .sheet(isPresented: $showingAdd) {
            AddScoreSheet2(label: newLabel) {
                let s = Double($0) ?? 0
                store.addScore(ScoreEntry(score: s, label: newLabel), toComponent: component.id, inSubject: subject.id)
            }
        }
    }
}

struct AddScoreSheet2: View {
    @Environment(\.dismiss) var dismiss
    let label: String
    var onSave: (String) -> Void
    @State private var score = ""
    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section { Text(label).font(.subheadline).foregroundStyle(.secondary); TextField("Score", text: $score).keyboardType(.decimalPad) }
                    .listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("Add Score")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { Button("Save") { onSave(score); dismiss() }.bold().disabled(score.isEmpty) }
            }
        }
    }
}
