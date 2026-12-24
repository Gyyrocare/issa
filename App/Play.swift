import SwiftUI
import Combine

struct Play: View {
    @EnvironmentObject var school: School
    @Environment(\.scenePhase) private var phase
    let card: Card
    @State private var answer = ""
    @State private var duration = 0
    @State private var repeats = 0
    func replay(_ slow: Bool = false) {
        if !correct { repeats += 1 }
        school.say(speech, slow: slow)
    }
    @State private var errors = 0
    @State private var help = false
    @State private var correct = false
    @State private var wrong = false
    @State private var chosen: [Int] = []
    @State private var amount = 0
    @State private var hour = 12
    @State private var minutes = 0
    @State private var reading = false
    @State private var seconds = 0
    @FocusState private var typing: Bool
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var assembled: String { chosen.map { card.items[$0] }.joined(separator: " ") }
    var value: String {
        switch card.kind {
        case "order": return assembled
        case "blocks","cash": return String(amount)
        case "clock": return "\(hour):" + String(format: "%02d", minutes)
        default: return answer
        }
    }
    var speech: String {
        if !card.audio.isEmpty { return card.audio }
        return card.prompt + " " + card.face.replacingOccurrences(of:"□",with:"iets")
    }
    func check(_ input: String) {
        guard !correct else { return }
        typing = false
        reading = false
        school.stopAudio()
        if school.check(input, errors: errors, help: help, seconds: seconds, repeats: repeats, duration: duration) {
            if school.little { school.cue(card.game == 17 ? "goed_" + card.hint : "yes") }
            correct = true
            wrong = false
        } else {
            errors += 1
            wrong = true
            if errors >= 2 { help = true }
            if school.little { school.cue(help ? "help" : "retry") }
        }
    }
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button { school.home() } label: {
                    Image(systemName: "house.fill").frame(width: 46,height: 46)
                }.accessibilityLabel("Naar huis")
                Spacer()
                Text(school.course.games[card.game][0]).multilineTextAlignment(.center)
                Spacer()
                Button { replay() } label: {
                    Image(systemName: "speaker.wave.2.fill").frame(width: 46,height: 46)
                }.accessibilityLabel("Luister")
            }.foregroundStyle(pine)
            if school.little && school.mode != -2 {
                ProgressView(value: Double(school.solved),total: 6).tint(pine)
            } else if school.mode == -1 {
                ProgressView(value: Double(min(school.elapsed,600)),total: 600).tint(pine)
            } else {
                Text(school.mode == -2 ? "Nog \(school.due)" : "\(school.solved) van 10").foregroundStyle(pine)
            }
            ScrollView {
                VStack(spacing: 16) {
                    if card.review == true { Text("🔁 Nog eens").foregroundStyle(pine) }
                    Text(card.prompt).font(.title2.bold()).multilineTextAlignment(.center)
                    if card.kind == "axis" {
                        HStack(spacing: 0) {
                            ForEach(card.items.indices,id: \.self) { i in
                                VStack(spacing: 3) {
                                    Text(card.items[i]).foregroundStyle(card.items[i]=="?" ? pine : ink)
                                    Rectangle().frame(width: 2,height: 14)
                                    Rectangle().frame(height: 2)
                                }
                            }
                        }.panel()
                    } else if !card.face.isEmpty {
                        Text(card.face).font(card.face.count < 4 ? .system(size: 44,weight: .bold) : .title3.bold())
                            .lineSpacing(6).multilineTextAlignment(.center).panel()
                    }
                    if (card.game == 16 || card.game == 18) && (card.level == 1 || help) {
                        HStack(spacing: 0) {
                            Text(String(card.hint.prefix(1))).foregroundStyle(pine).background(sun)
                            Text(String(card.hint.dropFirst()))
                        }.font(.system(size: 36, weight: .bold, design: .rounded))
                    }
                    if !card.audio.isEmpty {
                        Button("🔊  Luister nog eens") { replay() }.buttonStyle(Tile(bg: mint))
                        if card.kind == "listen" || school.little {
                            Button("🐢  Luister trager") { replay(true) }.buttonStyle(Tile())
                            if correct && !school.little { Text(card.audio).font(.body).panel() }
                        }
                        if school.noVoice && !correct {
                            Text("Geen Vlaamse stem. Kijk en oefen.").foregroundStyle(pine)
                            Text(card.audio).panel()
                        }
                    }
                    if card.kind == "read" {
                        Button(reading ? "Stop · \(seconds) s" : "Lees hardop · \(seconds) s") {
                            reading.toggle()
                        }.buttonStyle(Tile(bg: mint)).disabled(correct)
                    }
                    controls.disabled(correct)
                }.padding(.vertical, 8)
            }.scrollDismissesKeyboard(.interactively)
            if correct {
                Text("Goed zo!  ⭐  " + (school.little ? card.hint : card.answer)).foregroundStyle(pine).lineLimit(3)
                Button(school.little ? "➜" : (school.finished ? "Klaar" : "Verder  →")) { school.next() }.buttonStyle(Tile(bg: sun))
            } else {
                if wrong { Text("Bijna! Probeer opnieuw.").foregroundStyle(ink) }
                if help { Text(card.hint).font(.subheadline.bold()).foregroundStyle(pine) }
                if errors >= 3 { Text("Kijk goed: "+card.answer).font(.callout.bold()) }
                HStack {
                    Button { help = true; typing = false; if school.little { school.cue("help") } } label: { Label("Tip", systemImage: "lightbulb") }
                        .buttonStyle(Tile()).frame(width: 105)
                    if card.choices.isEmpty {
                        Button("Kijk na") { check(value) }
                            .buttonStyle(Tile(bg: pine,fg: .white))
                            .disabled(value.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
        }
        .padding(.horizontal,18).padding(.bottom,10)
        .onAppear {
            if !card.audio.isEmpty { school.say(speech); if school.noVoice { help = true } }
        }
        .onReceive(tick) { _ in
            guard phase == .active else { return }
            if !correct { duration += 1 }
            if reading { seconds += 1 }
            if school.mode == -1 { school.elapsed += 1 }
        }
    }
    @ViewBuilder private var controls: some View {
        if card.kind == "order" {
            Text(assembled.isEmpty ? "…" : assembled).panel(mint)
            LazyVGrid(columns:[GridItem(.adaptive(minimum: 106))],spacing: 12) {
                ForEach(card.items.indices,id: \.self) { i in
                    Button(card.items[i]) { chosen.append(i) }
                        .buttonStyle(Tile()).opacity(chosen.contains(i) ? 0.3 : 1)
                        .disabled(chosen.contains(i))
                }
            }
            Button("Stap terug") { _ = chosen.popLast() }.frame(minHeight: 44)
        } else if card.kind == "clock" {
            Dial(hour: $hour,minutes: $minutes)
        } else if card.kind == "cash" {
            Text("\(amount) euro").font(.title.bold())
            LazyVGrid(columns:[GridItem(.adaptive(minimum: 86))],spacing: 12) {
                ForEach([1,2,5,10,20,50],id: \.self) { coin in
                    Button("€ \(coin)") { amount += coin }.buttonStyle(Tile(bg: coin<5 ? sun : mint))
                        .disabled(amount+coin>150)
                }
            }
            Button("Begin opnieuw") { amount = 0 }.frame(minHeight:44)
        } else if card.kind == "blocks" {
            Blocks(tens: amount/10,units: amount%10)
            HStack {
                Button("+ 10") { amount += 10 }.buttonStyle(Tile(bg: mint)).disabled(amount>89)
                Button("+ 1") { amount += 1 }.buttonStyle(Tile(bg: sun)).disabled(amount>=99)
            }
            Button("Begin opnieuw") { amount = 0 }.frame(minHeight:44)
        } else if card.kind == "little" {
            HStack(spacing: 8) {
                ForEach(card.choices,id: \.self) { option in
                    Button { check(option) } label: {
                        Text(option).font(.system(size: option.count > 1 ? 28 : 46, weight: .bold, design: .rounded))
                            .lineLimit(1).minimumScaleFactor(0.5).frame(minHeight: 65)
                    }.buttonStyle(Tile(bg: (correct || help) && option == card.answer ? .green.opacity(0.55) : .white))
                }
            }
        } else if !card.choices.isEmpty {
            ForEach(card.choices,id: \.self) { option in
                Button(option) { check(option) }.buttonStyle(Tile(bg: correct && option==card.answer ? mint : .white))
            }
        } else {
            if card.kind == "count" {
                Blocks(tens: Int(card.items[0]) ?? 0,units: Int(card.items[1]) ?? 0)
            }
            if card.kind == "groups" && (help || card.level == 1) {
                LazyVGrid(columns:[GridItem(.adaptive(minimum: 88))]) {
                    ForEach(0..<(Int(card.items[0]) ?? 0),id: \.self) { _ in
                        Text(String(repeating:"●", count:Int(card.items[1]) ?? 0))
                            .font(.caption).foregroundStyle(pine).panel(mint)
                    }
                }
            }
            if card.kind == "text" {
                TextField("Typ hier",text: $answer,axis: .vertical)
                    .autocorrectionDisabled().textInputAutocapitalization(.never).focused($typing).panel()
            } else {
                Text(answer.isEmpty ? "?" : answer).font(.title.bold()).panel(mint)
                LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing: 9) {
                    ForEach(1...12,id: \.self) { k in
                        Button(k==10 ? "Wis" : k==12 ? "⌫" : String(k%11)) {
                            if k==10 { answer="" }
                            else if k==12 { _ = answer.popLast() }
                            else if answer.count<5 { answer += String(k%11) }
                        }.buttonStyle(Tile())
                    }
                }
            }
        }
    }
}

