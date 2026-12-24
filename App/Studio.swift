import SwiftUI
import WebKit

enum StudioMode: String, Identifiable, CaseIterable {
    case paint, draw, puzzle
    var id: String { rawValue }
    var title: String {
        switch self { case .paint: return "Kleuren"; case .draw: return "Tekenen"; case .puzzle: return "Puzzels" }
    }
    var icon: String {
        switch self { case .paint: return "🎨"; case .draw: return "🖍️"; case .puzzle: return "🧩" }
    }
    var background: Color {
        switch self {
        case .paint: return Color(red: 1, green: 0.87, blue: 0.82)
        case .draw: return Color(red: 0.87, green: 0.89, blue: 1)
        case .puzzle: return mint
        }
    }
}

struct StudioSummary: View {
    @AppStorage("atelier.puzzles") private var solved = 0
    @AppStorage("atelier.largest") private var largest = 0
    @AppStorage("atelier.pages") private var pages = 0
    var body: some View {
        Section("Atelier depuis le début") {
            LabeledContent("Dessins en mémoire", value: String(pages))
            LabeledContent("Puzzles terminés", value: String(solved))
            if largest > 0 { LabeledContent("Plus grand puzzle réussi", value: "\(largest) pièces") }
        }
    }
}

struct Studio: View {
    let mode: StudioMode
    @Environment(\.dismiss) private var dismiss
    @State private var warning = false
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "house.fill").frame(width: 50, height: 48)
                }.accessibilityLabel("Naar huis")
                Spacer()
                Text(mode.icon + "  " + mode.title)
                Spacer()
                Color.clear.frame(width: 50, height: 1)
            }.padding(.horizontal).foregroundStyle(pine)
            if warning { Text("Opslaan mislukt").foregroundStyle(.red) }
            StudioPage(mode: mode, warning: $warning)
        }.background(cream).preferredColorScheme(.light)
    }
}

// Only bundled artwork and sounds are accessible to the page.
private struct StudioPage: UIViewRepresentable {
    let mode: StudioMode
    @Binding var warning: Bool
    static let store = URL.applicationSupportDirectory.appendingPathComponent("atelier-v1.json")

    final class Bridge: NSObject, WKScriptMessageHandler {
        var warning: Binding<Bool>
        init(_ binding: Binding<Bool>) { warning = binding }
        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, let json = message.body as? String,
                  let data = json.data(using: .utf8),
                  let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let pages = dict["pages"] as? [String: Any],
                  let solved = dict["solved"] as? Int, let largest = dict["largest"] as? Int else { return }
            do {
                try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
                try data.write(to: StudioPage.store, options: [.atomic, .completeFileProtection])
                let prefs = UserDefaults.standard
                prefs.set(pages.count, forKey: "atelier.pages")
                prefs.set(solved, forKey: "atelier.puzzles")
                prefs.set(largest, forKey: "atelier.largest")
                warning.wrappedValue = false
            } catch { warning.wrappedValue = true }
        }
    }
    func makeCoordinator() -> Bridge { Bridge($warning) }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []
        let controller = config.userContentController
        controller.add(context.coordinator, name: "save")
        let data = (try? Data(contentsOf: Self.store))?.base64EncodedString() ?? ""
        let bootstrap = "window.mode='\(mode.rawValue)';window.saved='\(data)';"
        controller.addUserScript(WKUserScript(source: bootstrap, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let page = WKWebView(frame: .zero, configuration: config)
        page.scrollView.bounces = false
        page.isOpaque = false
        if let file = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Atelier") {
            page.loadFileURL(file, allowingReadAccessTo: file.deletingLastPathComponent())
        }
        return page
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Bridge) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "save")
        uiView.stopLoading()
    }
}
