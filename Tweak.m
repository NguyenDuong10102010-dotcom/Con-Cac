// FBStyle: giao dien trang/den, biet danh hieu ung, khung avatar. Khong can Substrate.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import "dragon.h"

#define UD [NSUserDefaults standardUserDefaults]
static char kBadge, kInverted;

static id FBSFilter(NSString *type) {
    Class c = NSClassFromString(@"CAFilter");
    SEL s = NSSelectorFromString(@"filterWithType:");
    if (![c respondsToSelector:s]) return nil;
    id (*fn)(id, SEL, id) = (void *)[c methodForSelector:s];
    return fn(c, s, type);
}

// Dao mau + xoay hue 180 do: nen trang thanh den, mau sac gan nhu giu nguyen
static NSArray *FBSDarkFilters(void) {
    id inv = FBSFilter(@"colorInvert"), hue = FBSFilter(@"colorHueRotate");
    if (!inv || !hue) return nil;
    [hue setValue:@(M_PI) forKey:@"inputAngle"];
    return @[inv, hue];
}

static NSArray *FBSPalette(NSInteger pal, BOOL custom);
static void FBSLoop(CALayer *l, NSString *path, id from, id to, CGFloat dur, BOOL reverse);

#pragma mark - Huy hieu ten

@interface FBSBadge : UIView
@property (nonatomic, strong) CAGradientLayer *grad;
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, copy) NSString *key;
@end

@implementation FBSBadge
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = UIColor.whiteColor; // che ten goc
        _grad = [CAGradientLayer layer];
        _grad.startPoint = CGPointMake(0, .5);
        _grad.endPoint = CGPointMake(1, .5);
        [self.layer addSublayer:_grad];
        _label = [UILabel new];
        _label.adjustsFontSizeToFitWidth = YES;
        _label.minimumScaleFactor = .5;
        _grad.mask = _label.layer;
    }
    return self;
}
- (void)apply {
    NSInteger fx = [UD integerForKey:@"fbs_fx"], font = [UD integerForKey:@"fbs_font"], pal = [UD integerForKey:@"fbs_npal"];
    BOOL custom = [UD boolForKey:@"fbs_custom"];
    NSString *nick = [UD stringForKey:@"fbs_nick"] ?: @"";
    NSArray *three = FBSPalette(pal, custom);
    NSString *key = [NSString stringWithFormat:@"%@|%ld|%ld|%ld|%@|%@", nick, (long)fx, (long)font, (long)pal,
                     custom ? [three description] : @"", NSStringFromCGRect(self.bounds)];
    if ([key isEqualToString:self.key]) return;
    self.key = key;
    CGFloat size = MAX(13, MIN(26, self.bounds.size.height * .72));
    NSArray *names = @[@"", @"SnellRoundhand-Black", @"AmericanTypewriter-Bold", @"Courier-Bold", @"ArialRoundedMTBold", @"Chalkduster"];
    UIFont *f = font > 0 && font < (NSInteger)names.count ? [UIFont fontWithName:names[font] size:size] : nil;
    self.label.font = f ?: [UIFont systemFontOfSize:size weight:UIFontWeightHeavy];
    self.label.textAlignment = NSTextAlignmentCenter;
    self.label.text = [NSString stringWithFormat:@"✦ %@ ✦", nick];
    self.grad.frame = self.bounds;
    self.label.frame = self.bounds;
    self.grad.colors = @[three[0], three[1], three[2], three[0]];
    [self.grad removeAllAnimations];
    [self.layer removeAllAnimations];
    FBSLoop(self.grad, @"colors", self.grad.colors, @[three[1], three[2], three[0], three[1]], 1.2, YES);
    if (fx == 1) FBSLoop(self.grad, @"opacity", @1, @.3, .5, YES);
    if (fx == 2) FBSLoop(self.layer, @"transform.scale", @1, @1.08, .45, YES);
    if (fx == 3) FBSLoop(self.layer, @"transform.rotation.z", @-.03, @.03, .18, YES);
}
@end

#pragma mark - Kho 1600 khung: 20 mau x 10 dang x 8 hoa tiet

#define FBS_PALS 60
#define FBS_COUNT (FBS_PALS * 80)
static const uint32_t kPal[20][3] = {
    {0xFF0080,0x7928CA,0x00DFD8},
    {0xF9D423,0xFF4E50,0xF9D423},
    {0x00F260,0x0575E6,0x00F260},
    {0xFFD700,0xFFF4B0,0xB8860B},
    {0xFF9A9E,0xFAD0C4,0xFF6A88},
    {0x00C6FF,0x0072FF,0xB3ECFF},
    {0x8E2DE2,0x4A00E0,0xE0AAFF},
    {0xF00000,0xFF8C00,0xFFE000},
    {0x11998E,0x38EF7D,0xD4FFEA},
    {0xFFFFFF,0xA8C0D0,0x5B6B7A},
    {0xFF00CC,0x333399,0x00FFFF},
    {0xFDC830,0xF37335,0x7A1F00},
    {0x43CEA2,0x185A9D,0xA8FFEB},
    {0xEE0979,0xFF6A00,0xFFD194},
    {0x12C2E9,0xC471ED,0xF64F59},
    {0x39FF14,0xCCFF00,0x00FF99},
    {0x1A1A2E,0xE94560,0xFFFFFF},
    {0x2193B0,0x6DD5ED,0xFFFFFF},
    {0xC33764,0x1D2671,0xFF9DE2},
    {0xB79891,0x94716B,0xFFE8D6}};

static UIColor *FBSHex(uint32_t h) {
    return [UIColor colorWithRed:((h >> 16) & 255) / 255.0 green:((h >> 8) & 255) / 255.0 blue:(h & 255) / 255.0 alpha:1];
}

// 20 bo chon tay + 40 bo phoi theo vong mau; custom = 3 mau tu pha
static NSArray *FBSPalette(NSInteger pal, BOOL custom) {
    NSMutableArray *out = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        UIColor *c;
        if (custom) {
            NSString *key = [NSString stringWithFormat:@"fbs_h%d", i];
            CGFloat h = [UD objectForKey:key] ? [UD floatForKey:key] : i * .33;
            c = [UIColor colorWithHue:h saturation:.85 brightness:1 alpha:1];
        } else if (pal < 20) {
            c = FBSHex(kPal[pal][i]);
        } else {
            static const CGFloat off[4][3] = {{0, .08, .16}, {0, .33, .66}, {0, .5, .08}, {0, .2, .8}};
            NSInteger k = pal - 20;
            CGFloat h = fmod(k * .618 + off[k % 4][i], 1);
            c = [UIColor colorWithHue:h saturation:k % 5 == 4 ? .42 : .9 brightness:1 alpha:1];
        }
        [out addObject:(id)c.CGColor];
    }
    return out;
}

