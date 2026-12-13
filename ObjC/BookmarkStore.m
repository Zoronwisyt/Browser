#import "BookmarkStore.h"

static NSString *const kLiteBookmarksKey = @"litebrowser.bookmarks.v1";

@implementation LiteBookmarkStore

+ (instancetype)sharedStore {
    static LiteBookmarkStore *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[LiteBookmarkStore alloc] init];
    });
    return instance;
}

- (NSArray<NSDictionary<NSString *, NSString *> *> *)allBookmarks {
    NSArray *raw = [[NSUserDefaults standardUserDefaults] arrayForKey:kLiteBookmarksKey];
    if (![raw isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSMutableArray *result = [NSMutableArray array];
    for (id obj in raw) {
        if ([obj isKindOfClass:[NSDictionary class]]) {
            NSString *url = obj[@"url"];
            if ([url isKindOfClass:[NSString class]] && url.length > 0) {
                NSString *title = [obj[@"title"] isKindOfClass:[NSString class]] ? obj[@"title"] : url;
                [result addObject:@{ @"title": title, @"url": url }];
            }
        }
    }
    return result;
}

- (BOOL)containsURL:(NSString *)urlString {
    if (urlString.length == 0) return NO;
    for (NSDictionary *item in [self allBookmarks]) {
        if ([item[@"url"] isEqualToString:urlString]) {
            return YES;
        }
    }
    return NO;
}

- (void)addTitle:(NSString *)title url:(NSString *)urlString {
    NSString *trimmedURL = [urlString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmedURL.length == 0) return;

    NSString *cleanTitle = [title stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (cleanTitle.length == 0) cleanTitle = trimmedURL;

    NSMutableArray *items = [[self allBookmarks] mutableCopy];
    NSMutableArray *filtered = [NSMutableArray arrayWithObject:@{ @"title": cleanTitle, @"url": trimmedURL }];
    for (NSDictionary *item in items) {
        if (![item[@"url"] isEqualToString:trimmedURL]) {
            [filtered addObject:item];
        }
    }
    [[NSUserDefaults standardUserDefaults] setObject:filtered forKey:kLiteBookmarksKey];
}

- (void)removeAtIndex:(NSUInteger)index {
    NSMutableArray *items = [[self allBookmarks] mutableCopy];
    if (index >= items.count) return;
    [items removeObjectAtIndex:index];
    [[NSUserDefaults standardUserDefaults] setObject:items forKey:kLiteBookmarksKey];
}

- (void)removeURL:(NSString *)urlString {
    NSMutableArray *filtered = [NSMutableArray array];
    for (NSDictionary *item in [self allBookmarks]) {
        if (![item[@"url"] isEqualToString:urlString]) {
            [filtered addObject:item];
        }
    }
    [[NSUserDefaults standardUserDefaults] setObject:filtered forKey:kLiteBookmarksKey];
}

@end
