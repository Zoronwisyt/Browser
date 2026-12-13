import UIKit

protocol BookmarksViewControllerDelegate: AnyObject {
    func bookmarksViewController(_ controller: BookmarksViewController, didSelectURL urlString: String)
}

final class BookmarksViewController: UITableViewController {

    weak var delegate: BookmarksViewControllerDelegate?
    private var items: [BookmarkItem] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Bookmarks"
        view.backgroundColor = Theme.background
        tableView.tableFooterView = UIView()
        items = BookmarkStore.shared.all()

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(dismissSelf)
        )
    }

    @objc private func dismissSelf() {
        dismiss(animated: true, completion: nil)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let reuseId = "BookmarkCell"
        let cell = tableView.dequeueReusableCell(withIdentifier: reuseId)
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: reuseId)
        let item = items[indexPath.row]
        cell.textLabel?.text = item.title
        cell.detailTextLabel?.text = item.urlString
        cell.detailTextLabel?.textColor = Theme.secondaryLabel
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let urlString = items[indexPath.row].urlString
        delegate?.bookmarksViewController(self, didSelectURL: urlString)
        dismiss(animated: true, completion: nil)
    }

    override func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        guard editingStyle == .delete else { return }
        BookmarkStore.shared.remove(at: indexPath.row)
        items = BookmarkStore.shared.all()
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }
}
