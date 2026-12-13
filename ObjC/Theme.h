#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, LiteIconKind) {
    LiteIconBack = 0,
    LiteIconForward,
    LiteIconReload,
    LiteIconStop,
    LiteIconTabs,
    LiteIconMenu,
    LiteIconLock,
    LiteIconGlobe
};

@interface LiteTheme : NSObject

+ (UIColor *)backgroundColor;
+ (UIColor *)barBackgroundColor;
+ (UIColor *)inputBackgroundColor;
+ (UIColor *)separatorColor;
+ (UIColor *)labelColor;
+ (UIColor *)secondaryLabelColor;
+ (UIColor *)accentColor;
+ (UIColor *)secureTintColor;
+ (UIImage *)icon:(LiteIconKind)kind size:(CGFloat)size;

@end
