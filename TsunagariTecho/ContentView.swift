import SwiftUI
import PhotosUI

private let green = Color(red: 0.05, green: 0.36, blue: 0.31)
private let lime = Color(red: 0.84, green: 0.91, blue: 0.47)
private let paper = Color(uiColor: .systemGroupedBackground)
private let card = Color(uiColor: .secondarySystemGroupedBackground)

struct ContentView: View {
    @EnvironmentObject private var store: PeopleStore
    @State private var tab = 0
    @State private var showingEditor = false
    @State private var selectedPerson: Person?

    var body: some View {
        TabView(selection: $tab) {
            HomeView(selectedPerson: $selectedPerson, showingEditor: $showingEditor).tabItem { Label("一覧", systemImage: "person.2") }.tag(0)
            NetworkView().tabItem { Label("関係性", systemImage: "circle.grid.3x3") }.tag(1)
            EpisodesView().tabItem { Label("記録", systemImage: "text.book.closed") }.tag(2)
            BackupView().tabItem { Label("保存", systemImage: "arrow.up.doc") }.tag(3)
        }
        .tint(green)
        .sheet(isPresented: $showingEditor) { PersonEditor(person: selectedPerson).environmentObject(store) }
        .onChange(of: selectedPerson) { _, value in if value != nil { showingEditor = true } }
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: PeopleStore
    @Binding var selectedPerson: Person?
    @Binding var showingEditor: Bool
    @State private var query = ""
    @State private var tag = "すべて"

    var filtered: [Person] { store.people.filter { person in let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines); let searchableText = [person.name, person.company, person.role, person.note, person.tags.joined()].joined(); let matchesQuery = keyword.isEmpty || searchableText.localizedCaseInsensitiveContains(keyword); return matchesQuery && (tag == "すべて" || person.tags.contains(tag)) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack { VStack(alignment: .leading, spacing: 5) { Text("LOCAL RELATIONSHIP LOG").font(.caption2.bold()).tracking(1.2).foregroundStyle(green); Text("つながり手帳 ✳").font(.system(size: 25, weight: .bold, design: .rounded)) }; Spacer(); Image(systemName: "lock.shield").foregroundStyle(green) }
                    HStack { VStack(alignment: .leading, spacing: 8) { Text("関係を、育てる。").font(.title2.bold()); Text("会った人、交わした言葉、\n忘れたくない温度まで。").font(.subheadline).foregroundStyle(.white.opacity(0.78)) }; Spacer(); VStack(alignment: .trailing) { Text("\(store.people.count)").font(.system(size: 34, weight: .bold, design: .rounded)); Text("人のつながり").font(.caption) } }.padding(22).foregroundStyle(.white).background(green, in: RoundedRectangle(cornerRadius: 24))
                    HStack { Image(systemName: "magnifyingglass").foregroundStyle(.secondary); TextField("名前・会社・キーワードで探す", text: $query) }.padding(14).background(card, in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.08)))
                    ScrollView(.horizontal, showsIndicators: false) { HStack { ForEach(["すべて"] + store.tags, id: \.self) { item in Button(item) { tag = item }.font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 8).foregroundStyle(tag == item ? .white : .primary).background(tag == item ? green : Color.gray.opacity(0.12), in: Capsule()) } } }
                    HStack { Text("あなたのつながり").font(.headline); Spacer(); Button("最近会った順") {}.font(.caption.bold()).foregroundStyle(green) }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) { ForEach(filtered) { person in PersonCard(person: person).onTapGesture { selectedPerson = person } } }
                    if filtered.isEmpty { ContentUnavailableView("まだ見つかりません", systemImage: "person.crop.circle.badge.questionmark", description: Text("別のキーワードやタグを試してください。")) }
                }.padding(20)
            }.background(paper).navigationBarHidden(true)
            .overlay(alignment: .bottomTrailing) { Button { selectedPerson = nil; showingEditor = true } label: { Image(systemName: "plus").font(.title2.bold()).foregroundStyle(green).frame(width: 58, height: 58).background(lime, in: RoundedRectangle(cornerRadius: 19)).shadow(radius: 12, y: 5) }.accessibilityIdentifier("add-person").padding(22) }
        }
    }
}

