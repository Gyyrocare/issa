import Foundation

struct Book: Decodable, Identifiable {
    struct Question: Decodable {
        let prompt, evidence: String
        let choices: [String]
    }
    let id, title, text, word, meaning: String
    let level: Int
    let quiz: [Question]
    var words: Int { text.split(whereSeparator: { $0.isWhitespace }).count }

    static func load(_ url: URL) throws -> [Book] {
        let books = try JSONDecoder().decode([Book].self, from: Data(contentsOf: url))
        guard books.count == 18, Set(books.map(\.id)).count == books.count,
              books.allSatisfy({ book in
                  (1...3).contains(book.level) && book.quiz.count == 4 && book.words > 0 &&
                  book.quiz.allSatisfy { $0.choices.count == 3 && Set($0.choices).count == 3 && book.text.contains($0.evidence) }
              }) else { throw CocoaError(.fileReadCorruptFile) }
        return books
    }
}

struct ReadLog: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    let bookID: String
    let words: Int
    let seconds: Double?
    var mistakes: Int?
    var answers: [String] = []
    var assisted: [Int] = []

    func score(_ book: Book) -> Int {
        zip(book.quiz, answers).filter { $0.0.choices.first == $0.1 }.count
    }
    var speed: Int? {
        guard let seconds, seconds > 0 else { return nil }
        return Int((60 * Double(words - (mistakes ?? 0)) / seconds).rounded())
    }
    static func suggested(_ history: [ReadLog], books: [Book], initial: Int) -> Int {
        let completed = history.filter { $0.answers.count == 4 }
        guard let last = completed.first, let book = books.first(where: { $0.id == last.bookID }) else { return initial }
        if last.score(book) < 2 { return max(1,book.level - 1) }
        let pair = completed.prefix(2)
        if Set(pair.map(\.bookID)).count == 2 && pair.allSatisfy({ row in
            guard let story = books.first(where: { $0.id == row.bookID }) else { return false }
            return story.level == book.level && row.score(story) >= 3 && row.assisted.isEmpty
        }) { return min(3,book.level+1) }
        return book.level
    }
}

import SwiftUI
import Combine

@MainActor
final class Library: ObservableObject {
    @Published var books: [Book] = []
    @Published var entries: [ReadLog] = []
    @Published var error = false
    private var key = ""
    func load(year: Int) {
        key = "leesclub.v1.\(year)"
        entries = []
        error = false
        do {
            guard let url = Bundle.main.url(forResource: "books", withExtension: "json", subdirectory: "Atelier")
            else { throw CocoaError(.fileNoSuchFile) }
            books = try Book.load(url)
            if let data = UserDefaults.standard.data(forKey: key) {
                entries = try JSONDecoder().decode([ReadLog].self,from: data)
            }
        } catch { self.error = true }
    }
    func save(_ entry: ReadLog) {
        guard !error, !key.isEmpty else { return }
        if let i = entries.firstIndex(where: { $0.id == entry.id }) { entries[i] = entry }
        else { entries.insert(entry,at:0) }
        entries = Array(entries.prefix(400))
        do { UserDefaults.standard.set(try JSONEncoder().encode(entries),forKey:key) }
        catch { self.error = true }
    }
}

struct Bookshelf: View {
    @EnvironmentObject var school: School
    @Environment(\.dismiss) var dismiss
    @StateObject private var library = Library()
    @State private var level = 1
    @State private var chosen: Book?
    @State private var timed = false
    var suggestion: Int {
        ReadLog.suggested(library.entries, books: library.books, initial: school.year-1)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Leesvorm",selection:$timed) {
                        Text("📖 Lezen").tag(false)
                        Text("⏱ Hardop").tag(true)
                    }.pickerStyle(.segmented)
                    Text(timed ? "Lees rustig en duidelijk. De klok stopt voor de vragen." : "Lees op je eigen tempo. Daarna krijg je vier vragen.")
                        .font(.body).frame(maxWidth:.infinity,alignment:.leading)
                    Picker("Leesniveau",selection:$level) {
                        Text("1 · kort").tag(1)
                        Text("2 · langer").tag(2)
                        Text("3 · extra").tag(3)
                    }.pickerStyle(.segmented)
                    Button("Aanbevolen niveau · \(suggestion)") { level = suggestion }.foregroundStyle(pine)
                    if library.error { Text("Open de app opnieuw.").foregroundStyle(.red) }
                    ForEach(library.books.filter { $0.level == level }) { book in
                        let complete = library.entries.contains { $0.bookID == book.id && $0.answers.count == 4 }
                        Button { chosen = book } label: {
                            HStack {
                                VStack(alignment:.leading,spacing:6) {
                                    Text(book.title)
                                    Text("\(book.words) woorden").font(.subheadline)
                                }
                                Spacer()
                                Text(complete ? "⭐" : "→")
                            }
                        }.buttonStyle(Tile(bg:complete ? mint : .white)).disabled(library.error)
                    }
                }.padding().frame(maxWidth:720)
            }.background(cream).navigationTitle("Leesclub")
            .toolbar { Button("Sluiten") { dismiss() } }
        }
        .onAppear { library.load(year:school.year); level = suggestion }
        .fullScreenCover(item:$chosen) { book in
            BookSession(book:book,timed:timed,library:library)
        }
    }
}

