import UIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // Cap URLCache to 2 MB memory / 12 MB disk for 1 GB RAM iOS 10 devices
        let cache = URLCache(
            memoryCapacity: 2 * 1024 * 1024,
            diskCapacity: 12 * 1024 * 1024,
            diskPath: "LiteBrowserURLCache"
        )
        URLCache.shared = cache

        let window = UIWindow(frame: UIScreen.main.bounds)
        window.backgroundColor = Theme.background
        window.rootViewController = BrowserViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        URLCache.shared.removeAllCachedResponses()
    }

    func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
        URLCache.shared.removeAllCachedResponses()
    }
}
