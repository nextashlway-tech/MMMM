#pragma once
#include <stdint.h>

struct FFCfg {
    // ---- ESP ----
    bool  espEnabled   = true;
    bool  espBox       = true;
    bool  espLine      = true;
    bool  espHealth    = true;
    bool  espName      = false;
    bool  espDistance  = true;
    float maxDistance  = 250.0f;   // بالأمتار

    // ---- Aimbot ----
    bool  aimEnabled   = false;
    bool  aimHold      = false;    // يخدم غير وهو مضغوط على زر AIM
    float aimFovDeg    = 12.0f;    // نصف قطر الزاوية (درجات)
    float aimSmooth    = 0.30f;    // 0.05 = بطيء / 1.0 = فوري
    bool  aimHead      = true;

    // ---- Misc ----
    bool  bypass       = true;
    int   frameSkip    = 2;        // كل شحال من فريم نقراو الذاكرة
};

extern FFCfg gCfg;
extern bool  gAimHeld;
