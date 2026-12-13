#import "BrowserViewController.h"
#import "BookmarkStore.h"
#import "Theme.h"
#import <WebKit/WebKit.h>

static void *const kLiteWebViewKVOContext = (void *)&kLiteWebViewKVOContext;
// shortcut: single-tab live WebView + static tracker list for 1 GB iPad 4, reload-on-switch traded for crash-free RAM
static const NSInteger kLiteMaxLiveWebViews = 1;
static NSString *const kLiteAdBlockKey = @"litebrowser.adblock.v1";
static NSString *const kLiteDesktopUserAgent =
    @"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Safari/605.1.15";

// shortcut: curated static host list + ES5 script/navigation blocking (iOS 10 lacks WKContentRuleList), upgrade to WKContentRuleListStore when dropping iOS 10
static BOOL LiteIsBlockedAdHost(NSString *host) {
    if (host.length == 0) return NO;
    NSString *lower = host.lowercaseString;
    static NSArray<NSString *> *blockedDomains = nil;
    if (!blockedDomains) {
        blockedDomains = @[
            @"doubleclick.net", @"googlesyndication.com", @"googleadservices.com",
            @"adservice.google.com", @"adnxs.com", @"taboola.com", @"outbrain.com",
            @"popads.net", @"popcash.net", @"propellerads.com", @"exoclick.com",
            @"adsterra.com", @"amazon-adsystem.com", @"criteo.com",
            @"scorecardresearch.com", @"quantserve.com", @"mgid.com",
            @"revcontent.com", @"pubmatic.com", @"rubiconproject.com",
            @"openx.net", @"casalemedia.com", @"moatads.com", @"adsafeprotected.com",
            @"media.net", @"adroll.com", @"hotjar.com", @"mixpanel.com",
            @"amplitude.com", @"zedo.com", @"bidswitch.net", @"smartadserver.com",
            @"advertising.com", @"googletagmanager.com", @"google-analytics.com",
            @"connect.facebook.net", @"clarity.ms", @"fullstory.com",
            @"intercom.io", @"onesignal.com", @"optimizely.com", @"sentry.io",
            @"newrelic.com", @"chartbeat.com", @"segment.io", @"segment.com",
            @"bat.bing.com"
        ];
    }
    for (NSString *domain in blockedDomains) {
        if ([lower isEqualToString:domain] ||
            [lower hasSuffix:[@"." stringByAppendingString:domain]]) {
            return YES;
        }
    }
    return NO;
}

static NSString *LiteAdBlockUserScriptSource(void) {
    return @"(function(){try{"
        "var s=document.createElement('style');"
        "s.type='text/css';"
        "s.appendChild(document.createTextNode("
        "'ins.adsbygoogle,[id^=\"google_ads_\"],[class*=\"ad-banner\"],[class*=\"ad-slot\"],"
        "iframe[src*=\"doubleclick\"],iframe[src*=\"googlesyndication\"],iframe[src*=\"adnxs\"],"
        ".taboola,.outbrain,[data-ad-slot],[data-google-query-id]{display:none!important;}'"
        "));"
        "(document.head||document.documentElement).appendChild(s);"
        "var rx=/(^|\\.)(doubleclick\\.net|googlesyndication\\.com|googleadservices\\.com|adservice\\.google\\.com|adnxs\\.com|taboola\\.com|outbrain\\.com|popads\\.net|popcash\\.net|propellerads\\.com|exoclick\\.com|adsterra\\.com|amazon-adsystem\\.com|criteo\\.com|scorecardresearch\\.com|quantserve\\.com|mgid\\.com|revcontent\\.com|pubmatic\\.com|rubiconproject\\.com|openx\\.net|casalemedia\\.com|moatads\\.com|adsafeprotected\\.com|media\\.net|adroll\\.com|hotjar\\.com|mixpanel\\.com|amplitude\\.com|zedo\\.com|bidswitch\\.net|smartadserver\\.com|advertising\\.com|googletagmanager\\.com|google-analytics\\.com|connect\\.facebook\\.net|clarity\\.ms|fullstory\\.com|intercom\\.io|onesignal\\.com|optimizely\\.com|sentry\\.io|newrelic\\.com|chartbeat\\.com|segment\\.io|segment\\.com|bat\\.bing\\.com)$/i;"
        "function blk(u){try{var a=document.createElement('a');a.href=String(u);return rx.test(a.hostname||'');}catch(e){return false;}}"
        "if(window.fetch){var nf=window.fetch;window.fetch=function(i,o){var u=(typeof i==='string')?i:(i&&i.url);if(u&&blk(u)){return Promise.resolve(new Response('',{status:204}));}return nf.apply(this,arguments);};}"
        "if(window.XMLHttpRequest){var xo=XMLHttpRequest.prototype.open;XMLHttpRequest.prototype.open=function(m,u){this._lbBlk=blk(u);return xo.apply(this,arguments);};var xs=XMLHttpRequest.prototype.send;XMLHttpRequest.prototype.send=function(){if(this._lbBlk){return;}return xs.apply(this,arguments);};}"
        "var wo=window.open;window.open=function(u){if(u&&blk(u)){return null;}return wo?wo.apply(this,arguments):null;};"
        "}catch(e){}})();";
}