static UIBezierPath *FBSShape(NSInteger shape, CGFloat side) {
    CGPoint c = CGPointMake(side / 2, side / 2);
    CGFloat r = side * .39;
    UIBezierPath *p = [UIBezierPath bezierPath];
    if (shape == 9) { // 3 cung roi
        for (int i = 0; i < 3; i++) {
            CGFloat a = i * 2 * M_PI / 3;
            [p moveToPoint:CGPointMake(c.x + r * cos(a), c.y + r * sin(a))];
            [p addArcWithCenter:c radius:r startAngle:a endAngle:a + 1.6 clockwise:YES];
        }
        return p;
    }
    int n = shape == 8 ? 8 : 240;
    for (int i = 0; i <= n; i++) {
        CGFloat a = i * 2 * M_PI / n, q = r;
        if (shape == 4) q = r + side * .018 * sin(a * 18);
        if (shape == 5) q = r + side * .040 * sin(a * 8);
        if (shape == 6) q = r + side * .050 * (fabs(fmod(a * 12 / M_PI, 2) - 1) - .4);
        if (shape == 7) q = r + side * .045 * fabs(sin(a * 7));
        if (shape == 8) q = r * 1.04;
        CGPoint pt = CGPointMake(c.x + q * cos(a), c.y + q * sin(a));
        if (i == 0) [p moveToPoint:pt]; else [p addLineToPoint:pt];
    }
    if (shape == 1) { // vien doi
        [p moveToPoint:CGPointMake(c.x + side * .45, c.y)];
        [p addArcWithCenter:c radius:side * .45 startAngle:0 endAngle:2 * M_PI clockwise:YES];
    }
    return p;
}

static void FBSLoop(CALayer *l, NSString *path, id from, id to, CGFloat dur, BOOL reverse) {
    CABasicAnimation *an = [CABasicAnimation animationWithKeyPath:path];
    an.fromValue = from;
    an.toValue = to;
    an.duration = dur;
    an.autoreverses = reverse;
    an.repeatCount = HUGE_VALF;
    an.removedOnCompletion = NO;
    [l addAnimation:an forKey:path];
}

static CALayer *FBSMakeFrame(NSInteger idx, CGFloat side) {
    NSInteger pal = idx % FBS_PALS, shape = (idx / FBS_PALS) % 10, deco = (idx / (FBS_PALS * 10)) % 8;
    NSArray *cols = FBSPalette(pal, [UD boolForKey:@"fbs_custom"]);
    CGRect box = CGRectMake(0, 0, side, side);
    CALayer *root = [CALayer layer];
    root.frame = box;

    CALayer *holder = [CALayer layer];
    holder.frame = box;
    CAShapeLayer *mask = [CAShapeLayer layer];
    mask.path = FBSShape(shape, side).CGPath;
    mask.fillColor = UIColor.clearColor.CGColor;
    mask.strokeColor = UIColor.blackColor.CGColor;
    mask.lineWidth = side * (shape == 1 ? .025 : .045);
    mask.lineJoin = kCALineJoinRound;
    if (shape == 2) mask.lineDashPattern = @[@(side * .09), @(side * .035)];
    if (shape == 3) { mask.lineCap = kCALineCapRound; mask.lineDashPattern = @[@0.1, @(side * .08)]; }
    holder.mask = mask;

    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = box;
    g.type = kCAGradientLayerConic;
    g.startPoint = CGPointMake(.5, .5);
    g.endPoint = CGPointMake(.5, 0);
    id a = cols[0], b = cols[1], c = cols[2];
    g.colors = @[a, b, c, a, b, c, a];
    FBSLoop(g, @"transform.rotation.z", @0, @(2 * M_PI), 2.5 + pal % 4, NO);
    [holder addSublayer:g];
    [root addSublayer:holder];

    if (deco == 0) return root;
    NSArray *glyphs = @[@"", @"✦", @"♥", @"✿", @"♛", @"❄", @"●", @"★"];
    int count = deco == 4 ? 1 : deco == 6 ? 2 : deco == 7 ? 10 : 4;
    CGFloat fs = side * (deco == 4 ? .2 : deco == 7 ? .07 : .12);
    CALayer *orbit = [CALayer layer];
    orbit.frame = box;
    [root addSublayer:orbit];
    for (int i = 0; i < count; i++) {
        CGFloat ang = -M_PI_2 + i * 2 * M_PI / count;
        CATextLayer *t = [CATextLayer layer];
        t.string = [glyphs[deco] stringByAppendingString:@"\uFE0E"];
        t.fontSize = fs;
        t.alignmentMode = kCAAlignmentCenter;
        t.contentsScale = UIScreen.mainScreen.scale;
        t.foregroundColor = (__bridge CGColorRef)cols[i % 3];
        t.shadowColor = t.foregroundColor;
        t.shadowOpacity = 1;
        t.shadowRadius = 4;
        t.shadowOffset = CGSizeZero;
        t.bounds = CGRectMake(0, 0, fs * 1.4, fs * 1.3);
        t.position = CGPointMake(side / 2 + side * .41 * cos(ang), side / 2 + side * .41 * sin(ang));
        FBSLoop(t, @"opacity", @1, @.35, .6 + .2 * (i % 3), YES);
        [orbit addSublayer:t];
    }
    if (deco == 6 || deco == 7) FBSLoop(orbit, @"transform.rotation.z", @0, @(2 * M_PI), deco == 6 ? 3 : 12, NO);
    return root;
}

#pragma mark - Khung rong

@interface FBSDragon : UIImageView
@end
@implementation FBSDragon
@end

static UIColor *FBSBackground(UIView *v);
// Muc tieu do nguoi dung cham chon: 0 = avatar, 1 = ten
static __weak CALayer *gTarget[2];
static FBSDragon *gFrame;
static FBSBadge *gBadge;

