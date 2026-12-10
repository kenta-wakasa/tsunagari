import SwiftUI
import PhotosUI

struct PersonEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: PeopleStore
    @StateObject private var contacts = ContactsWriter()
    @State private var person: Person
    @State private var tagText = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showDeleteAlert = false
    @State private var episodeTitle = ""
    @State private var episodeText = ""
    @State private var isScanning = false
    @State private var scanMessage: String?

    init(person: Person?) { _person = State(initialValue: person ?? Person()) }

    var body: some View {
        NavigationStack { Form {
            Section { HStack(spacing: 18) { Avatar(person: person); VStack(alignment: .leading) { Text(person.name.isEmpty ? "新しいつながり" : person.name).font(.headline); Text("顔写真と名刺画像はこのiPhone内だけに保存").font(.caption).foregroundStyle(.secondary) } }; HStack { PhotosPicker(selection: $selectedPhoto, matching: .images) { Label("顔写真", systemImage: "person.crop.circle") }; Spacer(); Button { showCamera = true } label: { Label("名刺を撮影", systemImage: "camera") } }; if isScanning { HStack { ProgressView(); Text("名刺の文字を読み取っています…").font(.caption).foregroundStyle(.secondary) } }; if let scanMessage { Text(scanMessage).font(.caption).foregroundStyle(.orange) } }.listRowBackground(Color.clear)
            Section("基本情報") { TextField("名前 *", text: $person.name).accessibilityIdentifier("person-name"); TextField("会社・所属", text: $person.company); TextField("肩書き", text: $person.role); TextField("電話番号", text: $person.phone).keyboardType(.phonePad); TextField("メールアドレス", text: $person.email).keyboardType(.emailAddress); TextField("場所", text: $person.location) }
            Section("タグ") { HStack { TextField("タグを入力してEnter", text: $tagText).onSubmit { addTag() }; Button("追加") { addTag() }.disabled(tagText.trimmingCharacters(in: .whitespaces).isEmpty) }; FlowLayout(items: person.tags) { item in Button { person.tags.removeAll { $0 == item } } label: { Text("\(item) ×").font(.caption).padding(.horizontal, 9).padding(.vertical, 6).background(Color.green.opacity(0.12), in: Capsule()) } } }
            Section("エピソード・メモ") { TextField("今回の出来事のタイトル", text: $episodeTitle); TextEditor(text: $episodeText).frame(minHeight: 100); TextEditor(text: $person.note).frame(minHeight: 80).overlay(alignment: .topLeading) { if person.note.isEmpty && episodeText.isEmpty { Text("その人との会話や、覚えておきたいこと").foregroundStyle(.secondary).padding(.top, 8).padding(.leading, 5).allowsHitTesting(false) } } }
            if !person.name.isEmpty { Section { Button { Task { await contacts.addToContacts(person) } } label: { Label("iPhoneの連絡先に追加", systemImage: "person.crop.circle.badge.plus") }; Button("この人を削除", role: .destructive) { showDeleteAlert = true } } }
        }.navigationTitle(person.name.isEmpty ? "新しいつながり" : "プロフィールを編集").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("保存") { person.name = person.name.trimmingCharacters(in: .whitespacesAndNewlines); guard !person.name.isEmpty else { return }; if !episodeTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !episodeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { person.episodes.append(Episode(title: episodeTitle.isEmpty ? "エピソード" : episodeTitle, text: episodeText)) }; store.upsert(person); dismiss() }.bold().accessibilityIdentifier("save-person") } }.task(id: selectedPhoto) { if let data = try? await selectedPhoto?.loadTransferable(type: Data.self) { person.faceImage = data } }.sheet(isPresented: $showCamera) { CameraPicker { data in person.businessCardImage = data; isScanning = true; Task { let fields = await BusinessCardOCR.recognize(imageData: data); await MainActor.run { apply(fields); isScanning = false } } } }.alert("この人を削除しますか？", isPresented: $showDeleteAlert) { Button("削除", role: .destructive) { store.remove(person); dismiss() }; Button("キャンセル", role: .cancel) {} }
    }
    }
    private func addTag() { let value = tagText.trimmingCharacters(in: .whitespacesAndNewlines); guard !value.isEmpty, !person.tags.contains(value) else { return }; person.tags.append(value); tagText = "" }
    private func apply(_ fields: BusinessCardFields) { if !fields.name.isEmpty { person.name = fields.name }; if !fields.company.isEmpty { person.company = fields.company }; if !fields.role.isEmpty { person.role = fields.role }; if !fields.phone.isEmpty { person.phone = fields.phone }; if !fields.email.isEmpty { person.email = fields.email }; if !fields.location.isEmpty { person.location = fields.location }; scanMessage = fields.name.isEmpty && fields.company.isEmpty ? "文字を読み取れませんでした。明るい場所で名刺全体を撮影してください。" : "読み取り結果を入力欄に反映しました。内容を確認して保存してください。" }
}

struct FlowLayout<Content: View>: View { let items: [String]; let content: (String) -> Content; init(items: [String], @ViewBuilder content: @escaping (String) -> Content) { self.items = items; self.content = content }; var body: some View { LazyVGrid(columns: [GridItem(.adaptive(minimum: 85), alignment: .leading)], alignment: .leading) { ForEach(items, id: \.self, content: content) } } }
