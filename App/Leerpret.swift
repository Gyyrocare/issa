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
                        Button("Naar huis") { school.home() }.buttonStyle(Tile(bg: sun))
                    }.padding()
                } else if let card = school.card {
                    Play(card: card).id(school.serial)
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
    @State private var themes = false
    private var session: Int { min(199, school.progress.sessions) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Leerpret").font(.system(.largeTitle, design: .rounded, weight: .black))
                    Spacer()
                    Button { parents = true } label: {
                        Image(systemName: "person.2.fill").frame(width: 46, height: 46)
                            .background(.white, in: Circle())
                    }.accessibilityLabel("Voor ouders")
                }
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
                if school.due > 0 {
                    Button("🔁  Nog eens oefenen · \(school.due)") { school.start(-2) }.buttonStyle(Tile(bg: mint))
                }
                Text("Vrij spelen").font(.title2.bold())
                LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())], spacing: 14) {
                    ForEach(school.course.games.indices,id: \.self) { i in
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
            }.padding(18)
        }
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
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Parcours") {
                    Text("\(school.progress.sessions) séances sur 200")
                    Text("\(school.due) révisions à faire aujourd’hui")
                    Text("Une séance dure dix minutes, plus le temps de finir la question. Après trois réussites sans aide, le niveau monte. Après deux erreurs sur une question, le niveau baisse à la suivante du même jeu.")
                    Text("Les données restent sur cet iPhone. Les exercices aidés ou corrigés reviennent à 1, 3, 7 et 14 jours.")
                    if school.noVoice { Text("Installez une voix néerlandaise de Belgique dans les réglages d’accessibilité de l’iPhone.") }
                }
                Section("Réussites sans aide") {
                    ForEach(school.course.games.indices,id: \.self) { i in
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
                Section("Lecture à voix haute") {
                    Text("Écoutez la lecture et vérifiez sa précision. À 60 secondes ou moins, proposez un autre texte. Sinon, relisez tranquillement. Le minuteur est facultatif.")
                    ForEach(school.progress.readings.indices,id: \.self) { i in
                        let r = school.progress.readings[i]
                        VStack(alignment: .leading) {
                            Text("\(school.date(r.day)) · \(r.seconds) s")
                            Text(r.text).font(.subheadline)
                        }
                    }
                }
            }
            .navigationTitle("Espace parents")
            .toolbar { Button("Fermer") { dismiss() } }
        }
    }
}
