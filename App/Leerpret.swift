import SwiftUI

let ink = Color(red: 0.09, green: 0.18, blue: 0.29)
let pine = Color(red: 0.02, green: 0.39, blue: 0.34)
let cream = Color(red: 1, green: 0.98, blue: 0.93)
let sun = Color(red: 1, green: 0.81, blue: 0.31)
let mint = Color(red: 0.84, green: 0.95, blue: 0.89)

struct Tile: ButtonStyle {
    var bg: Color = .white
    var fg: Color = ink
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(fg)
            .background(bg, in: RoundedRectangle(cornerRadius: 19))
            .shadow(color: ink.opacity(0.13), radius: 0, y: configuration.isPressed ? 0 : 3)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}
extension View {
    func panel(_ color: Color = .white) -> some View {
        padding(18).frame(maxWidth: .infinity)
            .background(color, in: RoundedRectangle(cornerRadius: 24))
    }
}
@main
struct LeerpretApp: App {
    @StateObject private var school = School()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            ZStack {
                cream.ignoresSafeArea()
                if school.failed {
                    Text("Oeps! Open de app opnieuw.").panel()
                } else if school.done {
                    VStack(spacing: 20) {
                        Text("🌟").font(.system(size: 90))
                        Text("Goed gedaan!").font(.largeTitle.bold())
                        Text("\(school.solved) opdrachten klaar")
                        Button("🏠  Naar huis") { school.home() }.buttonStyle(Tile(bg: sun))
                    }.padding().onAppear { if school.little { school.cue("done") } }
                } else if let card = school.card {
                    Play(card: card).id(school.serial).frame(maxWidth: 760)
                } else { Home() }
            }
            .environmentObject(school)
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(ink)
            .preferredColorScheme(.light)
            .environment(\.locale, Locale(identifier: "nl_BE"))
            .onChange(of: phase) { _, value in
                if value == .active { school.refresh() } else { school.stopAudio() }
            }
        }
    }
}

struct Home: View {
    @EnvironmentObject var school: School
    @State private var parents = false
    @State private var studio: StudioMode?
    @State private var libraryOpen = false
    @State private var themes = false
    private var session: Int { min(199, school.progress.sessions) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Leerpret").font(.system(.largeTitle, design: .rounded, weight: .black))
                    Spacer()
                    Button { school.stopAudio(); parents = true } label: {
                        Image(systemName: "lock.fill").frame(width: 46, height: 46)
                            .background(.white, in: Circle())
                    }.accessibilityLabel("Voor ouders")
                }
                HStack {
                    Button("🐰  5 jaar") {
                        school.select(0)
                        school.cue("hello")
                    }.buttonStyle(Tile(bg: school.little ? mint : .white))
                    Button("🦉  Leerjaar \(school.primary)") {
                        school.select(school.primary)
                    }.buttonStyle(Tile(bg: school.little ? .white : mint))
                }
                if school.little {
                    Button { school.start(-1) } label: {
                        Text("🐰   ▶").font(.system(size: 56))
                    }.buttonStyle(Tile(bg: sun)).accessibilityLabel("Start")
                    HStack(spacing: 10) {
                        ForEach(StudioMode.allCases) { mode in
                            Button {
                                school.stopAudio()
                                studio = mode
                            } label: {
                                VStack(spacing: 6) {
                                    Text(mode.icon).font(.system(size: 42))
                                    Text(mode.title).lineLimit(1).minimumScaleFactor(0.6)
                                }
                            }.buttonStyle(Tile(bg: mode.background))
                        }
                    }
                } else {
                VStack(alignment: .leading, spacing: 15) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(school.progress.sessions == 200 ? "Alles klaar!" : "Week \(session/5+1) · Dag \(session%5+1)")
                                .foregroundStyle(sun)
                            Text("Op avontuur!").font(.title.bold())
                            Text("10 minuten spelen").font(.subheadline)
                        }
                        Spacer()
                        Text("🦉").font(.system(size: 65))
                    }
                    HStack {
                        ForEach(0..<5, id: \.self) { i in
                            Capsule().fill(i < session%5 || school.progress.sessions == 200 ? sun : .white.opacity(0.25)).frame(height: 8)
                        }
                    }
                    Button(school.progress.sessions == 200 ? "Nog eens spelen" : "Start mijn dag") {
                        school.start(-1)
                    }.buttonStyle(Tile(bg: sun))
                }.foregroundStyle(.white).panel(pine)
                Button {
                    school.stopAudio()
                    libraryOpen = true
                } label: {
                    HStack {
                        Text("📚").font(.largeTitle)
                        VStack(alignment:.leading) {
                            Text("Leesclub").font(.title2.bold())
                            Text("Verhalen, vragen en hardop lezen").font(.subheadline)
                        }
                        Spacer()
                        Image(systemName:"chevron.right")
                    }
                }.buttonStyle(Tile(bg:mint))
                }
                if school.due > 0 {
                    Button("🔁  Nog eens oefenen · \(school.due)") { school.start(-2) }.buttonStyle(Tile(bg: mint))
                }
                Text("Vrij spelen").font(.title2.bold())
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 142, maximum: 260), spacing: 14)], spacing: 14) {
                    ForEach(school.games,id: \.self) { i in
                        let g = school.course.games[i]
                        Button {
                            if i == 9 && school.course.themes.count > 1 { themes = true }
                            else { school.start(i) }
                        } label: {
                            VStack(spacing: 8) {
                                Text(g[1]).font(.system(size: 36))
                                Text(g[0]).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                            }.frame(minHeight: 94)
                        }.buttonStyle(Tile())
                    }
                }
            }.padding(18).frame(maxWidth: 940).frame(maxWidth: .infinity)
        }
        .fullScreenCover(isPresented:$libraryOpen) { Bookshelf() }
        .fullScreenCover(item: $studio) { mode in
            Studio(mode: mode)
        }
        .onAppear { if school.little { school.cue("hello") } }
        .sheet(isPresented: $parents) { Parents().environment(\.locale,Locale(identifier:"fr_BE")) }
        .confirmationDialog("Kies een thema",isPresented: $themes) {
            ForEach(school.course.themes.indices,id: \.self) { i in
                Button(school.course.themes[i].title) { school.start(9, theme: i) }
            }
            Button("Terug",role: .cancel) {}
        }
    }
}