static NSString *LiteEscapeHTML(NSString *text) {
    if (!text) return @"";
    NSString *s = [text stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"];
    s = [s stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"];
    s = [s stringByReplacingOccurrencesOfString:@">" withString:@"&gt;"];
    s = [s stringByReplacingOccurrencesOfString:@"\"" withString:@"&quot;"];
    s = [s stringByReplacingOccurrencesOfString:@"'" withString:@"&#39;"];
    return s;
}

static NSString *LiteStartPageHTML(void) {
    return @"<!doctype html><html><head><meta charset=\"utf-8\">"
           "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1,maximum-scale=1\">"
           "<title>LiteBrowser</title><style>"
           "body{font-family:-apple-system,Helvetica Neue,sans-serif;margin:0;padding:36px 20px;"
           "background:#f7f7f8;color:#1c1c1e;text-align:center;}"
           "h1{font-size:24px;font-weight:600;margin-bottom:18px;}"
           "form{max-width:420px;margin:0 auto 28px auto;display:-webkit-flex;display:flex;}"
           "input[type=text]{-webkit-flex:1;flex:1;padding:11px 14px;font-size:16px;border:1px solid #d1d1d6;"
           "border-radius:10px;background:#fff;color:#1c1c1e;margin-right:8px;}"
           "button{padding:11px 16px;font-size:15px;font-weight:600;border:0;border-radius:10px;"
           "background:#007aff;color:#fff;}"
           ".links{max-width:420px;margin:0 auto;}"
           "a{display:inline-block;margin:5px;padding:10px 14px;border-radius:10px;background:#fff;"
           "border:1px solid #e5e5ea;color:#007aff;text-decoration:none;font-size:14px;font-weight:500;}"
           "</style></head><body><h1>LiteBrowser</h1>"
           "<form action=\"https://lite.duckduckgo.com/lite/\" method=\"get\">"
           "<input type=\"text\" name=\"q\" placeholder=\"Search DuckDuckGo Lite...\" autocapitalize=\"off\" autocomplete=\"off\">"
           "<button type=\"submit\">Go</button></form>"
           "<div class=\"links\">"
           "<a href=\"https://lite.duckduckgo.com/lite/\">DuckDuckGo Lite</a>"
           "<a href=\"https://en.m.wikipedia.org/\">Wikipedia</a>"
           "<a href=\"https://news.ycombinator.com/\">Hacker News</a>"
           "<a href=\"https://github.com/\">GitHub</a>"
           "</div></body></html>";
}

static NSString *LiteErrorPageHTML(NSString *title, NSString *message, NSString *failedURL) {
    NSString *safeTitle = LiteEscapeHTML(title);
    NSString *safeMessage = LiteEscapeHTML(message);
    NSString *safeURL = LiteEscapeHTML(failedURL);
    NSString *urlPara = safeURL.length > 0 ? [NSString stringWithFormat:@"<p>%@</p>", safeURL] : @"";
    NSString *retryHTML = safeURL.length > 0
        ? [NSString stringWithFormat:@"<a class=\"btn\" href=\"%@\">Retry</a>", safeURL]
        : @"<button class=\"btn\" onclick=\"location.reload()\">Retry</button>";

    return [NSString stringWithFormat:
        @"<!doctype html><html><head><meta charset=\"utf-8\">"
        "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
        "<title>%@</title><style>"
        "body{font-family:-apple-system,Helvetica Neue,sans-serif;margin:0;padding:48px 24px;"
        "background:#f7f7f8;color:#1c1c1e;text-align:center;}"
        "h2{font-size:20px;margin-bottom:10px;}"
        "p{font-size:14px;color:#636366;word-break:break-word;max-width:420px;margin:0 auto 18px auto;}"
        ".btn{display:inline-block;padding:10px 20px;border-radius:10px;background:#007aff;color:#fff;"
        "text-decoration:none;border:0;font-size:15px;}"
        "</style></head><body><h2>%@</h2><p>%@</p>%@%@</body></html>",
        safeTitle, safeTitle, safeMessage, urlPara, retryHTML];
}

// MARK: - Tab Model

@interface LiteBrowserTab : NSObject
@property (nonatomic, copy) NSString *tabID;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, strong, nullable) WKWebView *webView;
@property (nonatomic, strong) NSDate *lastActiveAt;
@property (nonatomic, assign) BOOL desktopMode;
@end

@implementation LiteBrowserTab
- (instancetype)init {
    self = [super init];
    if (self) {
        _tabID = [NSUUID UUID].UUIDString;
        _title = @"Start Page";
        _urlString = @"";
        _lastActiveAt = [NSDate date];
    }
    return self;
}
@end

// MARK: - Tabs Modal

@class LiteTabsViewController;
@protocol LiteTabsViewControllerDelegate <NSObject>
- (void)tabsController:(LiteTabsViewController *)controller didSelectTabAtIndex:(NSUInteger)index;
- (void)tabsControllerDidRequestNewTab:(LiteTabsViewController *)controller;
- (void)tabsController:(LiteTabsViewController *)controller didCloseTabAtIndex:(NSUInteger)index;
@end

@interface LiteTabsViewController : UITableViewController
@property (nonatomic, weak) id<LiteTabsViewControllerDelegate> delegate;
- (instancetype)initWithTabs:(NSArray<LiteBrowserTab *> *)tabs activeIndex:(NSUInteger)activeIndex;
- (void)reloadWithTabs:(NSArray<LiteBrowserTab *> *)tabs activeIndex:(NSUInteger)activeIndex;
@end

@interface LiteTabsViewController ()
@property (nonatomic, copy) NSArray<LiteBrowserTab *> *tabs;
@property (nonatomic, assign) NSUInteger activeIndex;
@end

@implementation LiteTabsViewController

- (instancetype)initWithTabs:(NSArray<LiteBrowserTab *> *)tabs activeIndex:(NSUInteger)activeIndex {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _tabs = [tabs copy];
        _activeIndex = activeIndex;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [NSString stringWithFormat:@"Tabs (%lu)", (unsigned long)self.tabs.count];
    self.view.backgroundColor = [LiteTheme backgroundColor];
    self.tableView.tableFooterView = [[UIView alloc] init];

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                             target:self
                             action:@selector(dismissSelf)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
                             target:self
                             action:@selector(addTabTapped)];
}

