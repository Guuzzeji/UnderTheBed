/* Adapted from Hidden Bar's HBNativeVisibilityShim (MIT, Copyright © 2026 Console Labs).
 * https://github.com/consolelabs/hidden */

#import "MenuBarRestriction.h"
#import <dlfcn.h>
#import <objc/message.h>

// MenuBarClientCore backs macOS 27's assessment (exam lockdown) mode, which can
// limit the menu bar to an allow-list. It is resolved at runtime, so a macOS
// release that changes or removes it reports "unavailable" instead of failing
// at launch. macOS 27.4 beta refuses the request without a private entitlement.
static const char *UTBFrameworkPath = "/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore";

static NSError *UTBError(NSString *reason) {
    return [NSError errorWithDomain:@"UTBMenuBarRestriction" code:1 userInfo:@{NSLocalizedDescriptionKey: reason}];
}

BOOL UTBMenuBarRestrictionIsAvailable(void) {
    if (!dlopen(UTBFrameworkPath, RTLD_NOW | RTLD_LOCAL)) {
        return NO;
    }
    Class configuration = NSClassFromString(@"MBAssessmentModeConfiguration");
    Class assertion = NSClassFromString(@"MBAssessmentModeAssertion");
    return configuration && assertion
        && [configuration instancesRespondToSelector:@selector(initWithAllowedSystemItems:allowedBundleIdentifiers:)]
        && [assertion instancesRespondToSelector:@selector(activateWithConfiguration:completionHandler:)]
        && [assertion instancesRespondToSelector:@selector(invalidate)];
}

void UTBMenuBarRestrictionActivate(NSArray<NSNumber *> *allowedSystemItems,
                                  NSArray<NSString *> *allowedBundleIdentifiers,
                                  void (^completion)(id _Nullable assertion, NSError * _Nullable error)) {
    void (^finish)(id, NSError *) = ^(id assertion, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(assertion, error); });
    };
    if (!UTBMenuBarRestrictionIsAvailable()) {
        finish(nil, UTBError(@"MenuBarClientCore is unavailable on this macOS"));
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
            finish(nil, UTBError(@"Could not create the menu bar restriction"));
            return;
        }
        ((void (*)(id, SEL, id, void (^)(NSError *)))objc_msgSend)(
            assertion, @selector(activateWithConfiguration:completionHandler:), configuration, ^(NSError *error) {
                finish(error ? nil : assertion, error);
            });
    } @catch (NSException *exception) {
        finish(nil, UTBError([NSString stringWithFormat:@"%@: %@", exception.name, exception.reason]));
    }
}

void UTBMenuBarRestrictionInvalidate(id assertion) {
    @try {
        if ([assertion respondsToSelector:@selector(invalidate)]) {
            ((void (*)(id, SEL))objc_msgSend)(assertion, @selector(invalidate));
        }
    } @catch (NSException *exception) {
        NSLog(@"MenuBarRestriction: invalidate raised %@: %@", exception.name, exception.reason);
    }
}
