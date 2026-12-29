#import "Overlay.h"
#import "ESP.h"
#import "Aimbot.h"
#import "IL2CPP.h"
#import "Menu.h"
#import "Offsets.h"
#import "Config.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface ESPView : UIView
@end

@implementation ESPView

- (instancetype)initWithFrame:(CGRect)f {
    self = [super initWithFrame:f];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.userInteractionEnabled = NO;
        self.clearsContextBeforeDrawing = YES;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    ESP_Draw(UIGraphicsGetCurrentContext(), rect.size);
}

@end

static UIWindow      *gWin = nil;
static ESPView       *gView = nil;
static CADisplayLink *gLink = nil;
static id             gDriver = nil;

@interface FFDriver : NSObject
@end

@implementation FFDriver {
    int _frame;
}

- (void)tick {
    _frame++;
    int skip = gCfg.frameSkip < 1 ? 1 : gCfg.frameSkip;
    if (_frame % skip == 0) {
        ESP_Tick();
        Aimbot_Tick();
        [gView setNeedsDisplay];
    }
}

@end

static UIWindowScene *FindScene(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

static void Overlay_Start(void) {
    if (gWin) return;

    UIWindowScene *sc = FindScene();
    if (sc) gWin = [[UIWindow alloc] initWithWindowScene:sc];
    else    gWin = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

    gWin.frame = [UIScreen mainScreen].bounds;
    gWin.windowLevel = UIWindowLevelAlert + 1;
    gWin.backgroundColor = [UIColor clearColor];
    gWin.rootViewController = [UIViewController new];
    gWin.hidden = NO;

    gView = [[ESPView alloc] initWithFrame:gWin.bounds];
    gView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [gWin addSubview:gView];

    ESP_Init();
    Menu_Build(gWin);

    gDriver = [FFDriver new];
    gLink = [CADisplayLink displayLinkWithTarget:gDriver selector:@selector(tick)];
    gLink.preferredFramesPerSecond = 60;
    [gLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

void Overlay_Boot(void) {
    static bool started = false;
    static int attempts = 0;
    if (started) return;

    if (!IL2CPP_Init() || !IL2CPP_Domain()) {
        if (attempts++ < 25) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)NSEC_PER_SEC),
                           dispatch_get_main_queue(), ^{ Overlay_Boot(); });
        }
        return;
    }

    Offsets_Load();
    started = true;
    Overlay_Start();
}
