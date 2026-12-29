#import "Offsets.h"
#import <Foundation/Foundation.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

FFOffsets gOff = {};

struct OffField {
    const char *name;
    size_t      off;
};

static const OffField kOffFields[] = {
    { "staticGameFacade",  offsetof(FFOffsets, staticGameFacade)  },
    { "facadeToMatch",     offsetof(FFOffsets, facadeToMatch)     },
    { "matchToPlayerList", offsetof(FFOffsets, matchToPlayerList) },
    { "listToItems",       offsetof(FFOffsets, listToItems)       },
    { "listSize",          offsetof(FFOffsets, listSize)          },
    { "playerTransform",   offsetof(FFOffsets, playerTransform)   },
    { "playerTeam",        offsetof(FFOffsets, playerTeam)        },
    { "playerHealth",      offsetof(FFOffsets, playerHealth)      },
    { "playerMaxHealth",   offsetof(FFOffsets, playerMaxHealth)   },
    { "playerDead",        offsetof(FFOffsets, playerDead)        },
    { "playerName",        offsetof(FFOffsets, playerName)        },
    { "aimSensitivity",    offsetof(FFOffsets, aimSensitivity)    },
    { NULL, 0 }
};

void Offsets_Load(void) {
    NSString *path = @"/var/mobile/Documents/ffesp_offsets.txt";
    NSError *err = nil;
    NSString *txt = [NSString stringWithContentsOfFile:path
                                              encoding:NSUTF8StringEncoding
                                                 error:&err];
    if (!txt || txt.length == 0) return;

    for (NSString *rawLine in [txt componentsSeparatedByString:@"\n"]) {
        NSString *line = [rawLine stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (line.length == 0 || [line hasPrefix:@"#"] || [line hasPrefix:@"//"]) continue;

        NSRange eq = [line rangeOfString:@"="];
        if (eq.location == NSNotFound) continue;

        NSString *key = [[line substringToIndex:eq.location]
                         stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        NSString *val = [[line substringFromIndex:eq.location + 1]
                         stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];

        unsigned long long v = strtoull(val.UTF8String, NULL, 0);
        const char *k = key.UTF8String;
        if (!k) continue;

        for (int i = 0; kOffFields[i].name; i++) {
            if (strcmp(k, kOffFields[i].name) == 0) {
                *(uintptr_t *)((char *)&gOff + kOffFields[i].off) = (uintptr_t)v;
                break;
            }
        }
    }
}

bool Offsets_Ready(void) {
    return gOff.staticGameFacade != 0;
}
