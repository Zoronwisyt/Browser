import UIKit
import WebKit

final class BrowserViewController: UIViewController {

    private static var kvoContext = 0
    // shortcut: single-tab live WebView + static tracker list for 1 GB iPad 4, reload-on-switch traded for crash-free RAM
    private static let maxLiveWebViews = 1
    private static let adBlockKey = "litebrowser.adblock.v1"
    private static let desktopUserAgent =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Safari/605.1.15"

    // shortcut: curated static host list + ES5 script/navigation blocking (iOS 10 lacks WKContentRuleList), upgrade to WKContentRuleListStore when dropping iOS 10
    private static let blockedAdDomains = [
        "doubleclick.net", "googlesyndication.com", "googleadservices.com",
        "adservice.google.com", "adnxs.com", "taboola.com", "outbrain.com",
        "popads.net", "popcash.net", "propellerads.com", "exoclick.com",
        "adsterra.com", "amazon-adsystem.com", "criteo.com",
        "scorecardresearch.com", "quantserve.com", "mgid.com",
        "revcontent.com", "pubmatic.com", "rubiconproject.com",
        "openx.net", "casalemedia.com", "moatads.com", "adsafeprotected.com",
        "media.net", "adroll.com", "hotjar.com", "mixpanel.com",
        "amplitude.com", "zedo.com", "bidswitch.net", "smartadserver.com",
        "advertising.com", "googletagmanager.com", "google-analytics.com",
        "connect.facebook.net", "clarity.ms", "fullstory.com",
        "intercom.io", "onesignal.com", "optimizely.com", "sentry.io",
        "newrelic.com", "chartbeat.com", "segment.io", "segment.com",
        "bat.bing.com"
    ]

    private static let adBlockScriptSource = """
    (function(){try{
    var s=document.createElement('style');s.type='text/css';
    s.appendChild(document.createTextNode('ins.adsbygoogle,[id^="google_ads_"],[class*="ad-banner"],[class*="ad-slot"],iframe[src*="doubleclick"],iframe[src*="googlesyndication"],iframe[src*="adnxs"],.taboola,.outbrain,[data-ad-slot],[data-google-query-id]{display:none!important;}'));
    (document.head||document.documentElement).appendChild(s);
    var rx=/(^|\\.)(doubleclick\\.net|googlesyndication\\.com|googleadservices\\.com|adservice\\.google\\.com|adnxs\\.com|taboola\\.com|outbrain\\.com|popads\\.net|popcash\\.net|propellerads\\.com|exoclick\\.com|adsterra\\.com|amazon-adsystem\\.com|criteo\\.com|scorecardresearch\\.com|quantserve\\.com|mgid\\.com|revcontent\\.com|pubmatic\\.com|rubiconproject\\.com|openx\\.net|casalemedia\\.com|moatads\\.com|adsafeprotected\\.com|media\\.net|adroll\\.com|hotjar\\.com|mixpanel\\.com|amplitude\\.com|zedo\\.com|bidswitch\\.net|smartadserver\\.com|advertising\\.com|googletagmanager\\.com|google-analytics\\.com|connect\\.facebook\\.net|clarity\\.ms|fullstory\\.com|intercom\\.io|onesignal\\.com|optimizely\\.com|sentry\\.io|newrelic\\.com|chartbeat\\.com|segment\\.io|segment\\.com|bat\\.bing\\.com)$/i;
    function blk(u){try{var a=document.createElement('a');a.href=String(u);return rx.test(a.hostname||'');}catch(e){return false;}}
    if(window.fetch){var nf=window.fetch;window.fetch=function(i,o){var u=(typeof i==='string')?i:(i&&i.url);if(u&&blk(u)){return Promise.resolve(new Response('',{status:204}));}return nf.apply(this,arguments);};}
    if(window.XMLHttpRequest){var xo=XMLHttpRequest.prototype.open;XMLHttpRequest.prototype.open=function(m,u){this._lbBlk=blk(u);return xo.apply(this,arguments);};var xs=XMLHttpRequest.prototype.send;XMLHttpRequest.prototype.send=function(){if(this._lbBlk){return;}return xs.apply(this,arguments);};}
    var wo=window.open;window.open=function(u){if(u&&blk(u)){return null;}return wo?wo.apply(this,arguments):null;};
    }catch(e){}})();
    """

