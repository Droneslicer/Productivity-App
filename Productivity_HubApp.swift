import SwiftUI

@main
struct Productivity_HubApp: App {
    @StateObject var user = UserStore()
    @StateObject var store = SubjectStore()
    @StateObject var eventStore = EventStore()
    @StateObject var studyStore = StudyStore()
    @StateObject var friendStore = FriendStore()
    @StateObject var attendanceStore = AttendanceStore()
    @StateObject var gradeStore = GradeStore()

    var body: some Scene {
        WindowGroup {
            if user.isSignedIn {
                ContentView()
                    .environmentObject(user)
                    .environmentObject(store)
                    .environmentObject(eventStore)
                    .environmentObject(studyStore)
                    .environmentObject(friendStore)
                    .environmentObject(attendanceStore)
                    .environmentObject(gradeStore)
            } else {
                AuthView()
                    .environmentObject(user)
            }
        }
    }
}
