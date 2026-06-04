import SwiftUI

struct AuthView: View {
    @EnvironmentObject var user: UserStore
    @State private var isRegistering = false
    @State private var email = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var name = ""
    @State private var university = ""
    @State private var course = ""
    @State private var yearOfStudy = 1
    @State private var errorMessage: String? = nil

    var body: some View {
        ZStack {
            Color(white: 0.06).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 32) {
                    Text(isRegistering ? "Create Account" : "Welcome Back")
                        .font(.largeTitle.bold())

                    VStack(spacing: 16) {
                        if isRegistering {
                            AuthField(icon: "person.fill", placeholder: "Full name", text: $name)
                            AuthField(icon: "building.columns.fill", placeholder: "University", text: $university)
                            AuthField(icon: "book.fill", placeholder: "Course / Degree", text: $course)
                            HStack {
                                Image(systemName: "calendar.badge.clock").foregroundStyle(.blue).frame(width: 20)
                                Text("Year of Study").foregroundStyle(.secondary)
                                Spacer()
                                Picker("", selection: $yearOfStudy) {
                                    ForEach(1...6, id: \.self) { Text("Year \($0)").tag($0) }
                                }.pickerStyle(.menu).tint(.blue)
                            }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        AuthField(icon: "envelope.fill", placeholder: "Email", text: $email)
                        AuthField(icon: "lock.fill", placeholder: "Password", text: $password)
                        if isRegistering { AuthField(icon: "lock.fill", placeholder: "Confirm password", text: $confirm) }
                        if let msg = errorMessage { Text(msg).font(.caption).foregroundStyle(.red) }
                    }.padding(.horizontal)

                    Button {
                        if isRegistering {
                            if password != confirm { errorMessage = "Passwords don't match"; return }
                            user.register(email: email, password: password, name: name, university: university, course: course, year: yearOfStudy)
                        } else {
                            if !user.login(email: email, password: password) { errorMessage = "Invalid credentials" }
                        }
                    } label: {
                        Text(isRegistering ? "Register" : "Log In").font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity).padding().background(Color.blue).clipShape(RoundedRectangle(cornerRadius: 14))
                    }.padding(.horizontal)

                    Button { isRegistering.toggle(); errorMessage = nil } label: {
                        Text(isRegistering ? "Already have an account? Log in" : "Don't have an account? Register").font(.subheadline).foregroundStyle(.blue)
                    }
                    Spacer()
                }.padding(.vertical, 48)
            }
        }
    }
}

struct AuthField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.blue).frame(width: 20)
            TextField(placeholder, text: $text)
        }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
