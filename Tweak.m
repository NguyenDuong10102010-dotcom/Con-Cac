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
    NSInteger fx = [UD integerForKey:@"fbs_fx"], font = [UD integerForKey:@"fbs_font"];
    NSString *nick = [UD stringForKey:@"fbs_nick"] ?: @"";
    NSString *key = [NSString stringWithFormat:@"%@|%ld|%ld|%@", nick, (long)fx, (long)font, NSStringFromCGRect(self.bounds)];
    if ([key isEqualToString:self.key]) return;
    self.key = key;
    CGFloat size = MAX(13, MIN(26, self.bounds.size.height * .72));
    NSArray *names = @[@"", @"SnellRoundhand-Black", @"AmericanTypewriter-Bold", @"Courier-Bold"];
    UIFont *f = font > 0 ? [UIFont fontWithName:names[font] size:size] : nil;
    self.label.font = f ?: [UIFont systemFontOfSize:size weight:UIFontWeightHeavy];
    self.label.text = [NSString stringWithFormat:@"✦ %@ ✦", nick];
    self.grad.frame = self.bounds;
    self.label.frame = self.bounds;
    NSArray *sets = @[
        @[UIColor.systemRedColor, UIColor.systemOrangeColor, UIColor.systemGreenColor, UIColor.systemBlueColor, UIColor.systemPurpleColor],
        @[UIColor.systemPinkColor, UIColor.systemPurpleColor, UIColor.systemTealColor, UIColor.systemPinkColor],
        @[UIColor.systemRedColor, UIColor.systemOrangeColor, UIColor.systemYellowColor, UIColor.systemRedColor]];
    NSMutableArray *a = [NSMutableArray array], *b = [NSMutableArray array];
    for (UIColor *c in sets[fx]) [a addObject:(id)c.CGColor];
    [b addObjectsFromArray:[a subarrayWithRange:NSMakeRange(1, a.count - 1)]];
    [b addObject:a[0]];
    self.grad.colors = a;
    CABasicAnimation *an = [CABasicAnimation animationWithKeyPath:@"colors"];
    an.toValue = b;
    an.duration = 1.2;
    an.autoreverses = YES;
    an.repeatCount = HUGE_VALF;
    an.removedOnCompletion = NO;
    [self.grad addAnimation:an forKey:@"c"];
}
@end

#pragma mark - Kho 1600 khung: 20 mau x 10 dang x 8 hoa tiet