static NSString *FBSKey(CALayer *l) {
    id owner = [l.delegate isKindOfClass:[UIView class]] ? l.delegate : l;
    return [NSString stringWithFormat:@"%@|%.0f|%.0f", NSStringFromClass([owner class]), l.bounds.size.width, l.bounds.size.height];
}
static BOOL FBSIsOurs(CALayer *l) {
    NSString *n = NSStringFromClass([l.delegate class]);
    return [n hasPrefix:@"FBS"];
}
static BOOL FBSAlive(CALayer *l) {
    for (CALayer *p = l; p; p = p.superlayer) {
        if (p.hidden || p.opacity < .01) return NO;
        if ([p.delegate isKindOfClass:[UIWindow class]]) return YES;
    }
    return NO;
}
static NSArray<UIWindow *> *FBSAppWindows(UIWindow *mine) {
    NSMutableArray *out = [NSMutableArray array];
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows)
            if (w != mine && !w.hidden && ![NSStringFromClass(w.class) containsString:@"Keyboard"]) [out addObject:w];
    }
    return out;
}
static void FBSWalk(CALayer *l, void (^block)(CALayer *)) {
    if (l.hidden || l.opacity < .01 || FBSIsOurs(l)) return;
    block(l);
    for (CALayer *sub in [l.sublayers copy]) FBSWalk(sub, block);
}
// Tim lop duoi ngon tay: avatar = o vuong lon nhat, ten = o nho nhat
static CALayer *FBSPick(NSInteger kind, CGPoint p, UIWindow *mine) {
    __block CALayer *best = nil;
    __block CGFloat bestArea = 0;
    for (UIWindow *w in FBSAppWindows(mine)) {
        CALayer *root = w.layer;
        FBSWalk(root, ^(CALayer *l) {
            CGSize z = l.bounds.size;
            BOOL ok = kind == 0 ? (fabs(z.width - z.height) < 4 && z.width >= 40 && z.width <= 260)
                                : (z.height >= 12 && z.height <= 80 && z.width >= 40);
            if (!ok || !CGRectContainsPoint(l.bounds, [l convertPoint:p fromLayer:root])) return;
            CGFloat area = z.width * z.height;
            if (!best || (kind == 0 ? area > bestArea : area <= bestArea)) { best = l; bestArea = area; }
        });
    }
    return best;
}
static CALayer *FBSFind(NSInteger kind, UIWindow *mine) {
    NSString *key = [UD stringForKey:kind == 0 ? @"fbs_avKey" : @"fbs_nameKey"];
    NSString *real = [UD stringForKey:@"fbs_real"] ?: @"";
    if (!key.length) return nil;
    __block CALayer *found = nil;
    for (UIWindow *w in FBSAppWindows(mine))
        FBSWalk(w.layer, ^(CALayer *l) {
            if (found) return;
            if (kind == 0) { if ([FBSKey(l) isEqualToString:key]) found = l; return; }
            if (![l.delegate isKindOfClass:[UIView class]] || !real.length) return;
            UIView *v = (UIView *)l.delegate;
            NSString *t = [v isKindOfClass:[UILabel class]] ? ((UILabel *)v).text : v.accessibilityLabel;
            if ([t isEqualToString:real] && l.bounds.size.height <= 80) found = l;
        });
    return found;
}
// View cha dau tien du rong de lop phu khong bi cat
static UIView *FBSHost(CALayer *target, CGFloat scale, CGRect *out) {
    UIView *last = nil;
    for (CALayer *p = target.superlayer; p; p = p.superlayer) {
        if (![p.delegate isKindOfClass:[UIView class]]) continue;
        UIView *host = (UIView *)p.delegate;
        CGRect r = [p convertRect:target.bounds fromLayer:target];
        r = CGRectInset(r, -r.size.width * (scale - 1) / 2, -r.size.height * (scale - 1) / 2);
        last = host;
        *out = r;
        if (CGRectContainsRect(host.bounds, r)) break;
    }
    return last;
}
static BOOL FBSNeedsInvert(UIView *host) {
    if ([UD integerForKey:@"fbs_theme"] != 2) return NO;
    for (CALayer *p = host.layer; p && ![p.delegate isKindOfClass:[UIWindow class]]; p = p.superlayer)
        if (p.filters.count) return NO;
    return YES;
}

static void FBSOverlay(UIWindow *mine) {
    for (int i = 0; i < 2; i++)
        if (!gTarget[i] || !FBSAlive(gTarget[i])) gTarget[i] = FBSFind(i, mine);

    NSInteger mode = [UD integerForKey:@"fbs_ring"]; // 0 tat, 1 kho khung, 2 rong
    CGRect r = CGRectZero;
    UIView *host = gTarget[0] && mode ? FBSHost(gTarget[0], mode == 2 ? 1.5 : 1.4, &r) : nil;
    if (!host) {
        [gFrame removeFromSuperview];
    } else {
        static UIImage *img;
        if (!img) img = [UIImage imageWithData:[NSData dataWithBytes:kDragonPNG length:sizeof(kDragonPNG)]];
        if (!gFrame) {
            gFrame = [[FBSDragon alloc] initWithFrame:CGRectZero];
            gFrame.userInteractionEnabled = NO;
        }
        if (gFrame.superview != host) [host addSubview:gFrame];
        [host bringSubviewToFront:gFrame];
        CGFloat side = r.size.width * ([UD objectForKey:@"fbs_size"] ? [UD floatForKey:@"fbs_size"] : 1);
        gFrame.bounds = CGRectMake(0, 0, side, side);
        gFrame.center = CGPointMake(CGRectGetMidX(r) + [UD floatForKey:@"fbs_dx"], CGRectGetMidY(r) + [UD floatForKey:@"fbs_dy"]);
        gFrame.layer.speed = [UD objectForKey:@"fbs_speed"] ? [UD floatForKey:@"fbs_speed"] : 1;
        gFrame.layer.filters = FBSNeedsInvert(host) ? FBSDarkFilters() : nil;
        NSInteger idx = MAX(0, MIN(FBS_COUNT - 1, [UD integerForKey:@"fbs_frame"]));
        NSString *style = [NSString stringWithFormat:@"%ld|%ld|%.0f|%@", (long)mode, (long)idx, side,
                           [UD boolForKey:@"fbs_custom"] ? [FBSPalette(0, YES) description] : @""];
        if (![style isEqualToString:gFrame.accessibilityIdentifier]) {
            gFrame.accessibilityIdentifier = style;
            for (CALayer *l in [gFrame.layer.sublayers copy]) [l removeFromSuperlayer];
            [gFrame.layer removeAllAnimations];
            gFrame.image = mode == 2 ? img : nil;
            if (mode == 1) [gFrame.layer addSublayer:FBSMakeFrame(idx, side)];
            else FBSLoop(gFrame.layer, @"transform.scale", @1, @1.05, 1.4, YES);
        }
    }

    CGRect n = CGRectZero;
    UIView *nameHost = gTarget[1] && [[UD stringForKey:@"fbs_nick"] length] ? FBSHost(gTarget[1], 1.0, &n) : nil;
    if (!nameHost) {
        [gBadge removeFromSuperview];
    } else {
        if (!gBadge) gBadge = [[FBSBadge alloc] initWithFrame:n];
        if (gBadge.superview != nameHost) [nameHost addSubview:gBadge];
        [nameHost bringSubviewToFront:gBadge];
        gBadge.frame = n;
        gBadge.backgroundColor = FBSBackground(nameHost);
        [gBadge apply];
    }
}

