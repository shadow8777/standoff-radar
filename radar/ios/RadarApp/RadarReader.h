//  RadarReader.h
//  Generic entity reader: kexploit_opa334() -> RemoteCall -> remote_read()
//  chain -> entity list -> positions. Game-specific bits live in RadarConfig.h.

#import <Foundation/Foundation.h>

@interface RadarReader : NSObject

@property (nonatomic, readonly) BOOL running;

- (BOOL)start;   // exploit + init_remote_call + begin 20 Hz loop
- (void)stop;

@end