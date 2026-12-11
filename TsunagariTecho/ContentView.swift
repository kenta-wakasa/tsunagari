import SwiftUI
import PhotosUI

private enum Design {
    static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.34, green: 0.82, blue: 0.73, alpha: 1)
            : UIColor(red: 0.05, green: 0.36, blue: 0.31, alpha: 1)
    })
    static let accentSoft = Color(red: 0.84, green: 0.91, blue: 0.47)
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let border = Color.primary.opacity(0.08)
}

struct ContentView: View {
    @EnvironmentObject private var store: PeopleStore
    @State private var tab = 0
    @State private var showingEditor = false

    var body: some View {
        TabView(selection: $tab) {
            HomeView(showingEditor: $showingEditor)
                .tabItem { Label("一覧", systemImage: "person.2.fill") }.tag(0)
            NetworkView().tabItem { Label("関係性", systemImage: "circle.grid.3x3.fill") }.tag(1)
            EpisodesView().tabItem { Label("記録", systemImage: "text.book.closed.fill") }.tag(2)
            BackupView().tabItem { Label("保存", systemImage: "lock.document.fill") }.tag(3)
        }
        .tint(Design.accent)
        .sheet(isPresented: $showingEditor) {
            PersonEditor(person: nil).environmentObject(store)
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: PeopleStore
    @Binding var showingEditor: Bool
    @State private var query = ""
    @State private var tag = "すべて"
    @State private var sortRecent = true

    private var filtered: [Person] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let people = store.people.filter { person in
            let searchableText = [person.name, person.company, person.role, person.note, person.tags.joined()].joined(separator: " ")
            let matchesQuery = keyword.isEmpty || searchableText.localizedCaseInsensitiveContains(keyword)
            return matchesQuery && (tag == "すべて" || person.tags.contains(tag))
        }
        return sortRecent ? people.sorted { $0.createdAt > $1.createdAt } : people.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("つながり手帳").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                        SearchField(text: $query)
                        if !store.tags.isEmpty { TagPicker(tags: store.tags, selection: $tag) }
                        SectionHeader(title: "あなたのつながり", count: filtered.count) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) { sortRecent.toggle() }
                            } label: {
                                Label(sortRecent ? "登録が新しい順" : "名前順", systemImage: sortRecent ? "clock" : "textformat.abc")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(Design.accent)
                            .accessibilityLabel(sortRecent ? "登録が新しい順で表示中" : "名前順で表示中")
                        }
                        PeopleGrid(people: filtered, hasPeople: !store.people.isEmpty, query: query, tag: tag) {
                            showingEditor = true
                        } clearFilters: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                query = ""
                                tag = "すべて"
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 100)
                }
                .scrollIndicators(.hidden)
                .background(Design.canvas)

                Button {
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Color.black)
                        .frame(width: 58, height: 58)
                        .background(Design.accentSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.16), radius: 14, y: 7)
                }
                .accessibilityLabel("つながりを登録")
                .accessibilityIdentifier("add-person")
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("名前・会社・キーワードで探す", text: $text)
                .textInputAutocapitalization(.never)
                .accessibilityLabel("つながりを検索")
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("検索をクリア")
            }
        }
        .padding(.horizontal, 15)
        .frame(minHeight: 50)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Design.border))
    }
}

private struct TagPicker: View {
    let tags: [String]
    @Binding var selection: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(["すべて"] + tags, id: \.self) { item in
                    Button(item) { withAnimation(.easeInOut(duration: 0.15)) { selection = item } }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 15)
                        .frame(minHeight: 40)
                        .foregroundStyle(selection == item ? .white : .primary)
                        .background(selection == item ? Design.accent : Design.surface, in: Capsule())
                        .overlay(Capsule().stroke(selection == item ? .clear : Design.border))
                        .accessibilityAddTraits(selection == item ? .isSelected : [])
                }
            }
        }
    }
}

