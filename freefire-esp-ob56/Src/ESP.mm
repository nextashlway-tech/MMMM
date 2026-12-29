#import "ESP.h"
#import "Mem.h"
#import "IL2CPP.h"
#import "Offsets.h"
#import "Config.h"
#include <vector>

static std::vector<Entity> gEnts;
static Mat4  gVP;
static bool  gVPok = false;
static CGSize gLastSize = { 0, 0 };

// ---- resolved il2cpp function pointers ----
typedef void *(*fn_cam_main)(void);
typedef Mat4  (*fn_cam_mat)(void *);
typedef void *(*fn_get_transform)(void *);
typedef Vec3  (*fn_get_pos)(void *);
typedef Quat  (*fn_get_rot)(void *);
typedef void  (*fn_set_rot)(void *, Quat);

static fn_cam_main      p_cam_main = NULL;
static fn_cam_mat       p_cam_vm = NULL;
static fn_cam_mat       p_cam_pm = NULL;
static fn_get_transform p_get_transform = NULL;
static fn_get_pos       p_get_pos = NULL;
static fn_get_rot       p_get_rot = NULL;
static fn_set_rot       p_set_rot = NULL;

// ============================================================
//  init
// ============================================================

void ESP_Init(void) {
    void *camCls   = IL2CPP_Class("UnityEngine", "Camera");
    void *transCls = IL2CPP_Class("UnityEngine", "Transform");
    void *compCls  = IL2CPP_Class("UnityEngine", "Component");

    if (camCls) {
        p_cam_main = (fn_cam_main)IL2CPP_Method(camCls, "get_main", 0);
        p_cam_vm   = (fn_cam_mat) IL2CPP_Method(camCls, "get_worldToCameraMatrix", 0);
        p_cam_pm   = (fn_cam_mat) IL2CPP_Method(camCls, "get_projectionMatrix", 0);
    }
    if (compCls) {
        p_get_transform = (fn_get_transform)IL2CPP_Method(compCls, "get_transform", 0);
    }
    if (transCls) {
        p_get_pos = (fn_get_pos)IL2CPP_Method(transCls, "get_position", 0);
        p_get_rot = (fn_get_rot)IL2CPP_Method(transCls, "get_rotation", 0);
        p_set_rot = (fn_set_rot)IL2CPP_Method(transCls, "set_rotation", 1);
    }
}

// ============================================================
//  camera helpers
// ============================================================

static void *CamObj(void) {
    return (p_cam_main) ? p_cam_main() : NULL;
}

bool ESP_CamOK(void) {
    return p_cam_main && p_cam_vm && p_cam_pm && CamObj() != NULL;
}

static uintptr_t CamTransform(void) {
    void *cam = CamObj();
    if (!cam || !p_get_transform) return 0;
    return (uintptr_t)p_get_transform(cam);
}

Vec3 ESP_CameraPos(void) {
    uintptr_t tr = CamTransform();
    if (!tr || !p_get_pos) return V3(0, 0, 0);
    return p_get_pos((void *)tr);
}

Quat ESP_CamRot(void) {
    uintptr_t tr = CamTransform();
    if (!tr || !p_get_rot) { Quat i = { 0, 0, 0, 1 }; return i; }
    return p_get_rot((void *)tr);
}

void ESP_SetCamRot(Quat q) {
    uintptr_t tr = CamTransform();
    if (!tr || !p_set_rot) return;
    p_set_rot((void *)tr, q);
}

// ============================================================
//  projection
// ============================================================

static bool Project(const Mat4 &vp, Vec3 w, Vec2 *out, CGSize size) {
    float x  = vp.m[0] * w.x + vp.m[4] * w.y + vp.m[8]  * w.z + vp.m[12];
    float y  = vp.m[1] * w.x + vp.m[5] * w.y + vp.m[9]  * w.z + vp.m[13];
    float ww = vp.m[3] * w.x + vp.m[7] * w.y + vp.m[11] * w.z + vp.m[15];
    if (ww < 0.01f) return false;

    float ndcX = x / ww;
    float ndcY = y / ww;

    out->x = (ndcX * 0.5f + 0.5f) * (float)size.width;
    out->y = (1.0f - (ndcY * 0.5f + 0.5f)) * (float)size.height;
    return true;
}

bool ESP_WorldToScreen(Vec3 world, Vec2 *out) {
    if (!gVPok || !out) return false;
    CGSize s = gLastSize;
    if (s.width <= 0 || s.height <= 0) {
        s = [UIScreen mainScreen].bounds.size;
    }
    return Project(gVP, world, out, s);
}

// ============================================================
//  entity collection
// ============================================================

