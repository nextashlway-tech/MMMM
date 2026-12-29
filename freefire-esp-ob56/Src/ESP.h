#pragma once
#import <UIKit/UIKit.h>
#include "Common.h"

#define ESP_MAX_ENTITIES 400

struct Entity {
    uintptr_t player;
    Vec3      feet;
    Vec3      head;
    float     hp;
    float     maxHp;
    int       team;
    float     dist;
    char      name[40];
};

void ESP_Init(void);
void ESP_Tick(void);
void ESP_Draw(CGContextRef ctx, CGSize size);

// ---- helpers مشتركة مع Aimbot ----
bool  ESP_CamOK(void);
Vec3  ESP_CameraPos(void);
Quat  ESP_CamRot(void);
void  ESP_SetCamRot(Quat q);
int   ESP_GetEntities(Entity *out, int cap);
bool  ESP_WorldToScreen(Vec3 world, Vec2 *out);
