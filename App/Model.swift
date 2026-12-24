import SwiftUI
import JavaScriptCore
import AVFoundation

struct Card: Codable {
    let game, level: Int
    let kind, prompt, face, answer, audio, hint, source: String
    let choices, items: [String]
    var review: Bool?
    var clip: String?
}
struct Attempt: Codable, Identifiable {
    let id, session: UUID
    let date: Date
    let card: Card
    var guesses: [String]
    var solved, helped: Bool
    var repeats, duration: Int
    var errors: [String] { solved ? Array(guesses.dropLast()) : guesses }
    var clean: Bool { solved && guesses.count == 1 && !helped }
}
struct Stats: Codable {
    let level, total, correct, streak: Int
}
struct Review: Codable {
    let card: Card
    let stage, day, origin: Int
}
struct Reading: Codable {
    let day, seconds: Int
    let text: String
}
struct ProgressData: Codable {
    var sessions = 0
    var stats: [String: Stats] = [:]
    var recent: [String] = []
    var queue: [Review] = []
    var readings: [Reading] = []
}
struct Response: Decodable {
    let state: ProgressData
    let due: Int
    var card: Card?
    var right: Bool?
}
struct Request: Encodable {
    let action: String
    let state: ProgressData
    let mode, index, today, theme, year: Int
    let card: Card?
    let answer: String
    let mistakes: Int
    let help: Bool
    let seconds: Int
}
struct Course: Decodable {
    struct Theme: Decodable { let title: String }
    let games: [[String]]
    let themes: [Theme]
    var voice: [String:String]?
}

