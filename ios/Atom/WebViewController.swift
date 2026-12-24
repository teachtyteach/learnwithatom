import Network
import SafariServices
import UIKit
import WebKit

/// Shows learnwithatom.org full screen. Everything a student earns stays on this device, inside this app.
/// The site saves itself for offline use, so after the first launch the app works without internet.
final class WebViewController: UIViewController {
    static let home = URL(string: "https://learnwithatom.org")!
    var startPath = "/"

    private var webView: WKWebView!
    private let cover = CoverView()
    private let haptics = Haptics()
    private let network = NWPathMonitor()
    private var themeWatch: NSKeyValueObservation?
    private var loaded = false
    private var still: UIView?
    private var downloads: [ObjectIdentifier: URL] = [:]
    private var lightText = false { didSet { if oldValue != lightText { setNeedsStatusBarAppearanceUpdate() } } }

    override var preferredStatusBarStyle: UIStatusBarStyle { lightText ? .lightContent : .darkContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "Paper")
        buildWebView()
        buildCover()
        open(path: startPath)
        network.pathUpdateHandler = { [weak self] path in
            guard path.status == .satisfied else { return }
            DispatchQueue.main.async { if let self, self.cover.isShowingProblem { self.retry() } }
        }
        network.start(queue: .global(qos: .utility))
    }

    deinit { network.cancel() }

    func open(path: String) {
        guard let url = URL(string: path, relativeTo: Self.home)?.absoluteURL else { return }
        startPath = path
        if isViewLoaded { webView.load(URLRequest(url: url)) }
    }

    private func retry() {
        cover.showLoading()
        open(path: startPath)
    }

    // MARK: Setup

    private func buildWebView() {
        let config = WKWebViewConfiguration()
        config.limitsNavigationsToAppBoundDomains = true   // lets the site keep its offline copy
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()
        config.userContentController.addUserScript(WKUserScript(source: Self.bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(WeakHandler(self), name: "atomApp")

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = false   // pages never slide left or right
        webView.allowsLinkPreview = false
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never   // the site already leaves room for the notch
        // no web-page habits: no pinch zoom, no sideways drag, no scroll bars, no bounce on screens that already fit
        let scroll = webView.scrollView
        scroll.delegate = self
        scroll.pinchGestureRecognizer?.isEnabled = false
        scroll.minimumZoomScale = 1
        scroll.maximumZoomScale = 1
        scroll.bouncesZoom = false
        scroll.alwaysBounceHorizontal = false
        scroll.alwaysBounceVertical = false
        scroll.bounces = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.isDirectionalLockEnabled = true
        #if DEBUG
        webView.isInspectable = true
        #endif
        view.addSubview(webView)

        // a swipe from the left edge taps the screen's own back button
        let edge = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(edgeSwipe))
        edge.edges = .left
        webView.addGestureRecognizer(edge)
        scroll.panGestureRecognizer.require(toFail: edge)

        // the area behind the page and the clock follow the student's theme
        themeWatch = webView.observe(\.themeColor, options: [.new]) { [weak self] web, _ in
            guard let self, let color = web.themeColor else { return }
            self.view.backgroundColor = color
            self.lightText = color.isDark
        }
    }

    private func buildCover() {
        cover.frame = view.bounds
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        cover.onRetry = { [weak self] in self?.retry() }
        view.addSubview(cover)
    }

    /// Things a web page can't do by itself inside an app: buzz, print, and know it is installed.
    private static let bridge = """
    (function () {
      var send = function (m) { try { window.webkit.messageHandlers.atomApp.postMessage(m); } catch (e) {} };
      try { Object.defineProperty(navigator, 'standalone', { get: function () { return true; } }); } catch (e) {}
      try { Object.defineProperty(navigator, 'vibrate', { value: function (p) { send({ do: 'buzz', ms: [].concat(p)[0] || 0, n: [].concat(p).length }); return true; } }); } catch (e) {}
      window.print = function () { send({ do: 'print' }); };
      window.ATOM_APP = true;
      var at = function (ms, f) { setTimeout(function () { try { f(); } catch (e) {} }, ms); };
      if (location.pathname === '/math/') { at(5000, function () { S.welcomed = true; S.name = 'Maya'; S.whatsVer = WHATS_VER; save(); document.querySelectorAll('dialog[open]').forEach(function (d) { d.close(); }); goTab('play'); });
        at(17000, function () { document.querySelector('.urow').click(); }); at(29000, function () { goTab('home'); }); at(41000, function () { location.replace('/read/'); }); }
      if (location.pathname === '/') { at(3000, function () { var n = document.querySelector('.welcome input, input'); n.value = 'Maya'; n.dispatchEvent(new Event('input', { bubbles: true })); var B = Array.from(document.querySelectorAll('button')); B.find(function (b) { return b.textContent.trim() === 'Adult'; }).click(); at(400, function () { B.find(function (b) { return b.textContent.trim() === "Let's go"; }).click(); }); }); at(6000, function () { document.querySelectorAll('dialog[open]').forEach(function (d) { d.close(); }); }); at(24000, function () { location.replace('/math/'); }); }
      if (location.pathname === '/read/') at(4000, function () { document.querySelectorAll('dialog[open]').forEach(function (d) { d.close(); }); Array.from(document.querySelectorAll('button')).find(function (b) { return b.offsetParent && b.textContent.trim() === 'Rewards'; }).click(); });
    })();
    """

    // MARK: Moving around

    @objc private func edgeSwipe(_ swipe: UIScreenEdgePanGestureRecognizer) {
        guard swipe.state == .ended, swipe.translation(in: view).x > 60 || swipe.velocity(in: view).x > 500 else { return }
        webView.evaluateJavaScript("window.atomBack && window.atomBack()")
    }

    /// Home, Reading and Math are separate pages. Hold a picture of the old one until the new one is ready, so there is never a blank flash.
    private func holdPicture() {
        guard loaded, cover.isHidden, still == nil, let picture = webView.snapshotView(afterScreenUpdates: false) else { return }
        picture.frame = webView.frame
        picture.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(picture, aboveSubview: webView)
        still = picture
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self, weak picture] in
            if let self, let picture, self.still === picture { self.dropPicture() }
        }
    }

    /// Uncovers the page, unless it is already on its way to another one.
    private func showPage() {
        guard !webView.isLoading || webView.estimatedProgress > 0.8, !cover.isShowingProblem else { return }
        loaded = true
        cover.hide()
        dropPicture()
    }

    private func dropPicture() {
        guard let picture = still else { return }
        still = nil
        UIView.animate(withDuration: 0.22, delay: 0.05, options: .curveEaseOut) { picture.alpha = 0 } completion: { _ in picture.removeFromSuperview() }
    }

    // MARK: Native helpers

    private func printPage() {
        guard UIPrintInteractionController.isPrintingAvailable else { return }
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = webView.title ?? "Atom"
        info.outputType = .general
        let printer = UIPrintInteractionController.shared
        printer.printInfo = info
        printer.printFormatter = webView.viewPrintFormatter()
        if traitCollection.userInterfaceIdiom == .pad {
            printer.present(from: CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1), in: view, animated: true)
        } else {
            printer.present(animated: true)
        }
    }

    private func share(_ file: URL) {
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        topController.present(sheet, animated: true)
    }

    private func openOutside(_ url: URL) {
        if url.scheme == "https" || url.scheme == "http" {
            topController.present(SFSafariViewController(url: url), animated: true)
        } else if ["mailto", "tel", "sms"].contains(url.scheme ?? "") {
            UIApplication.shared.open(url)
        }
    }

    private var topController: UIViewController {
        var top: UIViewController = self
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        return top
    }

    private static func isOurs(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased() else { return false }
        return host == "learnwithatom.org" || host.hasSuffix(".learnwithatom.org")
    }
}

