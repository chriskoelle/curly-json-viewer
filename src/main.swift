import Cocoa
import WebKit

final class SchemeHandler: NSObject, WKURLSchemeHandler {
    weak var app: AppDelegate?

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        var data = Data()
        var mime = "application/octet-stream"
        var status = 200

        if url.path == "/doc" {
            if let f = app?.currentFile, let d = try? Data(contentsOf: f) {
                data = d
                mime = "application/json"
            } else {
                status = 404
            }
        } else {
            let name = (url.path as NSString).lastPathComponent
            if let res = Bundle.main.url(forResource: name, withExtension: nil),
               let d = try? Data(contentsOf: res) {
                data = d
                if name.hasSuffix(".html") { mime = "text/html" }
                else if name.hasSuffix(".js") || name.hasSuffix(".cjs") { mime = "text/javascript" }
            } else {
                status = 404
            }
        }

        let resp = HTTPURLResponse(url: url, statusCode: status,
                                   httpVersion: "HTTP/1.1",
                                   headerFields: ["Content-Type": "\(mime); charset=utf-8",
                                                  "Content-Length": String(data.count)])!
        task.didReceive(resp)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, NSWindowDelegate,
                         WKScriptMessageHandler {
    var window: NSWindow!
    var webView: WKWebView!
    var currentFile: URL?
    var webLoaded = false
    var pendingOpen = false

    let titleIcon = NSImageView()
    let titleLabel = NSTextField(labelWithString: "Curly JSON Viewer")
    lazy var titleStack: NSStackView = {
        let s = NSStackView(views: [titleIcon, titleLabel])
        s.orientation = .horizontal
        s.spacing = 5
        return s
    }()

    // macOS left-aligns document titles; center an icon + title group ourselves.
    func updateTitlebar(text: String, icon: NSImage?) {
        window.title = text // keeps Mission Control / app switcher labels correct
        window.titleVisibility = .hidden
        titleLabel.stringValue = text
        titleIcon.image = icon ?? NSApp.applicationIconImage
        titleIcon.imageScaling = .scaleProportionallyUpOrDown
        if titleStack.superview == nil,
           let bar = window.standardWindowButton(.closeButton)?.superview {
            titleLabel.font = NSFont.titleBarFont(ofSize: NSFont.systemFontSize(for: .regular))
            titleLabel.textColor = .labelColor
            titleLabel.lineBreakMode = .byTruncatingMiddle
            titleStack.translatesAutoresizingMaskIntoConstraints = false
            bar.addSubview(titleStack)
            NSLayoutConstraint.activate([
                titleStack.centerXAnchor.constraint(equalTo: bar.centerXAnchor),
                titleStack.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
                titleIcon.widthAnchor.constraint(equalToConstant: 16),
                titleIcon.heightAnchor.constraint(equalToConstant: 16),
                titleStack.widthAnchor.constraint(lessThanOrEqualTo: bar.widthAnchor, constant: -160),
            ])
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()

        let config = WKWebViewConfiguration()
        let handler = SchemeHandler()
        handler.app = self
        config.setURLSchemeHandler(handler, forURLScheme: "jsonview")
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")
        config.userContentController.add(self, name: "theme")

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 780),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.minSize = NSSize(width: 520, height: 320)
        window.contentView = webView
        window.delegate = self
        window.setFrameAutosaveName("CurlyMain")
        window.center()
        window.makeKeyAndOrderFront(nil)
        updateTitlebar(text: "Curly JSON Viewer", icon: nil)
        NSApp.activate(ignoringOtherApps: true)

        webView.load(URLRequest(url: URL(string: "jsonview://app/viewer.html")!))
    }

    // Keep the native titlebar in sync with the theme chosen in the page.
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        guard message.name == "theme", let theme = message.body as? String else { return }
        switch theme {
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil // follow system
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        currentFile = url
        if webLoaded { pushDocument() } else { pendingOpen = true }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webLoaded = true
        if pendingOpen { pendingOpen = false; pushDocument() }
    }

    func pushDocument() {
        guard let f = currentFile else { return }
        let size = (try? FileManager.default.attributesOfItem(atPath: f.path)[.size] as? Int) ?? 0
        let meta: [String: Any] = ["name": f.lastPathComponent, "size": size]
        guard let json = try? JSONSerialization.data(withJSONObject: meta),
              let jsonStr = String(data: json, encoding: .utf8) else { return }
        // Our own DocIcon, not NSWorkspace's — IconServices caches stale type icons.
        let docIcon = Bundle.main.url(forResource: "DocIcon", withExtension: "icns")
            .flatMap { NSImage(contentsOf: $0) }
        updateTitlebar(text: "\(f.lastPathComponent) — Curly JSON Viewer",
                       icon: docIcon ?? NSWorkspace.shared.icon(forFile: f.path))
        webView.evaluateJavaScript("window.__openDocument(\(jsonStr))")
    }

    @objc func openDocument(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.beginSheetModal(for: window) { resp in
            if resp == .OK, let url = panel.url {
                NSDocumentController.shared.noteNewRecentDocumentURL(url)
                self.currentFile = url
                self.pushDocument()
            }
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApp.terminate(nil)
        return true
    }

    func buildMenu() {
        let main = NSMenu()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Curly",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Curly", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit Curly", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let appItem = NSMenuItem(); appItem.submenu = appMenu
        main.addItem(appItem)

        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Open…", action: #selector(openDocument(_:)), keyEquivalent: "o")
        fileMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let fileItem = NSMenuItem(); fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let editItem = NSMenuItem(); editItem.submenu = editMenu
        main.addItem(editItem)

        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
