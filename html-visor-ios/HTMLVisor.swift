import SwiftUI
import UniformTypeIdentifiers
import WebKit

@main
struct HTMLVisorApp: App {
    var body: some Scene {
        WindowGroup { Launcher().preferredColorScheme(.dark) }
    }
}

private struct Document: Identifiable {
    let id = UUID()
    let url: URL
    var folder: URL? { url.isFileURL ? url.deletingLastPathComponent() : nil }

    static func checkedURL(_ text: String) -> URL? {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty, !raw.hasPrefix("/"), !raw.contains("\\"),
              raw.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }
        let candidate = raw.contains("://") ? raw : "https://" + raw
        guard let parts = URLComponents(string: candidate),
              ["http", "https"].contains(parts.scheme?.lowercased() ?? ""),
              parts.host?.isEmpty == false, parts.user == nil, parts.password == nil,
              (1...65535).contains(parts.port ?? 443) else { return nil }
        return parts.url
    }

    static func imported(_ file: URL) throws -> Document {
        let scoped = file.startAccessingSecurityScopedResource()
        defer { if scoped { file.stopAccessingSecurityScopedResource() } }
        let manager = FileManager.default
        let dir = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = dir.appendingPathComponent("document.html")
        try manager.createDirectory(at: dir, withIntermediateDirectories: false)
        do {
            // Copy bytes, not a directory or links to other files.
            let data = try Data(contentsOf: file, options: .mappedIfSafe)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            return Document(url: url)
        } catch {
            try? manager.removeItem(at: dir)
            throw error
        }
    }
}

private struct Launcher: View {
    @State private var address = ""
    @State private var problem = ""
    @State private var picking = false
    @State private var loading = false
    @State private var document: Document?
    @FocusState private var editing: Bool
    private let background = Color(red: 17/255, green: 21/255, blue: 38/255)
    private let panel = Color(red: 30/255, green: 36/255, blue: 57/255)
    private let accent = Color(red: 155/255, green: 232/255, blue: 209/255)
    private let subtle = Color(red: 183/255, green: 193/255, blue: 218/255)

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                controls
                    .frame(maxWidth: 472, alignment: .leading)
                    .padding(24)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }.scrollDismissesKeyboard(.interactively)
        }
        .background(background.ignoresSafeArea())
        .fileImporter(isPresented: $picking, allowedContentTypes: [.html]) { result in
            do {
                let file = try result.get()
                guard ["htm", "html"].contains(file.pathExtension.lowercased()) else {
                    problem = "Selecciona un archivo .html o .htm."
                    return
                }
                loading = true
                Task { @MainActor in
                    defer { loading = false }
                    do {
                        let task = Task.detached(priority: .userInitiated) { try Document.imported(file) }
                        document = try await task.value
                    } catch { problem = "No se pudo leer el archivo. Vuelve a elegirlo." }
                }
            } catch { problem = "No se pudo acceder al archivo." }
        }
        .fullScreenCover(item: $document) { item in
            Browser(document: item) { message in
                problem = message
                document = nil
            }.ignoresSafeArea().statusBarHidden(true).persistentSystemOverlays(.hidden)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(uiImage: UIImage(named: "icon-180") ?? UIImage())
                .resizable().frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 13)).accessibilityHidden(true)
            Text("HTML Visor").font(.largeTitle.bold()).padding(.top, 14)
            Text("Abre un enlace o un archivo a pantalla completa.")
                .font(.subheadline).foregroundColor(subtle).padding(.top, 6)
            Text("Enlace").font(.subheadline.bold()).padding(.top, 28)
            TextField("https://ejemplo.com", text: $address)
                .keyboardType(.URL).textInputAutocapitalization(.never)
                .autocorrectionDisabled().submitLabel(.go).focused($editing)
                .onSubmit(open).accessibilityLabel("Enlace")
                .padding(.horizontal, 15).frame(minHeight: 52)
                .background(panel, in: RoundedRectangle(cornerRadius: 12)).padding(.top, 8)
            Button(action: open) {
                Text("Abrir enlace").frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundColor(background).background(accent, in: RoundedRectangle(cornerRadius: 12))
            }.padding(.top, 14)
            Button {
                editing = false
                problem = ""
                picking = true
            } label: {
                Text(loading ? "Abriendo…" : "Elegir archivo HTML")
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(panel, in: RoundedRectangle(cornerRadius: 12))
            }.padding(.top, 14)
            if !problem.isEmpty { Text(problem).font(.subheadline).foregroundColor(.pink).padding(.top, 14) }
            Text("Para volver, desliza hacia la derecha desde el borde izquierdo.")
                .font(.footnote).foregroundColor(subtle).padding(.top, 20)
        }.buttonStyle(.plain).font(.headline).disabled(loading)
    }

    private func open() {
        editing = false
        guard let url = Document.checkedURL(address) else {
            problem = "Introduce un enlace HTTP o HTTPS válido."
            return
        }
        problem = ""
        document = Document(url: url)
    }
}