struct Blocks: View {
    let tens, units: Int
    var body: some View {
        HStack(alignment: .bottom,spacing: 6) {
            ForEach(0..<tens,id: \.self) { _ in
                VStack(spacing: 1) {
                    ForEach(0..<10,id: \.self) { _ in pine.frame(width: 13,height: 12) }
                }.accessibilityElement(children: .ignore).accessibilityLabel("Tien")
            }
            VStack(spacing: 2) {
                ForEach(0..<units,id: \.self) { _ in
                    Circle().fill(ink).frame(width: 13,height: 13).accessibilityLabel("Eén")
                }
            }
        }.frame(minHeight:140).panel()
    }
}

struct Dial: View {
    @Binding var hour: Int
    @Binding var minutes: Int
    var body: some View {
        VStack {
            ZStack {
                Circle().fill(.white).overlay(Circle().stroke(pine,lineWidth: 5))
                ForEach(1...12,id: \.self) { i in
                    let a = Double(i)*Double.pi/6
                    Text(String(i)).offset(x: CGFloat(92*sin(a)),y: CGFloat(-92*cos(a)))
                }
                Capsule().fill(ink).frame(width: 8,height: 52).offset(y: -26)
                    .rotationEffect(.degrees(Double(hour)*30+Double(minutes)/2))
                Capsule().fill(pine).frame(width: 5,height: 76).offset(y: -38)
                    .rotationEffect(.degrees(Double(minutes)*6))
                Circle().fill(sun).frame(width: 16,height: 16)
            }.frame(width:230,height:230)
                .contentShape(Circle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    let x = Double(drag.location.x) - 115
                    let y = Double(drag.location.y) - 115
                    let turn = atan2(x,-y) / (2 * Double.pi) + 1
                    let dx = Double(drag.startLocation.x) - 115
                    let dy = Double(drag.startLocation.y) - 115
                    if hypot(dx,dy) < 60 {
                        hour = (Int((turn*12).rounded())+11)%12+1
                    } else {
                        minutes = (Int((turn*4).rounded())%4)*15
                    }
                })
            HStack {
                Button("Uur +") { hour = hour%12+1 }.buttonStyle(Tile())
                Button("Minuten +15") { minutes = (minutes+15)%60 }.buttonStyle(Tile(bg: mint))
            }
        }
    }
}
