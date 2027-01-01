// SPDX-License-Identifier: GPL-3.0-only
#import <Foundation/Foundation.h>
@class UIImage;
NS_ASSUME_NONNULL_BEGIN
@interface GXCustomizationAccess : NSObject
/// 0 = auto, 1 = hotd0g, 2 = worse_query.
+ (NSInteger)selectedAccessRoute;
+ (void)setSelectedAccessRoute:(NSInteger)route;
+ (NSString *)accessRouteNameForValue:(NSInteger)route;
+ (nullable NSString *)containerForIdentifier:(NSString *)identifier NS_SWIFT_NAME(container(for:));
+ (int64_t)acquirePath:(NSString *)path;
+ (BOOL)openApplication:(NSString *)identifier;
/// App icon from LaunchServices, falling back to the icon
/// files inside the bundle. Nil when neither is available;
/// callers show a placeholder. Safe to call off the main
/// thread; results are cached by identifier.
+ (nullable UIImage *)applicationIconForIdentifier:(NSString *)identifier
                                        bundlePath:(nullable NSString *)bundlePath
                                             scale:(CGFloat)scale NS_SWIFT_NAME(applicationIcon(forIdentifier:bundlePath:scale:));
+ (NSArray<NSDictionary<NSString *, NSString *> *> *)launchApplications;
/// Already-cached icon only, never loads. Lets a row show
/// its icon on first frame instead of flashing a
/// placeholder while scrolling.
+ (nullable UIImage *)cachedApplicationIconForIdentifier:(NSString *)identifier
                                              bundlePath:(nullable NSString *)bundlePath
                                                   scale:(CGFloat)scale NS_SWIFT_NAME(cachedApplicationIcon(forIdentifier:bundlePath:scale:));
+ (nullable NSString *)launchContainerForIdentifier:(NSString *)identifier NS_SWIFT_NAME(launchContainer(for:));
+ (NSDictionary<NSString *, id> *)launchApplicationInventory:(BOOL)discover;
+ (NSDictionary<NSString *, id> *)verifyLaunchApplication:(NSDictionary<NSString *, id> *)metadata;
+ (nullable NSString *)applicationContainerForIdentifier:(NSString *)identifier hint:(nullable NSString *)hint NS_SWIFT_NAME(applicationContainer(for:hint:));
+ (nullable NSString *)resolveDataContainerForIdentifier:(NSString *)identifier NS_SWIFT_NAME(resolveDataContainer(for:));
+ (NSDictionary<NSString *,NSString *> *)applicationGroupContainersForIdentifier:(NSString *)identifier NS_SWIFT_NAME(applicationGroupContainers(for:));
@end
NS_ASSUME_NONNULL_END