private struct Browser: UIViewControllerRepresentable {
    let document: Document
    let close: (String) -> Void
    func makeUIViewController(context: Context) -> ViewerController {
        ViewerController(document: document, close: close)
    }
    func updateUIViewController(_ controller: ViewerController, context: Context) {}
    static func dismantleUIViewController(_ controller: ViewerController, coordinator: ()) {
        controller.stop()
    }
}

private final class ViewerController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let document: Document
    private let close: (String) -> Void
    private var web: WKWebView!
    private var closing = false

    init(document: Document, close: @escaping (String) -> Void) {
        self.document = document
        self.close = close
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("Sin storyboard") }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        if document.url.isFileURL { config.websiteDataStore = .nonPersistent() }
        if let path = Bundle.main.url(forResource: "picker", withExtension: "js"),
           let script = try? String(contentsOf: path, encoding: .utf8) {
            config.userContentController.addUserScript(WKUserScript(
                source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.showsVerticalScrollIndicator = false
        web.scrollView.showsHorizontalScrollIndicator = false
        web.allowsBackForwardNavigationGestures = false
        view = web
        let edge = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(goBack(_:)))
        edge.edges = .left
        web.addGestureRecognizer(edge)
        web.scrollView.panGestureRecognizer.require(toFail: edge)
        if document.url.isFileURL {
            web.loadFileURL(document.url, allowingReadAccessTo: document.url)
        } else {
            web.load(URLRequest(url: document.url))
        }
    }

    @objc private func goBack(_ gesture: UIScreenEdgePanGestureRecognizer) {
        if gesture.state == .ended && gesture.translation(in: web).x > 50 { finish("") }
    }
    override func accessibilityPerformEscape() -> Bool { finish(""); return true }

    private func finish(_ message: String) {
        guard !closing else { return }
        closing = true
        close(message)
    }

    func stop() {
        closing = true
        web?.navigationDelegate = nil
        web?.uiDelegate = nil
        web?.stopLoading()
        if let dir = document.folder { try? FileManager.default.removeItem(at: dir) }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        let scheme = url.scheme?.lowercased() ?? ""
        let allowed = (["https","http"].contains(scheme) && url.user == nil && url.password == nil)
            || (url.isFileURL && document.url.isFileURL && url.path == document.url.path)
            || url.absoluteString == "about:blank" || scheme == "blob"
            || (action.targetFrame?.isMainFrame == false && ["about","data"].contains(scheme))
        guard allowed else { decisionHandler(.cancel); return }
        if action.targetFrame == nil {
            decisionHandler(.cancel)
            if action.navigationType == .linkActivated { webView.load(action.request) }
        } else { decisionHandler(.allow) }
    }

    private func failed(_ error: Error) {
        let e = error as NSError
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
        finish("No se pudo cargar el contenido. Revisa el enlace o la conexión.")
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) { failed(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!,
                 withError error: Error) { failed(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        finish("El visor se cerró. Puedes abrir el contenido de nuevo.")
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        guard presentedViewController == nil, !closing else { completionHandler(); return }
        let alert = UIAlertController(title: frame.request.url?.host ?? "HTML Visor",
                                      message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }
}
