// Mac file picker and browser launch for Bloodview. Same functions as win/dialog.c.
#import <AppKit/AppKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

// AppKit only works on the main thread.
static void on_main(dispatch_block_t work) {
    if ([NSThread isMainThread]) work(); else dispatch_sync(dispatch_get_main_queue(), work);
}

// Shows the Mac picker. Writes the chosen UTF-8 path to `out`.
// Returns its length, 0 when cancelled, or -1 on failure.
int32_t bloodview_pick(int32_t folder, uint8_t *out, size_t cap) {
    if (NSApp == nil) return -1;
    __block int32_t result = -1;
    on_main(^{
        @autoreleasepool {
            NSOpenPanel *panel = [NSOpenPanel openPanel];
            panel.canChooseFiles = folder == 0;
            panel.canChooseDirectories = folder != 0;
            panel.allowsMultipleSelection = NO;
            if (!folder) {
                NSMutableArray<UTType *> *types = [NSMutableArray array];
                for (NSString *ext in @[ @"md", @"markdown", @"mdown", @"mkd" ]) {
                    UTType *t = [UTType typeWithFilenameExtension:ext];
                    if (t) [types addObject:t];
                }
                panel.allowedContentTypes = types;
                panel.allowsOtherFileTypes = YES;
            }
            if ([panel runModal] != NSModalResponseOK) { result = 0; return; }
            const char *path = panel.URL.fileSystemRepresentation;
            size_t n = path ? strlen(path) : 0;
            if (n == 0 || n > cap) return;
            memcpy(out, path, n);
            result = (int32_t)n;
        }
    });
    return result;
}

// Opens a web or mail address in the default app. Every other scheme is refused, because
// the system would otherwise run local programs named by a document.
int32_t bloodview_open_url(const uint8_t *url, size_t len) {
    if (len == 0 || len >= 2048) return -1;
    for (size_t i = 0; i < len; i++) {
        if (url[i] <= ' ' || url[i] == '"') return -1;
    }
    __block int32_t result = -1;
    on_main(^{
        @autoreleasepool {
            NSString *text = [[NSString alloc] initWithBytes:url length:len encoding:NSUTF8StringEncoding];
            NSURL *u = text ? [NSURL URLWithString:text] : nil;
            NSString *scheme = u.scheme.lowercaseString;
            if (![@[ @"https", @"http", @"mailto" ] containsObject:scheme ?: @""]) return;
            result = [[NSWorkspace sharedWorkspace] openURL:u] ? 0 : -1;
        }
    });
    return result;
}
