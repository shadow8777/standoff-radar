//  Minimal host app: run kexploit + reader, keep alive in background.
//  Add this file + Radar*.m to an Xcode iOS app target, add the Cyanide
//  sources (kexploit/, TaskRop/, terminus/) to the target, link
//  Foundation + UIKit + mach, then run on a supported iPhone.
#import <UIKit/UIKit.h>
#import "RadarReader.h"

@interface RadarDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) RadarReader *reader;
@end

@implementation RadarDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)opts {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [[UIViewController alloc] init];
    [self.window makeKeyAndVisible];
    self.reader = [[RadarReader alloc] init];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        [self.reader start];
    });
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([RadarDelegate class]));
    }
}