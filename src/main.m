#import <CoreFoundation/CoreFoundation.h>
#import <Foundation/Foundation.h>
#import "Sharing.h"
#include <err.h>
#include <getopt.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>

CFMutableArrayRef discovered;

NSString *name;
NSMutableArray *urls;
bool foundNode = false;

void airdropBrowserCallBack(SFBrowserRef browser, SFNodeRef node, CFStringRef protocol, SFBrowserFlags flags, SFBrowserError error, void *info) {
    CFArrayRef children = SFBrowserCopyChildren(browser, node);

    for (int i = 0; i < CFArrayGetCount(children); i++) {
        SFNodeRef node = (SFNodeRef)CFArrayGetValueAtIndex(children, i);
        if (![(__bridge NSArray *)discovered containsObject:(__bridge id)node]) {
            printf("name: '%s',", [(__bridge_transfer NSString *)SFNodeCopyComputerName(node) UTF8String]);
            printf(" id: '%s'`\n", [(__bridge_transfer NSString *)SFNodeCopyRealName(node) UTF8String]);
            CFArrayAppendValue(discovered, node);
        }
    }
    CFRelease(children);
}

int scan(int argc, char **argv) {
    discovered = CFArrayCreateMutable(kCFAllocatorDefault, 0, &kCFTypeArrayCallBacks);
    SFBrowserRef browser = SFBrowserCreate(kCFAllocatorDefault, kSFBrowserKindAirDrop);
    SFBrowserSetDispatchQueue(browser, dispatch_get_main_queue());
    SFBrowserContext context = {};

    SFBrowserSetClient(browser, airdropBrowserCallBack, &context);
    SFBrowserOpenNode(browser, 0, 0, 0);

    CFRunLoopRunInMode(kCFRunLoopDefaultMode, 1, false);

    CFRelease(discovered);
    SFBrowserInvalidate(browser);

    return 0;
}

void airdropSendOperationCallback(SFOperationRef operation, SFOperationEvent event, CFDictionaryRef results, void *info) {
    NSError *error;
    NSNumber *copied, *total;

    switch (event) {
        case CANCELED:
            exit(1);
            CFRunLoopStop(CFRunLoopGetCurrent());
            break;
        case FINISHED:
            CFRunLoopStop(CFRunLoopGetCurrent());
            break;
        case ERROR:
            error = (__bridge_transfer NSError *)CFDictionaryGetValue(results, kSFOperationErrorKey);
            errx(1, "%s", error.localizedDescription.UTF8String);
            break;
        case PROGRESS:
            copied = (__bridge_transfer NSNumber *)CFDictionaryGetValue(results, kSFOperationBytesCopiedKey);
            total = (__bridge_transfer NSNumber *)CFDictionaryGetValue(results, kSFOperationTotalBytesKey);
            printf("%lld B/%lld B\n", copied.longLongValue, total.longLongValue);
            break;
        default:
            break;
    }
}

void airdropSendBrowserCallback(SFBrowserRef browser, SFNodeRef node, CFStringRef protocol, SFBrowserFlags flags, SFBrowserError error, void *info) {
    CFArrayRef children = SFBrowserCopyChildren(browser, node);

    for (int i = 0; i < CFArrayGetCount(children); i++) {
        SFNodeRef node = (SFNodeRef)CFArrayGetValueAtIndex(children, i);
        if (foundNode == false && ([(__bridge_transfer NSString *)SFNodeCopyComputerName(node) isEqualToString:name] || [(__bridge_transfer NSString *)SFNodeCopyRealName(node) isEqualToString:name])) {
            foundNode = true;
            SFOperationRef operation = SFOperationCreate(kCFAllocatorDefault, kSFOperationKindSender);
            SFOperationSetProperty(operation, kSFOperationItemsKey, (__bridge CFArrayRef)urls);
            SFOperationSetProperty(operation, kSFOperationNodeKey, node);
            SFOperationContext context = {};
            SFOperationSetDispatchQueue(operation, dispatch_get_main_queue());
            SFOperationSetClient(operation, airdropSendOperationCallback, &context);
            SFOperationResume(operation);
            break;
        }
    }
    CFRelease(children);
}

static NSURL *urlForArgument(const char *argument) {
    NSString *str = [NSString stringWithUTF8String:argument];
    if (str == nil) return nil;

    // try file
    if ([[NSFileManager defaultManager] fileExistsAtPath:str]) {
        return [NSURL fileURLWithPath:str];
    }

    // try url
    NSURL *url = [NSURL URLWithString:str];
    return url.scheme.length ? url : nil;
}

int send(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "Usage: airdrop send <receiver> <file-or-url> [file-or-url ...]\n");
        return 1;
    }

    name = [NSString stringWithUTF8String:argv[1]];
    urls = [[NSMutableArray alloc] init];

    for (int i = 2; i < argc; i++) {
        // find local file if exists, else parse url
        NSURL *url = urlForArgument(argv[i]);
        if (url == nil) {
            fprintf(stderr, "airdrop: '%s' is not an existing file or a valid URL\n", argv[i]);
            return 1;
        }
        [urls addObject:url];
    }

    SFBrowserRef browser = SFBrowserCreate(kCFAllocatorDefault, kSFBrowserKindAirDrop);
    SFBrowserSetDispatchQueue(browser, dispatch_get_main_queue());
    SFBrowserContext context = {};
    SFBrowserSetClient(browser, airdropSendBrowserCallback, &context);
    SFBrowserOpenNode(browser, 0, 0, 0);

    CFRunLoopRun();

    return 0;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "Usage: airdrop [scan | send] [arguments]\n");
            return 1;
        }

        NSString *command = [NSString stringWithUTF8String:argv[1]];

        if ([command isEqualToString:@"scan"]) {
            return scan(argc - 1, argv + 1);
        } else if ([command isEqualToString:@"send"]) {
            return send(argc - 1, argv + 1);
        }

        fprintf(stderr, "Usage: airdrop [scan | send] [arguments]\n");
        return 1;
    }
}
