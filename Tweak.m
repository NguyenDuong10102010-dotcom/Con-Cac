// FBStyle: giao dien trang/den, biet danh hieu ung, khung avatar. Khong can Substrate.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import "dragon.h"

#define UD [NSUserDefaults standardUserDefaults]
static char kBadge, kRing, kInverted;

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

#pragma mark - Khung rong

@interface FBSDragon : UIImageView
@property (nonatomic, weak) UIView *owner;
@end
@implementation FBSDragon
@end
static char kDragon;

static void FBSDragonFrame(UIView *v, BOOL want, BOOL counterInvert) {
    FBSDragon *d = objc_getAssociatedObject(v, &kDragon);
    if (!want || [UD integerForKey:@"fbs_ring"] != 3 || !v.superview) {
        [d removeFromSuperview];
        objc_setAssociatedObject(v, &kDragon, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    static UIImage *img;
    if (!img) img = [UIImage imageWithData:[NSData dataWithBytes:kDragonPNG length:sizeof(kDragonPNG)]];
    if (!d) {
        d = [[FBSDragon alloc] initWithImage:img];
        d.owner = v;
        d.userInteractionEnabled = NO;
        d.isAccessibilityElement = NO;
        objc_setAssociatedObject(v, &kDragon, d, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (d.superview != v.superview) [v.superview addSubview:d];
    [v.superview bringSubviewToFront:d];
    CGFloat side = v.bounds.size.width * 1.5; // long khung vua voi avatar
    d.bounds = CGRectMake(0, 0, side, side);
    d.center = v.center;
    d.hidden = v.hidden;
    d.layer.filters = counterInvert ? FBSDarkFilters() : nil;
    if (![d.layer animationForKey:@"breath"]) {
        CABasicAnimation *an = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        an.toValue = @1.05;
        an.duration = 1.4;
        an.autoreverses = YES;
        an.repeatCount = HUGE_VALF;
        [d.layer addAnimation:an forKey:@"breath"];
    }
}

#pragma mark - Quet giao dien

static void FBSRing(UIView *v, BOOL want) {
    CAGradientLayer *ring = objc_getAssociatedObject(v, &kRing);
    NSInteger style = [UD integerForKey:@"fbs_ring"]; // 0 = tat
    if (!want || style == 0 || style == 3) {
        [ring removeFromSuperlayer];
        objc_setAssociatedObject(v, &kRing, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (ring && ring.superlayer == v.layer && CGRectEqualToRect(ring.frame, v.bounds) && [[ring valueForKey:@"fbsStyle"] integerValue] == style) return;
    [ring removeFromSuperlayer];
    ring = [CAGradientLayer layer];
    ring.frame = v.bounds;
    ring.type = kCAGradientLayerConic;
    ring.startPoint = CGPointMake(.5, .5);
    ring.endPoint = CGPointMake(.5, 0);
    UIColor *a = style == 1 ? UIColor.systemPurpleColor : UIColor.systemYellowColor;
    UIColor *b = style == 1 ? UIColor.systemTealColor : UIColor.systemRedColor;
    ring.colors = @[(id)a.CGColor, (id)b.CGColor, (id)a.CGColor, (id)b.CGColor, (id)a.CGColor];
    [ring setValue:@(style) forKey:@"fbsStyle"];
    CAShapeLayer *mask = [CAShapeLayer layer];
    CGFloat w = MAX(3, v.bounds.size.width * .07);
    mask.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(v.bounds, w / 2, w / 2)].CGPath;
    mask.lineWidth = w;
    mask.fillColor = UIColor.clearColor.CGColor;
    mask.strokeColor = UIColor.blackColor.CGColor;
    // Xoay mau, giu nguyen vong mask
    CAKeyframeAnimation *k = [CAKeyframeAnimation animationWithKeyPath:@"endPoint"];
    k.values = @[[NSValue valueWithCGPoint:CGPointMake(.5, 0)], [NSValue valueWithCGPoint:CGPointMake(1, .5)],
                 [NSValue valueWithCGPoint:CGPointMake(.5, 1)], [NSValue valueWithCGPoint:CGPointMake(0, .5)],
                 [NSValue valueWithCGPoint:CGPointMake(.5, 0)]];
    k.duration = 2;
    k.repeatCount = HUGE_VALF;
    k.removedOnCompletion = NO;
    [ring addAnimation:k forKey:@"spin"];
    ring.mask = mask;
    ring.zPosition = 999;
    [v.layer addSublayer:ring];
    objc_setAssociatedObject(v, &kRing, ring, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void FBSScan(UIView *v, BOOL dark, BOOL insideImage, BOOL insideAvatar) {
    if ([v isKindOfClass:[FBSBadge class]]) return;
    if ([v isKindOfClass:[FBSDragon class]]) {
        UIView *o = ((FBSDragon *)v).owner;
        if (!o || o.superview != v.superview) [v removeFromSuperview];
        return;
    }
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

    NSString *real = [UD stringForKey:@"fbs_real"] ?: @"";
    NSString *nick = [UD stringForKey:@"fbs_nick"] ?: @"";
    NSString *text = [v isKindOfClass:[UILabel class]] ? ((UILabel *)v).text : v.accessibilityLabel;
    BOOL isName = real.length && nick.length && [text isEqualToString:real] && s.height > 8 && s.height < 70;
    FBSBadge *badge = objc_getAssociatedObject(v, &kBadge);
    if (isName) {
        if (!badge) {
            badge = [[FBSBadge alloc] initWithFrame:v.bounds];
            [v addSubview:badge];
            objc_setAssociatedObject(v, &kBadge, badge, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        badge.frame = v.bounds;
        [v bringSubviewToFront:badge];
        [badge apply];
    } else if (badge) {
        [badge removeFromSuperview];
        objc_setAssociatedObject(v, &kBadge, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    NSString *ax = v.accessibilityLabel.lowercaseString ?: @"";
    BOOL avatar = s.width >= 32 && s.width <= 220 && fabs(s.width - s.height) < 2 &&
        ((real.length && [ax containsString:real.lowercaseString]) ||
         [ax containsString:@"profile picture"] || [ax containsString:@"ảnh đại diện"]);
    BOOL first = avatar && !insideAvatar; // tranh 2 khung long nhau
    FBSRing(v, first);
    FBSDragonFrame(v, first, dark && !insideImage);

    for (UIView *sub in [v.subviews copy]) FBSScan(sub, dark, insideImage || isMedia, insideAvatar || avatar);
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
    self.panel = [[UIView alloc] initWithFrame:CGRectMake((b.size.width - w) / 2, 90, w, 360)];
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
    [st addArrangedSubview:[self seg:@[@"Tắt", @"Galaxy", @"Lửa", @"Rồng vàng"] key:@"fbs_ring"]];

    self.window.hidden = NO;
    return YES;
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
            FBSScan(w, theme == 2, NO, NO);
        }
    }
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
