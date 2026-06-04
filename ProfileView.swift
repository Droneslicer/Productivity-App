import SwiftUI
import PhotosUI

struct ProfileView: View {
    @EnvironmentObject var user: UserStore
    @EnvironmentObject var store: SubjectStore
    @EnvironmentObject var studyStore: StudyStore
    @EnvironmentObject var friendStore: FriendStore
    @EnvironmentObject var attendanceStore: AttendanceStore
    @State private var showingEdit = false
    @State private var showingAddFriend = false
    @State private var showingSignOut = false

    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {
                        VStack(spacing: 16) {
                            if let img = user.profileImage {
                                img.resizable().scaledToFill().frame(width: 90, height: 90).clipShape(Circle()).overlay(Circle().stroke(.blue, lineWidth: 2))
                            } else {
                                Circle().fill(Color.blue.opacity(0.2)).frame(width: 90, height: 90).overlay(
                                    Text(user.name.prefix(1).uppercased()).font(.system(size: 36, weight: .bold)).foregroundStyle(.blue)
                                )
                            }
                            VStack(spacing: 4) {
                                Text(user.name).font(.title2.bold())
                                Text(user.university).font(.subheadline).foregroundStyle(.secondary)
                                Text("\(user.course) - Year \(user.yearOfStudy)").font(.caption).foregroundStyle(.secondary)
                            }
                        }.frame(maxWidth: .infinity).padding(.vertical, 24).background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 20)).padding(.horizontal)

                        HStack(spacing: 12) {
                            StatCard2(value: "\(store.totalSubjects)", label: "Subjects")
                            StatCard2(value: "\(store.subjectsWithDP)", label: "DP Achieved")
                            StatCard2(value: "\(studyStore.totalMinutesToday())m", label: "Studied Today")
                        }.padding(.horizontal)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Attendance Report").font(.title3.bold()).padding(.horizontal)
                            HStack(spacing: 12) {
                                StatCard2(value: "\(attendanceStore.attendedCount)", label: "Attended")
                                StatCard2(value: "\(attendanceStore.missedCount)", label: "Missed")
                                StatCard2(value: "\(attendanceStore.attendancePercentage)%", label: "Attendance")
                            }.padding(.horizontal)
                            HStack(spacing: 12) {
                                StatCard2(value: "\(attendanceStore.items.count)", label: "Total Records")
                                StatCard2(value: "\(attendanceStore.weeklyAttendancePercentage)%", label: "This Week")
                                StatCard2(value: "\(attendanceStore.monthlyAttendancePercentage)%", label: "This Month")
                            }.padding(.horizontal)

                            if attendanceStore.items.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "list.clipboard").font(.system(size: 36)).foregroundStyle(.secondary)
                                    Text("No attendance records yet").font(.subheadline).foregroundStyle(.secondary)
                                }.frame(maxWidth: .infinity).padding(.top, 12)
                            } else {
                                let atRisk = attendanceStore.subjectBreakdown.filter { $0.percentage < 75 }
                                if !atRisk.isEmpty {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("At Risk").font(.headline).padding(.horizontal)
                                        ForEach(atRisk, id: \.subject) { item in
                                            AttendanceReportRow(title: item.subject, subtitle: "\(item.missed) missed", attended: item.attended, missed: item.missed, percentage: item.percentage)
                                        }
                                    }.padding(.horizontal)
                                }

                                if !attendanceStore.subjectBreakdown.isEmpty {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("By Subject").font(.headline).padding(.horizontal)
                                        ForEach(attendanceStore.subjectBreakdown, id: \.subject) { item in
                                            AttendanceReportRow(title: item.subject, subtitle: "\(item.total) records", attended: item.attended, missed: item.missed, percentage: item.percentage)
                                        }
                                    }.padding(.horizontal)
                                }

                                VStack(spacing: 10) {
                                    ForEach(attendanceStore.kindBreakdown, id: \.kind) { item in
                                        AttendanceReportRow(title: item.kind, subtitle: "\(item.total) records", attended: item.attended, missed: item.missed, percentage: item.percentage)
                                    }
                                }.padding(.horizontal)
                            }
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Study History").font(.title3.bold()).padding(.horizontal)
                            StudyBarChart2(store: studyStore).frame(height: 180).padding(.horizontal)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Friends").font(.title3.bold())
                                Spacer()
                                Button { showingAddFriend = true } label: {
                                    Label("Add", systemImage: "person.badge.plus").font(.subheadline).foregroundStyle(.blue)
                                }
                            }.padding(.horizontal)
                            if friendStore.friends.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "person.2.slash").font(.system(size: 36)).foregroundStyle(.secondary)
                                    Text("No friends yet").font(.subheadline).foregroundStyle(.secondary)
                                }.frame(maxWidth: .infinity).padding(.top, 12)
                            } else {
                                ForEach(friendStore.friends) { f in
                                    HStack(spacing: 12) {
                                        Circle().fill(Color.blue.opacity(0.2)).frame(width: 36, height: 36).overlay(
                                            Text(f.name.prefix(1).uppercased()).font(.subheadline.bold()).foregroundStyle(.blue)
                                        )
                                        Text(f.name).font(.subheadline.bold())
                                        Spacer()
                                        Text(f.email).font(.caption).foregroundStyle(.secondary)
                                    }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                                }
                            }
                        }.padding(.top)

                        VStack(spacing: 0) {
                            ProfileOption2(icon: "pencil", label: "Edit Profile") { showingEdit = true }
                            Divider().background(Color.white.opacity(0.1))
                            ProfileOption2(icon: "rectangle.portrait.and.arrow.right", label: "Sign Out", isDestructive: true) { showingSignOut = true }
                        }.background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 20)).padding(.horizontal)
                    }.padding(.vertical)
                }
            }
            .navigationTitle("Profile")
            .sheet(isPresented: $showingEdit) { EditProfileView() }
            .sheet(isPresented: $showingAddFriend) { AddFriendView() }
            .alert("Sign Out?", isPresented: $showingSignOut) {
                Button("Cancel", role: .cancel) {}
                Button("Sign Out", role: .destructive) { user.logout() }
            } message: { Text("Are you sure you want to sign out?") }
        }
    }
}

