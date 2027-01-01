// SPDX-License-Identifier: GPL-3.0-only
// Container identity discovery follows forcequitOS's fsgetpath research.
// PosterBoard targets follow Gester (MIT) and Erosion (GPL-3.0).
#import "GXCustomizationAccess.h"
#import "GXEntitlementsReader.h"
#import "GXLaunchServicesDatabase.h"
#import "worse_query.h"
#import "GXMGTokenAccess.h"
#import "GXHotd0gAccess.h"
#import "GXSandboxToken.h"
#import <UIKit/UIKit.h>
#include <sys/stat.h>
#include <sys/mount.h>
#include <sys/fsgetpath.h>
#include <sys/xattr.h>
#include <fcntl.h>
#include <unistd.h>
#include <dlfcn.h>
#include <dirent.h>
#include <string.h>
#include <stdarg.h>
#import <objc/message.h>

static void GXAccessLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static void GXAccessLog(NSString *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    NSString *tagged = [@"[access] " stringByAppendingString:message];
    NSLog(@"[GXAccess] %@", message);
    [[NSNotificationCenter defaultCenter] postNotificationName:@"GestaltX.worse_query.log"
                                                      object:nil userInfo:@{@"message": tagged}];
}

// Snapshot of a container path's identity xattr for diagnostics. Called only at
// decision points (never inside the fsgetpath hot loop) to keep log volume low.
static NSString *GXContainerDiagnostic(NSString *path) {
    if (!path) return @"container=<nil>";
    NSMutableString *out = [NSMutableString stringWithString:@"container="];
    struct stat st;
    if (lstat(path.fileSystemRepresentation, &st)) {
        [out appendFormat:@"lstat errno=%d (%s)", errno, strerror(errno)];
        return out;
    }
    [out appendFormat:@"ino=%llu mode=%o", (unsigned long long)st.st_ino, st.st_mode & 07777];
    ssize_t size = listxattr(path.fileSystemRepresentation, NULL, 0, XATTR_NOFOLLOW);
    if (size < 0) {
        [out appendFormat:@" listxattr errno=%d (%s)", errno, strerror(errno)];
    } else {
        [out appendString:@" xattrs=["];
        if (size > 0) {
            char names[2048] = {0};
            ssize_t read = listxattr(path.fileSystemRepresentation, names, sizeof(names)-1, XATTR_NOFOLLOW);
            if (read > 0) {
                BOOL first = YES;
                char *cursor = names;
                ssize_t remaining = read;
                while (remaining > 0) {
                    size_t len = strlen(cursor);
                    [out appendFormat:@"%@%s", first ? @"" : @", ", cursor];
                    first = NO;
                    cursor += len + 1;
                    remaining -= (ssize_t)(len + 1);
                }
            } else {
                [out appendFormat:@"read errno=%d (%s)", errno, strerror(errno)];
            }
        }
        [out appendString:@"]"];
    }
    const char *keys[] = { "com.apple.containermanager.identity", "com.apple.containermanager.identifier" };
    for (NSUInteger i = 0; i < sizeof(keys) / sizeof(keys[0]); i++) {
        char attribute[1024] = {0};
        ssize_t length = getxattr(path.fileSystemRepresentation, keys[i],
                                 attribute, sizeof(attribute)-1, 0, XATTR_NOFOLLOW);
        if (length > 0) {
            NSString *value = [[NSString alloc] initWithBytes:attribute length:(size_t)length encoding:NSUTF8StringEncoding];
            if (value) {
                [out appendFormat:@" %s=%@", keys[i], value];
            } else {
                NSMutableString *hex = [NSMutableString string];
                for (ssize_t b = 0; b < length && b < 64; b++) [hex appendFormat:@"%02x", (unsigned char)attribute[b]];
                [out appendFormat:@" %s=<%zd bytes hex:%@>", keys[i], length, hex];
            }
        } else {
            [out appendFormat:@" %s errno=%d (%s)", keys[i], errno, strerror(errno)];
        }
    }
    return out;
}

@interface NSObject (GXCustomizationWorkspace)
+ (id)defaultWorkspace;
- (BOOL)openApplicationWithBundleID:(NSString *)identifier;
- (NSArray *)allApplications;
- (NSString *)bundleIdentifier;
- (NSString *)localizedName;
- (NSURL *)dataContainerURL;
+ (id)applicationProxyForIdentifier:(NSString *)identifier;
- (NSURL *)bundleURL;
- (NSString *)bundleVersion;
- (NSString *)shortVersionString;
- (NSNumber *)staticDiskUsage;
- (NSNumber *)dynamicDiskUsage;
- (BOOL)isInstalled;
@end

static NSArray<NSString *> *GXAllowedApplications(void) {
    return @[@"com.apple.PosterBoard"];
}
static NSString *GXContainerIdentity(NSString *path) {
    // iOS 26/27 renamed this xattr from `.identifier` to `.identity`, and the
    // new value is a "key: value" document whose `identifier:` line holds the
    // owning bundle ID (see tester log 0101). The symlink `.identifier` value is
    // the bundle ID directly.
    const char *keys[] = { "com.apple.containermanager.identity", "com.apple.containermanager.identifier" };
    for (NSUInteger i = 0; i < sizeof(keys) / sizeof(keys[0]); i++) {
        char attribute[4096] = {0};
        ssize_t length = getxattr(path.fileSystemRepresentation, keys[i],
                                  attribute, sizeof(attribute)-1, 0, XATTR_NOFOLLOW);
        if (length <= 0) continue;
        NSString *value = [[NSString alloc] initWithBytes:attribute length:strnlen(attribute,(size_t)length)
                                                  encoding:NSUTF8StringEncoding];
        if (!value.length) continue;
        NSCharacterSet *trim = NSCharacterSet.whitespaceAndNewlineCharacterSet;
        for (NSString *line in [value componentsSeparatedByString:@"\n"]) {
            NSString *trimmed = [line stringByTrimmingCharactersInSet:trim];
            if ([trimmed hasPrefix:@"identifier:"]) {
                NSString *identifier = [[trimmed substringFromIndex:11] stringByTrimmingCharactersInSet:trim];
                if (identifier.length) return identifier;
            }
        }
        // Symlink flat value: the xattr itself is the bundle ID.
        return value;
    }
    return nil;
}
static BOOL GXApplicationPath(NSString *path) {
    NSString *prefix = @"/private/var/mobile/Containers/Data/Application/";
    if (![path hasPrefix:prefix]) {
        prefix = @"/var/mobile/Containers/Data/Application/";
        if (![path hasPrefix:prefix]) return NO;
    }
    NSString *tail = [path substringFromIndex:prefix.length];
    return tail.length == 36 && [[NSUUID alloc] initWithUUIDString:tail] != nil;
}