    private let processPool = WKProcessPool()
    private var javaScriptEnabled = true
    private var adBlockEnabled: Bool = {
        let d = UserDefaults.standard
        return d.object(forKey: adBlockKey) == nil ? true : d.bool(forKey: adBlockKey)
    }()

    private var tabs: [BrowserTab] = [BrowserTab()]
    private var activeTabIndex: Int = 0

    private weak var observedWebView: WKWebView?
    private var isObservingWebView = false
    private weak var activeTabsController: TabsViewController?

    private var crashTimestamps: [Date] = []

    // MARK: - UI Elements

    private let topBar = UIView()
    private let topSeparator = UIView()
    private let securityIconView = UIImageView()
    private let addressField = UITextField()
    private let progressView = UIProgressView(progressViewStyle: .bar)

    private let webContainer = UIView()

    private let bottomBar = UIView()
    private let bottomSeparator = UIView()
    private let backButton = UIButton(type: .system)
    private let forwardButton = UIButton(type: .system)
    private let reloadStopButton = UIButton(type: .system)
    private let tabsButton = UIButton(type: .system)
    private let tabsCountLabel = UILabel()
    private let menuButton = UIButton(type: .system)

    private var activeTab: BrowserTab {
        if activeTabIndex < 0 || activeTabIndex >= tabs.count {
            activeTabIndex = 0
        }
        return tabs[activeTabIndex]
    }

    deinit {
        detachObservedWebView()
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        setupUI()
        activateTab(at: 0, loadStartPageIfEmpty: true)
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        URLCache.shared.removeAllCachedResponses()
        evictInactiveWebViews(keepCount: 1)
    }

    // MARK: - UI Setup

    private func setupUI() {
        topBar.backgroundColor = Theme.barBackground
        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)

        topSeparator.backgroundColor = Theme.separator
        topSeparator.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(topSeparator)

        securityIconView.contentMode = .scaleAspectFit
        securityIconView.tintColor = Theme.secondaryLabel
        securityIconView.image = Theme.icon(.globe, size: 15)
        securityIconView.translatesAutoresizingMaskIntoConstraints = false

        let leftContainer = UIView(frame: CGRect(x: 0, y: 0, width: 28, height: 28))
        securityIconView.frame = CGRect(x: 7, y: 6.5, width: 15, height: 15)
        leftContainer.addSubview(securityIconView)

        addressField.backgroundColor = Theme.inputBackground
        addressField.textColor = Theme.label
        addressField.font = UIFont.systemFont(ofSize: 15)
        addressField.placeholder = "Search or enter website"
        addressField.autocapitalizationType = .none
        addressField.autocorrectionType = .no
        addressField.keyboardType = .webSearch
        addressField.returnKeyType = .go
        addressField.clearButtonMode = .whileEditing
        addressField.layer.cornerRadius = 10
        addressField.layer.masksToBounds = true
        addressField.leftView = leftContainer
        addressField.leftViewMode = .always
        addressField.delegate = self
        addressField.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(addressField)

        progressView.trackTintColor = .clear
        progressView.progressTintColor = Theme.accent
        progressView.progress = 0
        progressView.isHidden = true
        progressView.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(progressView)

