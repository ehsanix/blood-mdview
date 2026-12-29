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

// Runs a panel or a question and gives the keyboard back to the app's window afterwards.
static NSModalResponse run_modal(NSModalResponse (^show)(void)) {
    NSWindow *before = NSApp.keyWindow ?: NSApp.mainWindow;
    NSModalResponse got = show();
    [before makeKeyAndOrderFront:nil];
    return got;
}

// Shows the Mac picker: 0 opens a file, 1 opens a folder, 2 names a new file. Writes the chosen UTF-8 path to `out`.
// For kind 2, `out` holds the folder to start in. Returns the length, 0 when cancelled, or -1 on failure.
int32_t bloodview_pick(int32_t kind, uint8_t *out, size_t cap) {
    if (NSApp == nil) return -1;
    __block int32_t result = -1;
    on_main(^{
        @autoreleasepool {
            NSSavePanel *panel;
            if (kind == 2) {
                panel = [NSSavePanel savePanel];
                panel.nameFieldStringValue = @"Untitled.md";
                NSString *dir = [NSString stringWithUTF8String:(const char *)out];
                if (dir.length > 0) panel.directoryURL = [NSURL fileURLWithPath:dir isDirectory:YES];
                UTType *md = [UTType typeWithFilenameExtension:@"md"];
                if (md) panel.allowedContentTypes = @[ md ];
            } else {
                NSOpenPanel *open = [NSOpenPanel openPanel];
                open.canChooseFiles = kind == 0;
                open.canChooseDirectories = kind == 1;
                open.allowsMultipleSelection = NO;
                panel = open;
            }
            if (kind == 0) {
                NSMutableArray<UTType *> *types = [NSMutableArray array];
                for (NSString *ext in @[ @"md", @"markdown", @"mdown", @"mkd" ]) {
                    UTType *t = [UTType typeWithFilenameExtension:ext];
                    if (t) [types addObject:t];
                }
                panel.allowedContentTypes = types;
                panel.allowsOtherFileTypes = YES;
            }
            if (run_modal(^{ return [panel runModal]; }) != NSModalResponseOK) { result = 0; return; }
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

// Asks about unsaved changes. Kind 0: 1 saves, 2 does not save, 0 stays.
// Kind 1, when another program changed the file: 1 overwrites it, 0 stays.
int32_t bloodview_ask(int32_t kind, const uint8_t *name, size_t len) {
    if (NSApp == nil) return 0;
    __block int32_t result = 0;
    on_main(^{
        @autoreleasepool {
            NSString *file = [[NSString alloc] initWithBytes:name length:len encoding:NSUTF8StringEncoding] ?: @"this file";
            NSAlert *alert = [[NSAlert alloc] init];
            alert.alertStyle = NSAlertStyleWarning;
            if (kind == 1) {
                alert.messageText = [NSString stringWithFormat:@"Another program changed %@ after you opened it.", file];
                alert.informativeText = @"Replace those changes with yours?";
                [alert addButtonWithTitle:@"Cancel"];
                [alert addButtonWithTitle:@"Replace"];
                result = run_modal(^{ return [alert runModal]; }) == NSAlertSecondButtonReturn ? 1 : 0;
                return;
            }
            alert.messageText = [NSString stringWithFormat:@"Save your changes to %@?", file];
            [alert addButtonWithTitle:@"Save"];
            [alert addButtonWithTitle:@"Cancel"];
            [alert addButtonWithTitle:@"Don't Save"];
            NSModalResponse got = run_modal(^{ return [alert runModal]; });
            result = got == NSAlertFirstButtonReturn ? 1 : got == NSAlertThirdButtonReturn ? 2 : 0;
        }
    });
    return result;
}
