//  RadarServer.h — UDP/JSON sender (see protocol.md)

#import <Foundation/Foundation.h>

@interface RadarServer : NSObject
- (instancetype)initWithHost:(NSString *)host port:(int)port;
- (void)sendSnapshotWithLocal:(NSDictionary *)local entities:(NSArray<NSDictionary *> *)entities;
- (void)close;
@end