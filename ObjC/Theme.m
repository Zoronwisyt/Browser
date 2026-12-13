#import "Theme.h"

@implementation LiteTheme

+ (UIColor *)backgroundColor {
    return [UIColor whiteColor];
}

+ (UIColor *)barBackgroundColor {
    return [UIColor colorWithWhite:0.96 alpha:1.0];
}

+ (UIColor *)inputBackgroundColor {
    return [UIColor colorWithWhite:0.91 alpha:1.0];
}

+ (UIColor *)separatorColor {
    return [UIColor colorWithWhite:0.82 alpha:1.0];
}

+ (UIColor *)labelColor {
    return [UIColor colorWithWhite:0.1 alpha:1.0];
}

+ (UIColor *)secondaryLabelColor {
    return [UIColor colorWithWhite:0.45 alpha:1.0];
}

+ (UIColor *)accentColor {
    return [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
}

+ (UIColor *)secureTintColor {
    return [UIColor colorWithRed:0.15 green:0.65 blue:0.30 alpha:1.0];
}

+ (UIImage *)icon:(LiteIconKind)kind size:(CGFloat)size {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(size, size), NO, 0.0);
    CGContextRef cg = UIGraphicsGetCurrentContext();
    if (!cg) {
        UIGraphicsEndImageContext();
        return nil;
    }

    [[UIColor blackColor] setStroke];
    [[UIColor blackColor] setFill];
    CGContextSetLineCap(cg, kCGLineCapRound);
    CGContextSetLineJoin(cg, kCGLineJoinRound);
    CGContextSetLineWidth(cg, 1.8);

    switch (kind) {
        case LiteIconBack: {
            CGContextMoveToPoint(cg, size * 0.65, size * 0.20);
            CGContextAddLineToPoint(cg, size * 0.30, size * 0.50);
            CGContextAddLineToPoint(cg, size * 0.65, size * 0.80);
            CGContextStrokePath(cg);
            break;
        }
        case LiteIconForward: {
            CGContextMoveToPoint(cg, size * 0.35, size * 0.20);
            CGContextAddLineToPoint(cg, size * 0.70, size * 0.50);
            CGContextAddLineToPoint(cg, size * 0.35, size * 0.80);
            CGContextStrokePath(cg);
            break;
        }
        case LiteIconReload: {
            CGPoint center = CGPointMake(size * 0.50, size * 0.52);
            CGFloat radius = size * 0.32;
            CGContextAddArc(cg, center.x, center.y, radius, -M_PI * 0.25, M_PI * 1.45, 0);
            CGContextStrokePath(cg);
            CGPoint tip = CGPointMake(center.x + radius * 0.72, center.y - radius * 0.72);
            CGContextMoveToPoint(cg, tip.x - size * 0.18, tip.y);
            CGContextAddLineToPoint(cg, tip.x, tip.y);
            CGContextAddLineToPoint(cg, tip.x, tip.y - size * 0.18);
            CGContextStrokePath(cg);
            break;
        }
        case LiteIconStop: {
            CGContextMoveToPoint(cg, size * 0.25, size * 0.25);
            CGContextAddLineToPoint(cg, size * 0.75, size * 0.75);
            CGContextMoveToPoint(cg, size * 0.75, size * 0.25);
            CGContextAddLineToPoint(cg, size * 0.25, size * 0.75);
            CGContextStrokePath(cg);
            break;
        }
        case LiteIconTabs: {
            CGRect rect = CGRectMake(size * 0.16, size * 0.22, size * 0.68, size * 0.62);
            UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:3.0];
            path.lineWidth = 1.8;
            [path stroke];
            break;
        }
        case LiteIconMenu: {
            CGFloat r = 1.7;
            CGFloat xs[3] = { size * 0.22, size * 0.50, size * 0.78 };
            for (int i = 0; i < 3; i++) {
                CGContextFillEllipseInRect(cg, CGRectMake(xs[i] - r, size * 0.50 - r, r * 2, r * 2));
            }
            break;
        }
        case LiteIconLock: {
            CGRect body = CGRectMake(size * 0.24, size * 0.45, size * 0.52, size * 0.40);
            UIBezierPath *bodyPath = [UIBezierPath bezierPathWithRoundedRect:body cornerRadius:2.0];
            bodyPath.lineWidth = 1.6;
            [bodyPath stroke];
            CGContextAddArc(cg, size * 0.50, size * 0.45, size * 0.16, M_PI, 0, 0);
            CGContextStrokePath(cg);
            break;
        }
        case LiteIconGlobe: {
            CGRect rect = CGRectMake(size * 0.18, size * 0.18, size * 0.64, size * 0.64);
            CGContextStrokeEllipseInRect(cg, rect);
            CGContextMoveToPoint(cg, size * 0.18, size * 0.50);
            CGContextAddLineToPoint(cg, size * 0.82, size * 0.50);
            CGContextMoveToPoint(cg, size * 0.50, size * 0.18);
            CGContextAddLineToPoint(cg, size * 0.50, size * 0.82);
            CGContextStrokePath(cg);
            break;
        }
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@end
