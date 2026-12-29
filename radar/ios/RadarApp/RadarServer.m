#import "RadarServer.h"
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>

@interface RadarServer ()
@property (nonatomic) int sock;
@property (nonatomic) struct sockaddr_in addr;
@end

@implementation RadarServer

- (instancetype)initWithHost:(NSString *)host port:(int)port {
    self = [super init];
    if (!self) return nil;
    self.sock = socket(AF_INET, SOCK_DGRAM, 0);
    memset(&self.addr, 0, sizeof(self.addr));
    self.addr.sin_family = AF_INET;
    self.addr.sin_port = htons(port);
    inet_pton(AF_INET, host.UTF8String, &self.addr.sin_addr);
    return self;
}

- (void)sendSnapshotWithLocal:(NSDictionary *)local entities:(NSArray<NSDictionary *> *)entities {
    NSDictionary *pkt = @{
        @"type": @"snapshot",
        @"t": @([[NSDate date] timeIntervalSince1970]),
        @"local": local,
        @"entities": entities
    };
    NSData *json = [NSJSONSerialization dataWithJSONObject:pkt options:0 error:nil];
    if (json) sendto(self.sock, json.bytes, json.length, 0,
                     (struct sockaddr *)&self.addr, sizeof(self.addr));
}

- (void)close { if (self.sock) { close(self.sock); self.sock = 0; } }

@end