struct PersonCard: View { let person: Person; var body: some View { VStack(alignment: .leading, spacing: 12) { HStack(spacing: 10) { Avatar(person: person); VStack(alignment: .leading, spacing: 3) { Text(person.name).font(.subheadline.bold()); Text(person.displaySubtitle.isEmpty ? "プロフィール未登録" : person.displaySubtitle).font(.caption2).foregroundStyle(.secondary).lineLimit(1) } }; if !person.tags.isEmpty { HStack { ForEach(person.tags.prefix(2), id: \.self) { Text($0).font(.caption2).padding(.horizontal, 7).padding(.vertical, 5).background(Color.gray.opacity(0.1), in: Capsule()) } } }; Divider(); Text(person.episodes.last?.title ?? (person.note.isEmpty ? "まだエピソードがありません" : person.note)).font(.caption2).foregroundStyle(.secondary).lineLimit(1) }.padding(14).frame(maxWidth: .infinity, minHeight: 165, alignment: .topLeading).background(card, in: RoundedRectangle(cornerRadius: 19)) } }
struct Avatar: View { let person: Person; var body: some View { Group { if let data = person.faceImage, let image = UIImage(data: data) { Image(uiImage: image).resizable().scaledToFill() } else { Text(person.initials).font(.headline.bold()).foregroundStyle(green) } }.frame(width: 46, height: 46).background(green.opacity(0.12), in: RoundedRectangle(cornerRadius: 14)).clipShape(RoundedRectangle(cornerRadius: 14)) } }

struct NetworkView: View { @EnvironmentObject private var store: PeopleStore; var body: some View { NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 16) { Text("関係性").font(.largeTitle.bold()); Text("あなたのつながりの輪郭").foregroundStyle(.secondary); VStack(alignment: .leading, spacing: 14) { Text("タグから見る").font(.headline); ForEach(store.tags, id: \.self) { tag in let count = store.people.filter { $0.tags.contains(tag) }.count; HStack { Text(tag).font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 7).background(green.opacity(0.12), in: Capsule()); ProgressView(value: Double(count), total: Double(max(store.people.count, 1))).tint(green); Text("\(count)").font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 22) } } }.padding(18).background(card, in: RoundedRectangle(cornerRadius: 22)); Label("ここにある情報は、この端末の中だけに保存されています。", systemImage: "lock.fill").font(.caption).foregroundStyle(green).padding(14).background(green.opacity(0.08), in: RoundedRectangle(cornerRadius: 15)) }.padding(20) }.background(paper) } } }
struct EpisodesView: View { @EnvironmentObject private var store: PeopleStore; var body: some View { NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 16) { Text("記録").font(.largeTitle.bold()); Text("忘れたくない会話と時間").foregroundStyle(.secondary); ForEach(store.people.flatMap { person in person.episodes.map { (person, $0) } }.sorted { $0.1.date > $1.1.date }, id: \.1.id) { person, episode in VStack(alignment: .leading, spacing: 7) { HStack { Text(episode.date, style: .date); Spacer(); Text(person.name) }.font(.caption).foregroundStyle(.secondary); Text(episode.title).font(.headline); Text(episode.text).font(.subheadline).foregroundStyle(.secondary) }.padding(17).frame(maxWidth: .infinity, alignment: .leading).background(card, in: RoundedRectangle(cornerRadius: 18)) } }.padding(20) }.background(paper) } } }
struct BackupView: View { @EnvironmentObject private var store: PeopleStore; var body: some View { NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 15) { Text("保存").font(.largeTitle.bold()); Text("データを自分で持つ").foregroundStyle(.secondary); VStack(alignment: .leading, spacing: 10) { Text("このiPhoneに保存中").font(.headline); Text("登録した情報、写真、名刺画像はすべてアプリ内のローカル領域に保存されています。サーバーには送信されません。").font(.subheadline).foregroundStyle(.secondary); Label("\(store.people.count)人分のデータを保存", systemImage: "checkmark.shield.fill").foregroundStyle(green) }.padding(18).background(card, in: RoundedRectangle(cornerRadius: 22)); VStack(alignment: .leading, spacing: 10) { Text("バックアップ").font(.headline); Text("機種変更に備えたJSON書き出しは次のアップデートで追加できます。現在はiCloud等への自動同期を行わず、端末内だけで完結します。").font(.subheadline).foregroundStyle(.secondary) }.padding(18).background(card, in: RoundedRectangle(cornerRadius: 22)) }.padding(20) }.background(paper) } } }