#pragma mark - Quet giao dien

// Mau nen de che ten goc: lay nen dac gan nhat, khong co thi theo sang/toi
static UIColor *FBSBackground(UIView *v) {
    if ([UD integerForKey:@"fbs_theme"] == 2) return UIColor.whiteColor; // se bi dao thanh den
    for (UIView *p = v; p; p = p.superview)
        if (p.backgroundColor && CGColorGetAlpha(p.backgroundColor.CGColor) > .9) return p.backgroundColor;
    BOOL night = [UD integerForKey:@"fbs_theme"] == 0 && UIScreen.mainScreen.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    return night ? [UIColor colorWithRed:.145 green:.145 blue:.153 alpha:1] : UIColor.whiteColor;
}

#pragma mark - Ngon ngu tu che

static NSString *FBSLang(NSString *s, NSInteger mode) {
    if (mode == 1) {
        NSString *o = s;
        NSArray *pairs = @[@[@"không", @"hông"], @[@"gì", @"j"], @[@"được", @"đc"], @[@"rồi", @"rùi"], @[@"ph", @"f"], @[@"qu", @"w"], @[@"ng ", @"g "]];
        for (NSArray *p in pairs)
            o = [o stringByReplacingOccurrencesOfString:p[0] withString:p[1] options:NSCaseInsensitiveSearch range:NSMakeRange(0, o.length)];
        return o;
    }
    if (mode == 6) {
        NSMutableArray *words = [NSMutableArray array];
        for (NSString *w in [s componentsSeparatedByString:@" "])
            [words addObject:[w rangeOfCharacterFromSet:NSCharacterSet.letterCharacterSet].length ? @"meo" : w];
        return [words componentsJoinedByString:@" "];
    }
    NSString *plain = [[s.lowercaseString stringByReplacingOccurrencesOfString:@"đ" withString:@"d"]
                       stringByFoldingWithOptions:NSDiacriticInsensitiveSearch locale:nil];
    NSString *abc = @"abcdefghijklmnopqrstuvwxyz";
    NSString *leet = @"48cd3f9h1jklmn0pqr57uvwxy2";
    NSString *flip = @"ɐqɔpǝɟƃɥᴉɾʞlɯuodbɹsʇnʌʍxʎz";
    NSString *small = @"ᴀʙᴄᴅᴇꜰɢʜɪᴊᴋʟᴍɴᴏᴘǫʀꜱᴛᴜᴠᴡxʏᴢ";
    NSMutableString *out = [NSMutableString string];
    [plain enumerateSubstringsInRange:NSMakeRange(0, plain.length) options:NSStringEnumerationByComposedCharacterSequences
                           usingBlock:^(NSString *ch, NSRange r, NSRange e, BOOL *stop) {
        NSUInteger i = ch.length == 1 ? [abc rangeOfString:ch].location : NSNotFound;
        NSString *to = ch;
        if (i != NSNotFound) {
            if (mode == 2) to = [leet substringWithRange:NSMakeRange(i, 1)];
            if (mode == 3) to = [flip substringWithRange:NSMakeRange(i, 1)];
            if (mode == 4) to = [small substringWithRange:NSMakeRange(i, 1)];
            if (mode == 5) to = [NSString stringWithFormat:@"%C", (unichar)(0x24D0 + i)];
        }
        if (mode == 3) [out insertString:to atIndex:0]; else [out appendString:to];
    }];
    return out;
}

