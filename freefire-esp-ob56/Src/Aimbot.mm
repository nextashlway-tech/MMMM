#import "Aimbot.h"
#import "ESP.h"
#import "Config.h"
#include <math.h>

// كيختار أقرب هدف للـ crosshair (بالزاوية) وكيلف الكاميرا عليه
void Aimbot_Tick(void) {
    if (!gCfg.aimEnabled) return;
    if (gCfg.aimHold && !gAimHeld) return;
    if (!ESP_CamOK()) return;

    Vec3 camPos = ESP_CameraPos();
    Quat cur    = ESP_CamRot();
    Vec3 fwd    = QuatRotate(cur, V3(0, 0, 1));

    float cosLimit = cosf(gCfg.aimFovDeg * (float)M_PI / 180.0f);

    static Entity ents[ESP_MAX_ENTITIES];
    int n = ESP_GetEntities(ents, ESP_MAX_ENTITIES);
    if (n <= 0) return;

    int   best    = -1;
    float bestDot = cosLimit;

    for (int i = 0; i < n; i++) {
        Vec3 aimPt = gCfg.aimHead ? ents[i].head : ents[i].feet;
        Vec3 dir = V3Norm(V3Sub(aimPt, camPos));
        float d = V3Dot(fwd, dir);
        if (d > bestDot) {
            bestDot = d;
            best = i;
        }
    }
    if (best < 0) return;

    Vec3 target = gCfg.aimHead ? ents[best].head : ents[best].feet;
    Quat want = QuatLookDir(V3Sub(target, camPos));

    float t = gCfg.aimSmooth;
    if (t < 0.01f) t = 0.01f;
    if (t > 1.0f)  t = 1.0f;

    Quat nxt = QuatSlerp(cur, want, t);
    ESP_SetCamRot(nxt);
}
