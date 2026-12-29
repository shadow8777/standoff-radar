//  Inject.m — Terminus host app: kexploit -> RemoteCall -> dlopen dylib.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach/mach.h>
#import "../../Cyanide-terminus/Cyanide/kexploit/kexploit_opa334.h"
#import "../../Cyanide-terminus/Cyanide/TaskRop/RemoteCall.h"
#import "radar_config.h"

static void Inject(void) {
    if (kexploit_opa334() != 0) {
        NSLog(@"[INJECT] kexploit_opa334 failed");
        return;
    }
    if (init_remote_call(GAME_PROCESS_NAME, false) != 0) {
        NSLog(@"[INJECT] init_remote_call(%s) failed", GAME_PROCESS_NAME);
        return;
    }
    uint64_t trojan = remote_call_trojan_mem();
    if (!trojan) {
        NSLog(@"[INJECT] no trojan mem");
        return;
    }
    // Stage the path string in remote memory, then dlopen it.
    remote_write(trojan, DYLIB_PATH, strlen(DYLIB_PATH) + 1);
    uint64_t dlopenAddr = (uint64_t)dlopen;
    do_remote_call_stable(5000, "dlopen", dlopenAddr, trojan, RTLD_NOW | RTLD_GLOBAL, 0, 0, 0, 0, 0);
    NSLog(@"[INJECT] dlopen done");
}

@interface InjectDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation InjectDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)opts {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [[UIViewController alloc] init];
    [self.window makeKeyAndVisible];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ Inject(); });
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([InjectDelegate class]));
    }
}