static char kOrig, kShown;
static void FBSApplyLang(UILabel *l) {
    NSInteger mode = [UD integerForKey:@"fbs_lang"];
    NSString *shown = objc_getAssociatedObject(l, &kShown);
    NSAttributedString *orig = objc_getAssociatedObject(l, &kOrig);
    if (!shown || ![l.text isEqualToString:shown]) orig = l.attributedText; // chu moi do app dat
    if (!orig.length || (!mode && !shown)) return;
    NSMutableAttributedString *next = [NSMutableAttributedString new];
    if (mode) {
        [orig enumerateAttributesInRange:NSMakeRange(0, orig.length) options:0
                              usingBlock:^(NSDictionary *attrs, NSRange r, BOOL *stop) {
            NSAttributedString *part = [[NSAttributedString alloc] initWithString:FBSLang([orig.string substringWithRange:r], mode) attributes:attrs];
            if (mode == 3) [next insertAttributedString:part atIndex:0]; else [next appendAttributedString:part];
        }];
    }
    NSAttributedString *result = mode ? next : orig;
    if (![l.text isEqualToString:result.string]) l.attributedText = result;
    objc_setAssociatedObject(l, &kOrig, mode ? orig : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(l, &kShown, mode ? l.text : nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

static void FBSScan(UIView *v, BOOL dark, BOOL insideImage) {
    if ([NSStringFromClass(v.class) hasPrefix:@"FBS"]) return;
    if ([v isKindOfClass:[UILabel class]]) FBSApplyLang((UILabel *)v);
    CGSize s = v.bounds.size;
    NSString *cls = NSStringFromClass(v.class);

    // Anh/video lon duoc dao nguoc lan 2 de giu mau that
    BOOL isMedia = s.width > 40 && s.height > 40 &&
        ([v isKindOfClass:[UIImageView class]] || [cls containsString:@"ImageView"] ||
         [cls containsString:@"PhotoView"] || [cls containsString:@"VideoView"]);
    BOOL wantInvert = dark && isMedia && !insideImage;
    if (wantInvert) {
        v.layer.filters = FBSDarkFilters();
        objc_setAssociatedObject(v, &kInverted, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (objc_getAssociatedObject(v, &kInverted)) {
        v.layer.filters = nil;
        objc_setAssociatedObject(v, &kInverted, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    for (UIView *sub in [v.subviews copy]) FBSScan(sub, dark, insideImage || isMedia);
}

#pragma mark - Hieu ung roi

@interface FBSFx : UIView
@end
@implementation FBSFx
@end
static FBSFx *gFx;

static void FBSParticles(UIWindow *mine) {
    NSInteger kind = [UD integerForKey:@"fbs_rain"];
    UIWindow *w = FBSAppWindows(mine).firstObject;
    if (!kind || !w) { [gFx removeFromSuperview]; gFx = nil; return; }
    if (gFx && gFx.superview == w && gFx.tag == kind) { [w bringSubviewToFront:gFx]; return; }
    [gFx removeFromSuperview];
    gFx = [[FBSFx alloc] initWithFrame:w.bounds];
    gFx.userInteractionEnabled = NO;
    gFx.tag = kind;
    NSArray *glyph = @[@"", @"❄", @"♥", @"✦", @"✿"];
    NSArray *tint = @[UIColor.clearColor, UIColor.systemTealColor, UIColor.systemPinkColor, UIColor.systemYellowColor, UIColor.systemPurpleColor];
    UIImage *img = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 24)] imageWithActions:^(UIGraphicsImageRendererContext *c) {
        [[glyph[kind] stringByAppendingString:@"\uFE0E"] drawAtPoint:CGPointMake(2, 0)
            withAttributes:@{NSFontAttributeName: [UIFont systemFontOfSize:20], NSForegroundColorAttributeName: tint[kind]}];
    }];
    CAEmitterLayer *e = [CAEmitterLayer layer];
    e.emitterShape = kCAEmitterLayerLine;
    e.emitterPosition = CGPointMake(w.bounds.size.width / 2, -20);
    e.emitterSize = CGSizeMake(w.bounds.size.width, 1);
    CAEmitterCell *c = [CAEmitterCell emitterCell];
    c.contents = (id)img.CGImage;
    c.contentsScale = img.scale;
    c.birthRate = 6;
    c.lifetime = 14;
    c.velocity = 70;
    c.velocityRange = 40;
    c.emissionLongitude = M_PI;
    c.emissionRange = .4;
    c.spinRange = 2;
    c.scale = .8;
    c.scaleRange = .4;
    e.emitterCells = @[c];
    [gFx.layer addSublayer:e];
    [w addSubview:gFx];
}

#pragma mark - Menu ZypainFb (an khi chup/ghi man hinh)

@interface FBSWindow : UIWindow
@property (nonatomic, weak) UIView *container;
@end
@implementation FBSWindow
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
    UIView *h = [super hitTest:p withEvent:e];
    if (h == self || h == self.rootViewController.view || h == self.container) return nil;
    return h;
}
@end

@interface FBSCell : UICollectionViewCell
@end
@implementation FBSCell
@end

static CAGradientLayer *FBSBar(CGRect f, NSArray *colors) {
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = f;
    g.colors = colors;
    g.startPoint = CGPointMake(0, 0);
    g.endPoint = CGPointMake(1, 1);
    return g;
}

@interface FBSMenu : NSObject <UITextFieldDelegate, UICollectionViewDataSource, UICollectionViewDelegate, UIPickerViewDataSource, UIPickerViewDelegate>
@property (nonatomic, strong) FBSWindow *window;
@property (nonatomic, strong) UITextField *secure;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UIButton *button;
@property (nonatomic, strong) NSArray<UIView *> *pages;
@property (nonatomic, strong) UICollectionView *grid, *colors;
@property (nonatomic, strong) CAGradientLayer *mixBar;
@property (nonatomic) NSInteger ticks;
@property (nonatomic, strong) NSArray<NSString *> *codes;
@property (nonatomic, strong) UIPickerView *picker;
@end

@implementation FBSMenu

- (BOOL)setup {
    UIWindowScene *scene = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes)
        if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive) scene = (UIWindowScene *)s;
    CGRect b = UIScreen.mainScreen.bounds;

    // Lop canvas cua o mat khau khong xuat hien trong anh chup / video
    self.secure = [[UITextField alloc] initWithFrame:b];
    self.secure.secureTextEntry = YES;
    [self.secure layoutIfNeeded];
    UIView *canvas = self.secure.subviews.firstObject;
    if (!canvas) return NO;

    self.window = [[FBSWindow alloc] initWithFrame:b];
    if (scene) self.window.windowScene = scene;
    self.window.windowLevel = UIWindowLevelAlert + 10;
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = UIColor.clearColor;
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    for (UIView *x in [canvas.subviews copy]) [x removeFromSuperview];
    [canvas removeFromSuperview];
    canvas.translatesAutoresizingMaskIntoConstraints = YES;
    canvas.frame = b;
    canvas.userInteractionEnabled = YES;
    [self.window.rootViewController.view addSubview:canvas];
    self.window.container = canvas;

    NSArray *brand = @[(id)FBSHex(0xFF0080).CGColor, (id)FBSHex(0x7928CA).CGColor, (id)FBSHex(0x00C6FF).CGColor];
    self.button = [UIButton buttonWithType:UIButtonTypeCustom];
    self.button.frame = CGRectMake(12, 140, 52, 52);
    CAGradientLayer *bg = FBSBar(self.button.bounds, brand);
    bg.cornerRadius = 26;
    [self.button.layer insertSublayer:bg atIndex:0];
    UILabel *z = [self label:@"Z" frame:self.button.bounds size:26];
    z.textAlignment = NSTextAlignmentCenter;
    [self.button addSubview:z];
    [self.button addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    [self.button addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];

    CGFloat w = MIN(360, b.size.width - 16), h = MIN(580, b.size.height - 110);
    self.panel = [[UIView alloc] initWithFrame:CGRectMake((b.size.width - w) / 2, (b.size.height - h) / 2 + 20, w, h)];
    self.panel.backgroundColor = FBSHex(0x12121C);
    self.panel.layer.cornerRadius = 24;
    self.panel.layer.borderWidth = 1;
    self.panel.layer.borderColor = FBSHex(0x7928CA).CGColor;
    self.panel.clipsToBounds = YES;
    self.panel.hidden = YES;
    [canvas addSubview:self.panel];
    [canvas addSubview:self.button];

    [self.panel.layer addSublayer:FBSBar(CGRectMake(0, 0, w, 54), brand)];
    [self.panel addSubview:[self label:@"✦ ZypainFb" frame:CGRectMake(18, 0, w - 80, 54) size:24]];
    [self.panel addSubview:[self button:@"✕" frame:CGRectMake(w - 52, 7, 40, 40) action:@selector(toggle) tag:0]];
    UISegmentedControl *tabs = [self seg:@[@"Khung", @"Tên", @"Màu", @"Thêm", @"Ngữ"] key:@"fbs_tab" frame:CGRectMake(10, 62, w - 20, 34)];
    [self.panel addSubview:tabs];

    CGFloat ph = h - 104, cw = w - 20;
    NSMutableArray *pages = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        UIView *p = [[UIView alloc] initWithFrame:CGRectMake(10, 104, cw, ph)];
        [self.panel addSubview:p];
        [pages addObject:p];
    }
    self.pages = pages;

    // Trang 1: kho khung
    UIView *p = pages[0];
    [p addSubview:[self seg:@[@"○", @"◎", @"┄", @"⋯", @"≈", @"✽", @"✴", @"❀", @"⬡", @"◔"] key:@"fbs_shape" frame:CGRectMake(0, 0, cw, 30)]];
    [p addSubview:[self seg:@[@"∅", @"✦", @"♥", @"✿", @"♛", @"❄", @"●", @"★"] key:@"fbs_deco" frame:CGRectMake(0, 36, cw, 30)]];
    self.grid = [self collection:CGRectMake(0, 72, cw, ph - 112) item:floor((cw - 24) / 4)];
    [p addSubview:self.grid];
    CGFloat bw = cw / 4;
    [p addSubview:[self button:@"Tắt" frame:CGRectMake(0, ph - 36, bw, 30) action:@selector(ring:) tag:0]];
    [p addSubview:[self button:@"🐉 Rồng" frame:CGRectMake(bw, ph - 36, bw, 30) action:@selector(ring:) tag:2]];
    [p addSubview:[self button:@"🎲" frame:CGRectMake(2 * bw, ph - 36, bw, 30) action:@selector(dice) tag:0]];
    [p addSubview:[self button:@"📌 Avatar" frame:CGRectMake(3 * bw, ph - 36, bw, 30) action:@selector(startPick:) tag:0]];

    // Trang 2: ten
    p = pages[1];
    [p addSubview:[self field:@"Tên thật đang hiện" key:@"fbs_real" y:0 width:cw]];
    [p addSubview:[self field:@"Biệt danh muốn hiện" key:@"fbs_nick" y:46 width:cw]];
    [p addSubview:[self button:@"📌 Chạm chọn tên trên màn hình" frame:CGRectMake(0, 94, cw, 36) action:@selector(startPick:) tag:1]];
    [p addSubview:[self label:@"Kiểu chữ" frame:CGRectMake(0, 140, cw, 20) size:13]];
    [p addSubview:[self seg:@[@"Đậm", @"Bay", @"Máy", @"Code", @"Tròn", @"Phấn"] key:@"fbs_font" frame:CGRectMake(0, 164, cw, 32)]];
    [p addSubview:[self label:@"Hiệu ứng" frame:CGRectMake(0, 206, cw, 20) size:13]];
    [p addSubview:[self seg:@[@"Chạy màu", @"Nhấp nháy", @"Nảy", @"Lắc"] key:@"fbs_fx" frame:CGRectMake(0, 230, cw, 32)]];

    // Trang 3: mau
    p = pages[2];
    [p addSubview:[self label:@"60 bộ màu (dùng cho khung và tên)" frame:CGRectMake(0, 0, cw, 20) size:13]];
    self.colors = [self collection:CGRectMake(0, 26, cw, ph - 190) item:floor((cw - 40) / 6)];
    [p addSubview:self.colors];
    [p addSubview:[self label:@"Tự pha 3 màu" frame:CGRectMake(0, ph - 158, cw - 60, 30) size:14]];
    [p addSubview:[self toggle:@"fbs_custom" frame:CGRectMake(cw - 52, ph - 158, 52, 30)]];
    self.mixBar = FBSBar(CGRectMake(0, ph - 122, cw, 12), @[]);
    self.mixBar.cornerRadius = 6;
    [p.layer addSublayer:self.mixBar];
    for (int i = 0; i < 3; i++)
        [p addSubview:[self slider:[NSString stringWithFormat:@"fbs_h%d", i] min:0 max:1 def:i * .33 frame:CGRectMake(0, ph - 104 + i * 32, cw, 28)]];

    // Trang 4: them
    p = pages[3];
    [p addSubview:[self label:@"Giao diện (FB đang tối thì để Gốc)" frame:CGRectMake(0, 0, cw, 20) size:13]];
    [p addSubview:[self seg:@[@"Gốc", @"Trắng", @"Đen"] key:@"fbs_theme" frame:CGRectMake(0, 24, cw, 30)]];
    [p addSubview:[self label:@"Mưa hiệu ứng" frame:CGRectMake(0, 60, cw, 20) size:13]];
    [p addSubview:[self seg:@[@"Tắt", @"❄", @"♥", @"✦", @"✿"] key:@"fbs_rain" frame:CGRectMake(0, 84, cw, 30)]];
    NSArray *rows = @[@[@"Cỡ khung", @"fbs_size", @.7, @1.4, @1], @[@"Lệch ngang", @"fbs_dx", @-40, @40, @0],
                      @[@"Lệch dọc", @"fbs_dy", @-40, @40, @0], @[@"Tốc độ", @"fbs_speed", @.2, @3, @1],
                      @[@"Độ mờ nút Z", @"fbs_alpha", @.15, @1, @1]];
    CGFloat y = 122;
    for (NSArray *r in rows) {
        [p addSubview:[self label:r[0] frame:CGRectMake(0, y, 100, 30) size:13]];
        [p addSubview:[self slider:r[1] min:[r[2] floatValue] max:[r[3] floatValue] def:[r[4] floatValue] frame:CGRectMake(104, y, cw - 104, 30)]];
        y += 34;
    }
    [p addSubview:[self label:@"Tự đổi khung mỗi 5 giây" frame:CGRectMake(0, y, cw - 60, 30) size:13]];
    [p addSubview:[self toggle:@"fbs_auto" frame:CGRectMake(cw - 52, y, 52, 30)]];
    [p addSubview:[self button:@"Đặt lại tất cả" frame:CGRectMake(0, y + 38, cw, 32) action:@selector(reset) tag:0]];

    // Trang 5: ngon ngu
    p = pages[4];
    [p addSubview:[self label:@"Ngôn ngữ tự chế" frame:CGRectMake(0, 0, cw, 20) size:13]];
    [p addSubview:[self seg:@[@"Tắt", @"Teen", @"1337", @"Ngược", @"ɴʜỏ", @"Ⓑóng", @"Mèo"] key:@"fbs_lang" frame:CGRectMake(0, 26, cw, 32)]];
    [p addSubview:[self label:@"Ngôn ngữ có sẵn trong app" frame:CGRectMake(0, 72, cw, 20) size:13]];
    NSMutableArray *codes = [NSMutableArray array];
    for (NSString *code in [NSBundle.mainBundle.localizations sortedArrayUsingSelector:@selector(compare:)])
        if (![code isEqualToString:@"Base"]) [codes addObject:code];
    self.codes = codes;
    self.picker = [[UIPickerView alloc] initWithFrame:CGRectMake(0, 96, cw, 180)];
    self.picker.dataSource = self;
    self.picker.delegate = self;
    [p addSubview:self.picker];
    [p addSubview:[self button:@"Áp dụng (rồi tắt app, mở lại)" frame:CGRectMake(0, 284, cw, 36) action:@selector(setLanguage) tag:0]];
    [p addSubview:[self button:@"Theo ngôn ngữ của máy" frame:CGRectMake(0, 328, cw, 36) action:@selector(clearLanguage) tag:0]];

    self.window.hidden = NO;
    [self refresh];
    return YES;
}

#pragma mark Thanh phan

- (UILabel *)label:(NSString *)t frame:(CGRect)f size:(CGFloat)size {
    UILabel *l = [[UILabel alloc] initWithFrame:f];
    l.text = t;
    l.textColor = UIColor.whiteColor;
    l.font = [UIFont systemFontOfSize:size weight:UIFontWeightBold];
    return l;
}
- (UIButton *)button:(NSString *)t frame:(CGRect)f action:(SEL)a tag:(NSInteger)tag {
    UIButton *x = [UIButton buttonWithType:UIButtonTypeCustom];
    x.frame = CGRectInset(f, 2, 0);
    x.tag = tag;
    x.backgroundColor = [UIColor colorWithWhite:1 alpha:.12];
    x.layer.cornerRadius = 10;
    x.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    [x setTitle:t forState:UIControlStateNormal];
    [x addTarget:self action:a forControlEvents:UIControlEventTouchUpInside];
    return x;
}
- (UISegmentedControl *)seg:(NSArray *)items key:(NSString *)key frame:(CGRect)f {
    UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:items];
    s.frame = f;
    s.selectedSegmentIndex = [UD integerForKey:key];
    s.selectedSegmentTintColor = FBSHex(0x7928CA);
    s.accessibilityIdentifier = key;
    [s addTarget:self action:@selector(changed:) forControlEvents:UIControlEventValueChanged];
    return s;
}
- (UISlider *)slider:(NSString *)key min:(float)lo max:(float)hi def:(float)def frame:(CGRect)f {
    UISlider *s = [[UISlider alloc] initWithFrame:f];
    s.minimumValue = lo;
    s.maximumValue = hi;
    s.value = [UD objectForKey:key] ? [UD floatForKey:key] : def;
    s.minimumTrackTintColor = FBSHex(0xFF0080);
    s.accessibilityIdentifier = key;
    [s addTarget:self action:@selector(slid:) forControlEvents:UIControlEventValueChanged];
    return s;
}
- (UISwitch *)toggle:(NSString *)key frame:(CGRect)f {
    UISwitch *s = [[UISwitch alloc] initWithFrame:f];
    s.on = [UD boolForKey:key];
    s.onTintColor = FBSHex(0x7928CA);
    s.accessibilityIdentifier = key;
    [s addTarget:self action:@selector(switched:) forControlEvents:UIControlEventValueChanged];
    return s;
}
- (UITextField *)field:(NSString *)hint key:(NSString *)key y:(CGFloat)y width:(CGFloat)w {
    UITextField *t = [[UITextField alloc] initWithFrame:CGRectMake(0, y, w, 38)];
    t.placeholder = hint;
    t.text = [UD stringForKey:key];
    t.borderStyle = UITextBorderStyleRoundedRect;
    t.accessibilityIdentifier = key;
    t.delegate = self;
    [t addTarget:self action:@selector(typed:) forControlEvents:UIControlEventEditingChanged];
    return t;
}
- (UICollectionView *)collection:(CGRect)f item:(CGFloat)side {
    UICollectionViewFlowLayout *flow = [UICollectionViewFlowLayout new];
    flow.itemSize = CGSizeMake(side, side);
    flow.minimumInteritemSpacing = 8;
    flow.minimumLineSpacing = 8;
    UICollectionView *c = [[UICollectionView alloc] initWithFrame:f collectionViewLayout:flow];
    c.backgroundColor = UIColor.clearColor;
    c.dataSource = self;
    c.delegate = self;
    [c registerClass:[FBSCell class] forCellWithReuseIdentifier:@"c"];
    return c;
}