        webContainer.backgroundColor = Theme.background
        webContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webContainer)

        bottomBar.backgroundColor = Theme.barBackground
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomBar)

        bottomSeparator.backgroundColor = Theme.separator
        bottomSeparator.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(bottomSeparator)

        configureToolbarButton(backButton, icon: .back, action: #selector(goBackTapped))
        configureToolbarButton(forwardButton, icon: .forward, action: #selector(goForwardTapped))
        configureToolbarButton(reloadStopButton, icon: .reload, action: #selector(reloadOrStopTapped))
        configureToolbarButton(tabsButton, icon: .tabs, action: #selector(tabsTapped))
        configureToolbarButton(menuButton, icon: .menu, action: #selector(menuTapped))

        tabsCountLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        tabsCountLabel.textColor = Theme.accent
        tabsCountLabel.textAlignment = .center
        tabsCountLabel.isUserInteractionEnabled = false
        tabsCountLabel.translatesAutoresizingMaskIntoConstraints = false
        tabsButton.addSubview(tabsCountLabel)

        let barStack = UIStackView(arrangedSubviews: [
            backButton, forwardButton, reloadStopButton, tabsButton, menuButton
        ])
        barStack.axis = .horizontal
        barStack.distribution = .fillEqually
        barStack.alignment = .fill
        barStack.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(barStack)

        let topAnchorConstraint: NSLayoutYAxisAnchor
        let bottomAnchorConstraint: NSLayoutYAxisAnchor
        if #available(iOS 11.0, *) {
            topAnchorConstraint = view.safeAreaLayoutGuide.topAnchor
            bottomAnchorConstraint = view.safeAreaLayoutGuide.bottomAnchor
        } else {
            topAnchorConstraint = topLayoutGuide.bottomAnchor
            bottomAnchorConstraint = bottomLayoutGuide.topAnchor
        }

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.bottomAnchor.constraint(equalTo: topAnchorConstraint, constant: 52),

            addressField.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 12),
            addressField.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -12),
            addressField.bottomAnchor.constraint(equalTo: topBar.bottomAnchor, constant: -8),
            addressField.heightAnchor.constraint(equalToConstant: 36),

            topSeparator.leadingAnchor.constraint(equalTo: topBar.leadingAnchor),
            topSeparator.trailingAnchor.constraint(equalTo: topBar.trailingAnchor),
            topSeparator.bottomAnchor.constraint(equalTo: topBar.bottomAnchor),
            topSeparator.heightAnchor.constraint(equalToConstant: 0.5),

            progressView.leadingAnchor.constraint(equalTo: topBar.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: topBar.trailingAnchor),
            progressView.bottomAnchor.constraint(equalTo: topBar.bottomAnchor),
            progressView.heightAnchor.constraint(equalToConstant: 2),

            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomBar.topAnchor.constraint(equalTo: bottomAnchorConstraint, constant: -46),

            bottomSeparator.topAnchor.constraint(equalTo: bottomBar.topAnchor),
            bottomSeparator.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor),
            bottomSeparator.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor),
            bottomSeparator.heightAnchor.constraint(equalToConstant: 0.5),

            barStack.topAnchor.constraint(equalTo: bottomBar.topAnchor),
            barStack.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor),
            barStack.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor),
            barStack.bottomAnchor.constraint(equalTo: bottomAnchorConstraint),

            tabsCountLabel.centerXAnchor.constraint(equalTo: tabsButton.centerXAnchor),
            tabsCountLabel.centerYAnchor.constraint(equalTo: tabsButton.centerYAnchor, constant: 1),

            webContainer.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            webContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webContainer.bottomAnchor.constraint(equalTo: bottomBar.topAnchor)
        ])

        updateToolbarState()
    }

    private func configureToolbarButton(_ button: UIButton, icon: Theme.IconKind, action: Selector) {
        button.setImage(Theme.icon(icon, size: 20), for: .normal)
        button.tintColor = Theme.accent
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    // MARK: - WebView Lifecycle & Memory Cap

    private func makeWebView(isDesktopMode: Bool) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.processPool = processPool
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = false
        config.allowsPictureInPictureMediaPlayback = false
        config.mediaTypesRequiringUserActionForPlayback = .all

        let prefs = WKPreferences()
        prefs.javaScriptEnabled = javaScriptEnabled
        prefs.javaScriptCanOpenWindowsAutomatically = false
        config.preferences = prefs

        let ucc = WKUserContentController()
        if adBlockEnabled {
            ucc.addUserScript(WKUserScript(
                source: BrowserViewController.adBlockScriptSource,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            ))
        }
        config.userContentController = ucc

        let webView = WKWebView(frame: webContainer.bounds, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = true
        webView.backgroundColor = Theme.background
        if #available(iOS 11.0, *) {
            webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        }
        if isDesktopMode {
            webView.customUserAgent = BrowserViewController.desktopUserAgent
        }
        webView.translatesAutoresizingMaskIntoConstraints = false
        return webView
    }

    private func attachWebView(_ webView: WKWebView) {
        for subview in webContainer.subviews where subview !== webView {
            subview.removeFromSuperview()
        }
        if webView.superview !== webContainer {
            webContainer.addSubview(webView)
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: webContainer.topAnchor),
                webView.leadingAnchor.constraint(equalTo: webContainer.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: webContainer.trailingAnchor),
                webView.bottomAnchor.constraint(equalTo: webContainer.bottomAnchor)
            ])
        }

        detachObservedWebView()
        observedWebView = webView
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress), options: .new, context: &BrowserViewController.kvoContext)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.canGoBack), options: .new, context: &BrowserViewController.kvoContext)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.canGoForward), options: .new, context: &BrowserViewController.kvoContext)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.isLoading), options: .new, context: &BrowserViewController.kvoContext)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.title), options: .new, context: &BrowserViewController.kvoContext)
        webView.addObserver(self, forKeyPath: #keyPath(WKWebView.url), options: .new, context: &BrowserViewController.kvoContext)
        isObservingWebView = true
    }

    private func detachObservedWebView() {
        guard isObservingWebView, let wv = observedWebView else { return }
        wv.removeObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress), context: &BrowserViewController.kvoContext)
        wv.removeObserver(self, forKeyPath: #keyPath(WKWebView.canGoBack), context: &BrowserViewController.kvoContext)
        wv.removeObserver(self, forKeyPath: #keyPath(WKWebView.canGoForward), context: &BrowserViewController.kvoContext)
        wv.removeObserver(self, forKeyPath: #keyPath(WKWebView.isLoading), context: &BrowserViewController.kvoContext)
        wv.removeObserver(self, forKeyPath: #keyPath(WKWebView.title), context: &BrowserViewController.kvoContext)
        wv.removeObserver(self, forKeyPath: #keyPath(WKWebView.url), context: &BrowserViewController.kvoContext)
        isObservingWebView = false
        observedWebView = nil
    }

    private func evictInactiveWebViews(keepCount: Int) {
        let activeID = activeTab.id
        var liveTabs = tabs.filter { $0.webView != nil }
        guard liveTabs.count > keepCount else { return }

        liveTabs.sort { $0.lastActiveAt < $1.lastActiveAt }
        var toEvict = liveTabs.count - keepCount
        for tab in liveTabs where tab.id != activeID && toEvict > 0 {
            if let wv = tab.webView {
                wv.stopLoading()
                wv.navigationDelegate = nil
                wv.uiDelegate = nil
                wv.removeFromSuperview()
            }
            tab.webView = nil
            toEvict -= 1
        }
    }

    private func activateTab(at index: Int, loadStartPageIfEmpty: Bool) {
        guard index >= 0 && index < tabs.count else { return }
        activeTabIndex = index
        let tab = tabs[index]
        tab.lastActiveAt = Date()

        let wv: WKWebView
        if let existing = tab.webView {
            wv = existing
        } else {
            wv = makeWebView(isDesktopMode: tab.isDesktopMode)
            tab.webView = wv
            if !tab.urlString.isEmpty, let url = URL(string: tab.urlString) {
                wv.load(URLRequest(url: url))
            } else if loadStartPageIfEmpty {
                wv.loadHTMLString(StartPageHTML.startPage, baseURL: nil)
            }
        }

        attachWebView(wv)
        evictInactiveWebViews(keepCount: BrowserViewController.maxLiveWebViews)
        syncAddressBarWithActiveTab()
        updateToolbarState()
    }

    // MARK: - KVO (iOS 10-safe)

    override func observeValue(
        forKeyPath keyPath: String?,
        of object: Any?,
        change: [NSKeyValueChangeKey: Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        guard context == &BrowserViewController.kvoContext else {
            super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
            return
        }
        guard let wv = object as? WKWebView, wv === activeTab.webView else { return }

        switch keyPath {
        case #keyPath(WKWebView.estimatedProgress):
            let progress = Float(wv.estimatedProgress)
            if abs(progress - progressView.progress) >= 0.02 || progress >= 1.0 {
                progressView.progress = progress
            }
            progressView.isHidden = !wv.isLoading || progress >= 1.0

        case #keyPath(WKWebView.canGoBack), #keyPath(WKWebView.canGoForward):
            updateToolbarState()

        case #keyPath(WKWebView.isLoading):
            updateToolbarState()
            if !wv.isLoading {
                progressView.isHidden = true
            }

        case #keyPath(WKWebView.title):
            if let pageTitle = wv.title, !pageTitle.isEmpty {
                activeTab.title = pageTitle
            }

        case #keyPath(WKWebView.url):
            if let currentURL = wv.url, currentURL.absoluteString != StartPageHTML.startURLString {
                activeTab.urlString = currentURL.absoluteString
            } else if wv.url?.absoluteString == StartPageHTML.startURLString {
                activeTab.urlString = ""
            }
            if !addressField.isFirstResponder {
                syncAddressBarWithActiveTab()
            }

        default:
            break
        }
    }

    // MARK: - Navigation & Address Parsing

    private func navigate(toInput raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let targetURL: URL?
        if trimmed.contains("://") {
            targetURL = URL(string: trimmed)
        } else if !trimmed.contains(" ") && trimmed.contains(".") {
            targetURL = URL(string: "https://" + trimmed)
        } else {
            let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            targetURL = URL(string: "https://lite.duckduckgo.com/lite/?q=" + encoded)
        }

        guard let url = targetURL else { return }
        activeTab.urlString = url.absoluteString
        activeTab.webView?.load(URLRequest(url: url))
        syncAddressBarWithActiveTab()
    }

    private func syncAddressBarWithActiveTab() {
        let urlText = activeTab.urlString
        addressField.text = urlText
        if urlText.hasPrefix("https://") {
            securityIconView.image = Theme.icon(.lock, size: 15)
            securityIconView.tintColor = Theme.secureTint
        } else {
            securityIconView.image = Theme.icon(.globe, size: 15)
            securityIconView.tintColor = Theme.secondaryLabel
        }
    }

    private func updateToolbarState() {
        let wv = activeTab.webView
        backButton.isEnabled = wv?.canGoBack ?? false
        forwardButton.isEnabled = wv?.canGoForward ?? false
        let loading = wv?.isLoading ?? false
        reloadStopButton.setImage(Theme.icon(loading ? .stop : .reload, size: 20), for: .normal)
        tabsCountLabel.text = "\(tabs.count)"
    }

    // MARK: - Actions

    @objc private func goBackTapped() {
        activeTab.webView?.goBack()
    }

    @objc private func goForwardTapped() {
        activeTab.webView?.goForward()
    }

    @objc private func reloadOrStopTapped() {
        guard let wv = activeTab.webView else { return }
        if wv.isLoading {
            wv.stopLoading()
        } else if activeTab.urlString.isEmpty {
            wv.loadHTMLString(StartPageHTML.startPage, baseURL: nil)
        } else {
            wv.reload()
        }
    }

    @objc private func tabsTapped() {
        let controller = TabsViewController(tabs: tabs, activeIndex: activeTabIndex)
        controller.delegate = self
        activeTabsController = controller
        let nav = UINavigationController(rootViewController: controller)
        present(nav, animated: true, completion: nil)
    }

    @objc private func menuTapped() {
        let sheet = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)

        let currentURL = activeTab.urlString
        if !currentURL.isEmpty {
            let isSaved = BookmarkStore.shared.contains(urlString: currentURL)
            let bookmarkTitle = isSaved ? "Remove Bookmark" : "Add Bookmark"
            sheet.addAction(UIAlertAction(title: bookmarkTitle, style: .default) { [weak self] _ in
                guard let self = self else { return }
                if isSaved {
                    BookmarkStore.shared.remove(urlString: currentURL)
                } else {
                    BookmarkStore.shared.add(title: self.activeTab.title, urlString: currentURL)
                }
            })
        }

        sheet.addAction(UIAlertAction(title: "Bookmarks", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let vc = BookmarksViewController()
            vc.delegate = self
            let nav = UINavigationController(rootViewController: vc)
            self.present(nav, animated: true, completion: nil)
        })

        let desktopTitle = activeTab.isDesktopMode ? "Request Mobile Site" : "Request Desktop Site"
        sheet.addAction(UIAlertAction(title: desktopTitle, style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.activeTab.isDesktopMode.toggle()
            self.activeTab.webView?.customUserAgent =
                self.activeTab.isDesktopMode ? BrowserViewController.desktopUserAgent : nil
            if !self.activeTab.urlString.isEmpty {
                self.activeTab.webView?.reload()
            }
        })

        let adBlockTitle = adBlockEnabled ? "Ad Blocker: ON (Tap to Disable)" : "Ad Blocker: OFF (Tap to Enable)"
        sheet.addAction(UIAlertAction(title: adBlockTitle, style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.adBlockEnabled.toggle()
            UserDefaults.standard.set(self.adBlockEnabled, forKey: BrowserViewController.adBlockKey)
            for tab in self.tabs {
                guard let ucc = tab.webView?.configuration.userContentController else { continue }
                ucc.removeAllUserScripts()
                if self.adBlockEnabled {
                    ucc.addUserScript(WKUserScript(
                        source: BrowserViewController.adBlockScriptSource,
                        injectionTime: .atDocumentStart,
                        forMainFrameOnly: false
                    ))
                }
            }
            if !self.activeTab.urlString.isEmpty {
                self.activeTab.webView?.reload()
            }
        })

        let jsTitle = javaScriptEnabled ? "Disable JavaScript" : "Enable JavaScript"
        sheet.addAction(UIAlertAction(title: jsTitle, style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.javaScriptEnabled.toggle()
            for tab in self.tabs {
                tab.webView?.configuration.preferences.javaScriptEnabled = self.javaScriptEnabled
            }
            if !self.activeTab.urlString.isEmpty {
                self.activeTab.webView?.reload()
            }
        })

        if !currentURL.isEmpty, let shareURL = URL(string: currentURL) {
            sheet.addAction(UIAlertAction(title: "Share", style: .default) { [weak self] _ in
                guard let self = self else { return }
                let activity = UIActivityViewController(activityItems: [shareURL], applicationActivities: nil)
                if let popover = activity.popoverPresentationController {
                    popover.sourceView = self.menuButton
                    popover.sourceRect = self.menuButton.bounds
                }
                self.present(activity, animated: true, completion: nil)
            })
        }

        sheet.addAction(UIAlertAction(title: "Clear Cache & Cookies", style: .destructive) { [weak self] _ in
            URLCache.shared.removeAllCachedResponses()
            let types = WKWebsiteDataStore.allWebsiteDataTypes()
            WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {
                self?.activeTab.webView?.reload()
            }
        })

        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))

        if let popover = sheet.popoverPresentationController {
            popover.sourceView = menuButton
            popover.sourceRect = menuButton.bounds
        }
        present(sheet, animated: true, completion: nil)
    }

    // MARK: - Helpers

    private func isBlockedAdHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased(), !host.isEmpty else { return false }
        return BrowserViewController.blockedAdDomains.contains {
            host == $0 || host.hasSuffix("." + $0)
        }
    }

    private func showInlineError(in webView: WKWebView, title: String, message: String, failedURL: String?) {
        let html = StartPageHTML.errorPage(title: title, message: message, failedURL: failedURL)
        webView.loadHTMLString(html, baseURL: nil)
    }
}

