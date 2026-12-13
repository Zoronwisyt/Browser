#import <UIKit/UIKit.h>
#import "BrowserViewController.h"
#import "Theme.h"

@interface LiteAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation LiteAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    NSURLCache *cache = [[NSURLCache alloc] initWithMemoryCapacity:(2 * 1024 * 1024)
                                                      diskCapacity:(12 * 1024 * 1024)
                                                          diskPath:@"LiteBrowserURLCache"];
    [NSURLCache setSharedURLCache:cache];

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.backgroundColor = [LiteTheme backgroundColor];
    self.window.rootViewController = [[LiteBrowserViewController alloc] init];
    [self.window makeKeyAndVisible];
    return YES;
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
}

- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([LiteAppDelegate class]));
    }
}
