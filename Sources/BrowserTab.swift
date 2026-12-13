import Foundation
import WebKit

final class BrowserTab {

    let id: UUID
    var title: String
    var urlString: String
    var webView: WKWebView?
    var lastActiveAt: Date
    var isDesktopMode: Bool

    init(
        id: UUID = UUID(),
        title: String = "Start Page",
        urlString: String = "",
        webView: WKWebView? = nil,
        isDesktopMode: Bool = false
    ) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.webView = webView
        self.lastActiveAt = Date()
        self.isDesktopMode = isDesktopMode
    }
}
