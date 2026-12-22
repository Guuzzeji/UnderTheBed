/* Adapted from Hidden Bar's HBNativeVisibilityShim (MIT, Copyright © 2026 Console Labs).
 * https://github.com/consolelabs/hidden */

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// The only boundary to macOS 27's private MenuBarClientCore framework. It is
// written in Objective-C so an exception raised by a changed private API is
// caught instead of crashing the app.

// Whether the framework, both classes and every selector used below resolve.
BOOL UTBMenuBarRestrictionIsAvailable(void);

// macOS hides every status item except the given system items and the items of
// the given apps. The completion runs on the main queue with the assertion to
// hold (the restriction lasts until it is invalidated or this process exits),
// or with an error.
void UTBMenuBarRestrictionActivate(NSArray<NSNumber *> *allowedSystemItems,
                                  NSArray<NSString *> *allowedBundleIdentifiers,
                                  void (^completion)(id _Nullable assertion, NSError * _Nullable error));

void UTBMenuBarRestrictionInvalidate(id assertion);

NS_ASSUME_NONNULL_END
