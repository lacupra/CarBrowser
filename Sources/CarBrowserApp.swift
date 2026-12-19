import SwiftUI
import WebKit
import AVKit

@main
struct CarBrowserApp: App {
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    var body: some Scene {
        WindowGroup { BrowserView() }
    }
}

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

        let w = WKWebView(frame: .zero, configuration: config)
        w.allowsBackForwardNavigationGestures = true
        self.web = w

        super.init()

        w.navigationDelegate = self
        go("https://m.youtube.com")
    }

    func go(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return }

        var url: URL? = nil
        if t.contains(".") && !t.contains(" ") {
            if t.hasPrefix("http") {
                url = URL(string: t)
            } else {
                url = URL(string: "https://" + t)
            }
        }
        if url == nil {
            let q = t.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? t
            url = URL(string: "https://www.google.com/search?q=" + q)
        }
        if let url = url {
            web.load(URLRequest(url: url))
        }
    }

    func refreshState() {
        canGoBack = web.canGoBack
        canGoForward = web.canGoForward
        isLoading = web.isLoading
        if let u = web.url?.absoluteString {
            address = u
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        refreshState()
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        refreshState()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        refreshState()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        refreshState()
    }
}

struct WebContainer: UIViewRepresentable {
    let web: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct BrowserView: View {
    @StateObject private var browser = Browser()
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    browser.web.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(!browser.canGoBack)

                Button {
                    browser.web.goForward()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(!browser.canGoForward)

                TextField("Cerca o inserisci un indirizzo", text: $browser.address)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .keyboardType(.webSearch)
                    .submitLabel(.go)
                    .focused($focused)
                    .onSubmit {
                        browser.go(browser.address)
                        focused = false
                    }

                Button {
                    if browser.isLoading {
                        browser.web.stopLoading()
                    } else {
                        browser.web.reload()
                    }
                } label: {
                    Image(systemName: browser.isLoading ? "xmark" : "arrow.clockwise")
                }

                AirPlayButton()
                    .frame(width: 36, height: 36)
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
}
