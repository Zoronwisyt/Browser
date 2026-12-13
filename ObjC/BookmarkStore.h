#import <Foundation/Foundation.h>

@interface LiteBookmarkStore : NSObject

+ (instancetype)sharedStore;
- (NSArray<NSDictionary<NSString *, NSString *> *> *)allBookmarks;
- (BOOL)containsURL:(NSString *)urlString;
- (void)addTitle:(NSString *)title url:(NSString *)urlString;
- (void)removeAtIndex:(NSUInteger)index;
- (void)removeURL:(NSString *)urlString;

@end
