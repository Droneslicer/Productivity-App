import Foundation
import Combine
import SwiftUI

class UserStore: ObservableObject {
    @Published var isSignedIn: Bool {
        didSet { UserDefaults.standard.set(isSignedIn, forKey: "u_signedIn") }
    }
    @Published var email: String {
        didSet { UserDefaults.standard.set(email, forKey: "u_email") }
    }
    @Published var password: String {
        didSet { UserDefaults.standard.set(password, forKey: "u_password") }
    }
    @Published var name: String {
        didSet { UserDefaults.standard.set(name, forKey: "u_name") }
    }
    @Published var university: String {
        didSet { UserDefaults.standard.set(university, forKey: "u_uni") }
    }
    @Published var course: String {
        didSet { UserDefaults.standard.set(course, forKey: "u_course") }
    }
    @Published var yearOfStudy: Int {
        didSet { UserDefaults.standard.set(yearOfStudy, forKey: "u_year") }
    }
    @Published var profileImageData: Data? {
        didSet {
            if let d = profileImageData { UserDefaults.standard.set(d, forKey: "u_img") }
        }
    }

    private let UD = UserDefaults.standard

    init() {
        isSignedIn = UD.bool(forKey: "u_signedIn")
        email = UD.string(forKey: "u_email") ?? ""
        password = UD.string(forKey: "u_password") ?? ""
        name = UD.string(forKey: "u_name") ?? ""
        university = UD.string(forKey: "u_uni") ?? ""
        course = UD.string(forKey: "u_course") ?? ""
        yearOfStudy = UD.integer(forKey: "u_year")
        profileImageData = UD.data(forKey: "u_img")
        if yearOfStudy == 0 { yearOfStudy = 1 }
    }

    func register(email: String, password: String, name: String, university: String, course: String, year: Int) {
        self.email = email; self.password = password; self.name = name
        self.university = university; self.course = course; self.yearOfStudy = year
        self.isSignedIn = true
    }

    func login(email: String, password: String) -> Bool {
        guard self.email == email && self.password == password else { return false }
        isSignedIn = true
        return true
    }

    func logout() {
        isSignedIn = false
    }

    var profileImage: Image? {
        if let data = profileImageData, let ui = UIImage(data: data) {
            return Image(uiImage: ui)
        }
        return nil
    }
}
