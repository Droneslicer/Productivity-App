import SwiftUI

struct ContentView: View {
    @EnvironmentObject var user: UserStore
    @EnvironmentObject var store: SubjectStore
    @EnvironmentObject var eventStore: EventStore
    @EnvironmentObject var studyStore: StudyStore
    @EnvironmentObject var friendStore: FriendStore
    @EnvironmentObject var attendanceStore: AttendanceStore
    @EnvironmentObject var gradeStore: GradeStore

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Home", systemImage: "house.fill") }

            SubjectsView()
                .tabItem { Label("Subjects", systemImage: "book.fill") }

            GradesView()
                .tabItem { Label("Grades", systemImage: "graduationcap.fill") }

            CalendarView()
                .tabItem { Label("Calendar", systemImage: "calendar") }

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.fill") }
        }
        .tint(.blue)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .environmentObject(UserStore())
        .environmentObject(SubjectStore())
        .environmentObject(EventStore())
        .environmentObject(StudyStore())
        .environmentObject(FriendStore())
        .environmentObject(AttendanceStore())
        .environmentObject(GradeStore())
}