// MARK: - UITextFieldDelegate

extension BrowserViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        navigate(toInput: textField.text ?? "")
        return true
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        DispatchQueue.main.async {
            textField.selectAll(nil)
        }
    }
}

// MARK: - WKNavigationDelegate

extension BrowserViewController: WKNavigationDelegate {

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = (url.scheme ?? "").lowercased()
        if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "file" || scheme == "data" {
            if adBlockEnabled && isBlockedAdHost(url.host) {
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
            return
        }

        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        showInlineError(
            in: webView,
            title: "Page Failed to Load",
            message: nsError.localizedDescription,
            failedURL: nsError.userInfo[NSURLErrorFailingURLStringErrorKey] as? String
        )
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        showInlineError(
            in: webView,
            title: "Cannot Open Page",
            message: nsError.localizedDescription,
            failedURL: nsError.userInfo[NSURLErrorFailingURLStringErrorKey] as? String
        )
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        let now = Date()
        crashTimestamps = crashTimestamps.filter { now.timeIntervalSince($0) < 10.0 }
        crashTimestamps.append(now)

        if crashTimestamps.count <= 2 && !activeTab.urlString.isEmpty {
            webView.reload()
        } else {
            showInlineError(
                in: webView,
                title: "Page Crashed",
                message: "Web content process ran out of memory or terminated unexpectedly.",
                failedURL: activeTab.urlString.isEmpty ? nil : activeTab.urlString
            )
        }
    }
}