static BOOL GXLaunchIdentifier(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || identifier.length < 3 || identifier.length > 255 ||
        ![identifier containsString:@"."] || [@[@".", @".."] containsObject:identifier]) return NO;
    NSCharacterSet *valid=[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-"];
    return [identifier rangeOfCharacterFromSet:valid.invertedSet].location == NSNotFound;
}
static void *GXSpringBoardServices(void) {
    static void *library;static dispatch_once_t once;
    dispatch_once(&once,^{library=dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices",RTLD_LAZY|RTLD_LOCAL);});
    return library;
}
static id GXCopySpringBoardValue(const char *symbol, NSString *identifier) {
    void *library=GXSpringBoardServices();if(!library)return nil;
    CFTypeRef (*copy)(CFStringRef)=(void *)dlsym(library,symbol);
    return copy?CFBridgingRelease(copy((__bridge CFStringRef)identifier)):nil;
}
static BOOL GXHasLaunchImages(NSString *container, NSString *identifier) {
    NSString *path=[container stringByAppendingPathComponent:[NSString stringWithFormat:@"Library/SplashBoard/Snapshots/%@ - {DEFAULT GROUP}",identifier]];
    struct stat st;
    if(lstat(path.fileSystemRepresentation,&st)||!S_ISDIR(st.st_mode))return NO;
    int directory=open(path.fileSystemRepresentation,O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    if(directory<0)return NO;
    DIR *stream=fdopendir(directory);if(!stream){close(directory);return NO;}
    BOOL found=NO;NSUInteger count=0;struct dirent *entry;
    while((entry=readdir(stream))&&++count<=128){
        NSString *name=[NSString stringWithUTF8String:entry->d_name];
        if(!name||![@[@"ktx",@"png",@"jpg",@"jpeg"]containsObject:name.pathExtension.lowercaseString])continue;
        int fd=openat(directory,entry->d_name,O_RDONLY|O_NOFOLLOW|O_NONBLOCK|O_CLOEXEC);
        if(fd<0)continue;
        struct stat file;found=fstat(fd,&file)==0&&S_ISREG(file.st_mode)&&file.st_size>0&&file.st_size<=20*1024*1024;
        close(fd);if(found)break;
    }
    closedir(stream);return found;
}

static void GXDiscoverLaunchPaths(void) {
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    NSMutableSet *known=NSMutableSet.new;
    for(NSString *key in defaults.dictionaryRepresentation)if([key hasPrefix:@"GestaltX.launch.container."]){
        id path=[defaults objectForKey:key];if([path isKindOfClass:NSString.class]&&GXApplicationPath(path))[known addObject:path];
    }
    NSString *probe=[NSTemporaryDirectory()stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    int fd=open(probe.fileSystemRepresentation,O_CREAT|O_EXCL|O_WRONLY|O_NOFOLLOW|O_CLOEXEC,0600);
    struct stat info;struct statfs volume;
    BOOL valid=fd>=0&&fstat(fd,&info)==0&&fstatfs(fd,&volume)==0;
    if(fd>=0){close(fd);unlink(probe.fileSystemRepresentation);}
    if(!valid||(uint64_t)info.st_ino>UINT64_MAX-100000)return;
    uint64_t upper=(uint64_t)info.st_ino+100000;NSDate *deadline=[NSDate dateWithTimeIntervalSinceNow:15];char buffer[4096];
    for(uint64_t inode=1;inode<=upper;inode++){
        if(!(inode%4096)&&deadline.timeIntervalSinceNow<0)break;
        @autoreleasepool {
            if(fsgetpath(buffer,sizeof(buffer),&volume.f_fsid,inode)<=0)continue;
            NSString *path=[NSString stringWithUTF8String:buffer];if(!GXApplicationPath(path)||[known containsObject:path])continue;
            int64_t handle=[GXCustomizationAccess acquirePath:path];NSString *identifier=handle>=0?GXContainerIdentity(path):nil;
            if(handle>=0)worse_query_release(handle);
            if(GXLaunchIdentifier(identifier)){[known addObject:path];[defaults setObject:path forKey:[@"GestaltX.launch.container." stringByAppendingString:identifier]];}
        }
    }
}


// MARK: - App list metadata (display name, developer, date, icon)

static NSString *GXProxyString(id proxy, SEL selector) {
    if (!proxy || ![proxy respondsToSelector:selector]) return nil;
    @try {
        id value = ((id (*)(id, SEL))objc_msgSend)(proxy, selector);
        if ([value isKindOfClass:NSString.class] &&
            [value stringByTrimmingCharactersInSet:
                NSCharacterSet.whitespaceAndNewlineCharacterSet].length)
            return value;
    } @catch (NSException *exception) {}
    return nil;
}

static NSDate *GXProxyDate(id proxy, SEL selector) {
    if (!proxy || ![proxy respondsToSelector:selector]) return nil;
    @try {
        id value = ((id (*)(id, SEL))objc_msgSend)(proxy, selector);
        if ([value isKindOfClass:NSDate.class] &&
            [value timeIntervalSince1970] > 0) return value;
        if ([value isKindOfClass:NSNumber.class] &&
            [value doubleValue] > 0)
            return [NSDate dateWithTimeIntervalSince1970:
                        [value doubleValue]];
    } @catch (NSException *exception) {}
    return nil;
}

/// When a directory was created. For a data container this is
/// when the app was installed; for a bundle it is when this
/// copy of the app arrived. Either is the closest honest
/// "installed" date LaunchServices does not hand out.
static NSDate *GXBirthDate(NSString *path) {
    if (!path.length) return nil;
    struct stat info;
    if (lstat(path.fileSystemRepresentation, &info)) return nil;
    if (info.st_birthtimespec.tv_sec > 0)
        return [NSDate dateWithTimeIntervalSince1970:
                    (NSTimeInterval)info.st_birthtimespec.tv_sec];
    return nil;
}

/// Developer name derived from the reverse-domain identifier
/// when LaunchServices does not provide a vendor name, so
/// grouping by developer still works: com.apple.* is Apple,
/// jp.co.example.* groups under Example, and so on.
static NSString *GXDeveloperFromIdentifier(NSString *identifier) {
    NSArray<NSString *> *parts =
        [identifier componentsSeparatedByString:@"."];
    if (parts.count < 2) return @"";
    NSUInteger index = 1;
    NSSet<NSString *> *middle = [NSSet setWithArray:
        @[@"co", @"com", @"ne", @"or", @"ac", @"go", @"ed", @"gr"]];
    if (parts.count > 2 &&
        [middle containsObject:parts[1].lowercaseString])
        index = 2;
    NSString *label = parts[index];
    if (!label.length) return @"";
    return [[[label substringToIndex:1] uppercaseString]
        stringByAppendingString:[label substringFromIndex:1]];
}

@implementation GXCustomizationAccess
+ (NSDictionary<NSString *,NSString *> *)applicationGroupContainersForIdentifier:(NSString *)identifier {
    if(!GXLaunchIdentifier(identifier))return @{};
    id maps=[GXLaunchServicesDatabase applications:NO][identifier][@"groups"];
    if(![maps isKindOfClass:NSDictionary.class]||[maps count]>64)return @{};
    NSMutableDictionary *verified=NSMutableDictionary.new;
    NSString *prefix=@"/private/var/mobile/Containers/Shared/AppGroup/";
    for(id group in maps){
        id path=maps[group];
        if(![group isKindOfClass:NSString.class]||![path isKindOfClass:NSString.class]||
           ![path hasPrefix:prefix]||![[NSUUID alloc]initWithUUIDString:[path substringFromIndex:prefix.length]])continue;
        int64_t lease=[self acquirePath:path];if(lease<0)continue;
        @try {
            struct stat info;
            if(!lstat([path fileSystemRepresentation],&info)&&S_ISDIR(info.st_mode)&&[GXContainerIdentity(path)isEqualToString:group])verified[group]=path;
        } @finally {worse_query_release(lease);}
    }
    return verified;
}
+ (NSString *)applicationContainerForIdentifier:(NSString *)identifier hint:(NSString *)hint {
    if (!GXLaunchIdentifier(identifier)) return nil;
    if ([identifier isEqualToString:NSBundle.mainBundle.bundleIdentifier]) return NSHomeDirectory();
    NSString *key = [@"GestaltX.launch.container." stringByAppendingString:identifier];
    NSString *path = GXApplicationPath(hint) ? hint : [NSUserDefaults.standardUserDefaults stringForKey:key];
    if (!GXApplicationPath(path)) return nil;
    int64_t handle = [self acquirePath:path];
    if (handle < 0) return nil;
    @try {
        struct stat info;
        if (lstat(path.fileSystemRepresentation, &info) || !S_ISDIR(info.st_mode) ||
            ![GXContainerIdentity(path) isEqualToString:identifier]) return nil;
        [NSUserDefaults.standardUserDefaults setObject:path forKey:key];
        return path;
    } @finally { worse_query_release(handle); }
}
+ (NSDictionary<NSString *,id> *)launchApplicationInventory:(BOOL)discover {
    // The fsgetpath discovery scans (up to their deadlines)
    // only run when neither the saved database nor the
    // LaunchServices roster can name the apps. Running them
    // whenever the database was empty made the app list wait
    // many seconds even though the roster alone was enough.
    NSDictionary *database=[GXLaunchServicesDatabase applications:NO];
    dlopen("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices",RTLD_NOW|RTLD_LOCAL);
    Class workspace=NSClassFromString(@"LSApplicationWorkspace"),proxyClass=NSClassFromString(@"LSApplicationProxy");
    NSMutableDictionary<NSString *,id> *proxies=NSMutableDictionary.new;
    NSMutableSet<NSString *> *identifiers=NSMutableSet.new;
    [identifiers addObjectsFromArray:database.allKeys];
    NSArray *bulk=@[];
    @try {
        id service=[workspace respondsToSelector:@selector(defaultWorkspace)]?[workspace defaultWorkspace]:nil;
        if([service respondsToSelector:@selector(allApplications)])bulk=[service allApplications]?:@[];
        for(id proxy in bulk){NSString *identifier=[proxy bundleIdentifier];if(GXLaunchIdentifier(identifier)){proxies[identifier]=proxy;[identifiers addObject:identifier];}}
    }@catch(NSException *exception){bulk=@[];}
    if(discover&&!database.count&&bulk.count<=1){
        database=[GXLaunchServicesDatabase applications:YES];
        [identifiers addObjectsFromArray:database.allKeys];
        if(!database.count)GXDiscoverLaunchPaths();
    }
    if(bulk.count<=1){
        void *library=GXSpringBoardServices();CFArrayRef (*copy)(BOOL,BOOL)=library?(void *)dlsym(library,"SBSCopyApplicationDisplayIdentifiers"):NULL;
        NSArray *fallback=copy?CFBridgingRelease(copy(NO,NO)):nil;
        if([fallback isKindOfClass:NSArray.class])for(id identifier in fallback)if(GXLaunchIdentifier(identifier))[identifiers addObject:identifier];
    }
    NSString *own=NSBundle.mainBundle.bundleIdentifier,*prefix=@"GestaltX.launch.container.";
    if(own)[identifiers addObject:own];
    for(NSString *key in NSUserDefaults.standardUserDefaults.dictionaryRepresentation)if([key hasPrefix:prefix]){
        NSString *identifier=[key substringFromIndex:prefix.length];if(GXLaunchIdentifier(identifier))[identifiers addObject:identifier];
    }
    NSMutableArray *items=NSMutableArray.new;
    for(NSString *identifier in identifiers){
        @autoreleasepool {
            NSMutableDictionary *item=[@{@"identifier":identifier,@"name":identifier,@"size":@0,@"installed":@YES}mutableCopy];
            NSString *path=[NSUserDefaults.standardUserDefaults stringForKey:[prefix stringByAppendingString:identifier]];
            NSDictionary *record=database[identifier];
            if(GXApplicationPath(record[@"container"])){
                struct stat previous;
                if(!GXApplicationPath(path)||(lstat(path.fileSystemRepresentation,&previous)&&errno==ENOENT))path=record[@"container"];
            }
            if([record[@"name"]isKindOfClass:NSString.class])item[@"name"]=record[@"name"];
            NSString *bundle=record[@"bundle"]?:@"",*version=@"";
            @try {
                id proxy=proxies[identifier];
                if(!proxy&&bulk.count>1&&[proxyClass respondsToSelector:@selector(applicationProxyForIdentifier:)]){proxy=[proxyClass applicationProxyForIdentifier:identifier];if(proxy)proxies[identifier]=proxy;}
                if(!proxy&&bulk.count>1)item[@"installed"]=@NO;
                if(proxy){
                    NSString *name=[proxy respondsToSelector:@selector(localizedName)]?[proxy localizedName]:nil;
                    if(name.length&&![name isEqualToString:identifier])item[@"name"]=name;
                    // Restricted clients receive placeholder proxies with isInstalled=NO.
                    // Only a complete roster may be used to infer removal.
                    if(bulk.count>1&&[proxy respondsToSelector:@selector(isInstalled)])item[@"installed"]=@([proxy isInstalled]);
                    NSString *candidate=[proxy respondsToSelector:@selector(dataContainerURL)]?[[proxy dataContainerURL]path]:nil;
                    if(GXApplicationPath(candidate))path=candidate;
                    if([proxy respondsToSelector:@selector(bundleURL)])bundle=[[proxy bundleURL]path]?:bundle;
                    if([proxy respondsToSelector:@selector(bundleVersion)])version=[proxy bundleVersion]?:@"";
                    // Disk usage is not shown in the app list;
                    // asking every proxy for it (and calibrating
                    // sizes afterwards) cost seconds per build.
                }
            }@catch(NSException *exception){}
            if([item[@"name"]isEqualToString:identifier]){
                id name=GXCopySpringBoardValue("SBSCopyLocalizedApplicationNameForDisplayIdentifier",identifier);
                if([name isKindOfClass:NSString.class]&&[name length])item[@"name"]=name;
            }
            if(GXApplicationPath(path)){
                // Existence only: acquiring access per app is
                // an XPC round trip each and dominated the
                // build when no proxy answered.
                struct stat attributes;
                if(lstat(path.fileSystemRepresentation,&attributes)&&errno==ENOENT)item[@"installed"]=@NO;
            }
            if([identifier isEqualToString:own]){
                item[@"name"]=[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleDisplayName"]?:@"GestaltX";
                path=NSHomeDirectory();bundle=NSBundle.mainBundle.bundlePath;
                version=[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"]?:@"";
                item[@"installed"]=@YES;
            }
            // Developer, install date and system/user split for
            // the app list. Vendor name and dates come from the
            // LaunchServices proxy when it answers; otherwise the
            // developer is derived from the identifier and the
            // date from when the container or bundle was created.
            NSString *developer=nil,*applicationType=nil;
            NSDate *installedDate=nil;
            @try {
                id proxy=proxies[identifier];
                developer=GXProxyString(proxy,@selector(vendorName));
                applicationType=GXProxyString(proxy,@selector(applicationType));
                installedDate=GXProxyDate(proxy,@selector(registeredDate))
                    ?:GXProxyDate(proxy,@selector(installDate));
            }@catch(NSException *exception){}
            if(!developer.length)
                developer=GXDeveloperFromIdentifier(identifier);
            if([identifier isEqualToString:own])developer=@"Planet Mantis";
            item[@"developer"]=developer?:@"";
            if(!installedDate)installedDate=GXBirthDate(path);
            if(!installedDate&&bundle.length)installedDate=GXBirthDate(bundle);
            if(installedDate)
                item[@"installedDate"]=@(installedDate.timeIntervalSince1970);
            if(bundle.length)item[@"bundle"]=bundle;
            item[@"system"]=@([applicationType isEqualToString:@"System"]
                ||[bundle hasPrefix:@"/Applications/"]
                ||[bundle hasPrefix:@"/System/"]);
            // Display name from the bundle itself when neither the
            // database nor LaunchServices named the app, so the
            // list never shows a bare bundle identifier if the
            // bundle can be read.
            if([item[@"name"]isEqualToString:identifier]&&bundle.length){
                @try {
                    NSBundle *appBundle=[NSBundle bundleWithPath:bundle];
                    NSDictionary *info=appBundle.localizedInfoDictionary
                        ?:appBundle.infoDictionary;
                    NSString *display=info[@"CFBundleDisplayName"]
                        ?:info[@"CFBundleName"];
                    if([display isKindOfClass:NSString.class]&&display.length)
                        item[@"name"]=display;
                }@catch(NSException *exception){}
            }
            if(GXApplicationPath(path))item[@"container"]=path;
            item[@"generation"]=[NSString stringWithFormat:@"%@|%@|%@",bundle,version,path?:@""];
            [items addObject:item];
        }
    }
    struct stat root;
    NSString *generation=@"";
    if(!lstat("/private/var/mobile/Containers/Data/Application",&root))generation=[NSString stringWithFormat:@"%llu:%lld:%ld",(unsigned long long)root.st_ino,(long long)root.st_mtimespec.tv_sec,root.st_mtimespec.tv_nsec];
    return @{@"complete":@(bulk.count>1),@"applications":items,@"containerGeneration":generation};
}
+ (NSDictionary<NSString *,id> *)verifyLaunchApplication:(NSDictionary<NSString *,id> *)metadata {
    NSString *identifier=metadata[@"identifier"],*path=metadata[@"container"];
    if(!GXLaunchIdentifier(identifier)){GXAccessLog(@"verifyLaunch: invalid identifier '%@'",identifier);return @{@"available":@NO,@"retryable":@NO};}
    BOOL own=[identifier isEqualToString:NSBundle.mainBundle.bundleIdentifier];
    if(own)path=NSHomeDirectory();
    if(!GXApplicationPath(path)){GXAccessLog(@"verifyLaunch[%@]: invalid container path '%@'",identifier,path?:@"<nil>");return @{@"available":@NO,@"retryable":@YES};}
    int64_t handle=own?-1:[self acquirePath:path];
    if(!own&&handle<0){GXAccessLog(@"verifyLaunch[%@]: acquirePath failed handle=%lld — %@",identifier,(long long)handle,GXContainerDiagnostic(path));return @{@"available":@NO,@"retryable":@YES};}
    @try {
        struct stat info;
        if(lstat(path.fileSystemRepresentation,&info)){
            GXAccessLog(@"verifyLaunch[%@]: lstat failed errno=%d (%s) path=%@",identifier,errno,strerror(errno),path);
            return @{@"available":@NO,@"retryable":@(errno!=ENOENT),@"missing":@(errno==ENOENT)};
        }
        NSString *actual=GXContainerIdentity(path);
        if(!own&&![actual isEqualToString:identifier]){
            GXAccessLog(@"verifyLaunch[%@]: identity mismatch actual=%@ — %@",identifier,actual?:@"<nil>",GXContainerDiagnostic(path));
            return @{@"available":@NO,@"retryable":@YES};
        }
        [NSUserDefaults.standardUserDefaults setObject:path forKey:[@"GestaltX.launch.container." stringByAppendingString:identifier]];
        BOOL available=GXHasLaunchImages(path,identifier);
        GXAccessLog(@"verifyLaunch[%@]: available=%d",identifier,available);
        return @{@"available":@(available),@"retryable":@NO};
    }@finally{if(handle>=0)worse_query_release(handle);}
}
+ (NSString *)launchContainerForIdentifier:(NSString *)identifier {
    if(!GXLaunchIdentifier(identifier)){GXAccessLog(@"launchContainer: invalid identifier '%@'",identifier);return nil;}
    if([identifier isEqualToString:NSBundle.mainBundle.bundleIdentifier])return NSHomeDirectory();
    NSString *key=[@"GestaltX.launch.container." stringByAppendingString:identifier];
    NSString *path=[NSUserDefaults.standardUserDefaults stringForKey:key];
    if(!GXApplicationPath(path)){
        GXAccessLog(@"launchContainer[%@]: no cached container (key=%@)",identifier,key);
        return nil;
    }
    int64_t handle=[self acquirePath:path];
    NSString *actual=GXContainerIdentity(path);
    if(handle>=0)worse_query_release(handle);
    BOOL matches=handle>=0 && [actual isEqualToString:identifier];
    if(!matches){
        GXAccessLog(@"launchContainer[%@]: failure handle=%lld actual=%@ — %@",identifier,(long long)handle,actual?:@"<nil>",GXContainerDiagnostic(path));
    }
    return matches?path:nil;
}
+ (NSArray<NSDictionary<NSString *,NSString *> *> *)launchApplications {
    @synchronized(self) {
        NSMutableDictionary<NSString *,NSString *> *names=NSMutableDictionary.new,*paths=NSMutableDictionary.new;
        NSMutableArray<NSDictionary<NSString *,NSString *> *> *result=NSMutableArray.new;
        NSString *own=NSBundle.mainBundle.bundleIdentifier;
        if(own){paths[own]=NSHomeDirectory();names[own]=[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleDisplayName"]?:@"GestaltX";}
        dlopen("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices",RTLD_NOW|RTLD_LOCAL);
        Class workspace=NSClassFromString(@"LSApplicationWorkspace");
        id service=[workspace respondsToSelector:@selector(defaultWorkspace)]?[workspace defaultWorkspace]:nil;
        NSArray *applications=@[];
        @try {if([service respondsToSelector:@selector(allApplications)])applications=[service allApplications];}
        @catch(NSException *exception){applications=@[];}
        for(id app in applications){
            if(![app respondsToSelector:@selector(bundleIdentifier)])continue;
            NSString *identifier=[app bundleIdentifier];if(!GXLaunchIdentifier(identifier))continue;
            NSString *name=[app respondsToSelector:@selector(localizedName)]?[app localizedName]:nil;
            if(name.length)names[identifier]=name;
            NSString *path=[app respondsToSelector:@selector(dataContainerURL)]?[[app dataContainerURL]path]:nil;
            if(GXApplicationPath(path))paths[identifier]=path;
        }
        // Previously discovered containers avoid repeated enumeration. Recheck
        // their xattr identity below; uninstall/reinstall never reuses old trust.
        NSDictionary *defaults=NSUserDefaults.standardUserDefaults.dictionaryRepresentation;
        NSString *prefix=@"GestaltX.launch.container.";
        for(NSString *key in defaults)if([key hasPrefix:prefix]){
            NSString *identifier=[key substringFromIndex:prefix.length];id path=defaults[key];
            if(GXLaunchIdentifier(identifier)&&[path isKindOfClass:NSString.class]&&GXApplicationPath(path)&&!paths[identifier])paths[identifier]=path;
        }
        // The same bounded fsgetpath discovery used for PosterBoard supplies
        // data-container paths when LaunchServices withholds them from clients.
        struct statfs volume;struct stat statOwn;
        NSString *probe=[NSTemporaryDirectory()stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        int probeFD=open(probe.fileSystemRepresentation,O_CREAT|O_EXCL|O_WRONLY|O_NOFOLLOW|O_CLOEXEC,0600);
        BOOL haveInode=probeFD>=0&&fstat(probeFD,&statOwn)==0;
        if(probeFD>=0){close(probeFD);unlink(probe.fileSystemRepresentation);}
        if(haveInode&&!statfs(NSHomeDirectory().fileSystemRepresentation,&volume)&&statOwn.st_ino>0){
            uint64_t upper=(uint64_t)statOwn.st_ino;
            if(upper<=UINT64_MAX-100000)upper+=100000;
            NSDate *deadline=[NSDate dateWithTimeIntervalSinceNow:15];char buffer[4096];
            for(uint64_t inode=1;inode<=upper;inode++){
                @autoreleasepool {
                if(!(inode%4096)&&deadline.timeIntervalSinceNow<0)break;
                if(fsgetpath(buffer,sizeof(buffer),&volume.f_fsid,inode)<=0)continue;
                NSString *path=[NSString stringWithUTF8String:buffer];if(!GXApplicationPath(path)||[paths.allValues containsObject:path])continue;
                int64_t handle=[self acquirePath:path];NSString *identifier=GXContainerIdentity(path);
                if(handle>=0 && GXLaunchIdentifier(identifier)&&GXHasLaunchImages(path,identifier))paths[identifier]=path;
                if(handle>=0)worse_query_release(handle);
                }
            }
        }
        for(NSString *identifier in paths){
            NSString *path=paths[identifier];BOOL isOwn=[identifier isEqualToString:own];
            int64_t handle=isOwn?-1:[self acquirePath:path];
            BOOL valid=isOwn||(handle>=0&&[GXContainerIdentity(path)isEqualToString:identifier]);
            if(valid&&GXHasLaunchImages(path,identifier)){
                [result addObject:@{@"identifier":identifier,@"name":names[identifier]?:identifier}];
                if(!isOwn)[NSUserDefaults.standardUserDefaults setObject:path forKey:[prefix stringByAppendingString:identifier]];
            }
            if(handle>=0)worse_query_release(handle);
        }
        [result sortUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){
            if([a[@"identifier"]isEqualToString:b[@"identifier"]])return NSOrderedSame;
            if([a[@"identifier"]isEqualToString:own])return NSOrderedAscending;
            if([b[@"identifier"]isEqualToString:own])return NSOrderedDescending;
            return [a[@"name"]localizedStandardCompare:b[@"name"]];
        }];
        [[NSNotificationCenter defaultCenter]postNotificationName:@"GestaltX.worse_query.log" object:nil userInfo:@{@"message":[NSString stringWithFormat:@"[access] Launch images: found %lu app(s).",(unsigned long)result.count]}];
        return result;
    }
}
+ (NSInteger)selectedAccessRoute {
    return (NSInteger)GXAccessRouteSelected();
}

+ (void)setSelectedAccessRoute:(NSInteger)route {
    GXSetAccessRoute((GXAccessRoute)route);
}

+ (NSString *)accessRouteNameForValue:(NSInteger)route {
    return GXAccessRouteName((GXAccessRoute)route);
}

static int64_t GXAcquireViaWorseQuery(NSString *path) {
    int64_t handle = -1;
    for (NSString *group in GXEntitlementsReader.usableAppGroups) {
        NSURL *root = [NSFileManager.defaultManager containerURLForSecurityApplicationGroupIdentifier:group];
        if ([GXMGTokenAccess isProtectedAppGroup:group containerPath:root.path]) {
            GXAccessLog(@"Skipping protected App Group %@ to protect LiveContainer/app data", group);
            continue;
        }
        // The final flag skips an unprivileged preflight stat; no target is created.
        handle = worse_query(path, group, false, true);
        if (handle == -4 && root) {
            // worse_query swaps Library/Caches for a symlink; a container without
            // Library/Caches needs the directory first.
            NSString *caches = [root.path stringByAppendingPathComponent:@"Library/Caches"];
            [NSFileManager.defaultManager createDirectoryAtPath:caches
                                    withIntermediateDirectories:YES attributes:nil error:nil];
            handle = worse_query(path, group, false, true);
        }
        if (handle >= 0) return handle;
    }
    return handle;
}

// Grant lease cache. Acquiring access is the slow part of every
// information read: hotd0g resolves a forged bookmark over XPC and
// the MobileGestalt route runs an App Group race, yet every screen
// used to acquire, read one plist, and release, so opening each
// tool paid that cost again and parallel reads queued behind the
// access layer's lock. A consumed sandbox extension stays valid
// until it is released, so successful grants are kept for the
// life of the process and handed out as the same lease sentinel
// the saved-token route already uses (releasing it is a no-op).
// Current values are still read from the real files every time;
// only the permission to reach them is reused. A cached grant is
// dropped and re-acquired when the path is no longer reachable,
// and the cache is keyed by the selected route so switching
// routes never reuses a grant from the other route.
static NSMutableDictionary<NSString *, NSNumber *> *GXGrantCache(void) {
    static NSMutableDictionary *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = NSMutableDictionary.new; });
    return cache;
}

static NSString *GXGrantCacheKey(NSString *path, GXAccessRoute route) {
    NSString *canonical = [path hasPrefix:@"/var/"]
        ? [@"/private" stringByAppendingString:path] : path;
    canonical = canonical.stringByStandardizingPath;
    while (canonical.length > 1 && [canonical hasSuffix:@"/"]) {
        canonical = [canonical substringToIndex:canonical.length - 1];
    }
    return [NSString stringWithFormat:@"%ld|%@",
            (long)route, canonical ?: @""];
}

+ (int64_t)acquirePathUncached:(NSString *)path route:(GXAccessRoute)route {
    if ([GXMGTokenAccess handlesPath:path]) {
        return [GXMGTokenAccess acquireForPath:path route:route];
    }

    if (route == GXAccessRouteHotd0g) {
        if (![GXHotd0gAccess supported]) return GXHotd0gErrorUnsupported;
        return [GXHotd0gAccess acquirePath:path];
    }
    if (route == GXAccessRouteWorseQuery) {
        return GXAcquireViaWorseQuery(path);
    }

    // Auto: try hotd0g first, then fall back to worse_query. Each channel logs
    // under its own tag so the log names the exploit actually used.
    if ([GXHotd0gAccess supported]) {
        int64_t hot = [GXHotd0gAccess acquirePath:path];
        if (hot >= 0) return hot;
    }
    return GXAcquireViaWorseQuery(path);
}

+ (int64_t)acquirePath:(NSString *)path {
    if ([GXSandboxToken hasTokenCoverageForPath:path]) {
        return GXSandboxTokenLeaseHandle;
    }
    GXAccessRoute route = GXAccessRouteSelected();
    NSString *key = GXGrantCacheKey(path, route);
    NSString *canonical = [key substringFromIndex:
        [key rangeOfString:@"|"].location + 1];
    NSMutableDictionary<NSString *, NSNumber *> *cache = GXGrantCache();
    static NSCondition *condition;
    static NSMutableDictionary<NSString *, NSThread *> *inFlight;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        condition = NSCondition.new;
        inFlight = NSMutableDictionary.new;
    });
    // The slow acquisition itself runs outside the lock, so a
    // cache hit never waits behind another screen's hotd0g
    // resolve or MobileGestalt race. Only callers asking for
    // the very same path wait, and only until that one
    // acquisition finishes; later callers reuse the kept grant.
    [condition lock];
    while (YES) {
        NSNumber *staleExact = nil;
        for (NSString *cachedKey in cache.allKeys) {
            NSString *cachedPath = [cachedKey substringFromIndex:
                [cachedKey rangeOfString:@"|"].location + 1];
            BOOL sameRoute = [cachedKey hasPrefix:
                [NSString stringWithFormat:@"%ld|", (long)route]];
            if (!sameRoute) continue;
            BOOL exact = [canonical isEqualToString:cachedPath];
            BOOL ancestor = !exact && [canonical hasPrefix:
                [cachedPath stringByAppendingString:@"/"]];
            if (!exact && !ancestor) continue;
            // An ancestor grant can read a descendant yet be
            // refused on write, so it only counts when the
            // path is writable through it; otherwise fall
            // through and acquire the path itself. An exact
            // grant only needs the path to still be there,
            // so read-only bundles keep their fast path.
            int mode = ancestor ? (R_OK | W_OK) : F_OK;
            if (access(canonical.fileSystemRepresentation,
                       mode) == 0) {
                [condition unlock];
                return GXSandboxTokenLeaseHandle;
            }
            if (exact) staleExact = cache[cachedKey];
        }
        if (staleExact) {
            // The kept grant for this exact path no longer
            // reaches it. Drop it instead of handing it out
            // again on every retry. Ancestor entries are
            // kept: they may still cover other paths.
            [cache removeObjectForKey:key];
            worse_query_release(staleExact.longLongValue);
        }
        NSThread *owner = inFlight[key];
        if (!owner) break;
        if (owner == NSThread.currentThread) {
            // Re-entrant acquisition of the same path from
            // inside an acquisition: do not wait on ourselves.
            [condition unlock];
            return [self acquirePathUncached:path route:route];
        }
        [condition wait];
    }
    inFlight[key] = NSThread.currentThread;
    [condition unlock];

    int64_t handle = [self acquirePathUncached:path route:route];

    [condition lock];
    [inFlight removeObjectForKey:key];
    int64_t result = handle;
    if (handle >= 0 && handle != GXSandboxTokenLeaseHandle) {
        if (cache.count >= 64 && !cache[key]) {
            // Never release kept grants here: another thread
            // may be reading or writing through one right
            // now, and callers only hold the lease sentinel,
            // so there is no reference count to check. Hand
            // this grant out uncached instead; the caller
            // releases it as it always has.
            result = handle;
        } else {
            NSNumber *previous = cache[key];
            if (previous) {
                worse_query_release(previous.longLongValue);
            }
            cache[key] = @(handle);
            result = GXSandboxTokenLeaseHandle;
        }
    }
    [condition broadcast];
    [condition unlock];
    return result;
}
+ (NSString *)containerForIdentifier:(NSString *)identifier {
    if (![GXAllowedApplications() containsObject:identifier]) return nil;
    @synchronized (self) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        NSString *key = [@"GestaltX.customization.container." stringByAppendingString:identifier];
        NSString *cached = [defaults stringForKey:key];
        if (GXApplicationPath(cached)) {
            int64_t h = [self acquirePath:cached];
            NSString *actual = GXContainerIdentity(cached);
            if (h >= 0) worse_query_release(h);
            GXAccessLog(@"container[%@]: cached=%@ handle=%lld actual=%@",identifier,cached,(long long)h,actual?:@"<nil>");
            if ([actual isEqualToString:identifier]) return cached;
            GXAccessLog(@"container[%@]: cached identity mismatch — %@",identifier,GXContainerDiagnostic(cached));
        } else {
            GXAccessLog(@"container[%@]: no cached container, running fsgetpath scan",identifier);
        }
        [defaults removeObjectForKey:key];
        struct statfs volume;
        if (statfs("/private/var/mobile/Containers/Data/Application", &volume)) {
            GXAccessLog(@"container[%@]: statfs failed errno=%d (%s)",identifier,errno,strerror(errno));
            return nil;
        }
        NSString *probe = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        int fd = open(probe.fileSystemRepresentation,O_CREAT|O_EXCL|O_WRONLY|O_NOFOLLOW|O_CLOEXEC,0600);
        if (fd < 0) {
            GXAccessLog(@"container[%@]: probe create failed errno=%d (%s)",identifier,errno,strerror(errno));
            return nil;
        }
        struct stat own; struct statfs ownVolume;
        BOOL valid = fstat(fd,&own) == 0 && fstatfs(fd,&ownVolume) == 0 &&
                     memcmp(&volume.f_fsid,&ownVolume.f_fsid,sizeof(fsid_t)) == 0;
        close(fd); unlink(probe.fileSystemRepresentation);
        if (!valid || (uint64_t)own.st_ino > UINT64_MAX-100000) {
            GXAccessLog(@"container[%@]: probe invalid (valid=%d ino=%llu)",identifier,valid,(unsigned long long)own.st_ino);
            return nil;
        }
        uint64_t upper = (uint64_t)own.st_ino + 100000;
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:45];
        NSMutableDictionary<NSString *,NSString *> *found = NSMutableDictionary.new;
        char buffer[4096];
        for (uint64_t ino=1; ino<=upper; ino++) {
            if (!(ino % 4096) && deadline.timeIntervalSinceNow < 0) break;
            @autoreleasepool {
                if (fsgetpath(buffer,sizeof(buffer),&volume.f_fsid,ino) <= 0) continue;
                NSString *path = [NSString stringWithUTF8String:buffer];
                if (!GXApplicationPath(path)) continue;
                int64_t h = [self acquirePath:path];
                NSString *actual = GXContainerIdentity(path);
                if (h >= 0) worse_query_release(h);
                if (actual && [GXAllowedApplications() containsObject:actual]) {
                    found[actual] = path;
                    [defaults setObject:path forKey:[@"GestaltX.customization.container." stringByAppendingString:actual]];
                }
                if (found[identifier]) return found[identifier];
            }
        }
        GXAccessLog(@"container[%@]: scan finished (up to ino=%llu, found=%@)",identifier,(unsigned long long)upper,found.allKeys);
        return nil;
    }
}
+ (BOOL)openApplication:(NSString *)identifier {
    // PosterBoard remains the wallpaper target; Phone and other launch apps are
    // also allowed so Dialer Themer / App Audio can jump back to the edited app.
    if (![GXAllowedApplications() containsObject:identifier] && !GXLaunchIdentifier(identifier)) return NO;
    dlopen("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices",RTLD_NOW|RTLD_LOCAL);
    Class workspace = NSClassFromString(@"LSApplicationWorkspace");
    if (![workspace respondsToSelector:@selector(defaultWorkspace)]) return NO;
    id shared = [workspace defaultWorkspace];
    return [shared respondsToSelector:@selector(openApplicationWithBundleID:)] &&
           [shared openApplicationWithBundleID:identifier];
}

+ (UIImage *)cachedApplicationIconForIdentifier:(NSString *)identifier
                                     bundlePath:(NSString *)bundlePath
                                          scale:(CGFloat)scale {
    // Same cache the loader fills; peek without loading.
    return [self applicationIconForIdentifier:identifier
                                   bundlePath:bundlePath
                                        scale:scale
                                   cacheOnly:YES];
}
+ (UIImage *)applicationIconForIdentifier:(NSString *)identifier
                               bundlePath:(NSString *)bundlePath
                                    scale:(CGFloat)scale
                                cacheOnly:(BOOL)cacheOnly {
    if (!GXLaunchIdentifier(identifier)) return nil;
    static NSCache<NSString *, UIImage *> *cache;
    static NSMutableDictionary<NSString *, NSDate *> *missing;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        cache = NSCache.new;
        cache.countLimit = 512;
        missing = NSMutableDictionary.new;
    });
    NSString *cacheKey = [NSString stringWithFormat:@"%@|%@|%.1f",
        identifier, bundlePath ?: @"", (double)scale];
    @synchronized (cache) {
        UIImage *hit = [cache objectForKey:cacheKey];
        if (hit || cacheOnly) return hit;
    }
    return [self loadApplicationIconForIdentifier:identifier
                                       bundlePath:bundlePath
                                            scale:scale
                                            cache:cache
                                          missing:missing
                                         cacheKey:cacheKey];
}
+ (UIImage *)loadApplicationIconForIdentifier:(NSString *)identifier
                                   bundlePath:(NSString *)bundlePath
                                        scale:(CGFloat)scale
                                        cache:(NSCache *)cache
                                      missing:(NSMutableDictionary *)missing
                                     cacheKey:(NSString *)cacheKey {
    @synchronized (cache) {
        NSDate *failedAt = missing[cacheKey];
        if (failedAt
            && [failedAt timeIntervalSinceNow] > -60) return nil;
        if (failedAt) [missing removeObjectForKey:cacheKey];
    }
    UIImage *icon = nil;
    @try {
        SEL selector = NSSelectorFromString(
            @"_applicationIconImageForBundleIdentifier:format:scale:");
        if ([UIImage respondsToSelector:selector]) {
            for (int format = 0; format < 3 && !icon; format++) {
                id candidate = ((id (*)(id, SEL, id, int, double))objc_msgSend)(
                    UIImage.class, selector, identifier, format,
                    (double)(scale > 0 ? scale : 3));
                if ([candidate isKindOfClass:UIImage.class] &&
                    ((UIImage *)candidate).size.width > 0)
                    icon = candidate;
            }
        }
    } @catch (NSException *exception) {}
    if (!icon && bundlePath.length) {
        @try {
            int64_t handle = [self acquirePath:bundlePath];
            NSDictionary *info = [NSDictionary
                dictionaryWithContentsOfFile:
                    [bundlePath stringByAppendingPathComponent:
                        @"Info.plist"]];
            NSMutableArray<NSString *> *names = NSMutableArray.new;
            NSDictionary *icons = info[@"CFBundleIcons"];
            NSDictionary *primary = icons[@"CFBundlePrimaryIcon"];
            for (id name in primary[@"CFBundleIconFiles"] ?: @[])
                if ([name isKindOfClass:NSString.class])
                    [names addObject:name];
            for (id name in info[@"CFBundleIconFiles"] ?: @[])
                if ([name isKindOfClass:NSString.class])
                    [names addObject:name];
            if (info[@"CFBundleIconFile"])
                [names addObject:info[@"CFBundleIconFile"]];
            for (NSString *name in names) {
                NSString *base = name.pathExtension.length
                    ? name.stringByDeletingPathExtension : name;
                for (NSString *suffix in
                     @[@"@3x.png", @"@2x.png", @".png"]) {
                    NSString *file = [bundlePath
                        stringByAppendingPathComponent:
                            [base stringByAppendingString:suffix]];
                    icon = [UIImage imageWithContentsOfFile:file];
                    if (icon) break;
                }
                if (icon) break;
            }
            if (handle >= 0) worse_query_release(handle);
        } @catch (NSException *exception) {}
    }
    @synchronized (cache) {
        if (icon) {
            [cache setObject:icon forKey:cacheKey];
            [missing removeObjectForKey:cacheKey];
        } else if (missing.count < 1024) {
            missing[cacheKey] = NSDate.date;
        }
    }
    return icon;
}
+ (UIImage *)applicationIconForIdentifier:(NSString *)identifier
                               bundlePath:(NSString *)bundlePath
                                    scale:(CGFloat)scale {
    return [self applicationIconForIdentifier:identifier
                                   bundlePath:bundlePath
                                        scale:scale
                                   cacheOnly:NO];
}

