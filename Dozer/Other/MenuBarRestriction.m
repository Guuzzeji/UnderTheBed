/* Adapted from Hidden Bar's HBNativeVisibilityShim (MIT, Copyright © 2026 Console Labs).
 * https://github.com/consolelabs/hidden */

#import "MenuBarRestriction.h"
#import <dlfcn.h>
#import <objc/message.h>

// MenuBarClientCore backs macOS 27's assessment (exam lockdown) mode, which can
// limit the menu bar to an allow-list. It is resolved at runtime, so a macOS
// release that changes or removes it reports "unavailable" instead of failing
// at launch. macOS 27.4 beta refuses the request without a private entitlement.
static const char *DZFrameworkPath = "/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore";

static NSError *DZError(NSString *reason) {
    return [NSError errorWithDomain:@"DZMenuBarRestriction" code:1 userInfo:@{NSLocalizedDescriptionKey: reason}];
}

BOOL DZMenuBarRestrictionIsAvailable(void) {
    if (!dlopen(DZFrameworkPath, RTLD_NOW | RTLD_LOCAL)) {
        return NO;
    }
    Class configuration = NSClassFromString(@"MBAssessmentModeConfiguration");
    Class assertion = NSClassFromString(@"MBAssessmentModeAssertion");
    return configuration && assertion
        && [configuration instancesRespondToSelector:@selector(initWithAllowedSystemItems:allowedBundleIdentifiers:)]
        && [assertion instancesRespondToSelector:@selector(activateWithConfiguration:completionHandler:)]
        && [assertion instancesRespondToSelector:@selector(invalidate)];
}

void DZMenuBarRestrictionActivate(NSArray<NSNumber *> *allowedSystemItems,
                                  NSArray<NSString *> *allowedBundleIdentifiers,
                                  void (^completion)(id _Nullable assertion, NSError * _Nullable error)) {
    void (^finish)(id, NSError *) = ^(id assertion, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(assertion, error); });
    };
    if (!DZMenuBarRestrictionIsAvailable()) {
        finish(nil, DZError(@"MenuBarClientCore is unavailable on this macOS"));
        return;
    }
    @try {
        // Both lists must be NSArrays: the framework indexes into them.
        id configuration = ((id (*)(id, SEL, NSArray *, NSArray *))objc_msgSend)(
            [NSClassFromString(@"MBAssessmentModeConfiguration") alloc],
            @selector(initWithAllowedSystemItems:allowedBundleIdentifiers:),
            [allowedSystemItems copy], [allowedBundleIdentifiers copy]);
        id assertion = [[NSClassFromString(@"MBAssessmentModeAssertion") alloc] init];
        if (!configuration || !assertion) {
            finish(nil, DZError(@"Could not create the menu bar restriction"));
            return;
        }
        ((void (*)(id, SEL, id, void (^)(NSError *)))objc_msgSend)(
            assertion, @selector(activateWithConfiguration:completionHandler:), configuration, ^(NSError *error) {
                finish(error ? nil : assertion, error);
            });
    } @catch (NSException *exception) {
        finish(nil, DZError([NSString stringWithFormat:@"%@: %@", exception.name, exception.reason]));
    }
}

void DZMenuBarRestrictionInvalidate(id assertion) {
    @try {
        if ([assertion respondsToSelector:@selector(invalidate)]) {
            ((void (*)(id, SEL))objc_msgSend)(assertion, @selector(invalidate));
        }
    } @catch (NSException *exception) {
        NSLog(@"MenuBarRestriction: invalidate raised %@: %@", exception.name, exception.reason);
    }
}
