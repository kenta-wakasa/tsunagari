import Foundation
import SwiftUI
import Contacts

struct Episode: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var text: String
    var date: Date = .now
}

struct Person: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var company = ""
    var role = ""
    var phone = ""
    var email = ""
    var location = ""
    var tags: [String] = []
    var note = ""
    var faceImage: Data?
    var businessCardImage: Data?
    var episodes: [Episode] = []
    var createdAt = Date.now

    var initials: String { String(name.replacingOccurrences(of: " ", with: "").prefix(1)) }
    var displaySubtitle: String { [company, role].filter { !$0.isEmpty }.joined(separator: " · ") }
}

@MainActor
final class PeopleStore: ObservableObject {
    @Published var people: [Person] = []
    private let fileURL: URL

    init(storageURL: URL? = nil) {
        let directory = storageURL?.deletingLastPathComponent() ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = storageURL ?? directory.appendingPathComponent("people.json")
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL), let saved = try? JSONDecoder().decode([Person].self, from: data) else { return }
        people = saved
    }

    func save() {
        guard let data = try? JSONEncoder().encode(people) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func upsert(_ person: Person) {
        if let index = people.firstIndex(where: { $0.id == person.id }) { people[index] = person } else { people.insert(person, at: 0) }
        save()
    }

    func remove(_ person: Person) { people.removeAll { $0.id == person.id }; save() }
    var tags: [String] { Array(Set(people.flatMap(\.tags))).sorted() }
    var episodeCount: Int { people.reduce(0) { $0 + $1.episodes.count } }
}

@MainActor
final class ContactsWriter: ObservableObject {
    @Published var message: String?

    func addToContacts(_ person: Person) async {
        let store = CNContactStore()
        do {
            try await store.requestAccess(for: .contacts)
            let contact = CNMutableContact()
            contact.givenName = person.name
            contact.organizationName = person.company
            contact.jobTitle = person.role
            contact.phoneNumbers = person.phone.isEmpty ? [] : [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: person.phone))]
            contact.emailAddresses = person.email.isEmpty ? [] : [CNLabeledValue(label: CNLabelHome, value: person.email as NSString)]
            let request = CNSaveRequest()
            request.add(contact, toContainerWithIdentifier: nil)
            try store.execute(request)
            message = "iPhoneの連絡先に追加しました"
        } catch {
            message = "連絡先への追加に失敗しました。設定から連絡先へのアクセスを許可してください。"
        }
    }
}
