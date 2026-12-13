import UIKit

protocol TabsViewControllerDelegate: AnyObject {
    func tabsViewController(_ controller: TabsViewController, didSelectTabAt index: Int)
    func tabsViewControllerDidRequestNewTab(_ controller: TabsViewController)
    func tabsViewController(_ controller: TabsViewController, didCloseTabAt index: Int)
}

final class TabsViewController: UITableViewController {

    weak var delegate: TabsViewControllerDelegate?
    private var tabs: [BrowserTab]
    private var activeIndex: Int

    init(tabs: [BrowserTab], activeIndex: Int) {
        self.tabs = tabs
        self.activeIndex = activeIndex
        super.init(style: .plain)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tabs (\(tabs.count))"
        view.backgroundColor = Theme.background
        tableView.tableFooterView = UIView()

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(dismissSelf)
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addTabTapped)
        )
    }

    func reloadData(tabs: [BrowserTab], activeIndex: Int) {
        self.tabs = tabs
        self.activeIndex = activeIndex
        title = "Tabs (\(tabs.count))"
        tableView.reloadData()
    }

    @objc private func dismissSelf() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func addTabTapped() {
        delegate?.tabsViewControllerDidRequestNewTab(self)
        dismiss(animated: true, completion: nil)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return tabs.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let reuseId = "TabCell"
        let cell = tableView.dequeueReusableCell(withIdentifier: reuseId)
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: reuseId)

        let tab = tabs[indexPath.row]
        cell.textLabel?.text = tab.title.isEmpty ? "Start Page" : tab.title
        cell.textLabel?.font = UIFont.systemFont(
            ofSize: 16,
            weight: indexPath.row == activeIndex ? .semibold : .regular
        )
        cell.detailTextLabel?.text = tab.urlString.isEmpty ? "Start Page" : tab.urlString
        cell.detailTextLabel?.textColor = Theme.secondaryLabel
        cell.accessoryType = (indexPath.row == activeIndex) ? .checkmark : .none
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        delegate?.tabsViewController(self, didSelectTabAt: indexPath.row)
        dismiss(animated: true, completion: nil)
    }

    override func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        guard editingStyle == .delete else { return }
        delegate?.tabsViewController(self, didCloseTabAt: indexPath.row)
    }
}