#pragma mark Luoi khung va mau

- (NSInteger)frameIndex:(NSInteger)pal {
    return pal + FBS_PALS * [UD integerForKey:@"fbs_shape"] + FBS_PALS * 10 * [UD integerForKey:@"fbs_deco"];
}
- (NSInteger)collectionView:(UICollectionView *)c numberOfItemsInSection:(NSInteger)s { return FBS_PALS; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)c cellForItemAtIndexPath:(NSIndexPath *)ip {
    UICollectionViewCell *cell = [c dequeueReusableCellWithReuseIdentifier:@"c" forIndexPath:ip];
    for (CALayer *l in [cell.contentView.layer.sublayers copy]) [l removeFromSuperlayer];
    CGFloat side = cell.bounds.size.width;
    BOOL chosen;
    if (c == self.grid) {
        NSInteger idx = [self frameIndex:ip.item];
        [cell.contentView.layer addSublayer:FBSMakeFrame(idx, side)];
        chosen = [UD integerForKey:@"fbs_ring"] == 1 && [UD integerForKey:@"fbs_frame"] == idx;
    } else {
        CAGradientLayer *g = FBSBar(CGRectInset(cell.bounds, 3, 3), FBSPalette(ip.item, NO));
        g.cornerRadius = g.frame.size.width / 2;
        [cell.contentView.layer addSublayer:g];
        chosen = [UD integerForKey:@"fbs_npal"] == ip.item;
    }
    cell.contentView.layer.cornerRadius = 12;
    cell.contentView.backgroundColor = chosen ? [UIColor colorWithWhite:1 alpha:.22] : UIColor.clearColor;
    return cell;
}
- (void)collectionView:(UICollectionView *)c didSelectItemAtIndexPath:(NSIndexPath *)ip {
    if (c == self.grid) {
        [UD setInteger:[self frameIndex:ip.item] forKey:@"fbs_frame"];
        [UD setInteger:1 forKey:@"fbs_ring"];
    } else {
        [UD setInteger:ip.item forKey:@"fbs_npal"];
        // doi mau cho ca khung dang chon
        NSInteger f = [UD integerForKey:@"fbs_frame"];
        [UD setInteger:f - f % FBS_PALS + ip.item forKey:@"fbs_frame"];
        [UD setBool:NO forKey:@"fbs_custom"];
    }
    [self refresh];
}