- (void)reloadWithTabs:(NSArray<LiteBrowserTab *> *)tabs activeIndex:(NSUInteger)activeIndex {
    self.tabs = [tabs copy];
    self.activeIndex = activeIndex;
    self.title = [NSString stringWithFormat:@"Tabs (%lu)", (unsigned long)self.tabs.count];
    [self.tableView reloadData];
}

- (void)dismissSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)addTabTapped {
    [self.delegate tabsControllerDidRequestNewTab:self];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.tabs.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *reuseID = @"TabCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseID];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseID];
    }
    LiteBrowserTab *tab = self.tabs[(NSUInteger)indexPath.row];
    BOOL isActive = ((NSUInteger)indexPath.row == self.activeIndex);
    cell.textLabel.text = tab.title.length > 0 ? tab.title : @"Start Page";
    cell.textLabel.font = [UIFont systemFontOfSize:16 weight:isActive ? UIFontWeightSemibold : UIFontWeightRegular];
    cell.detailTextLabel.text = tab.urlString.length > 0 ? tab.urlString : @"Start Page";
    cell.detailTextLabel.textColor = [LiteTheme secondaryLabelColor];
    cell.accessoryType = isActive ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [self.delegate tabsController:self didSelectTabAtIndex:(NSUInteger)indexPath.row];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)tableView:(UITableView *)tableView
    commitEditingStyle:(UITableViewCellEditingStyle)editingStyle
     forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        [self.delegate tabsController:self didCloseTabAtIndex:(NSUInteger)indexPath.row];
    }
}

@end

// MARK: - Bookmarks Modal

@class LiteBookmarksViewController;
@protocol LiteBookmarksViewControllerDelegate <NSObject>
- (void)bookmarksController:(LiteBookmarksViewController *)controller didSelectURL:(NSString *)urlString;
@end

@interface LiteBookmarksViewController : UITableViewController
@property (nonatomic, weak) id<LiteBookmarksViewControllerDelegate> delegate;
@end

@interface LiteBookmarksViewController ()
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, NSString *> *> *items;
@end

@implementation LiteBookmarksViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Bookmarks";
    self.view.backgroundColor = [LiteTheme backgroundColor];
    self.tableView.tableFooterView = [[UIView alloc] init];
    self.items = [[LiteBookmarkStore sharedStore] allBookmarks];

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                             target:self
                             action:@selector(dismissSelf)];
}

- (void)dismissSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *reuseID = @"BookmarkCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseID];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseID];
    }
    NSDictionary *item = self.items[(NSUInteger)indexPath.row];
    cell.textLabel.text = item[@"title"];
    cell.detailTextLabel.text = item[@"url"];
    cell.detailTextLabel.textColor = [LiteTheme secondaryLabelColor];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *urlString = self.items[(NSUInteger)indexPath.row][@"url"];
    [self.delegate bookmarksController:self didSelectURL:urlString];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)tableView:(UITableView *)tableView
    commitEditingStyle:(UITableViewCellEditingStyle)editingStyle
     forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        [[LiteBookmarkStore sharedStore] removeAtIndex:(NSUInteger)indexPath.row];
        self.items = [[LiteBookmarkStore sharedStore] allBookmarks];
        [tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
    }
}

@end

// MARK: - BrowserViewController

@interface LiteBrowserViewController () <
    UITextFieldDelegate,
    WKNavigationDelegate,
    WKUIDelegate,
    LiteTabsViewControllerDelegate,
    LiteBookmarksViewControllerDelegate
>

@property (nonatomic, strong) WKProcessPool *processPool;
@property (nonatomic, assign) BOOL javaScriptEnabled;
@property (nonatomic, assign) BOOL adBlockEnabled;

@property (nonatomic, strong) NSMutableArray<LiteBrowserTab *> *tabs;
@property (nonatomic, assign) NSUInteger activeTabIndex;

@property (nonatomic, weak) WKWebView *observedWebView;
@property (nonatomic, assign) BOOL isObservingWebView;
@property (nonatomic, weak) LiteTabsViewController *activeTabsController;
@property (nonatomic, strong) NSMutableArray<NSDate *> *crashTimestamps;

@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UIView *topSeparator;
@property (nonatomic, strong) UIImageView *securityIconView;
@property (nonatomic, strong) UITextField *addressField;
@property (nonatomic, strong) UIProgressView *progressView;

@property (nonatomic, strong) UIView *webContainer;

@property (nonatomic, strong) UIView *bottomBar;
@property (nonatomic, strong) UIView *bottomSeparator;
@property (nonatomic, strong) UIButton *backButton;
@property (nonatomic, strong) UIButton *forwardButton;
@property (nonatomic, strong) UIButton *reloadStopButton;
@property (nonatomic, strong) UIButton *tabsButton;
@property (nonatomic, strong) UILabel *tabsCountLabel;
@property (nonatomic, strong) UIButton *menuButton;

@end

@implementation LiteBrowserViewController

- (void)dealloc {
    [self detachObservedWebView];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [LiteTheme backgroundColor];

    _processPool = [[WKProcessPool alloc] init];
    _javaScriptEnabled = YES;
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    _adBlockEnabled = ([defaults objectForKey:kLiteAdBlockKey] == nil) ? YES : [defaults boolForKey:kLiteAdBlockKey];
    _tabs = [NSMutableArray arrayWithObject:[[LiteBrowserTab alloc] init]];
    _activeTabIndex = 0;
    _crashTimestamps = [NSMutableArray array];

    [self setupUI];
    [self activateTabAtIndex:0 loadStartPageIfEmpty:YES];
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
    [self evictInactiveWebViewsKeepCount:1];
}