private struct SectionHeader<Actions: View>: View {
    let title: String
    let count: Int
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.weight(.bold))
            Text("\(count)").font(.caption.weight(.bold)).foregroundStyle(.secondary)
            Spacer()
            actions
        }
    }
}

private struct PeopleGrid: View {
    let people: [Person]
    let hasPeople: Bool
    let query: String
    let tag: String
    let addPerson: () -> Void
    let clearFilters: () -> Void

    var body: some View {
        if people.isEmpty {
            EmptyPeopleState(hasPeople: hasPeople, query: query, tag: tag, addPerson: addPerson, clearFilters: clearFilters)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(people) { person in
                    NavigationLink { PersonDetail(id: person.id) } label: { PersonCard(person: person) }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct EmptyPeopleState: View {
    let hasPeople: Bool
    let query: String
    let tag: String
    let addPerson: () -> Void
    let clearFilters: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: hasPeople ? "line.3.horizontal.decrease.circle" : "person.crop.circle.badge.plus")
                .font(.system(size: 42))
                .foregroundStyle(Design.accent.opacity(0.65))
            Text(hasPeople ? "条件に一致する人がいません" : "最初のつながりを登録しましょう")
                .font(.headline)
            Text(hasPeople ? "検索キーワードやタグを変えてみてください。" : "名刺を撮影するか、情報を入力して登録できます。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if hasPeople && (!query.isEmpty || tag != "すべて") {
                Button("条件をクリア") { clearFilters() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Design.accent)
            } else if !hasPeople {
                Button("つながりを登録") { addPerson() }
                    .buttonStyle(.borderedProminent)
                    .tint(Design.accent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
        .padding(.horizontal, 20)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct PersonCard: View {
    let person: Person

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Avatar(person: person)
                VStack(alignment: .leading, spacing: 4) {
                    Text(person.name).font(.subheadline.weight(.bold)).lineLimit(2).multilineTextAlignment(.leading)
                    if !person.displaySubtitle.isEmpty { Text(person.displaySubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2) }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
            }
            if !person.tags.isEmpty {
                HStack(spacing: 5) {
                    ForEach(person.tags.prefix(2), id: \.self) { tag in
                        Text(tag).font(.caption2.weight(.medium)).padding(.horizontal, 7).padding(.vertical, 5).background(Design.accent.opacity(0.1), in: Capsule())
                    }
                }
            }

        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Design.border))
    }
}

private struct PersonDetail: View {
    let id: UUID
    @EnvironmentObject private var store: PeopleStore
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false

    var body: some View {
        Group {
            if let person = store.people.first(where: { $0.id == id }) {
                List {
                    Section {
                        HStack {
                            Avatar(person: person)
                            VStack(alignment: .leading) {
                                Text(person.name).font(.title2.bold())
                                if !person.displaySubtitle.isEmpty { Text(person.displaySubtitle).foregroundStyle(.secondary) }
                            }
                        }
                        if !person.tags.isEmpty { LabeledContent("タグ", value: person.tags.joined(separator: "、")) }
                    }
                    if !person.phone.isEmpty || !person.email.isEmpty || !person.location.isEmpty {
                        Section("連絡先") {
                            if !person.phone.isEmpty { LabeledContent("電話", value: person.phone) }
                            if !person.email.isEmpty { LabeledContent("メール", value: person.email) }
                            if !person.location.isEmpty { LabeledContent("場所", value: person.location) }
                        }.textSelection(.enabled)
                    }
                    if !person.note.isEmpty { Section("メモ") { Text(person.note) } }
                    Section("エピソード") {
                        if person.episodes.isEmpty { Text("まだエピソードがありません").foregroundStyle(.secondary) }
                        ForEach(person.episodes.sorted { $0.date > $1.date }) { episode in
                            VStack(alignment: .leading, spacing: 5) {
                                Text(episode.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                Text(episode.title).font(.headline)
                                Text(episode.text)
                            }
                        }
                    }
                }
                .toolbar { Button("編集") { editing = true } }
                .sheet(isPresented: $editing) { PersonEditor(person: person) }
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .navigationTitle("プロフィール")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

struct Avatar: View {
    let person: Person

    var body: some View {
        Group {
            if let data = person.faceImage, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Text(person.initials.isEmpty ? "?" : person.initials)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Design.accent)
            }
        }
        .frame(width: 48, height: 48)
        .background(Design.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct NetworkView: View {
    @EnvironmentObject private var store: PeopleStore

    var body: some View {
        AppScreen(title: "関係性", subtitle: "あなたのつながりの輪郭") {
            if store.tags.isEmpty {
                EmptyPanel(icon: "tag", title: "タグから関係を見つける", text: "人を登録すると、タグごとのつながりがここに表示されます。")
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    Text("タグから見る").font(.headline)
                    ForEach(store.tags, id: \.self) { tag in
                        let count = store.people.filter { $0.tags.contains(tag) }.count
                        NavigationLink { List(store.people.filter { $0.tags.contains(tag) }) { person in
                            NavigationLink { PersonDetail(id: person.id) } label: { PersonCard(person: person) }
                        }.navigationTitle(tag).toolbar(.visible, for: .navigationBar) } label: { HStack(spacing: 10) {
                            Text(tag).font(.subheadline.weight(.semibold)).frame(minWidth: 70, alignment: .leading)
                            ProgressView(value: Double(count), total: Double(max(store.people.count, 1))).tint(Design.accent)
                            Text("\(count)").font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 24)
                        }.frame(minHeight: 44) }
                    }
                }
                .padding(18)
                .background(Design.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            PrivacyNote()
        }
    }
}

struct EpisodesView: View {
    @EnvironmentObject private var store: PeopleStore

    var body: some View {
        AppScreen(title: "記録", subtitle: "忘れたくない会話と時間") {
            let episodes = store.people.flatMap { person in person.episodes.map { (person, $0) } }.sorted { $0.1.date > $1.1.date }
            if episodes.isEmpty {
                EmptyPanel(icon: "text.book.closed", title: "まだ記録がありません", text: "人を登録すると、会話や出来事をここで振り返れます。")
            } else {
                ForEach(episodes, id: \.1.id) { person, episode in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Text(episode.date, style: .date); Spacer(); NavigationLink(person.name) { PersonDetail(id: person.id) } }.font(.caption).foregroundStyle(.secondary)
                        Text(episode.title).font(.headline)
                        Text(episode.text).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(17)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Design.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
    }
}

struct BackupView: View {
    @EnvironmentObject private var store: PeopleStore

    var body: some View {
        AppScreen(title: "保存", subtitle: "データを自分で持つ") {
            InfoPanel(icon: "checkmark.shield.fill", title: "このiPhoneに保存中", text: "登録した情報、写真、名刺画像はすべてアプリ内のローカル領域に保存されています。", footer: "\(store.people.count)人分のデータを保存")
            InfoPanel(icon: "externaldrive.fill", title: "バックアップ", text: "現在はクラウド同期を行わず、この端末だけで完結します。機種変更に備えたJSON書き出しは次のアップデートで追加できます。", footer: nil)
        }
    }
}

private struct AppScreen<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(title).font(.largeTitle.weight(.bold))
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                    content
                }
                .padding(20)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(Design.canvas)
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct EmptyPanel: View {
    let icon: String
    let title: String
    let text: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 32)).foregroundStyle(Design.accent.opacity(0.65))
            Text(title).font(.headline)
            Text(text).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct InfoPanel: View {
    let icon: String
    let title: String
    let text: String
    let footer: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(Design.accent)
            Text(text).font(.subheadline).foregroundStyle(.secondary)
            if let footer { Text(footer).font(.caption.weight(.semibold)).foregroundStyle(Design.accent) }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Design.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct PrivacyNote: View {
    var body: some View {
        Label("ここにある情報は、この端末の中だけに保存されています。", systemImage: "lock.fill")
            .font(.caption)
            .foregroundStyle(Design.accent)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Design.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}