// MARK: - Messages from the page

extension WebViewController: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let action = body["do"] as? String else { return }
        switch action {
        case "buzz": haptics.play(ms: (body["ms"] as? NSNumber)?.intValue ?? 0, count: (body["n"] as? NSNumber)?.intValue ?? 1)
        case "print": printPage()
        case "ready": DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in self?.showPage() }
        default: break
        }
    }
}

/// WebKit holds on to its message handler, so hand it something that doesn't hold on to the screen.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

// MARK: - Loading

extension WebViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        if action.shouldPerformDownload { return decisionHandler(.download) }
        if ["about", "blob", "data"].contains(url.scheme ?? "") || Self.isOurs(url) {
            if action.targetFrame?.isMainFrame == true, Self.isOurs(url), url.path() != webView.url?.path() { holdPicture() }
            return decisionHandler(.allow)
        }
        if action.targetFrame?.isMainFrame == false { return decisionHandler(.allow) }
        decisionHandler(.cancel)
        openOutside(url)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(response.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        // the page says "ready" once it is drawn; this is only for when it doesn't
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.showPage() }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { failed(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { failed(error) }

    private func failed(_ error: Error) {
        let error = error as NSError
        // stopped on purpose, or turned into a download
        if error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled { return }
        if error.domain == "WebKitErrorDomain" && error.code == 102 { return }
        if let url = error.userInfo[NSURLErrorFailingURLErrorKey] as? URL, Self.isOurs(url) { startPath = url.path().isEmpty ? "/" : url.path() }
        dropPicture()
        cover.showProblem(firstTime: !loaded)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { download.delegate = self }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { download.delegate = self }
}

// MARK: - Saving files (backups, pictures)

extension WebViewController: WKDownloadDelegate {
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename name: String, completionHandler: @escaping (URL?) -> Void) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let file = folder.appendingPathComponent(name)
            downloads[ObjectIdentifier(download)] = file
            completionHandler(file)
        } catch {
            completionHandler(nil)
        }
    }

    func downloadDidFinish(_ download: WKDownload) {
        if let file = downloads.removeValue(forKey: ObjectIdentifier(download)) { share(file) }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloads.removeValue(forKey: ObjectIdentifier(download))
        let alert = UIAlertController(title: "That file didn't save", message: "Try again.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        topController.present(alert, animated: true)
    }
}

// MARK: - Never sideways, never zoomed

extension WebViewController: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scroll: UIScrollView) {
        if scroll.contentOffset.x != 0 { scroll.contentOffset.x = 0 }
    }

    func scrollViewWillBeginZooming(_ scroll: UIScrollView, with view: UIView?) { scroll.pinchGestureRecognizer?.isEnabled = false }
}

// MARK: - Pop-ups and new windows

extension WebViewController: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            if Self.isOurs(url) { webView.load(action.request) } else { openOutside(url) }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        topController.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        topController.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak alert] _ in completionHandler(alert?.textFields?.first?.text) })
        topController.present(alert, animated: true)
    }
}

private extension UIColor {
    var isDark: Bool {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.299 * r + 0.587 * g + 0.114 * b < 0.5
    }
}
