// CarBrowserApp.swift
// Browser con selettore AirPlay: apri YouTube (o qualsiasi sito), avvia un video,
// tocca l'icona AirPlay e scegli l'auto (solo a veicolo fermo).
// Usa questo file AL POSTO di CarVideoApp.swift (non tenerli entrambi: hanno due @main).
//
// Setup: Signing & Capabilities > Background Modes > "Audio, AirPlay, and Picture in Picture".

import SwiftUI
import WebKit
import AVKit

@main
struct CarBrowserApp: App {
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    var body: some Scene { WindowGroup { BrowserView() } }
}

// MARK: - Modello del browser

final class Browser: NSObject, ObservableObject, WKNavigationDelegate {
    let web: WKWebView
    @Published var address = ""
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false

    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        web = WKWebView(frame: .zero, configuration: config)
        web.allowsBackForwardNavigationGestures = true
        super.init()
        web.navigationDelegate = self
        open("https://m.youtube.com")
    }

    /// Accetta un URL oppure un testo da cercare su Google.
    func open(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        var url: URL?
        if t.contains("."), !t.contains(" ") {
            url = URL(string: t.hasPrefix("http") ? t : "https://" + t)
        }
        if url == nil {
            let q = t.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? t
            url = URL(string: "https://www.google.com/search?q=\(q)")
        }
        if let url { web.load(URLRequest(url: url)) }
    }

    private func sync() {
        canGoBack = web.canGoBack
        canGoForward = web.canGoForward
        isLoading = web.isLoading
        if let u = web.url?.absoluteString { address = u }
    }

    func webView(_ w: WKWebView, didStartProvisionalNavigation n: WKNavigation!) { sync() }
    func webView(_ w: WKWebView, didCommit n: WKNavigation!) { sync() }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { sync() }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { sync() }
}

struct WebContainer: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

// MARK: - UI

struct BrowserView: View {
    @StateObject private var browser = Browser()
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button { browser.web.goBack() } label: { Image(systemName: "chevron.left") }
                    .disabled(!browser.canGoBack)
                Button { browser.web.goForward() } label: { Image(systemName: "chevron.right") }
                    .disabled(!browser.canGoForward)

                TextField("Cerca o inserisci un indirizzo", text: $browser.address)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .keyboardType(.webSearch)
                    .submitLabel(.go)
                    .focused($focused)
                    .onSubmit {
                        browser.open(browser.address)
                        focused = false
                    }

                Button {
                    browser.isLoading ? browser.web.stopLoading() : browser.web.reload()
                } label: {
                    Image(systemName: browser.isLoading ? "xmark" : "arrow.clockwise")
                }

                AirPlayButton().frame(width: 36, height: 36)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            WebContainer(web: browser.web)
        }
    }
}

struct AirPlayButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let v = AVRoutePickerView()
        v.prioritizesVideoDevices = true
        v.tintColor = .label
        v.activeTintColor = .systemBlue
        return v
    }
    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
