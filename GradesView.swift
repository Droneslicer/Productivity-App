import SwiftUI

class GradeStore: ObservableObject {
    @Published var assessments: [Assessment] = [] { didSet { save() } }
    init() { load() }

    private func key() -> String { "grades_data" }

    private func save() {
        if let d = try? JSONEncoder().encode(assessments) {
            UserDefaults.standard.set(d, forKey: key())
        }
    }

    private func load() {
        if let d = UserDefaults.standard.data(forKey: key()),
           let s = try? JSONDecoder().decode([Assessment].self, from: d) {
            assessments = s
        }
    }

    func add(_ a: Assessment) { assessments.append(a) }
    func delete(at offsets: IndexSet) { assessments.remove(atOffsets: offsets) }
}

struct GradesView: View {
    @EnvironmentObject var store: SubjectStore
    @EnvironmentObject var gradeStore: GradeStore
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(white: 0.06).ignoresSafeArea()
                if gradeStore.assessments.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text").font(.system(size: 48)).foregroundStyle(.secondary)
                        Text("No grades yet").font(.title3.bold())
                        Text("Tap + to record a grade").font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    List {
                        ForEach(gradeStore.assessments.sorted { $0.date > $1.date }) { a in
                            GradeRow(assessment: a)
                        }.onDelete(perform: gradeStore.delete)
                    }.scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Grades")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddGradeView(store: store, gradeStore: gradeStore)
            }
        }
    }
}

struct GradeRow: View {
    let assessment: Assessment
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(assessment.name).font(.headline)
                Spacer()
                if assessment.linkedToDP {
                    Text("DP").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2).background(Color.blue.opacity(0.3)).clipShape(Capsule())
                }
            }
            if !assessment.subjectName.isEmpty {
                Text(assessment.subjectName).font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Text("\(String(format: "%.1f", assessment.percentage))%").font(.subheadline.bold())
                Spacer()
                Text("\(String(format: "%.1f", assessment.score)) / \(String(format: "%.1f", assessment.maxScore))")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }.padding(.vertical, 6)
    }
}

struct AddGradeView: View {
    @Environment(\ .dismiss) var dismiss
    let store: SubjectStore
    let gradeStore: GradeStore
    @State private var name = ""
    @State private var score = ""
    @State private var maxScore = "100"
    @State private var selectedSubject: Subject? = nil
    @State private var linkedToDP = false

    var valid: Bool { !name.isEmpty && !score.isEmpty && !maxScore.isEmpty && selectedSubject != nil }

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Assessment") {
                        TextField("Name (e.g. Test 1)", text: $name)
                        TextField("Score", text: $score).keyboardType(.decimalPad)
                        TextField("Max Score (default 100)", text: $maxScore).keyboardType(.decimalPad)
                    }.listRowBackground(Color.white.opacity(0.08))

                    Section("Subject") {
                        Picker("Subject", selection: $selectedSubject) {
                            Text("Select...").tag(nil as Subject?)
                            ForEach(store.subjects) { s in Text(s.name).tag(s as Subject?) }
                        }
                        if selectedSubject != nil { Toggle("Link to DP", isOn: $linkedToDP) }
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("New Grade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let a = Assessment(subjectId: selectedSubject?.id, subjectName: selectedSubject?.name ?? "", name: name, score: Double(score) ?? 0, maxScore: Double(maxScore) ?? 100, linkedToDP: linkedToDP)
                        gradeStore.add(a); dismiss()
                    }.bold().disabled(!valid)
                }
            }
        }
    }
}
