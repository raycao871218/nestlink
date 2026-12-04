// SPDX-License-Identifier: GPL-3.0-or-later
#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
@interface ZTEngine : NSObject
@property(atomic,assign) BOOL diagnosticsEnabled;
/// address, prefix, mtu, status, managed IPv4 routes ("a.b.c.d/n"; only reported without a default gateway).
@property(nonatomic,copy,nullable) void (^configurationHandler)(NSString *,NSInteger,NSInteger,NSInteger,NSArray<NSString *> *);
@property(nonatomic,copy,nullable) void (^packetHandler)(NSData *);
@property(nonatomic,copy,nullable) void (^failureHandler)(NSString *);
/// defaultRoute=YES forwards all off-subnet IPv4 to the NAS gateway (NAS exit).
/// defaultRoute=NO only follows controller-managed routes (ZeroTier only).
- (BOOL)startWithNetwork:(NSString *)network gateway:(NSString *)gateway defaultRoute:(BOOL)defaultRoute
                 moons:(NSArray<NSDictionary<NSString *,NSString *> *> *)moons
                 store:(NSURL *)store planet:(NSURL *)planet error:(NSError **)error;
- (void)processPackets:(NSArray<NSData *> *)packets completion:(void (^)(void))completion;
- (void)snapshot:(void (^)(NSDictionary<NSString *,id> *))completion;
- (void)resetPath;
- (void)stopWithCompletion:(void (^)(void))completion;
@end
NS_ASSUME_NONNULL_END