struct BookSession: View {
    let book: Book
    let timed: Bool
    @ObservedObject var library: Library
    @EnvironmentObject var school: School
    @Environment(\.scenePhase) private var phase
    @Environment(\.dismiss) private var dismiss
    @State private var reading = false
    @State private var since: TimeInterval?
    @State private var elapsed: TimeInterval = 0
    @State private var ticks = 0
    @State private var row: ReadLog?
    @State private var index = 0
    @State private var options: [String] = []
    @State private var reread = false
    @State private var large = false
    @State private var guide = false
    @State private var line = 0
    @State private var listened = false
    private let ticker = Timer.publish(every:0.25,on:.main,in:.common).autoconnect()
    private var sentences: [String] { book.text.components(separatedBy:". ") }
    private var total: Double { elapsed + (since.map { ProcessInfo.processInfo.systemUptime - $0 } ?? 0) }
    private func pause() { elapsed = total; since = nil }
    private func begin() {
        school.stopAudio()
        reading = true; elapsed = 0; ticks = 0; line = 0; row = nil; index = 0; reread = false
        since = timed ? ProcessInfo.processInfo.systemUptime : nil
    }
    private func finish() {
        pause()
        var log = ReadLog(bookID:book.id,words:book.words,seconds:timed ? elapsed : nil)
        if listened { log.assisted.append(-1) }
        row = log; library.save(log)
        options = book.quiz[0].choices.shuffled()
        reading = false
    }
    private var passage: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Button("Aa") { large.toggle() }.buttonStyle(Tile(bg:large ? mint : .white))
                Button("📏") { guide.toggle() }.buttonStyle(Tile(bg:guide ? mint : .white)).accessibilityLabel("Leesliniaal")
            }
            ForEach(sentences.indices,id:\.self) { i in
                Text(sentences[i] + (i == sentences.count-1 ? "" : "."))
                    .font(.system(size:large ? 30 : 23,design:.rounded))
                    .lineSpacing(6).fixedSize(horizontal:false,vertical:true)
                    .padding(7).frame(maxWidth:.infinity,alignment:.leading)
                    .background(guide && i == line ? sun.opacity(0.5) : Color.clear,in:RoundedRectangle(cornerRadius:10))
                    .onTapGesture { line = i }
            }
        }.panel()
    }
    @ViewBuilder private func question(_ log: ReadLog) -> some View {
        let q = book.quiz[index]
        Text("Vraag \(index+1) / 4").foregroundStyle(pine)
        Text(q.prompt).font(.title2.bold())
        if log.answers.count == index {
            ForEach(options,id:\.self) { option in
                Button(option) {
                    guard var current = row, current.answers.count == index else { return }
                    current.answers.append(option); row = current; library.save(current); reread = false
                }.buttonStyle(Tile())
            }
            Button("📖 Lees nog eens") {
                reread.toggle()
                if var current = row, !current.assisted.contains(index) {
                    current.assisted.append(index); row = current; library.save(current)
                }
            }.buttonStyle(Tile(bg:mint))
            if reread { passage }
        } else {
            Text(log.answers[index] == q.choices[0] ? "⭐ Goed zo!" : "Het antwoord is: " + q.choices[0]).foregroundStyle(pine)
            Text("In de tekst\n« \(q.evidence) »").font(.title3).panel()
            Button(index==3 ? "Mijn resultaat" : "Volgende →") {
                index += 1
                if index<4 { options=book.quiz[index].choices.shuffled() }
            }.buttonStyle(Tile(bg:sun))
        }
    }
    @ViewBuilder private func result(_ log: ReadLog) -> some View {
        Text("🌟 \(log.score(book)) / 4").font(.largeTitle.bold())
        if let seconds=log.seconds { Text("\(log.words) woorden in \(Int(ceil(seconds))) seconden") }
        Text("💡 " + book.word + " · " + book.meaning).panel()
        Text("Vertel in je eigen woorden wat er eerst gebeurde en hoe het afliep.").font(.title3)
        Button("🎧 Luister naar het verhaal") {
            listened = true
            school.say(book.text,recordingID:book.id)
        }.buttonStyle(Tile(bg:mint))
        Button("Nog eens lezen") { begin() }.buttonStyle(Tile(bg:sun))
        Button("Ander verhaal") { dismiss() }.buttonStyle(Tile())
    }
    var body: some View {
        VStack(spacing:10) {
            HStack {
                Button { dismiss() } label: { Image(systemName:"chevron.left").frame(width:44,height:44) }
                Text(book.title).font(.title3.bold())
                Spacer()
                if timed && reading { Text("\(ticks) s").monospacedDigit() }
            }
            ScrollView {
                VStack(spacing:16) {
                    if library.error { Text("Opslaan mislukt") }
                    if let log = row {
                        if index < 4 { question(log) } else { result(log) }
                    } else if reading {
                        if timed && since == nil {
                            Button("▶ Verder lezen") { since=ProcessInfo.processInfo.systemUptime }.buttonStyle(Tile(bg:sun))
                        } else { passage }
                    } else {
                        Text(timed ? "⏱" : "📖").font(.system(size:70))
                        Text(timed ? "Lees hardop. Let op de punten en de komma’s." : "Wie doet wat? Waar en waarom?")
                        Text("\(book.words) woorden · 4 vragen").foregroundStyle(pine)
                        Button("Start") { begin() }.buttonStyle(Tile(bg:sun))
                    }
                }.padding(.vertical,8)
            }.id("\(reading)-\(index)-\(row?.answers.count ?? -1)")
            if reading && (!timed || since != nil) {
                HStack {
                    if timed { Button("Ⅱ") { pause() }.buttonStyle(Tile()).frame(width:65).accessibilityLabel("Pauze") }
                    Button("Klaar · naar de vragen") { finish() }.buttonStyle(Tile(bg:sun)).disabled(timed && ticks<1)
                }
            }
        }.padding().frame(maxWidth:760).background(cream)
        .onReceive(ticker) { _ in if since != nil { ticks=Int(total) } }
        .onChange(of:phase) { _, value in if value != .active { pause() } }
        .onDisappear { school.stopAudio() }
    }
}