// MARK: - WKUIDelegate

extension BrowserViewController: WKUIDelegate {

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            if adBlockEnabled && isBlockedAdHost(url.host) {
                return nil
            }
            webView.load(URLRequest(url: url))
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        guard presentedViewController == nil else {
            completionHandler()
            return
        }
        let alert = UIAlertController(title: frame.request.url?.host, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler()
        })
        present(alert, animated: true, completion: nil)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        guard presentedViewController == nil else {
            completionHandler(false)
            return
        }
        let alert = UIAlertController(title: frame.request.url?.host, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
            completionHandler(false)
        })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(true)
        })
        present(alert, animated: true, completion: nil)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        guard presentedViewController == nil else {
            completionHandler(nil)
            return
        }
        let alert = UIAlertController(title: frame.request.url?.host, message: prompt, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = defaultText
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
            completionHandler(nil)
        })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        present(alert, animated: true, completion: nil)
    }
}

// MARK: - TabsViewControllerDelegate

extension BrowserViewController: TabsViewControllerDelegate {

    func tabsViewController(_ controller: TabsViewController, didSelectTabAt index: Int) {
        activateTab(at: index, loadStartPageIfEmpty: true)
    }

    func tabsViewControllerDidRequestNewTab(_ controller: TabsViewController) {
        tabs.append(BrowserTab())
        activateTab(at: tabs.count - 1, loadStartPageIfEmpty: true)
    }

    func tabsViewController(_ controller: TabsViewController, didCloseTabAt index: Int) {
        guard index >= 0 && index < tabs.count else { return }
        let removed = tabs.remove(at: index)
        if let wv = removed.webView {
            wv.stopLoading()
            wv.navigationDelegate = nil
            wv.uiDelegate = nil
            wv.removeFromSuperview()
        }

        if tabs.isEmpty {
            tabs.append(BrowserTab())
            activateTab(at: 0, loadStartPageIfEmpty: true)
        } else if index == activeTabIndex {
            let nextIndex = min(index, tabs.count - 1)
            activateTab(at: nextIndex, loadStartPageIfEmpty: true)
        } else if index < activeTabIndex {
            activeTabIndex -= 1
            updateToolbarState()
        } else {
            updateToolbarState()
        }

        activeTabsController?.reloadData(tabs: tabs, activeIndex: activeTabIndex)
    }
}

// MARK: - BookmarksViewControllerDelegate

extension BrowserViewController: BookmarksViewControllerDelegate {

    func bookmarksViewController(_ controller: BookmarksViewController, didSelectURL urlString: String) {
        navigate(toInput: urlString)
    }
}