- (LiteBrowserTab *)activeTab {
    if (self.activeTabIndex >= self.tabs.count) {
        self.activeTabIndex = 0;
    }
    return self.tabs[self.activeTabIndex];
}

// MARK: - UI Setup

- (void)setupUI {
    self.topBar = [[UIView alloc] init];
    self.topBar.backgroundColor = [LiteTheme barBackgroundColor];
    self.topBar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.topBar];

    self.topSeparator = [[UIView alloc] init];
    self.topSeparator.backgroundColor = [LiteTheme separatorColor];
    self.topSeparator.translatesAutoresizingMaskIntoConstraints = NO;
    [self.topBar addSubview:self.topSeparator];

    self.securityIconView = [[UIImageView alloc] initWithFrame:CGRectMake(7, 6.5, 15, 15)];
    self.securityIconView.contentMode = UIViewContentModeScaleAspectFit;
    self.securityIconView.tintColor = [LiteTheme secondaryLabelColor];
    self.securityIconView.image = [LiteTheme icon:LiteIconGlobe size:15];

    UIView *leftContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28, 28)];
    [leftContainer addSubview:self.securityIconView];

    self.addressField = [[UITextField alloc] init];
    self.addressField.backgroundColor = [LiteTheme inputBackgroundColor];
    self.addressField.textColor = [LiteTheme labelColor];
    self.addressField.font = [UIFont systemFontOfSize:15];
    self.addressField.placeholder = @"Search or enter website";
    self.addressField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.addressField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.addressField.keyboardType = UIKeyboardTypeWebSearch;
    self.addressField.returnKeyType = UIReturnKeyGo;
    self.addressField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.addressField.layer.cornerRadius = 10;
    self.addressField.layer.masksToBounds = YES;
    self.addressField.leftView = leftContainer;
    self.addressField.leftViewMode = UITextFieldViewModeAlways;
    self.addressField.delegate = self;
    self.addressField.translatesAutoresizingMaskIntoConstraints = NO;
    [self.topBar addSubview:self.addressField];

    self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    self.progressView.trackTintColor = [UIColor clearColor];
    self.progressView.progressTintColor = [LiteTheme accentColor];
    self.progressView.progress = 0;
    self.progressView.hidden = YES;
    self.progressView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.topBar addSubview:self.progressView];

    self.webContainer = [[UIView alloc] init];
    self.webContainer.backgroundColor = [LiteTheme backgroundColor];
    self.webContainer.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.webContainer];

    self.bottomBar = [[UIView alloc] init];
    self.bottomBar.backgroundColor = [LiteTheme barBackgroundColor];
    self.bottomBar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.bottomBar];

    self.bottomSeparator = [[UIView alloc] init];
    self.bottomSeparator.backgroundColor = [LiteTheme separatorColor];
    self.bottomSeparator.translatesAutoresizingMaskIntoConstraints = NO;
    [self.bottomBar addSubview:self.bottomSeparator];

    self.backButton = [self makeToolbarButton:LiteIconBack action:@selector(goBackTapped)];
    self.forwardButton = [self makeToolbarButton:LiteIconForward action:@selector(goForwardTapped)];
    self.reloadStopButton = [self makeToolbarButton:LiteIconReload action:@selector(reloadOrStopTapped)];
    self.tabsButton = [self makeToolbarButton:LiteIconTabs action:@selector(tabsTapped)];
    self.menuButton = [self makeToolbarButton:LiteIconMenu action:@selector(menuTapped)];

    self.tabsCountLabel = [[UILabel alloc] init];
    self.tabsCountLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    self.tabsCountLabel.textColor = [LiteTheme accentColor];
    self.tabsCountLabel.textAlignment = NSTextAlignmentCenter;
    self.tabsCountLabel.userInteractionEnabled = NO;
    self.tabsCountLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.tabsButton addSubview:self.tabsCountLabel];

    UIStackView *barStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        self.backButton, self.forwardButton, self.reloadStopButton, self.tabsButton, self.menuButton
    ]];
    barStack.axis = UILayoutConstraintAxisHorizontal;
    barStack.distribution = UIStackViewDistributionFillEqually;
    barStack.alignment = UIStackViewAlignmentFill;
    barStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.bottomBar addSubview:barStack];

    [NSLayoutConstraint activateConstraints:@[
        [self.topBar.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.topBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.topBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.topBar.bottomAnchor constraintEqualToAnchor:self.topLayoutGuide.bottomAnchor constant:52],

        [self.addressField.leadingAnchor constraintEqualToAnchor:self.topBar.leadingAnchor constant:12],
        [self.addressField.trailingAnchor constraintEqualToAnchor:self.topBar.trailingAnchor constant:-12],
        [self.addressField.bottomAnchor constraintEqualToAnchor:self.topBar.bottomAnchor constant:-8],
        [self.addressField.heightAnchor constraintEqualToConstant:36],

        [self.topSeparator.leadingAnchor constraintEqualToAnchor:self.topBar.leadingAnchor],
        [self.topSeparator.trailingAnchor constraintEqualToAnchor:self.topBar.trailingAnchor],
        [self.topSeparator.bottomAnchor constraintEqualToAnchor:self.topBar.bottomAnchor],
        [self.topSeparator.heightAnchor constraintEqualToConstant:0.5],

        [self.progressView.leadingAnchor constraintEqualToAnchor:self.topBar.leadingAnchor],
        [self.progressView.trailingAnchor constraintEqualToAnchor:self.topBar.trailingAnchor],
        [self.progressView.bottomAnchor constraintEqualToAnchor:self.topBar.bottomAnchor],
        [self.progressView.heightAnchor constraintEqualToConstant:2],

        [self.bottomBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.bottomBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.bottomBar.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [self.bottomBar.topAnchor constraintEqualToAnchor:self.bottomLayoutGuide.topAnchor constant:-46],

        [self.bottomSeparator.topAnchor constraintEqualToAnchor:self.bottomBar.topAnchor],
        [self.bottomSeparator.leadingAnchor constraintEqualToAnchor:self.bottomBar.leadingAnchor],
        [self.bottomSeparator.trailingAnchor constraintEqualToAnchor:self.bottomBar.trailingAnchor],
        [self.bottomSeparator.heightAnchor constraintEqualToConstant:0.5],

        [barStack.topAnchor constraintEqualToAnchor:self.bottomBar.topAnchor],
        [barStack.leadingAnchor constraintEqualToAnchor:self.bottomBar.leadingAnchor],
        [barStack.trailingAnchor constraintEqualToAnchor:self.bottomBar.trailingAnchor],
        [barStack.bottomAnchor constraintEqualToAnchor:self.bottomLayoutGuide.topAnchor],

        [self.tabsCountLabel.centerXAnchor constraintEqualToAnchor:self.tabsButton.centerXAnchor],
        [self.tabsCountLabel.centerYAnchor constraintEqualToAnchor:self.tabsButton.centerYAnchor constant:1],

        [self.webContainer.topAnchor constraintEqualToAnchor:self.topBar.bottomAnchor],
        [self.webContainer.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.webContainer.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.webContainer.bottomAnchor constraintEqualToAnchor:self.bottomBar.topAnchor]
    ]];

    [self updateToolbarState];
}

