#import <Foundation/Foundation.h>

// shortcut: iOS 10 lacks WKContentRuleListStore; uses O(1) NSSet + prefix/path heuristics + ES5 script/DOM/stub interception
@interface LiteAdBlocker : NSObject

+ (BOOL)isBlockedURL:(NSURL *)url mainFrameHost:(NSString *)mainFrameHost;
+ (NSString *)userScriptSource;
+ (NSString *)ios10CompatScriptSourceLowRAM:(BOOL)lowRAM;

@end