#define FBS_COUNT 1600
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
    NSInteger pal = idx % 20, shape = (idx / 20) % 10, deco = (idx / 200) % 8;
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
    id a = (id)FBSHex(kPal[pal][0]).CGColor, b = (id)FBSHex(kPal[pal][1]).CGColor, c = (id)FBSHex(kPal[pal][2]).CGColor;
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
        t.foregroundColor = FBSHex(kPal[pal][i % 3]).CGColor;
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
    return [l.delegate isKindOfClass:[FBSDragon class]] || [l.delegate isKindOfClass:[FBSBadge class]];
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
        gFrame.bounds = CGRectMake(0, 0, r.size.width, r.size.width);
        gFrame.center = CGPointMake(CGRectGetMidX(r), CGRectGetMidY(r));
        gFrame.layer.filters = FBSNeedsInvert(host) ? FBSDarkFilters() : nil;
        NSInteger idx = MAX(0, MIN(FBS_COUNT - 1, [UD integerForKey:@"fbs_frame"]));
        NSString *style = [NSString stringWithFormat:@"%ld|%ld|%.0f", (long)mode, (long)idx, r.size.width];
        if (![style isEqualToString:gFrame.accessibilityIdentifier]) {
            gFrame.accessibilityIdentifier = style;
            for (CALayer *l in [gFrame.layer.sublayers copy]) [l removeFromSuperlayer];
            [gFrame.layer removeAllAnimations];
            gFrame.image = mode == 2 ? img : nil;
            if (mode == 1) [gFrame.layer addSublayer:FBSMakeFrame(idx, r.size.width)];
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

static void FBSScan(UIView *v, BOOL dark, BOOL insideImage) {
    if ([v isKindOfClass:[FBSBadge class]] || [v isKindOfClass:[FBSDragon class]]) return;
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

#pragma mark - Menu an khi chup/ghi man hinh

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

@interface FBSMenu : NSObject <UITextFieldDelegate>
@property (nonatomic, strong) FBSWindow *window;
@property (nonatomic, strong) UITextField *secure, *real, *nick;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UIButton *button;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UILabel *frameLabel;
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
    if (!canvas) return NO; // khong an duoc thi khong hien menu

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
    canvas.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    canvas.userInteractionEnabled = YES;
    [self.window.rootViewController.view addSubview:canvas];
    self.window.container = canvas;

    self.button = [UIButton buttonWithType:UIButtonTypeCustom];
    self.button.frame = CGRectMake(12, 140, 48, 48);
    self.button.backgroundColor = [UIColor colorWithRed:.35 green:.4 blue:.95 alpha:1];
    self.button.layer.cornerRadius = 24;
    [self.button setTitle:@"✦" forState:UIControlStateNormal];
    [self.button addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    [self.button addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]];
    [canvas addSubview:self.button];

    CGFloat w = MIN(320, b.size.width - 32);
    self.panel = [[UIView alloc] initWithFrame:CGRectMake((b.size.width - w) / 2, 70, w, 500)];
    self.panel.backgroundColor = [UIColor colorWithRed:.17 green:.18 blue:.2 alpha:.98];
    self.panel.layer.cornerRadius = 18;
    self.panel.hidden = YES;
    [canvas addSubview:self.panel];

    UIStackView *st = [[UIStackView alloc] initWithFrame:CGRectInset(self.panel.bounds, 14, 14)];
    st.axis = UILayoutConstraintAxisVertical;
    st.distribution = UIStackViewDistributionEqualSpacing;
    [self.panel addSubview:st];

    UILabel *title = [UILabel new];
    title.text = @"✦ FBStyle";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont boldSystemFontOfSize:18];
    [st addArrangedSubview:title];
    [st addArrangedSubview:[self seg:@[@"Gốc", @"Trắng", @"Đen"] key:@"fbs_theme"]];
    self.real = [self field:@"Tên đang hiện của bạn" key:@"fbs_real"];
    self.nick = [self field:@"Biệt danh muốn hiện" key:@"fbs_nick"];
    [st addArrangedSubview:self.real];
    [st addArrangedSubview:self.nick];
    [st addArrangedSubview:[self seg:@[@"Đậm", @"Bay bướm", @"Máy chữ", @"Code"] key:@"fbs_font"]];
    [st addArrangedSubview:[self seg:@[@"Cầu vồng", @"Neon", @"Lửa"] key:@"fbs_fx"]];
    [st addArrangedSubview:[self seg:@[@"Tắt", @"Kho 1600", @"Rồng vàng"] key:@"fbs_ring"]];

    self.slider = [UISlider new];
    self.slider.maximumValue = FBS_COUNT - 1;
    self.slider.value = [UD integerForKey:@"fbs_frame"];
    [self.slider addTarget:self action:@selector(slid:) forControlEvents:UIControlEventValueChanged];
    [st addArrangedSubview:self.slider];

    self.frameLabel = [UILabel new];
    self.frameLabel.textColor = UIColor.whiteColor;
    self.frameLabel.textAlignment = NSTextAlignmentCenter;
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self btn:@"◀" tag:-1], self.frameLabel, [self btn:@"🎲" tag:0], [self btn:@"▶" tag:1]]];
    row.distribution = UIStackViewDistributionFillEqually;
    [st addArrangedSubview:row];
    [self pick:(NSInteger)self.slider.value];

    UIStackView *pickRow = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self pickButton:@"📌 Chọn avatar" kind:0], [self pickButton:@"📌 Chọn tên" kind:1]]];
    pickRow.distribution = UIStackViewDistributionFillEqually;
    [st addArrangedSubview:pickRow];

    self.window.hidden = NO;
    return YES;
}