static void ReadIl2CppString(uintptr_t str, char *out, size_t cap) {
    if (!str || !cap) return;
    int len = MemReadT<int>(str + 0x10);
    if (len <= 0 || len > 40) return;

    uint16_t buf[64];
    memset(buf, 0, sizeof(buf));
    if (!MemRead(str + 0x14, buf, (size_t)len * 2)) return;

    size_t n = 0;
    for (int i = 0; i < len && n + 1 < cap; i++) {
        uint16_t c = buf[i];
        out[n++] = (c >= 32 && c < 127) ? (char)c : '?';
    }
    out[n] = 0;
}

static uintptr_t ReadPlayerList(void) {
    if (!gOff.staticGameFacade) return 0;
    uintptr_t base = IL2CPP_Base();
    if (!base) return 0;

    uintptr_t p = MemReadT<uintptr_t>(base + gOff.staticGameFacade);
    if (!p) return 0;

    if (gOff.facadeToMatch) {
        p = MemReadT<uintptr_t>(p + gOff.facadeToMatch);
        if (!p) return 0;
    }
    if (gOff.matchToPlayerList) {
        p = MemReadT<uintptr_t>(p + gOff.matchToPlayerList);
    }
    return p;
}

void ESP_Tick(void) {
    gVPok = false;
    gEnts.clear();

    // --- view-projection matrix ---
    void *cam = CamObj();
    if (cam && p_cam_vm && p_cam_pm) {
        Mat4 V = p_cam_vm(cam);
        Mat4 P = p_cam_pm(cam);
        gVP = Mat4Mul(P, V);
        gVPok = true;
    }

    if (!gCfg.espEnabled && !gCfg.aimEnabled) return;
    if (!Offsets_Ready()) return;

    // --- player list ---
    uintptr_t listObj = ReadPlayerList();
    if (!listObj) return;

    uintptr_t itemsOff = gOff.listToItems ? gOff.listToItems : 0x10;
    uintptr_t sizeOff  = gOff.listSize    ? gOff.listSize    : 0x18;

    uintptr_t items = MemReadT<uintptr_t>(listObj + itemsOff);
    int count       = MemReadT<int>(listObj + sizeOff);
    if (!items || count <= 0 || count > 500) return;

    Vec3 camPos = ESP_CameraPos();

    for (int i = 0; i < count; i++) {
        uintptr_t pl = MemReadT<uintptr_t>(items + (uintptr_t)i * sizeof(uintptr_t));
        if (!pl) continue;

        uintptr_t tr = 0;
        if (gOff.playerTransform) tr = MemReadT<uintptr_t>(pl + gOff.playerTransform);
        else if (p_get_transform) tr = (uintptr_t)p_get_transform((void *)pl);
        if (!tr || !p_get_pos) continue;

        Vec3 feet = p_get_pos((void *)tr);
        if (feet.x == 0 && feet.y == 0 && feet.z == 0) continue;

        float dist = V3Len(V3Sub(feet, camPos));
        if (dist < 0.5f || dist > gCfg.maxDistance) continue;

        Entity e;
        memset(&e, 0, sizeof(e));
        e.player = pl;
        e.feet   = feet;
        e.head   = V3(feet.x, feet.y + 1.75f, feet.z);
        e.dist   = dist;

        if (gOff.playerHealth)    e.hp    = MemReadT<float>(pl + gOff.playerHealth);
        else                      e.hp    = 100.0f;
        if (gOff.playerMaxHealth) e.maxHp = MemReadT<float>(pl + gOff.playerMaxHealth);
        else                      e.maxHp = 100.0f;
        if (e.maxHp <= 0.1f)      e.maxHp = 100.0f;
        if (e.hp < 0)             e.hp    = 0;

        e.team = gOff.playerTeam ? MemReadT<int>(pl + gOff.playerTeam) : 0;

        if (gOff.playerDead && MemReadT<uint8_t>(pl + gOff.playerDead)) continue;

        if (gOff.playerName) {
            uintptr_t s = MemReadT<uintptr_t>(pl + gOff.playerName);
            ReadIl2CppString(s, e.name, sizeof(e.name));
        }

        gEnts.push_back(e);
        if ((int)gEnts.size() >= ESP_MAX_ENTITIES) break;
    }
}

int ESP_GetEntities(Entity *out, int cap) {
    if (!out || cap <= 0) return 0;
    int n = (int)gEnts.size();
    if (n > cap) n = cap;
    for (int i = 0; i < n; i++) out[i] = gEnts[i];
    return n;
}

// ============================================================
//  drawing
// ============================================================

static void DrawTextAt(NSString *s, CGPoint p, UIColor *c, CGFloat size) {
    [s drawAtPoint:p
    withAttributes:@{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:size],
        NSForegroundColorAttributeName: c
    }];
}