- (UIButton *)makeToolbarButton:(LiteIconKind)icon action:(SEL)action {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    [btn setImage:[LiteTheme icon:icon size:20] forState:UIControlStateNormal];
    btn.tintColor = [LiteTheme accentColor];
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

// MARK: - WebView Lifecycle & Memory Cap

- (WKWebView *)makeWebViewWithDesktopMode:(BOOL)desktopMode {
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    config.processPool = self.processPool;
    config.allowsInlineMediaPlayback = YES;
    config.allowsAirPlayForMediaPlayback = NO;
    config.allowsPictureInPictureMediaPlayback = NO;
    config.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeAll;

    WKPreferences *prefs = [[WKPreferences alloc] init];
    prefs.javaScriptEnabled = self.javaScriptEnabled;
    prefs.javaScriptCanOpenWindowsAutomatically = NO;
    config.preferences = prefs;

    WKUserContentController *ucc = [[WKUserContentController alloc] init];
    if (self.adBlockEnabled) {
        WKUserScript *script = [[WKUserScript alloc] initWithSource:LiteAdBlockUserScriptSource()
                                                      injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                   forMainFrameOnly:NO];
        [ucc addUserScript:script];
    }
    config.userContentController = ucc;

    WKWebView *wv = [[WKWebView alloc] initWithFrame:self.webContainer.bounds configuration:config];
    wv.navigationDelegate = self;
    wv.UIDelegate = self;
    wv.allowsBackForwardNavigationGestures = YES;
    wv.opaque = YES;
    wv.backgroundColor = [LiteTheme backgroundColor];
    if (desktopMode) {
        wv.customUserAgent = kLiteDesktopUserAgent;
    }
    wv.translatesAutoresizingMaskIntoConstraints = NO;
    return wv;
}

- (void)attachWebView:(WKWebView *)webView {
    for (UIView *subview in [self.webContainer.subviews copy]) {
        if (subview != webView) {
            [subview removeFromSuperview];
        }
    }
    if (webView.superview != self.webContainer) {
        [self.webContainer addSubview:webView];
        [NSLayoutConstraint activateConstraints:@[
            [webView.topAnchor constraintEqualToAnchor:self.webContainer.topAnchor],
            [webView.leadingAnchor constraintEqualToAnchor:self.webContainer.leadingAnchor],
            [webView.trailingAnchor constraintEqualToAnchor:self.webContainer.trailingAnchor],
            [webView.bottomAnchor constraintEqualToAnchor:self.webContainer.bottomAnchor]
        ]];
    }

    [self detachObservedWebView];
    self.observedWebView = webView;
    [webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:kLiteWebViewKVOContext];
    [webView addObserver:self forKeyPath:@"canGoBack" options:NSKeyValueObservingOptionNew context:kLiteWebViewKVOContext];
    [webView addObserver:self forKeyPath:@"canGoForward" options:NSKeyValueObservingOptionNew context:kLiteWebViewKVOContext];
    [webView addObserver:self forKeyPath:@"loading" options:NSKeyValueObservingOptionNew context:kLiteWebViewKVOContext];
    [webView addObserver:self forKeyPath:@"title" options:NSKeyValueObservingOptionNew context:kLiteWebViewKVOContext];
    [webView addObserver:self forKeyPath:@"URL" options:NSKeyValueObservingOptionNew context:kLiteWebViewKVOContext];
    self.isObservingWebView = YES;
}

- (void)detachObservedWebView {
    if (!self.isObservingWebView || !self.observedWebView) {
        return;
    }
    WKWebView *wv = self.observedWebView;
    [wv removeObserver:self forKeyPath:@"estimatedProgress" context:kLiteWebViewKVOContext];
    [wv removeObserver:self forKeyPath:@"canGoBack" context:kLiteWebViewKVOContext];
    [wv removeObserver:self forKeyPath:@"canGoForward" context:kLiteWebViewKVOContext];
    [wv removeObserver:self forKeyPath:@"loading" context:kLiteWebViewKVOContext];
    [wv removeObserver:self forKeyPath:@"title" context:kLiteWebViewKVOContext];
    [wv removeObserver:self forKeyPath:@"URL" context:kLiteWebViewKVOContext];
    self.isObservingWebView = NO;
    self.observedWebView = nil;
}

- (void)evictInactiveWebViewsKeepCount:(NSInteger)keepCount {
    NSString *activeID = [self activeTab].tabID;
    NSMutableArray<LiteBrowserTab *> *liveTabs = [NSMutableArray array];
    for (LiteBrowserTab *tab in self.tabs) {
        if (tab.webView != nil) {
            [liveTabs addObject:tab];
        }
    }
    if ((NSInteger)liveTabs.count <= keepCount) {
        return;
    }
    [liveTabs sortUsingComparator:^NSComparisonResult(LiteBrowserTab *a, LiteBrowserTab *b) {
        return [a.lastActiveAt compare:b.lastActiveAt];
    }];
    NSInteger toEvict = (NSInteger)liveTabs.count - keepCount;
    for (LiteBrowserTab *tab in liveTabs) {
        if (toEvict <= 0) break;
        if (![tab.tabID isEqualToString:activeID]) {
            [tab.webView stopLoading];
            tab.webView.navigationDelegate = nil;
            tab.webView.UIDelegate = nil;
            [tab.webView removeFromSuperview];
            tab.webView = nil;
            toEvict--;
        }
    }
}

- (void)activateTabAtIndex:(NSUInteger)index loadStartPageIfEmpty:(BOOL)loadStartPage {
    if (index >= self.tabs.count) return;
    self.activeTabIndex = index;
    LiteBrowserTab *tab = self.tabs[index];
    tab.lastActiveAt = [NSDate date];

    WKWebView *wv = tab.webView;
    if (!wv) {
        wv = [self makeWebViewWithDesktopMode:tab.desktopMode];
        tab.webView = wv;
        if (tab.urlString.length > 0) {
            NSURL *url = [NSURL URLWithString:tab.urlString];
            if (url) {
                [wv loadRequest:[NSURLRequest requestWithURL:url]];
            }
        } else if (loadStartPage) {
            [wv loadHTMLString:LiteStartPageHTML() baseURL:nil];
        }
    }

    [self attachWebView:wv];
    [self evictInactiveWebViewsKeepCount:kLiteMaxLiveWebViews];
    [self syncAddressBarWithActiveTab];
    [self updateToolbarState];
}

// MARK: - KVO

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context {
    if (context != kLiteWebViewKVOContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }
    WKWebView *wv = (WKWebView *)object;
    if (wv != [self activeTab].webView) {
        return;
    }

    if ([keyPath isEqualToString:@"estimatedProgress"]) {
        float progress = (float)wv.estimatedProgress;
        if (fabsf(progress - self.progressView.progress) >= 0.02f || progress >= 1.0f) {
            self.progressView.progress = progress;
        }
        self.progressView.hidden = (!wv.loading || progress >= 1.0f);
    } else if ([keyPath isEqualToString:@"canGoBack"] || [keyPath isEqualToString:@"canGoForward"]) {
        [self updateToolbarState];
    } else if ([keyPath isEqualToString:@"loading"]) {
        [self updateToolbarState];
        if (!wv.loading) {
            self.progressView.hidden = YES;
        }
    } else if ([keyPath isEqualToString:@"title"]) {
        if (wv.title.length > 0) {
            [self activeTab].title = wv.title;
        }
    } else if ([keyPath isEqualToString:@"URL"]) {
        NSString *abs = wv.URL.absoluteString ?: @"";
        if (abs.length > 0 && ![abs isEqualToString:@"about:blank"]) {
            [self activeTab].urlString = abs;
        } else if ([abs isEqualToString:@"about:blank"]) {
            [self activeTab].urlString = @"";
        }
        if (!self.addressField.isFirstResponder) {
            [self syncAddressBarWithActiveTab];
        }
    }
}

// MARK: - Navigation

- (void)navigateToInput:(NSString *)raw {
    NSString *trimmed = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return;

    NSURL *targetURL = nil;
    if ([trimmed rangeOfString:@"://"].location != NSNotFound) {
        targetURL = [NSURL URLWithString:trimmed];
    } else if ([trimmed rangeOfString:@" "].location == NSNotFound &&
               [trimmed rangeOfString:@"."].location != NSNotFound) {
        targetURL = [NSURL URLWithString:[@"https://" stringByAppendingString:trimmed]];
    } else {
        NSString *encoded = [trimmed stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]] ?: @"";
        targetURL = [NSURL URLWithString:[@"https://lite.duckduckgo.com/lite/?q=" stringByAppendingString:encoded]];
    }

    if (!targetURL) return;
    [self activeTab].urlString = targetURL.absoluteString;
    [[self activeTab].webView loadRequest:[NSURLRequest requestWithURL:targetURL]];
    [self syncAddressBarWithActiveTab];
}