#pragma mark Ngon ngu app

- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)p { return 1; }
- (NSInteger)pickerView:(UIPickerView *)p numberOfRowsInComponent:(NSInteger)c { return self.codes.count; }
- (NSString *)pickerView:(UIPickerView *)p titleForRow:(NSInteger)row forComponent:(NSInteger)c {
    NSString *code = self.codes[row];
    return [[NSLocale localeWithLocaleIdentifier:code] localizedStringForLocaleIdentifier:code] ?: code;
}
- (void)setLanguage {
    if (!self.codes.count) return;
    [UD setObject:@[self.codes[[self.picker selectedRowInComponent:0]]] forKey:@"AppleLanguages"];
    [UD setBool:YES forKey:@"fbs_setLang"];
}
- (void)clearLanguage {
    [UD removeObjectForKey:@"AppleLanguages"];
    [UD removeObjectForKey:@"fbs_setLang"];
}

#pragma mark Su kien

- (void)refresh {
    NSInteger tab = [UD integerForKey:@"fbs_tab"];
    for (NSInteger i = 0; i < (NSInteger)self.pages.count; i++) self.pages[i].hidden = i != tab;
    [self.grid reloadData];
    [self.colors reloadData];
    self.mixBar.colors = FBSPalette(0, YES);
    self.button.alpha = [UD objectForKey:@"fbs_alpha"] ? [UD floatForKey:@"fbs_alpha"] : 1;
    [self tick];
}
- (void)changed:(UISegmentedControl *)s { [UD setInteger:s.selectedSegmentIndex forKey:s.accessibilityIdentifier]; [self refresh]; }
- (void)slid:(UISlider *)s {
    [UD setFloat:s.value forKey:s.accessibilityIdentifier];
    self.mixBar.colors = FBSPalette(0, YES);
    self.button.alpha = [UD objectForKey:@"fbs_alpha"] ? [UD floatForKey:@"fbs_alpha"] : 1;
    [self tick];
}
- (void)switched:(UISwitch *)s { [UD setBool:s.on forKey:s.accessibilityIdentifier]; [self refresh]; }
- (void)typed:(UITextField *)t { [UD setObject:t.text forKey:t.accessibilityIdentifier]; }
- (void)textFieldDidBeginEditing:(UITextField *)t { [self.window makeKeyWindow]; }
- (void)textFieldDidEndEditing:(UITextField *)t { [FBSAppWindows(self.window).firstObject makeKeyWindow]; }
- (BOOL)textFieldShouldReturn:(UITextField *)t { [t resignFirstResponder]; [self tick]; return YES; }
- (void)ring:(UIButton *)x { [UD setInteger:x.tag forKey:@"fbs_ring"]; [self refresh]; }
- (void)dice {
    [UD setInteger:arc4random_uniform(FBS_COUNT) forKey:@"fbs_frame"];
    [UD setInteger:1 forKey:@"fbs_ring"];
    [self refresh];
}
- (void)reset {
    if ([UD boolForKey:@"fbs_setLang"]) [UD removeObjectForKey:@"AppleLanguages"];
    for (NSString *k in [UD dictionaryRepresentation].allKeys)
        if ([k hasPrefix:@"fbs_"]) [UD removeObjectForKey:k];
    gTarget[0] = nil;
    gTarget[1] = nil;
    [self.panel endEditing:YES];
    self.panel.hidden = YES;
    [self tick];
}
- (void)startPick:(UIButton *)x {
    [self.panel endEditing:YES];
    self.panel.hidden = YES;
    UILabel *cover = [self label:x.tag == 0 ? @"Chạm vào GIỮA avatar" : @"Chạm vào TÊN của bạn" frame:self.button.superview.bounds size:20];
    cover.textAlignment = NSTextAlignmentCenter;
    cover.backgroundColor = [UIColor colorWithWhite:0 alpha:.3];
    cover.userInteractionEnabled = YES;
    cover.tag = x.tag;
    [cover addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(picked:)]];
    [self.button.superview addSubview:cover];
}
- (void)picked:(UITapGestureRecognizer *)g {
    NSInteger kind = g.view.tag;
    CALayer *l = FBSPick(kind, [g locationInView:nil], self.window);
    [g.view removeFromSuperview];
    if (!l) { self.panel.hidden = NO; return; }
    gTarget[kind] = l;
    [UD setObject:FBSKey(l) forKey:kind == 0 ? @"fbs_avKey" : @"fbs_nameKey"];
    if (kind == 0 && [UD integerForKey:@"fbs_ring"] == 0) [UD setInteger:2 forKey:@"fbs_ring"];
    [self tick];
}
- (void)toggle {
    self.panel.hidden = !self.panel.hidden;
    if (self.panel.hidden) [self.panel endEditing:YES];
    [self refresh];
}
- (void)drag:(UIPanGestureRecognizer *)g { g.view.center = [g locationInView:g.view.superview]; }

- (void)timer {
    if ([UD boolForKey:@"fbs_auto"] && ++self.ticks % 7 == 0)
        [UD setInteger:arc4random_uniform(FBS_COUNT) forKey:@"fbs_frame"];
    [self tick];
}
- (void)tick {
    NSInteger theme = [UD integerForKey:@"fbs_theme"];
    for (UIWindow *w in FBSAppWindows(self.window)) {
        w.overrideUserInterfaceStyle = theme == 0 ? UIUserInterfaceStyleUnspecified : UIUserInterfaceStyleLight;
        w.layer.filters = theme == 2 ? FBSDarkFilters() : nil;
        FBSScan(w, theme == 2, NO);
    }
    FBSOverlay(self.window);
    FBSParticles(self.window);
}
@end

static FBSMenu *gMenu;

__attribute__((constructor)) static void FBSInit(void) {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
        object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        if (gMenu) return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (gMenu) return;
            FBSMenu *m = [FBSMenu new];
            if (![m setup]) return;
            gMenu = m;
            [NSTimer scheduledTimerWithTimeInterval:.7 repeats:YES block:^(NSTimer *t) { [gMenu timer]; }];
        });
    }];
}