void ESP_Draw(CGContextRef ctx, CGSize size) {
    gLastSize = size;
    if (!gVPok || !gCfg.espEnabled) return;
    if (size.width <= 0 || size.height <= 0) return;

    CGFloat W = size.width, H = size.height;

    for (const Entity &e : gEnts) {
        Vec2 sTop, sBot;
        if (!Project(gVP, e.head, &sTop, size)) continue;
        if (!Project(gVP, e.feet, &sBot, size)) continue;

        if (sBot.y < -80 || sBot.y > H + 80) continue;
        if (sTop.x < -200 || sTop.x > W + 200) continue;

        float h = fabsf(sBot.y - sTop.y);
        if (h < 4.0f || h > H * 2.0f) continue;
        float w = h * 0.5f;

        CGRect box = CGRectMake(sTop.x - w / 2.0f, sTop.y, w, h);

        // ---- box ----
        if (gCfg.espBox) {
            CGContextSetLineWidth(ctx, 1.4f);
            CGContextSetStrokeColorWithColor(ctx,
                [UIColor colorWithRed:1.0 green:0.25 blue:0.2 alpha:0.95].CGColor);
            CGContextStrokeRect(ctx, box);

            CGContextSetLineWidth(ctx, 2.0f);
            CGContextSetStrokeColorWithColor(ctx,
                [UIColor colorWithRed:1.0 green:0.9 blue:0.2 alpha:0.95].CGColor);
            CGFloat t = w * 0.22f;
            CGPoint c[4] = {
                { box.origin.x, box.origin.y },
                { box.origin.x + box.size.width, box.origin.y },
                { box.origin.x, box.origin.y + box.size.height },
                { box.origin.x + box.size.width, box.origin.y + box.size.height }
            };
            for (int i = 0; i < 4; i++) {
                CGFloat dx = (i % 2 == 0) ? t : -t;
                CGFloat dy = (i < 2) ? t : -t;
                CGContextMoveToPoint(ctx, c[i].x, c[i].y);
                CGContextAddLineToPoint(ctx, c[i].x + dx, c[i].y);
                CGContextMoveToPoint(ctx, c[i].x, c[i].y);
                CGContextAddLineToPoint(ctx, c[i].x, c[i].y + dy);
            }
            CGContextStrokePath(ctx);
        }

        // ---- snapline ----
        if (gCfg.espLine) {
            CGContextSetLineWidth(ctx, 1.0f);
            CGContextSetStrokeColorWithColor(ctx,
                [UIColor colorWithWhite:1.0 alpha:0.35].CGColor);
            CGContextMoveToPoint(ctx, W / 2.0f, H);
            CGContextAddLineToPoint(ctx,
                                    box.origin.x + box.size.width / 2.0f,
                                    box.origin.y + box.size.height);
            CGContextStrokePath(ctx);
        }

        // ---- health bar ----
        if (gCfg.espHealth) {
            float pct = e.hp / e.maxHp;
            if (pct < 0.0f) pct = 0.0f;
            if (pct > 1.0f) pct = 1.0f;

            CGRect bg = CGRectMake(box.origin.x - 7.0f, box.origin.y, 4.0f, box.size.height);
            CGContextSetFillColorWithColor(ctx,
                [UIColor colorWithRed:0.1 green:0.1 blue:0.1 alpha:0.7].CGColor);
            CGContextFillRect(ctx, bg);

            CGRect fg = bg;
            fg.origin.y = bg.origin.y + bg.size.height * (1.0f - pct);
            fg.size.height = bg.size.height * pct;
            CGContextSetFillColorWithColor(ctx,
                [UIColor colorWithRed:(1.0f - pct) green:pct blue:0.15 alpha:0.95].CGColor);
            CGContextFillRect(ctx, fg);
        }

        // ---- name / distance ----
        if (gCfg.espName && e.name[0]) {
            NSString *nsn = [NSString stringWithUTF8String:e.name];
            DrawTextAt(nsn, CGPointMake(box.origin.x, box.origin.y - 16.0f),
                       [UIColor whiteColor], 11.0f);
        }
        if (gCfg.espDistance) {
            NSString *ds = [NSString stringWithFormat:@"%.0fm", e.dist];
            DrawTextAt(ds,
                       CGPointMake(box.origin.x + box.size.width / 2.0f - 12.0f,
                                   box.origin.y + box.size.height + 2.0f),
                       [UIColor colorWithRed:0.9 green:1.0 blue:0.6 alpha:0.95], 10.0f);
        }
    }

    // ---- aim FOV circle ----
    if (gCfg.aimEnabled) {
        CGFloat r = (gCfg.aimFovDeg / 60.0f) * H;
        if (r < 12) r = 12;
        if (r > H / 2) r = H / 2;
        CGContextSetLineWidth(ctx, 1.0f);
        CGContextSetStrokeColorWithColor(ctx,
            [UIColor colorWithRed:0.2 green:0.85 blue:1.0 alpha:0.55].CGColor);
        CGContextStrokeEllipseInRect(ctx,
            CGRectMake(W / 2.0f - r, H / 2.0f - r, r * 2.0f, r * 2.0f));
    }
}