struct Parents: View {
    @EnvironmentObject var school: School
    @Environment(\.scenePhase) private var phase
    @Environment(\.dismiss) private var dismiss
    @State private var digits = ""
    @State private var unlocked = false
    @State private var invalid = false

    var body: some View {
        Group {
            if unlocked {
                Report()
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(pine)
                    Text("Espace parents").font(.title.bold())
                    Text(String(repeating: "● ", count: digits.count) + String(repeating: "○ ", count: 4-digits.count))
                        .font(.title)
                    Text(invalid ? "Code incorrect" : "Entrez votre code").foregroundStyle(ink)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                        ForEach(["1","2","3","4","5","6","7","8","9","✕","0","⌫"], id: \.self) { key in
                            Button(key) { enter(key) }.buttonStyle(Tile()).font(.title2.bold())
                        }
                    }.frame(maxWidth: 330)
                }.padding().frame(maxWidth: .infinity, maxHeight: .infinity).background(cream)
            }
        }
        .onChange(of: phase) { _, value in
            if value != .active { unlocked = false; digits = ""; school.stopAudio() }
        }
        .onDisappear { unlocked = false; digits = ""; school.stopAudio() }
    }

    private func enter(_ key: String) {
        invalid = false
        if key == "✕" { dismiss(); return }
        if key == "⌫" { _ = digits.popLast(); return }
        digits += key
        if digits.count == 4 {
            unlocked = digits == "0000"
            invalid = !unlocked
            digits = ""
        }
    }
}

