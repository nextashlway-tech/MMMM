#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "Src/Bypass.h"
#import "Src/Config.h"
#import "Src/Overlay.h"

%ctor {
    @autoreleasepool {
        Bypass_Install();

        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserverForName:UIApplicationDidFinishLaunchingNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                Overlay_Boot();
            });
        }];

        // إلا كانت اللعبة محلولة ديجا (حقن متأخر)
        if ([UIApplication sharedApplication] != nil) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                Overlay_Boot();
            });
        }
    }
}
