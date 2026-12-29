#pragma once
#include <stdint.h>

// ============================================================
//  Free Fire — OB56 (iOS / arm64)
//
//  كل أوفسيت هنا كيتبدل مع كل أبديت. القيم اللي = 0 مازال ما
//  تعمراتش، والكود كيشوفها وكيطفي الجزء اللي كيحتاجها بلا ما
//  يخوي اللعبة (crash).
//
//  كيفاش تعمرهم:
//   1) دامب اللعبة: Il2CppDumper على UnityFramework + global-metadata.dat
//   2) فـ dump.cs قلب على الكلاسات/الفيلدات وخد الأوفسيت
//   3) عمر هنا، ولا حط ملف:
//        /var/mobile/Documents/ffesp_offsets.txt
//      سطر لكل واحد:   playerHealth=0x1A8
//
//  ملاحظة: أسماء UnityEngine (Camera / Transform / Component)
//  كتلقاهم أوتوماتيكياً من il2cpp بلا أوفسيت.
// ============================================================

struct FFOffsets {
    // ---- سلسلة اللاعبين (pointer chain) ----
    uintptr_t staticGameFacade;   // offset من base ديال UnityFramework -> pointer للـ GameFacade
    uintptr_t facadeToMatch;      // GameFacade  -> Match / Game
    uintptr_t matchToPlayerList;  // Match       -> List<Player*>
    uintptr_t listToItems;        // List.items  (عادة 0x10)
    uintptr_t listSize;           // List._size  (عادة 0x18)

    // ---- Player ----
    uintptr_t playerTransform;    // Player -> Transform*   (إلا 0: كيستعمل Component::get_transform)
    uintptr_t playerTeam;         // int
    uintptr_t playerHealth;       // float
    uintptr_t playerMaxHealth;    // float
    uintptr_t playerDead;         // uint8 (1 = ميت)
    uintptr_t playerName;         // Il2CppString*

    // ---- Aimbot ----
    uintptr_t aimSensitivity;     // محجوز
};

extern FFOffsets gOff;

// كيتقرا من /var/mobile/Documents/ffesp_offsets.txt إلا كان
void Offsets_Load(void);

// واش عندنا الحد الأدنى باش ESP يخدم
bool Offsets_Ready(void);
