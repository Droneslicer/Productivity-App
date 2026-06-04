import Foundation
import Combine
import SwiftUI

class ProfileStore: ObservableObject {
    @Published var name: String = "" { didSet { save() } }
    @Published var university: String = "" { didSet { save() } }
    @Published var course: String = "" { didSet { save() } }
    @Published var yearOfStudy: Int = 1 { didSet { save() } }
    @Published var profileImageData: Data? { didSet { save() } }
    @Published var isSignedIn: Bool = false { didSet { save() } }

    init() { load() }

    var profileImage: Image? {
        if let data = profileImageData, let ui = UIImage(data: data) {
            return Image(uiImage: ui)
        }
        return nil
    }

    func save() {
        UserDefaults.standard.set(name, forKey: "profile_name")
        UserDefaults.standard.set(university, forKey: "profile_university")
        UserDefaults.standard.set(course, forKey: "profile_course")
        UserDefaults.standard.set(yearOfStudy, forKey: "profile_year")
        UserDefaults.standard.set(isSignedIn, forKey: "profile_signedIn")
        if let data = profileImageData {
            UserDefaults.standard.set(data, forKey: "profile_image")
        }
    }

    func load() {
        name = UserDefaults.standard.string(forKey: "profile_name") ?? ""
        university = UserDefaults.standard.string(forKey: "profile_university") ?? ""
        course = UserDefaults.standard.string(forKey: "profile_course") ?? ""
        yearOfStudy = UserDefaults.standard.integer(forKey: "profile_year")
        isSignedIn = UserDefaults.standard.bool(forKey: "profile_signedIn")
        profileImageData = UserDefaults.standard.data(forKey: "profile_image")
        if yearOfStudy == 0 { yearOfStudy = 1 }
    }

    func signOut() {
        isSignedIn = false
    }
}