struct ReadingReport: View {
    let year: Int
    let period: Int
    @StateObject private var library = Library()
    private var logs: [ReadLog] {
        let list = library.entries
        if period == 0 { return Array(list.prefix(1)) }
        if period == 1 {
            let since = Calendar.current.date(byAdding:.day,value:-6,to:Calendar.current.startOfDay(for:Date())) ?? Date()
            return list.filter { $0.date >= since }
        }
        return list
    }
    var body: some View {
        Section("Club de lecture · \(period == 0 ? "dernière lecture" : "période choisie")") {
            if logs.isEmpty { Text("Aucune lecture pour cette période.") }
            Text("Le temps concerne le texte seul. Pour mesurer la précision, écoutez votre enfant et indiquez les mots mal lus ou sautés. Sans observation, seule la vitesse brute est affichée.").font(.footnote)
            ForEach(logs) { entry in
                if let book = library.books.first(where: { $0.id == entry.bookID }) {
                    ReadingDetails(book:book,entry:entry,library:library)
                }
            }
        }.onAppear { library.load(year:year) }
        .onChange(of:year) { _, value in library.load(year:value) }
    }
}

struct ReadingDetails: View {
    let book: Book
    let entry: ReadLog
    @ObservedObject var library: Library
    private var prior: ReadLog? {
        library.entries.first { $0.bookID == entry.bookID && $0.date < entry.date && $0.seconds != nil && ($0.mistakes == nil) == (entry.mistakes == nil) }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:9) {
            Text(book.title)
            Text(entry.date.formatted(date:.abbreviated,time:.shortened)).font(.caption)
            Text("Compréhension · \(entry.score(book)) bonnes réponses sur \(entry.answers.count) données").foregroundStyle(pine)
            if entry.answers.count<4 { Text("Questionnaire inachevé") }
            if entry.assisted.contains(-1) { Text("Après écoute du modèle") }
            if entry.assisted.contains(where: { $0 >= 0 }) { Text("Texte consulté pendant les questions") }
            if let seconds=entry.seconds,let speed=entry.speed {
                Text("\(entry.words) mots en \(Int(ceil(seconds))) s")
                Text(entry.mistakes == nil ? "\(speed) mots/min · vitesse brute" : "\(speed) mots corrects/min")
                if let old = prior?.speed { Text("Même texte, essai précédent · \(old) mots/min").font(.footnote) }
                if let errors = entry.mistakes {
                    Stepper("Mots mal lus · \(errors)", value:Binding(get:{ errors },set:{ value in
                        var updated=entry; updated.mistakes=value; library.save(updated)
                    }),in:0...entry.words)
                    Text("Précision · \((entry.words-errors)*100/entry.words) %")
                    Button("Retirer mon évaluation") { var updated=entry; updated.mistakes=nil; library.save(updated) }.buttonStyle(.borderless)
                } else {
                    Button("J’ai écouté · saisir les erreurs") { var updated=entry; updated.mistakes=0; library.save(updated) }.buttonStyle(.borderless)
                }
            }
            ForEach(entry.answers.indices,id:\.self) { i in
                let q=book.quiz[i]
                if q.choices.first != entry.answers[i] {
                    Text(q.prompt)
                    Text("Essai · "+entry.answers[i]).foregroundStyle(.red)
                    Text("Réponse · "+q.choices[0]).foregroundStyle(pine)
                    Text(q.evidence).font(.footnote)
                }
            }
        }.padding(.vertical,6)
    }
}
