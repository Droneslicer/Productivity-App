import SwiftUI

struct StudyTimerView: View {
    @EnvironmentObject var studyStore: StudyStore
    @Environment(\.dismiss) var dismiss
    let subjectId: UUID
    let subjectName: String
    @State private var workMinutes: Double = 25
    @State private var isRunning = false
    @State private var timeRemaining = 1500
    @State private var totalTime = 1500
    @State private var timer: Timer? = nil
    @State private var phase: String = "Work"

    private var timerColor: Color { phase == "Break" ? .green : phase == "Long Break" ? .purple : .blue }

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                VStack(spacing: 32) {
                    Text("Studying: \(subjectName)").font(.headline).foregroundStyle(.secondary)

                    if !isRunning {
                        VStack(spacing: 12) {
                            Text("Session Length: \(Int(workMinutes)) min").font(.subheadline.bold())
                            Slider(value: $workMinutes, in: 5...120, step: 5).tint(.blue).padding(.horizontal)
                        }
                    }

                    ZStack {
                        Circle().stroke(Color.white.opacity(0.1), lineWidth: 14).frame(width: 260, height: 260)
                        Circle()
                            .trim(from: 0, to: Double(timeRemaining) / Double(max(totalTime, 1)))
                            .stroke(timerColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 260, height: 260)
                            .animation(.easeInOut(duration: 0.5), value: timeRemaining)
                        VStack(spacing: 4) {
                            Text(formatTime(timeRemaining)).font(.system(size: 56, weight: .bold, design: .monospaced))
                            Text(phase).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 24) {
                        Button {
                            if isRunning { timer?.invalidate(); isRunning = false } else { startTimer() }
                        } label: {
                            Image(systemName: isRunning ? "pause.fill" : "play.fill").font(.system(size: 28, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 80, height: 80).background(isRunning ? Color.orange : Color.blue).clipShape(Circle())
                        }
                        Button { timer?.invalidate(); isRunning = false; saveSession(); dismiss() } label: {
                            Image(systemName: "checkmark").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 64, height: 64).background(Color.green).clipShape(Circle())
                        }
                        Button { timer?.invalidate(); isRunning = false; resetTimer() } label: {
                            Image(systemName: "arrow.counterclockwise").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 64, height: 64).background(Color.red.opacity(0.8)).clipShape(Circle())
                        }
                    }
                }.padding()
            }
            .navigationTitle("Study Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") { timer?.invalidate(); dismiss() } }
            }
            .onDisappear { timer?.invalidate() }
        }
    }

    private func startTimer() {
        totalTime = Int(workMinutes) * 60; timeRemaining = totalTime; isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeRemaining > 0 { timeRemaining -= 1 } else { timer?.invalidate(); isRunning = false; saveSession() }
        }
    }

    private func resetTimer() { timeRemaining = Int(workMinutes) * 60 }

    private func saveSession() {
        let completed = totalTime - timeRemaining; guard completed > 0 else { return }
        let mins = max(1, completed / 60)
        let session = StudySession(subjectId: subjectId, subjectName: subjectName, startTime: Date().addingTimeInterval(-Double(completed)), endTime: Date(), durationMinutes: mins)
        studyStore.addSession(session)
    }

    private func formatTime(_ seconds: Int) -> String { return String(format: "%02d:%02d", seconds / 60, seconds % 60) }
}