- (UIButton *)pickButton:(NSString *)title kind:(NSInteger)kind {
    UIButton *x = [UIButton buttonWithType:UIButtonTypeSystem];
    [x setTitle:title forState:UIControlStateNormal];
    x.tag = kind;
    [x addTarget:self action:@selector(startPick:) forControlEvents:UIControlEventTouchUpInside];
    return x;
}
- (void)startPick:(UIButton *)x {
    [self.panel endEditing:YES];
    self.panel.hidden = YES;
    UILabel *cover = [[UILabel alloc] initWithFrame:self.button.superview.bounds];
    cover.text = x.tag == 0 ? @"Chạm vào GIỮA avatar" : @"Chạm vào TÊN của bạn";
    cover.textColor = UIColor.whiteColor;
    cover.font = [UIFont boldSystemFontOfSize:20];
    cover.textAlignment = NSTextAlignmentCenter;
    cover.backgroundColor = [UIColor colorWithWhite:0 alpha:.25];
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

- (UIButton *)btn:(NSString *)title tag:(NSInteger)tag {
    UIButton *x = [UIButton buttonWithType:UIButtonTypeSystem];
    [x setTitle:title forState:UIControlStateNormal];
    x.tag = tag;
    [x addTarget:self action:@selector(step:) forControlEvents:UIControlEventTouchUpInside];
    return x;
}
- (void)pick:(NSInteger)i {
    i = (i + FBS_COUNT) % FBS_COUNT;
    [UD setInteger:i forKey:@"fbs_frame"];
    self.slider.value = i;
    self.frameLabel.text = [NSString stringWithFormat:@"#%ld", (long)i + 1];
}
- (void)slid:(UISlider *)x { [self pick:(NSInteger)x.value]; }
- (void)step:(UIButton *)x {
    NSInteger i = x.tag ? [UD integerForKey:@"fbs_frame"] + x.tag : arc4random_uniform(FBS_COUNT);
    [UD setInteger:1 forKey:@"fbs_ring"];
    for (UIView *view in self.slider.superview.subviews)
        if ([view.accessibilityIdentifier isEqualToString:@"fbs_ring"]) ((UISegmentedControl *)view).selectedSegmentIndex = 1;
    [self pick:i];
    [self tick];
}

- (UISegmentedControl *)seg:(NSArray *)items key:(NSString *)key {
    UISegmentedControl *s = [[UISegmentedControl alloc] initWithItems:items];
    s.selectedSegmentIndex = [UD integerForKey:key];
    s.accessibilityIdentifier = key;
    [s addTarget:self action:@selector(changed:) forControlEvents:UIControlEventValueChanged];
    return s;
}
- (UITextField *)field:(NSString *)hint key:(NSString *)key {
    UITextField *t = [UITextField new];
    t.placeholder = hint;
    t.text = [UD stringForKey:key];
    t.borderStyle = UITextBorderStyleRoundedRect;
    t.accessibilityIdentifier = key;
    t.delegate = self;
    [t addTarget:self action:@selector(typed:) forControlEvents:UIControlEventEditingChanged];
    return t;
}
- (void)changed:(UISegmentedControl *)s { [UD setInteger:s.selectedSegmentIndex forKey:s.accessibilityIdentifier]; [self tick]; }
- (void)typed:(UITextField *)t { [UD setObject:t.text forKey:t.accessibilityIdentifier]; }
- (void)textFieldDidBeginEditing:(UITextField *)t { [self.window makeKeyWindow]; }
- (BOOL)textFieldShouldReturn:(UITextField *)t { [t resignFirstResponder]; [self tick]; return YES; }
- (void)toggle {
    self.panel.hidden = !self.panel.hidden;
    if (self.panel.hidden) { [self.panel endEditing:YES]; [self tick]; }
}
- (void)drag:(UIPanGestureRecognizer *)g {
    g.view.center = [g locationInView:g.view.superview];
}

- (void)tick {
    NSInteger theme = [UD integerForKey:@"fbs_theme"];
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) {
            if (w == self.window || [NSStringFromClass(w.class) containsString:@"Keyboard"]) continue;
            // Den = ep app ve sang roi dao mau
            w.overrideUserInterfaceStyle = theme == 0 ? UIUserInterfaceStyleUnspecified : UIUserInterfaceStyleLight;
            w.layer.filters = theme == 2 ? FBSDarkFilters() : nil;
            FBSScan(w, theme == 2, NO);
        }
    }
    FBSOverlay(self.window);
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
            [NSTimer scheduledTimerWithTimeInterval:.7 repeats:YES block:^(NSTimer *t) { [gMenu tick]; }];
        });
    }];
}