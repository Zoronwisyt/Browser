import Foundation

struct BookmarkItem {
    let title: String
    let urlString: String
}

final class BookmarkStore {

    static let shared = BookmarkStore()

    private let defaultsKey = "litebrowser.bookmarks.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func all() -> [BookmarkItem] {
        guard let raw = defaults.array(forKey: defaultsKey) as? [[String: String]] else {
            return []
        }
        return raw.compactMap { dict in
            guard let url = dict["url"], !url.isEmpty else { return nil }
            let title = dict["title"] ?? url
            return BookmarkItem(title: title, urlString: url)
        }
    }

    func contains(urlString: String) -> Bool {
        return all().contains { $0.urlString == urlString }
    }

    func add(title: String, urlString: String) {
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var items = all().filter { $0.urlString != trimmedURL }
        items.insert(
            BookmarkItem(title: cleanTitle.isEmpty ? trimmedURL : cleanTitle, urlString: trimmedURL),
            at: 0
        )
        save(items)
    }

    func remove(at index: Int) {
        var items = all()
        guard index >= 0 && index < items.count else { return }
        items.remove(at: index)
        save(items)
    }

    func remove(urlString: String) {
        let items = all().filter { $0.urlString != urlString }
        save(items)
    }

    private func save(_ items: [BookmarkItem]) {
        let serialized = items.map { ["title": $0.title, "url": $0.urlString] }
        defaults.set(serialized, forKey: defaultsKey)
    }
}
