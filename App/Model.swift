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
    let mode, index, today, theme: Int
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
    private let store = "leerpret.progress.v1"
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
            if let saved = UserDefaults.standard.data(forKey: store) {
                progress = try JSONDecoder().decode(ProgressData.self, from: saved)
            }
            refresh()
        } catch { failed = true }
    }
    func refresh() { due = progress.queue.filter { $0.day <= today }.count }
    @discardableResult
    private func call(_ action: String, answer: String = "", errors: Int = 0,
                      help: Bool = false, seconds: Int = 0) -> Response? {
        do {
            let req = Request(action: action, state: progress, mode: mode, index: solved,
                              today: today, theme: theme, card: card, answer: answer,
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
        mode = game
        self.theme = theme
        solved = 0
        elapsed = 0
        done = false
        next()
    }
    func check(_ input: String, errors: Int, help: Bool, seconds: Int) -> Bool {
        let correct = call("check", answer: input, errors: errors, help: help, seconds: seconds)?.right == true
        if correct { solved += 1 }
        return correct
    }
    var finished: Bool { mode == -1 ? elapsed >= 600 && solved >= 1 : (mode == -2 ? due == 0 : solved >= 10) }
    func next() {
        stopAudio()
        if finished {
            if mode == -1 { call("finish") }
            card = nil
            done = true
            return
        }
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
    func say(_ text: String, slow: Bool = false) {
        stopAudio()
        if let clip = card?.clip, card?.audio == text,
           let url = Bundle.main.url(forResource: clip, withExtension: "m4a", subdirectory: "Luisteren"),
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