@MainActor
final class School: ObservableObject {
    @Published var course = Course(games: [], themes: [])
    @Published var progress = ProgressData()
    @Published var card: Card?
    @Published var due = 0
    @Published var done = false
    @Published var failed = false
    @Published var noVoice = false
    @Published var elapsed = 0
    @Published var mode = -1
    @Published var solved = 0
    @Published var serial = 0
    private var theme = -1
    private let context = JSContext()!
    private var player: AVAudioPlayer?
    private let voice = AVSpeechSynthesizer()
    @Published private(set) var year = 2
    @Published private(set) var history: [Attempt] = []
    @Published private(set) var historyError = false
    private var session = UUID()
    private var attempt = UUID()
    var little: Bool { year == 0 }
    var games: [Int] {
        little ? Array(15...18) : [14] + (year > 2 ? [19] : []) + Array(0...13)
    }
    private var store: String { year == 2 ? "leerpret.progress.v1" : "leerpret.progress.year.\(year)" }
    private var historyURL: URL {
        URL.applicationSupportDirectory.appendingPathComponent("attempts-\(year).json")
    }
    func select(_ track: Int) {
        guard card == nil, [0,2,3,4].contains(track) else { return }
        stopAudio()
        year = track
        UserDefaults.standard.set(track, forKey: "track")
        if !little { UserDefaults.standard.set(year, forKey: "primary") }
        progress = ProgressData()
        history = []
        historyError = false
        do {
            if let saved = UserDefaults.standard.data(forKey: store) {
                progress = try JSONDecoder().decode(ProgressData.self, from: saved)
            }
        } catch { failed = true }
        do {
            if FileManager.default.fileExists(atPath: historyURL.path) {
                history = try JSONDecoder().decode([Attempt].self, from: Data(contentsOf: historyURL))
            }
        } catch { historyError = true }
        refresh()
    }
    var primary: Int { max(2, UserDefaults.standard.integer(forKey: "primary")) }
    private func log(_ input: String, _ correct: Bool, _ help: Bool, _ repeats: Int, _ duration: Int) {
        guard let card, !historyError else { return }
        if history.first?.id != attempt {
            history.insert(Attempt(id: attempt, session: session, date: Date(), card: card,
                                   guesses: [], solved: false, helped: false, repeats: 0, duration: 0), at: 0)
            if history.count > 3000 { history.removeLast() }
        }
        history[0].guesses.append(input)
        history[0].solved = correct
        history[0].helped = history[0].helped || help
        history[0].repeats = repeats
        history[0].duration = duration
        do {
            try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(history).write(to: historyURL, options: [.atomic, .completeFileProtection])
        } catch { historyError = true }
    }
    private let calendar = Calendar(identifier: .gregorian)
    var today: Int {
        let local = calendar.dateComponents([.year,.month,.day], from: Date())
        var utc = calendar
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        return Int(utc.date(from: local)!.timeIntervalSince1970 / 86400)
    }
    func date(_ day: Int) -> String {
        let f = DateFormatter()
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "dd/MM/yyyy"
        return f.string(from: Date(timeIntervalSince1970: Double(day)*86400))
    }
    init() {
        do {
            func file(_ name: String, _ ext: String = "json") throws -> Data {
                guard let url = Bundle.main.url(forResource: name, withExtension: ext)
                else { throw CocoaError(.fileNoSuchFile) }
                return try Data(contentsOf: url)
            }
            course = try JSONDecoder().decode(Course.self, from: file("course"))
            var data: [String: Any] = [:]
            for name in ["course","words","sentences"] {
                data[name] = try JSONSerialization.jsonObject(with: file(name))
            }
            let contents = try JSONSerialization.data(withJSONObject: data)
            context.setObject(String(decoding: contents, as: UTF8.self), forKeyedSubscript: "payload" as NSString)
            context.evaluateScript("var DATA = JSON.parse(payload)")
            context.evaluateScript(String(decoding: try file("Engine","js"), as: UTF8.self))
            select(UserDefaults.standard.object(forKey: "track") as? Int ?? 2)
        } catch { failed = true }
    }
    func refresh() { due = progress.queue.filter { $0.day <= today }.count }
    @discardableResult
    private func call(_ action: String, answer: String = "", errors: Int = 0,
                      help: Bool = false, seconds: Int = 0) -> Response? {
        do {
            let req = Request(action: action, state: progress, mode: mode, index: solved,
                              today: today, theme: theme, year: year, card: card, answer: answer,
                              mistakes: errors, help: help, seconds: seconds)
            let json = String(decoding: try JSONEncoder().encode(req), as: UTF8.self)
            guard let raw = context.objectForKeyedSubscript("respond")?.call(withArguments: [json])?.toString(),
                  context.exception == nil else { failed = true; return nil }
            let result = try JSONDecoder().decode(Response.self, from: Data(raw.utf8))
            progress = result.state
            due = result.due
            if action == "check" || action == "finish" {
                UserDefaults.standard.set(try JSONEncoder().encode(progress), forKey: store)
            }
            return result
        } catch { failed = true; return nil }
    }
    func start(_ game: Int, theme: Int = -1) {
        session = UUID()
        mode = game
        self.theme = theme
        solved = 0
        elapsed = 0
        done = false
        next()
    }
    func check(_ input: String, errors: Int, help: Bool, seconds: Int, repeats: Int, duration: Int) -> Bool {
        let correct = call("check", answer: input, errors: errors, help: help, seconds: seconds)?.right == true
        if !failed { log(input, correct, help, repeats, duration) }
        if correct { solved += 1 }
        return correct
    }
    var finished: Bool { mode == -1 ? (little ? solved >= 6 : elapsed >= 600 && solved >= 1) : (mode == -2 ? due == 0 : solved >= (little ? 6 : 10)) }
    func next() {
        stopAudio()
        if finished {
            if mode == -1 { call("finish") }
            card = nil
            done = true
            return
        }
        attempt = UUID()
        card = call("next")?.card
        serial += 1
    }
    func home() {
        stopAudio()
        card = nil
        done = false
        refresh()
    }
    func stopAudio() {
        player?.stop()
        player = nil
        voice.stopSpeaking(at: .immediate)
    }
    func cue(_ name: String) {
        if let text = course.voice?[name] { say(text, recordingID: name) }
    }
    func say(_ text: String, slow: Bool = false, recordingID: String? = nil) {
        stopAudio()
        if let clip = recordingID ?? (card?.audio == text ? card?.clip : nil),
           let url = Bundle.main.url(forResource: clip, withExtension: "m4a", subdirectory: clip.hasPrefix("boek") ? "Atelier" : "Luisteren"),
           let recording = try? AVAudioPlayer(contentsOf: url) {
            recording.enableRate = true
            recording.rate = slow ? 0.8 : 1.0
            if recording.play() {
                player = recording
                noVoice = false
                return
            }
        }
        guard let belgian = AVSpeechSynthesisVoice.speechVoices().first(where: { $0.language == "nl-BE" })
        else { noVoice = true; return }
        noVoice = false
        let line = AVSpeechUtterance(string: text)
        line.voice = belgian
        line.rate = slow ? 0.34 : 0.43
        voice.speak(line)
    }
}