- (void)syncAddressBarWithActiveTab {
    NSString *urlText = [self activeTab].urlString;
    self.addressField.text = urlText;
    if ([urlText hasPrefix:@"https://"]) {
        self.securityIconView.image = [LiteTheme icon:LiteIconLock size:15];
        self.securityIconView.tintColor = [LiteTheme secureTintColor];
    } else {
        self.securityIconView.image = [LiteTheme icon:LiteIconGlobe size:15];
        self.securityIconView.tintColor = [LiteTheme secondaryLabelColor];
    }
}

- (void)updateToolbarState {
    WKWebView *wv = [self activeTab].webView;
    self.backButton.enabled = wv.canGoBack;
    self.forwardButton.enabled = wv.canGoForward;
    BOOL loading = wv.loading;
    [self.reloadStopButton setImage:[LiteTheme icon:loading ? LiteIconStop : LiteIconReload size:20]
                           forState:UIControlStateNormal];
    self.tabsCountLabel.text = [NSString stringWithFormat:@"%lu", (unsigned long)self.tabs.count];
}

// MARK: - Actions

- (void)goBackTapped {
    [[self activeTab].webView goBack];
}

- (void)goForwardTapped {
    [[self activeTab].webView goForward];
}

- (void)reloadOrStopTapped {
    WKWebView *wv = [self activeTab].webView;
    if (!wv) return;
    if (wv.loading) {
        [wv stopLoading];
    } else if ([self activeTab].urlString.length == 0) {
        [wv loadHTMLString:LiteStartPageHTML() baseURL:nil];
    } else {
        [wv reload];
    }
}

