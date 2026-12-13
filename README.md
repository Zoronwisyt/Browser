# LiteBrowser

Lightweight, dependency-free Swift `WKWebView` browser targeting **iOS 10.3.3+** (`arm64`).

## Features
- Pure UIKit + WebKit + Foundation (zero third-party frameworks)
- Smart URL / DuckDuckGo Lite search bar with HTTPS lock indicator & 2pt progress bar
- Multi-tab manager with low-RAM eviction (caps live `WKWebView` instances at 2 and shares one `WKProcessPool`)
- `UserDefaults`-backed bookmarks
- Request Desktop / Mobile site, JavaScript toggle, Share sheet, Clear Cache & Cookies

## iOS 10.3.3 Crash-Prevention Design
- Guards `safeAreaLayoutGuide` and `contentInsetAdjustmentBehavior` with `#available(iOS 11.0, *)` (falls back to `topLayoutGuide` / `bottomLayoutGuide` on iOS 10)
- Guards dynamic `UIColor` with `#available(iOS 13.0, *)`
- Programmatic vector icons via `UIGraphicsImageRenderer` (iOS 10.0+; no SF Symbols)
- Classic KVO (`addObserver(_:forKeyPath:options:context:)`) with explicit `isObserving` teardown in `deinit` (avoids iOS 10 `NSKeyValueObservation` dealloc crash)
- `WKUIDelegate` / `WKNavigationDelegate` always invoke every completion handler once, handle `target="_blank"` in-place, and guard `webViewWebContentProcessDidTerminate` against reload loops
- iPad-safe `popoverPresentationController` configuration on action sheets and share sheets

## Build & Artifacts
- **`LiteBrowser-iOS10.3-Universal-32bit-64bit`** (`ObjC/`): Universal `armv7` + `arm64` IPA built against `iPhoneOS10.3.sdk` on Linux CI. Supports **32-bit iPads/iPhones** (iPad 4th gen, iPhone 5, iPhone 5c) **and** 64-bit devices on iOS 10.3.3+ with zero embedded Swift dylibs (<100 KB).
- **`LiteBrowser-iOS10.3-arm64`** (`Sources/`): Swift `arm64`-only IPA built with Xcode 16.4 (`IPHONEOS_DEPLOYMENT_TARGET=10.3`) for 64-bit devices (iPhone 5s+, iPad Air+). Modern Xcode dropped 32-bit `armv7` Swift support.
- Sideload via Filza (with AppSync Unified), AltStore, SideStore, or Sideloadly.
