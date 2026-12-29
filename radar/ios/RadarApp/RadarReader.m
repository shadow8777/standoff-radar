//  RadarReader.m
#import "RadarReader.h"
#import "RadarConfig.h"
#import "RadarServer.h"
#import "../../Cyanide-terminus/Cyanide/kexploit/kexploit_opa334.h"
#import "../../Cyanide-terminus/Cyanide/kexploit/terminus_backend.h"
#import "../../Cyanide-terminus/Cyanide/TaskRop/RemoteCall.h"

@interface RadarReader ()
@property (nonatomic) RadarServer *server;
@property (nonatomic) dispatch_source_t timer;
@property (nonatomic) BOOL running;
@property (nonatomic) uint64_t entityList; // resolved once per session
@end

@implementation RadarReader

static float rd_f32(uint64_t addr) {
    float v = 0;
    remote_read(addr, &v, sizeof(v));
    return v;
}

static int32_t rd_i32(uint64_t addr) {
    int32_t v = 0;
    remote_read(addr, &v, sizeof(v));
    return v;
}

static uint64_t rd_u64(uint64_t addr) {
    uint64_t v = 0;
    remote_read(addr, &v, sizeof(v));
    return v;
}

- (BOOL)start {
    if (self.running) return YES;

    // 1. Kernel R/W (Terminus ANE on iOS 27, DarkSword/ICMPv6 on older)
    if (kexploit_opa334() != 0) {
        NSLog(@"[RADAR] kexploit_opa334 failed");
        return NO;
    }

    // 2. RemoteCall into the game process: lets us read/write its userland
    //    memory (including PAC-protected pointers) via remote_read().
    if (init_remote_call(GAME_PROCESS_NAME, false) != 0) {
        NSLog(@"[RADAR] init_remote_call(%s) failed", GAME_PROCESS_NAME);
        return NO;
    }

    // 3. Resolve entity list base once (re-resolve if it goes stale)
    uint64_t base = GAME_BASE_OFFSET ? GAME_BASE_OFFSET : remote_call_trojan_mem();
    self.entityList = rd_u64(base + ENTITY_LIST_OFFSET);
    if (!self.entityList) {
        NSLog(@"[RADAR] entity list is NULL - check ENTITY_LIST_OFFSET");
        return NO;
    }

    self.server = [[RadarServer alloc] initWithHost:PC_IP port:PC_PORT];
    self.running = YES;

    __weak typeof(self) weakSelf = self;
    self.timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
                                        dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    dispatch_source_set_timer(self.timer,
                              dispatch_time(DISPATCH_TIME_NOW, 0),
                              (uint64_t)(1e9 / TICK_HZ),
                              1e7);
    dispatch_source_set_event_handler(self.timer, ^{
        [weakSelf tick];
    });
    dispatch_resume(self.timer);
    NSLog(@"[RADAR] running -> %s:%d", PC_IP, PC_PORT);
    return YES;
}

- (void)tick {
    if (!self.running) return;

    NSMutableArray<NSDictionary *> *ents = [NSMutableArray array];
    NSDictionary *local = nil;

    for (int i = 0; i < MAX_ENTITIES; i++) {
        uint64_t e = self.entityList + i * ENTITY_STRIDE;
        float x = rd_f32(e + POS_OFFSET);
        float y = rd_f32(e + POS_OFFSET + 4);
        float z = rd_f32(e + POS_OFFSET + 8);
        if (x == 0 && y == 0 && z == 0) continue; // empty slot

        if (i == 0) {
            local = @{
                @"x": @(x), @"y": @(y), @"z": @(z),
                @"yaw": @(rd_f32(e + LOCAL_YAW_OFFSET))
            };
        } else {
            [ents addObject:@{
                @"id": @(i),
                @"x": @(x), @"y": @(y), @"z": @(z),
                @"hp": @(rd_f32(e + HP_OFFSET)),
                @"team": @(rd_i32(e + TEAM_OFFSET)),
                @"name": [NSString stringWithFormat:@"E%d", i]
            }];
        }
    }

    if (local) {
        [self.server sendSnapshotWithLocal:local entities:ents];
    }
}

- (void)stop {
    self.running = NO;
    if (self.timer) { dispatch_source_cancel(self.timer); self.timer = nil; }
    [self.server close];
    destroy_remote_call();
}

@end