- (void)tabsTapped {
    LiteTabsViewController *vc = [[LiteTabsViewController alloc] initWithTabs:self.tabs activeIndex:self.activeTabIndex];
    vc.delegate = self;
    self.activeTabsController = vc;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)menuTapped {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;

    NSString *currentURL = [self activeTab].urlString;
    if (currentURL.length > 0) {
        BOOL isSaved = [[LiteBookmarkStore sharedStore] containsURL:currentURL];
        NSString *bmTitle = isSaved ? @"Remove Bookmark" : @"Add Bookmark";
        [sheet addAction:[UIAlertAction actionWithTitle:bmTitle style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) return;
            if (isSaved) {
                [[LiteBookmarkStore sharedStore] removeURL:currentURL];
            } else {
                [[LiteBookmarkStore sharedStore] addTitle:[strongSelf activeTab].title url:currentURL];
            }
        }]];
    }

    [sheet addAction:[UIAlertAction actionWithTitle:@"Bookmarks" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        LiteBookmarksViewController *vc = [[LiteBookmarksViewController alloc] init];
        vc.delegate = strongSelf;
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
        [strongSelf presentViewController:nav animated:YES completion:nil];
    }]];

    NSString *desktopTitle = [self activeTab].desktopMode ? @"Request Mobile Site" : @"Request Desktop Site";
    [sheet addAction:[UIAlertAction actionWithTitle:desktopTitle style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        LiteBrowserTab *tab = [strongSelf activeTab];
        tab.desktopMode = !tab.desktopMode;
        tab.webView.customUserAgent = tab.desktopMode ? kLiteDesktopUserAgent : nil;
        if (tab.urlString.length > 0) {
            [tab.webView reload];
        }
    }]];

    NSString *adBlockTitle = self.adBlockEnabled ? @"Ad Blocker: ON (Tap to Disable)" : @"Ad Blocker: OFF (Tap to Enable)";
    [sheet addAction:[UIAlertAction actionWithTitle:adBlockTitle style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.adBlockEnabled = !strongSelf.adBlockEnabled;
        [[NSUserDefaults standardUserDefaults] setBool:strongSelf.adBlockEnabled forKey:kLiteAdBlockKey];
        for (LiteBrowserTab *tab in strongSelf.tabs) {
            WKUserContentController *ucc = tab.webView.configuration.userContentController;
            [ucc removeAllUserScripts];
            if (strongSelf.adBlockEnabled) {
                WKUserScript *script = [[WKUserScript alloc] initWithSource:LiteAdBlockUserScriptSource()
                                                              injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                           forMainFrameOnly:NO];
                [ucc addUserScript:script];
            }
        }
        if ([strongSelf activeTab].urlString.length > 0) {
            [[strongSelf activeTab].webView reload];
        }
    }]];

    NSString *jsTitle = self.javaScriptEnabled ? @"Disable JavaScript" : @"Enable JavaScript";
    [sheet addAction:[UIAlertAction actionWithTitle:jsTitle style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.javaScriptEnabled = !strongSelf.javaScriptEnabled;
        for (LiteBrowserTab *tab in strongSelf.tabs) {
            tab.webView.configuration.preferences.javaScriptEnabled = strongSelf.javaScriptEnabled;
        }
        if ([strongSelf activeTab].urlString.length > 0) {
            [[strongSelf activeTab].webView reload];
        }
    }]];

    if (currentURL.length > 0) {
        NSURL *shareURL = [NSURL URLWithString:currentURL];
        if (shareURL) {
            [sheet addAction:[UIAlertAction actionWithTitle:@"Share" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                __strong typeof(weakSelf) strongSelf = weakSelf;
                if (!strongSelf) return;
                UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[shareURL] applicationActivities:nil];
                UIPopoverPresentationController *pop = activity.popoverPresentationController;
                if (pop) {
                    pop.sourceView = strongSelf.menuButton;
                    pop.sourceRect = strongSelf.menuButton.bounds;
                }
                [strongSelf presentViewController:activity animated:YES completion:nil];
            }]];
        }
    }

    [sheet addAction:[UIAlertAction actionWithTitle:@"Clear Cache & Cookies" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [[NSURLCache sharedURLCache] removeAllCachedResponses];
        NSSet *types = [WKWebsiteDataStore allWebsiteDataTypes];
        [[WKWebsiteDataStore defaultDataStore] removeDataOfTypes:types modifiedSince:[NSDate distantPast] completionHandler:^{
            [[weakSelf activeTab].webView reload];
        }];
    }]];

    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];

    UIPopoverPresentationController *pop = sheet.popoverPresentationController;
    if (pop) {
        pop.sourceView = self.menuButton;
        pop.sourceRect = self.menuButton.bounds;
    }
    [self presentViewController:sheet animated:YES completion:nil];
}

// MARK: - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self navigateToInput:textField.text ?: @""];
    return YES;
}

- (void)textFieldDidBeginEditing:(UITextField *)textField {
    dispatch_async(dispatch_get_main_queue(), ^{
        [textField selectAll:nil];
    });
}

// MARK: - WKNavigationDelegate