struct Report: View {
    @EnvironmentObject var school: School
    @Environment(\.dismiss) var dismiss
    @State private var period = 0
    var rows: [Attempt] {
        let list = school.history
        if period == 0 { return Array(list.prefix { $0.session == list.first?.session }) }
        if period == 1 {
            let since = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: Date())) ?? Date()
            return list.filter { $0.date >= since }
        }
        return list
    }
    var overview: some View {
        let list = rows
        let missed = list.filter { !$0.errors.isEmpty }
        let clean = list.filter { $0.clean }.count
        let listening = list.filter { $0.card.clip != nil }
        let duration = list.reduce(0) { $0 + $1.duration }
        let topics = Dictionary(grouping: missed, by: { $0.card.game })
        return Group {
            Section("Profil et année de jeu") {
                Picker("Parcours actif", selection: Binding(get: { school.year }, set: { school.select($0) })) {
                    Text("🐰 5 ans").tag(0)
                    Text("🦉 2e").tag(2)
                    Text("🦉 3e").tag(3)
                    Text("🦉 4e").tag(4)
                }.pickerStyle(.segmented)
                Text("Le parcours choisi reste actif après fermeture. Chaque année garde ses résultats.").font(.footnote)
                Picker("Période", selection: $period) {
                    Text("Dernière séance").tag(0)
                    Text("7 jours").tag(1)
                    Text("Historique").tag(2)
                }.pickerStyle(.segmented)
            }
            if school.historyError { Text("Historique indisponible. Vérifiez le stockage de l’iPhone.").foregroundStyle(.red) }
            if list.isEmpty {
                Text("Aucune réponse enregistrée pour cette période.")
            } else {
                Section("Bilan de la période") {
                    LabeledContent("Questions tentées", value: "\(list.count)")
                    LabeledContent("Du premier coup sans indice", value: "\(clean * 100 / list.count) %")
                    LabeledContent("Corrigées après erreur", value: "\(missed.filter { $0.solved }.count) sur \(missed.count)")
                    LabeledContent("Avec indice", value: "\(list.filter { $0.helped }.count)")
                    LabeledContent("Temps de réponse cumulé", value: "\(duration/60) min \(duration%60) s")
                    if !listening.isEmpty {
                        LabeledContent("Audio réussi sans aide", value: "\(listening.filter { $0.clean }.count) sur \(listening.count)")
                        LabeledContent("Réécoutes", value: "\(listening.reduce(0) { $0 + $1.repeats })")
                    }
                }
                Section("Questions avec erreur · \(missed.count)") {
                    if missed.isEmpty { Text("Aucune erreur sur la période.").foregroundStyle(pine) }
                    ForEach(topics.keys.sorted(by: { (topics[$0]?.count ?? 0) > (topics[$1]?.count ?? 0) }), id: \.self) { game in
                        Text("\(school.course.games[game][2]) · \(topics[game]?.count ?? 0)").foregroundStyle(pine)
                    }
                    ForEach(missed) { entry in
                        Mistake(entry: entry)
                    }
                }
            }
        }
    }
    var body: some View {
        NavigationStack {
            List {
                overview
                if school.little { StudioSummary() } else { ReadingReport(year:school.year,period:period) }
                Section("Parcours complet") {
                    Text("\(school.progress.sessions) séances sur 200")
                    Text("\(school.due) révisions à faire aujourd’hui")
                    Text("Six questions pour le lapin, dix minutes pour le hibou en séance quotidienne. Après trois réussites sans aide, le niveau monte. Après deux erreurs sur une question, le niveau baisse à la suivante du même jeu.")
                    Text("Historique local des 3 000 dernières questions par parcours depuis la mise à jour. Les exercices aidés ou corrigés reviennent à 1, 3, 7 et 14 jours.")
                    if school.noVoice { Text("Installez une voix néerlandaise de Belgique dans les réglages d’accessibilité de l’iPhone.") }
                }
                Section("Réussites sans aide depuis le début") {
                    ForEach(school.games,id: \.self) { i in
                        let g = school.course.games[i]
                        VStack(alignment: .leading) {
                            Text(g[2])
                            if let s = school.progress.stats[String(i)] {
                                Text("\(s.correct) sur \(s.total) · niveau \(s.level)/3").foregroundStyle(pine)
                            } else { Text("À découvrir").foregroundStyle(.secondary) }
                            Text(g[3].replacingOccurrences(of:"extra",with:"complément")).font(.caption)
                        }
                    }
                }
                Section("Prochains rappels") {
                    ForEach(Array(school.progress.queue.sorted { $0.day < $1.day }.prefix(20).enumerated()),id: \.offset) { _, r in
                        Text("\(school.date(r.day)) · \(school.course.games[r.card.game][2])")
                    }
                }
                if !school.little { Section("Lecture à voix haute") {
                    Text("Écoutez la lecture et vérifiez sa précision. Relisez le même texte en respectant les pauses et la ponctuation. Le minuteur est facultatif.")
                    ForEach(school.progress.readings.indices,id: \.self) { i in
                        let r = school.progress.readings[i]
                        VStack(alignment: .leading) {
                            Text("\(school.date(r.day)) · \(r.seconds) s")
                            Text(r.text).font(.subheadline)
                        }
                    }
                }
                }
            }
            .navigationTitle("Espace parents")
            .toolbar { Button("Fermer") { dismiss() } }
        }
    }
}

struct Mistake: View {
    @EnvironmentObject var school: School
    let entry: Attempt
    var body: some View {
        let c = entry.card
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.date.formatted(date: .abbreviated, time: .shortened)).font(.caption)
            Text(school.course.games[c.game][2] + " · " + (entry.solved ? "Corrigée" : "À reprendre")).foregroundStyle(pine)
            Text(c.prompt + " " + c.face)
            if c.kind == "count" { Text("\(c.items[0]) dizaines et \(c.items[1]) unités") }
            if c.kind == "order" { Text(c.items.joined(separator: " · ")) }
            if !c.audio.isEmpty {
                Text(c.audio).font(.body)
                Button("🔊 Réécouter") { school.say(c.audio, recordingID: c.clip) }.buttonStyle(.borderless)
            }
            Text("Essais · " + entry.errors.joined(separator: " → ")).foregroundStyle(.red)
            Text("Réponse · " + c.answer).foregroundStyle(pine)
            if c.kind == "little" { Text(c.hint) }
        }.padding(.vertical, 6)
    }
}