// General-purpose data-container resolver used by Dialer Themer (Phone) and any
// future feature that needs a non-PosterBoard container. Reuses the same
// fsgetpath + identity xattr scan as containerForIdentifier:, but accepts any
// launch identifier and caches under GestaltX.launch.container.* so
// applicationContainer(for:hint:) can reuse the result.
+ (NSString *)resolveDataContainerForIdentifier:(NSString *)identifier {
    if (!GXLaunchIdentifier(identifier)) return nil;
    if ([identifier isEqualToString:NSBundle.mainBundle.bundleIdentifier]) return NSHomeDirectory();
    // Prefer an already-verified launch cache / inventory hint.
    NSString *existing = [self applicationContainerForIdentifier:identifier hint:nil];
    if (existing) return existing;
    NSDictionary *inventory = [self launchApplicationInventory:YES];
    NSArray *apps = [inventory[@"applications"] isKindOfClass:NSArray.class] ? inventory[@"applications"] : @[];
    for (id item in apps) {
        if (![item isKindOfClass:NSDictionary.class]) continue;
        if (![item[@"identifier"] isEqualToString:identifier]) continue;
        NSString *hint = [item[@"container"] isKindOfClass:NSString.class] ? item[@"container"] : nil;
        NSString *verified = [self applicationContainerForIdentifier:identifier hint:hint];
        if (verified) return verified;
    }
    @synchronized (self) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        NSString *key = [@"GestaltX.launch.container." stringByAppendingString:identifier];
        NSString *cached = [defaults stringForKey:key];
        if (GXApplicationPath(cached)) {
            int64_t h = [self acquirePath:cached];
            NSString *actual = GXContainerIdentity(cached);
            if (h >= 0) worse_query_release(h);
            if ([actual isEqualToString:identifier]) return cached;
            [defaults removeObjectForKey:key];
        }
        struct statfs volume;
        if (statfs("/private/var/mobile/Containers/Data/Application", &volume)) {
            GXAccessLog(@"resolveDataContainer[%@]: statfs failed errno=%d (%s)", identifier, errno, strerror(errno));
            return nil;
        }
        NSString *probe = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        int fd = open(probe.fileSystemRepresentation, O_CREAT|O_EXCL|O_WRONLY|O_NOFOLLOW|O_CLOEXEC, 0600);
        if (fd < 0) return nil;
        struct stat own; struct statfs ownVolume;
        BOOL valid = fstat(fd, &own) == 0 && fstatfs(fd, &ownVolume) == 0 &&
                     memcmp(&volume.f_fsid, &ownVolume.f_fsid, sizeof(fsid_t)) == 0;
        close(fd); unlink(probe.fileSystemRepresentation);
        if (!valid || (uint64_t)own.st_ino > UINT64_MAX - 100000) return nil;
        uint64_t upper = (uint64_t)own.st_ino + 100000;
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:45];
        char buffer[4096];
        GXAccessLog(@"resolveDataContainer[%@]: fsgetpath scan up to ino=%llu", identifier, (unsigned long long)upper);
        for (uint64_t ino = 1; ino <= upper; ino++) {
            if (!(ino % 4096) && deadline.timeIntervalSinceNow < 0) break;
            @autoreleasepool {
                if (fsgetpath(buffer, sizeof(buffer), &volume.f_fsid, ino) <= 0) continue;
                NSString *path = [NSString stringWithUTF8String:buffer];
                if (!GXApplicationPath(path)) continue;
                int64_t h = [self acquirePath:path];
                NSString *actual = GXContainerIdentity(path);
                if (h >= 0) worse_query_release(h);
                if (![actual isEqualToString:identifier]) continue;
                [defaults setObject:path forKey:key];
                GXAccessLog(@"resolveDataContainer[%@]: found %@", identifier, path);
                return path;
            }
        }
        GXAccessLog(@"resolveDataContainer[%@]: scan finished without a match", identifier);
        return nil;
    }
}
@end