- (void)webView:(WKWebView *)webView
    decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *url = navigationAction.request.URL;
    if (!url) {
        decisionHandler(WKNavigationActionPolicyAllow);
        return;
    }
    NSString *scheme = url.scheme.lowercaseString;
    if ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"] ||
        [scheme isEqualToString:@"about"] || [scheme isEqualToString:@"file"] ||
        [scheme isEqualToString:@"data"]) {
        if (self.adBlockEnabled && LiteIsBlockedAdHost(url.host)) {
            decisionHandler(WKNavigationActionPolicyCancel);
            return;
        }
        decisionHandler(WKNavigationActionPolicyAllow);
        return;
    }
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
    decisionHandler(WKNavigationActionPolicyCancel);
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if ([error.domain isEqualToString:NSURLErrorDomain] && error.code == NSURLErrorCancelled) {
        return;
    }
    NSString *failedURL = error.userInfo[NSURLErrorFailingURLStringErrorKey];
    [webView loadHTMLString:LiteErrorPageHTML(@"Page Failed to Load", error.localizedDescription, failedURL) baseURL:nil];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if ([error.domain isEqualToString:NSURLErrorDomain] && error.code == NSURLErrorCancelled) {
        return;
    }
    NSString *failedURL = error.userInfo[NSURLErrorFailingURLStringErrorKey];
    [webView loadHTMLString:LiteErrorPageHTML(@"Cannot Open Page", error.localizedDescription, failedURL) baseURL:nil];
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
    NSDate *now = [NSDate date];
    NSMutableArray<NSDate *> *recent = [NSMutableArray array];
    for (NSDate *ts in self.crashTimestamps) {
        if ([now timeIntervalSinceDate:ts] < 10.0) {
            [recent addObject:ts];
        }
    }
    [recent addObject:now];
    self.crashTimestamps = recent;

    if (recent.count <= 2 && [self activeTab].urlString.length > 0) {
        [webView reload];
    } else {
        NSString *failedURL = [self activeTab].urlString.length > 0 ? [self activeTab].urlString : nil;
        [webView loadHTMLString:LiteErrorPageHTML(@"Page Crashed", @"Web content process ran out of memory or terminated unexpectedly.", failedURL) baseURL:nil];
    }
}

// MARK: - WKUIDelegate

- (WKWebView *)webView:(WKWebView *)webView
    createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
               forNavigationAction:(WKNavigationAction *)navigationAction
                    windowFeatures:(WKWindowFeatures *)windowFeatures {
    if (navigationAction.targetFrame == nil && navigationAction.request.URL) {
        if (self.adBlockEnabled && LiteIsBlockedAdHost(navigationAction.request.URL.host)) {
            return nil;
        }
        [webView loadRequest:[NSURLRequest requestWithURL:navigationAction.request.URL]];
    }
    return nil;
}

- (void)webView:(WKWebView *)webView
    runJavaScriptAlertPanelWithMessage:(NSString *)message
                      initiatedByFrame:(WKFrameInfo *)frame
                     completionHandler:(void (^)(void))completionHandler {
    if (self.presentedViewController != nil) {
        completionHandler();
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:frame.request.URL.host message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        completionHandler();
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(WKWebView *)webView
    runJavaScriptConfirmPanelWithMessage:(NSString *)message
                        initiatedByFrame:(WKFrameInfo *)frame
                       completionHandler:(void (^)(BOOL))completionHandler {
    if (self.presentedViewController != nil) {
        completionHandler(NO);
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:frame.request.URL.host message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        completionHandler(NO);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        completionHandler(YES);
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(WKWebView *)webView
    runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt
                              defaultText:(NSString *)defaultText
                         initiatedByFrame:(WKFrameInfo *)frame
                        completionHandler:(void (^)(NSString * _Nullable))completionHandler {
    if (self.presentedViewController != nil) {
        completionHandler(nil);
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:frame.request.URL.host message:prompt preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.text = defaultText;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        completionHandler(nil);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        completionHandler(alert.textFields.firstObject.text);
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

// MARK: - LiteTabsViewControllerDelegate

- (void)tabsController:(LiteTabsViewController *)controller didSelectTabAtIndex:(NSUInteger)index {
    [self activateTabAtIndex:index loadStartPageIfEmpty:YES];
}

- (void)tabsControllerDidRequestNewTab:(LiteTabsViewController *)controller {
    [self.tabs addObject:[[LiteBrowserTab alloc] init]];
    [self activateTabAtIndex:(self.tabs.count - 1) loadStartPageIfEmpty:YES];
}

- (void)tabsController:(LiteTabsViewController *)controller didCloseTabAtIndex:(NSUInteger)index {
    if (index >= self.tabs.count) return;
    LiteBrowserTab *removed = self.tabs[index];
    [self.tabs removeObjectAtIndex:index];
    if (removed.webView) {
        [removed.webView stopLoading];
        removed.webView.navigationDelegate = nil;
        removed.webView.UIDelegate = nil;
        [removed.webView removeFromSuperview];
    }

    if (self.tabs.count == 0) {
        [self.tabs addObject:[[LiteBrowserTab alloc] init]];
        [self activateTabAtIndex:0 loadStartPageIfEmpty:YES];
    } else if (index == self.activeTabIndex) {
        NSUInteger nextIdx = MIN(index, self.tabs.count - 1);
        [self activateTabAtIndex:nextIdx loadStartPageIfEmpty:YES];
    } else if (index < self.activeTabIndex) {
        self.activeTabIndex -= 1;
        [self updateToolbarState];
    } else {
        [self updateToolbarState];
    }

    [self.activeTabsController reloadWithTabs:self.tabs activeIndex:self.activeTabIndex];
}

// MARK: - LiteBookmarksViewControllerDelegate

- (void)bookmarksController:(LiteBookmarksViewController *)controller didSelectURL:(NSString *)urlString {
    [self navigateToInput:urlString];
}

@end