struct AttendanceReportRow: View {
    let title: String
    let subtitle: String
    let attended: Int
    let missed: Int
    let percentage: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.bold())
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(percentage)%").font(.subheadline.bold()).foregroundStyle(percentage >= 75 ? .green : .orange)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule().fill(percentage >= 75 ? Color.green : Color.orange)
                        .frame(width: proxy.size.width * CGFloat(percentage) / 100)
                }
            }
            .frame(height: 8)
            HStack {
                Text("\(attended) attended").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("\(missed) missed").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct StudyBarChart2: View {
    let store: StudyStore
    var data: [(day: String, minutes: Int)] {
        let fmt = DateFormatter(); fmt.dateFormat = "EEE"
        let cal = Calendar.current
        var res: [(String, Int)] = []
        for offset in -6...0 {
            let d = cal.date(byAdding: .day, value: offset, to: Date())!
            let mins = store.sessions.filter { cal.isDate($0.startTime, inSameDayAs: d) }.reduce(0) { $0 + $1.durationMinutes }
            res.append((fmt.string(from: d), mins))
        }
        return res
    }
    var body: some View {
        let maxVal = max(data.map { $0.minutes }.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(data, id: \.day) { item in
                VStack(spacing: 4) {
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.1)).frame(width: 24)
                        RoundedRectangle(cornerRadius: 6).fill(Color.blue).frame(width: 24, height: 120 * CGFloat(item.minutes) / CGFloat(maxVal))
                    }
                    Text(item.day).font(.caption2).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity)
            }
        }.frame(height: 150)
    }
}

struct StatCard2: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.bold())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 16).background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ProfileOption2: View {
    let icon: String
    let label: String
    var isDestructive: Bool = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).foregroundStyle(isDestructive ? .red : .blue).frame(width: 20)
                Text(label).foregroundStyle(isDestructive ? .red : .primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }.padding()
        }
    }
}

struct AddFriendView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var friendStore: FriendStore
    @State private var name = ""
    @State private var email = ""
    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Friend Details") {
                        TextField("Name", text: $name)
                        TextField("Email", text: $email).keyboardType(.emailAddress)
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("Add Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") { friendStore.addFriend(name: name, email: email); dismiss() }.bold().disabled(name.isEmpty || email.isEmpty)
                }
            }
        }
    }
}

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var user: UserStore
    @State private var name = ""
    @State private var uni = ""
    @State private var course = ""
    @State private var year = 1
    var body: some View {
        NavigationStack {
            ZStack { Color(white: 0.06).ignoresSafeArea()
                Form {
                    Section("Info") {
                        TextField("Name", text: $name)
                        TextField("University", text: $uni)
                        TextField("Course", text: $course)
                        Picker("Year", selection: $year) { ForEach(1...6, id: \.self) { Text("Year \($0)").tag($0) } }
                    }.listRowBackground(Color.white.opacity(0.08))
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("Edit Profile")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { user.name = name; user.university = uni; user.course = course; user.yearOfStudy = year; dismiss() }.bold()
                }
            }
            .onAppear { name = user.name; uni = user.university; course = user.course; year = user.yearOfStudy }
        }
    }
}
