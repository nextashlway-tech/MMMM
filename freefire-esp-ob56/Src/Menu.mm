#import "Menu.h"
#import "Config.h"
#import <UIKit/UIKit.h>

static UIButton *gFab = nil;
static UIView   *gPanel = nil;
static UIButton *gAimBtn = nil;
static UILabel  *gFovLbl = nil;
static UILabel  *gSmoothLbl = nil;
static bool      gOpen = false;

@interface FFMenuCtl : NSObject
- (void)panFab:(UIPanGestureRecognizer *)g;
- (void)onToggle:(UISwitch *)sw;
- (void)onSlider:(UISlider *)sl;
- (void)aimDown;
- (void)aimUp;
- (void)togglePanel;
@end

static FFMenuCtl *gCtl = nil;

static void SyncAimBtn(void) {
    if (gAimBtn) gAimBtn.hidden = !(gCfg.aimEnabled && gCfg.aimHold);
}

static UISwitch *AddToggle(UIView *panel, NSString *title, BOOL on, NSInteger tag, CGFloat y) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 150, 28)];
    l.text = title;
    l.textColor = [UIColor colorWithWhite:0.95 alpha:1];
    l.font = [UIFont systemFontOfSize:14];
    [panel addSubview:l];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(164, y - 3, 51, 31)];
    sw.on = on;
    sw.tag = tag;
    sw.transform = CGAffineTransformMakeScale(0.8, 0.8);
    [sw addTarget:gCtl action:@selector(onToggle:) forControlEvents:UIControlEventValueChanged];
    [panel addSubview:sw];
    return sw;
}

static UISlider *AddSlider(UIView *panel, NSString *title, float mn, float mx,
                           float cur, NSInteger tag, CGFloat y) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 206, 18)];
    l.text = [NSString stringWithFormat:@"%@  (%.2f)", title, cur];
    l.textColor = [UIColor colorWithWhite:0.9 alpha:1];
    l.font = [UIFont systemFontOfSize:12];
    [panel addSubview:l];

    if (tag == 21) gFovLbl = l;
    else if (tag == 22) gSmoothLbl = l;

    UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(14, y + 18, 206, 24)];
    s.minimumValue = mn;
    s.maximumValue = mx;
    s.value = cur;
    s.tag = tag;
    [s addTarget:gCtl action:@selector(onSlider:) forControlEvents:UIControlEventValueChanged];
    [panel addSubview:s];
    return s;
}

@implementation FFMenuCtl {
    BOOL _dragged;
}

- (void)panFab:(UIPanGestureRecognizer *)g {
    UIView *v = g.view;
    CGPoint t = [g translationInView:v.superview];

    if (g.state == UIGestureRecognizerStateBegan) _dragged = NO;

    if (g.state == UIGestureRecognizerStateChanged) {
        v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
        [g setTranslation:CGPointZero inView:v.superview];
        _dragged = YES;
    } else if (g.state == UIGestureRecognizerStateEnded) {
        if (!_dragged) [self togglePanel];
    }
}

- (void)togglePanel {
    gOpen = !gOpen;
    gPanel.hidden = !gOpen;
}

- (void)onToggle:(UISwitch *)sw {
    switch (sw.tag) {
        case 1: gCfg.espEnabled = sw.on; break;
        case 2: gCfg.espBox     = sw.on; break;
        case 3: gCfg.espLine    = sw.on; break;
        case 4: gCfg.espHealth  = sw.on; break;
        case 5: gCfg.espName    = sw.on; break;
        case 6: gCfg.aimEnabled = sw.on; break;
        case 7: gCfg.aimHold    = sw.on; break;
        case 8: gCfg.aimHead    = sw.on; break;
    }
    SyncAimBtn();
}

- (void)onSlider:(UISlider *)sl {
    if (sl.tag == 21) {
        gCfg.aimFovDeg = sl.value;
        if (gFovLbl) gFovLbl.text = [NSString stringWithFormat:@"FOV°  (%.1f)", sl.value];
    } else if (sl.tag == 22) {
        gCfg.aimSmooth = sl.value;
        if (gSmoothLbl) gSmoothLbl.text = [NSString stringWithFormat:@"Smooth  (%.2f)", sl.value];
    }
}

- (void)aimDown { gAimHeld = true; }
- (void)aimUp   { gAimHeld = false; }

@end

void Menu_Build(UIWindow *win) {
    if (!gCtl) gCtl = [FFMenuCtl new];

    CGRect b = win.bounds;

    // ---- floating button ----
    gFab = [UIButton buttonWithType:UIButtonTypeCustom];
    gFab.frame = CGRectMake(b.size.width - 62, b.size.height * 0.5f - 22, 44, 44);
    gFab.layer.cornerRadius = 22;
    gFab.layer.masksToBounds = YES;
    gFab.backgroundColor = [UIColor colorWithRed:0.08 green:0.45 blue:0.85 alpha:0.9];
    gFab.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [gFab setTitle:@"ESP" forState:UIControlStateNormal];
    [gFab setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:gCtl
                                                                         action:@selector(panFab:)];
    [gFab addGestureRecognizer:pan];
    [win addSubview:gFab];

    // ---- settings panel ----
    gPanel = [[UIView alloc] initWithFrame:CGRectMake(14, 40, 236, 420)];
    gPanel.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.09 alpha:0.92];
    gPanel.layer.cornerRadius = 12;
    gPanel.hidden = YES;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, 210, 24)];
    title.text = @"FF ESP — OB56";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:15];
    [gPanel addSubview:title];

    CGFloat y = 38;
    AddToggle(gPanel, @"ESP",      gCfg.espEnabled, 1, y); y += 36;
    AddToggle(gPanel, @"Box",      gCfg.espBox,     2, y); y += 36;
    AddToggle(gPanel, @"Line",     gCfg.espLine,    3, y); y += 36;
    AddToggle(gPanel, @"HP Bar",   gCfg.espHealth,  4, y); y += 36;
    AddToggle(gPanel, @"Name",     gCfg.espName,    5, y); y += 36;
    AddToggle(gPanel, @"Aimbot",   gCfg.aimEnabled, 6, y); y += 36;
    AddToggle(gPanel, @"Hold AIM", gCfg.aimHold,    7, y); y += 36;
    AddToggle(gPanel, @"Head",     gCfg.aimHead,    8, y); y += 46;

    AddSlider(gPanel, @"FOV°",  1.0f,  40.0f, gCfg.aimFovDeg, 21, y); y += 58;
    AddSlider(gPanel, @"Smooth", 0.05f, 1.0f, gCfg.aimSmooth, 22, y);

    [win addSubview:gPanel];

    // ---- AIM hold button ----
    gAimBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    gAimBtn.frame = CGRectMake(b.size.width - 110, b.size.height - 110, 76, 76);
    gAimBtn.layer.cornerRadius = 38;
    gAimBtn.layer.masksToBounds = YES;
    gAimBtn.backgroundColor = [UIColor colorWithRed:0.9 green:0.2 blue:0.2 alpha:0.75];
    gAimBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [gAimBtn setTitle:@"AIM" forState:UIControlStateNormal];
    [gAimBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [gAimBtn addTarget:gCtl action:@selector(aimDown) forControlEvents:UIControlEventTouchDown];
    [gAimBtn addTarget:gCtl action:@selector(aimUp)
              forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    gAimBtn.hidden = YES;
    [win addSubview:gAimBtn];

    SyncAimBtn();
}
