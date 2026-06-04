import Foundation

class FriendStore: ObservableObject {
    @Published var friends: [Friend] = [] { didSet { save() } }
    @Published var requests: [Friend] = []
    init() { load() }

    private func key() -> String { "friends_data" }

    private func save() {
        if let d = try? JSONEncoder().encode(friends) {
            UserDefaults.standard.set(d, forKey: key())
        }
    }

    private func load() {
        if let d = UserDefaults.standard.data(forKey: key()),
           let s = try? JSONDecoder().decode([Friend].self, from: d) {
            friends = s
        }
    }

    func addFriend(name: String, email: String) {
        friends.append(Friend(name: name, email: email))
    }

    func removeFriend(id: UUID) {
        friends.removeAll { $0.id == id }
    }

    func sendRequest(name: String, email: String) {
        requests.append(Friend(name: name, email: email))
    }

    func acceptRequest(id: UUID) {
        if let f = requests.first(where: { $0.id == id }) {
            friends.append(f)
            requests.removeAll { $0.id == id }
        }
    }

    func declineRequest(id: UUID) {
        requests.removeAll { $0.id == id }
    }
}
