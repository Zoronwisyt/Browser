import Foundation

enum StartPageHTML {

    static let startURLString = "about:blank"

    static let startPage = """
    <!doctype html>
    <html>
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
      <title>LiteBrowser</title>
      <style>
        body {
          font-family: -apple-system, Helvetica Neue, sans-serif;
          margin: 0; padding: 36px 20px;
          background: #f7f7f8; color: #1c1c1e;
          text-align: center;
        }
        h1 { font-size: 24px; font-weight: 600; margin-bottom: 18px; }
        form { max-width: 420px; margin: 0 auto 28px auto; display: flex; gap: 8px; }
        input[type=text] {
          flex: 1; padding: 11px 14px; font-size: 16px;
          border: 1px solid #d1d1d6; border-radius: 10px;
          background: #fff; color: #1c1c1e;
        }
        button {
          padding: 11px 16px; font-size: 15px; font-weight: 600;
          border: 0; border-radius: 10px; background: #007aff; color: #fff;
        }
        .links {
          max-width: 420px; margin: 0 auto;
          display: flex; flex-wrap: wrap; justify-content: center; gap: 10px;
        }
        a {
          display: inline-block; padding: 10px 14px; border-radius: 10px;
          background: #fff; border: 1px solid #e5e5ea;
          color: #007aff; text-decoration: none; font-size: 14px; font-weight: 500;
        }
      </style>
    </head>
    <body>
      <h1>LiteBrowser</h1>
      <form action="https://lite.duckduckgo.com/lite/" method="get">
        <input type="text" name="q" placeholder="Search DuckDuckGo Lite..." autocapitalize="off" autocomplete="off">
        <button type="submit">Go</button>
      </form>
      <div class="links">
        <a href="https://lite.duckduckgo.com/lite/">DuckDuckGo Lite</a>
        <a href="https://en.m.wikipedia.org/">Wikipedia</a>
        <a href="https://news.ycombinator.com/">Hacker News</a>
        <a href="https://github.com/">GitHub</a>
      </div>
    </body>
    </html>
    """

    static func errorPage(title: String, message: String, failedURL: String?) -> String {
        let safeTitle = escapeHTML(title)
        let safeMessage = escapeHTML(message)
        let safeURL = escapeHTML(failedURL ?? "")
        let retryLink: String
        if let url = failedURL, !url.isEmpty {
            retryLink = "<a class=\"btn\" href=\"\(escapeHTML(url))\">Retry</a>"
        } else {
            retryLink = "<button class=\"btn\" onclick=\"location.reload()\">Retry</button>"
        }

        return """
        <!doctype html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width,initial-scale=1">
          <title>\(safeTitle)</title>
          <style>
            body {
              font-family: -apple-system, Helvetica Neue, sans-serif;
              margin: 0; padding: 48px 24px;
              background: #f7f7f8; color: #1c1c1e; text-align: center;
            }
            h2 { font-size: 20px; margin-bottom: 10px; }
            p { font-size: 14px; color: #636366; word-break: break-word; max-width: 420px; margin: 0 auto 18px auto; }
            .btn {
              display: inline-block; padding: 10px 20px; border-radius: 10px;
              background: #007aff; color: #fff; text-decoration: none; border: 0; font-size: 15px;
            }
          </style>
        </head>
        <body>
          <h2>\(safeTitle)</h2>
          <p>\(safeMessage)</p>
          \(safeURL.isEmpty ? "" : "<p>\(safeURL)</p>")
          \(retryLink)
        </body>
        </html>
        """
    }

    private static func escapeHTML(_ text: String) -> String {
        return text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }
}
