// Headless verification harness for viewer.html
// Usage: swift harness.swift <viewer-dir> <sample.json> <out.png>
import Cocoa
import WebKit

let viewerDir = CommandLine.arguments[1]
let samplePath = CommandLine.arguments[2]
let outPng = CommandLine.arguments[3]
let wantDark = CommandLine.arguments.count > 4 && CommandLine.arguments[4] == "dark"

final class Harness: NSObject, WKNavigationDelegate {
    var webView: WKWebView!
    var window: NSWindow!

    func start() {
        let config = WKWebViewConfiguration()
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1100, height: 780), configuration: config)
        webView.navigationDelegate = self
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 780),
                          styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = webView
        window.orderBack(nil)
        let url = URL(fileURLWithPath: viewerDir + "/viewer.html")
        webView.loadFileURL(url, allowingReadAccessTo: URL(fileURLWithPath: viewerDir))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let text = try! String(contentsOfFile: samplePath, encoding: .utf8)
        let literal = String(data: try! JSONEncoder().encode(text), encoding: .utf8)!
        let js = """
        (() => {
          loadText(\(literal), 'sample_scans.json', \(text.utf8.count));
          const afterLoad = { rows: visible.length, count: totalCount, title: document.title };
          document.getElementById('findInput').value = 'TETERBORO';
          query = 'TETERBORO'; runSearch(true);
          const afterSearch = { matches: matches.length, cur: matchIdx, revealed: selected ? nodePath(selected) : null };
          document.getElementById('pathInput').value = "$.events[?(@.scanEventCode=='918')].imbTrackingCode";
          applyFilter();
          const afterFilter = { tops: topNodes.length, filtered, firstKey: topNodes[0] ? keyLabel(topNodes[0]) : null,
                                firstVal: topNodes[0] ? topNodes[0].v : null };
          document.getElementById('clearPathBtn').click();
          document.getElementById('pathInput').value = "$.events[?(@.scanEventCode=='918')]";
          applyFilter();
          const objFilter = { tops: topNodes.length, rows: visible.length };
          return JSON.stringify({ afterLoad, afterSearch, afterFilter, objFilter });
        })()
        """
        webView.evaluateJavaScript(js) { result, error in
            if let error = error { print("JS ERROR: \(error)") }
            if let r = result as? String { print("PROBES: \(r)") }
            if wantDark { self.webView.evaluateJavaScript("applyTheme('dark')") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                let cfg = WKSnapshotConfiguration()
                self.webView.takeSnapshot(with: cfg) { img, err in
                    if let img = img, let tiff = img.tiffRepresentation,
                       let rep = NSBitmapImageRep(data: tiff),
                       let png = rep.representation(using: .png, properties: [:]) {
                        try? png.write(to: URL(fileURLWithPath: outPng))
                        print("SNAPSHOT: \(outPng)")
                    } else {
                        print("SNAPSHOT FAILED: \(String(describing: err))")
                    }
                    NSApp.terminate(nil)
                }
            }
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let h = Harness()
DispatchQueue.main.async { h.start() }
app.run()
