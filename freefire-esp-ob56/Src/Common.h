#pragma once
#include <stdint.h>
#include <math.h>
#include <string.h>
#include <stdio.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

struct Vec3 { float x, y, z; };
struct Vec2 { float x, y; };
struct Quat { float x, y, z, w; };

static inline Vec3 V3(float x, float y, float z) { Vec3 v; v.x = x; v.y = y; v.z = z; return v; }
static inline Vec3 V3Add(Vec3 a, Vec3 b) { return V3(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline Vec3 V3Sub(Vec3 a, Vec3 b) { return V3(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline Vec3 V3Scale(Vec3 a, float s) { return V3(a.x * s, a.y * s, a.z * s); }
static inline float V3Dot(Vec3 a, Vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }

static inline Vec3 V3Cross(Vec3 a, Vec3 b) {
    return V3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);
}

static inline float V3Len(Vec3 a) { return sqrtf(V3Dot(a, a)); }

static inline Vec3 V3Norm(Vec3 a) {
    float l = V3Len(a);
    return l > 1e-6f ? V3Scale(a, 1.0f / l) : V3(0, 0, 0);
}

// Unity Matrix4x4 is column-major: element(row, col) = m[col*4 + row]
struct Mat4 { float m[16]; };

static inline Mat4 Mat4Mul(const Mat4 &a, const Mat4 &b) {
    Mat4 r;
    memset(&r, 0, sizeof(r));
    for (int c = 0; c < 4; c++) {
        for (int row = 0; row < 4; row++) {
            float s = 0;
            for (int k = 0; k < 4; k++) s += a.m[k * 4 + row] * b.m[c * 4 + k];
            r.m[c * 4 + row] = s;
        }
    }
    return r;
}

static inline Quat QuatMul(Quat a, Quat b) {
    Quat r;
    r.x = a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y;
    r.y = a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x;
    r.z = a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w;
    r.w = a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z;
    return r;
}

// Unity Quaternion.Euler(x = pitch, y = yaw, z = roll)  ->  qY * qX * qZ
static inline Quat QuatEuler(float pitchDeg, float yawDeg, float rollDeg) {
    float px = pitchDeg * 0.5f * (float)M_PI / 180.f;
    float py = yawDeg   * 0.5f * (float)M_PI / 180.f;
    float pz = rollDeg  * 0.5f * (float)M_PI / 180.f;
    Quat qx = { sinf(px), 0, 0, cosf(px) };
    Quat qy = { 0, sinf(py), 0, cosf(py) };
    Quat qz = { 0, 0, sinf(pz), cosf(pz) };
    return QuatMul(QuatMul(qy, qx), qz);
}

static inline Quat QuatNorm(Quat q) {
    float l = sqrtf(q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w);
    if (l < 1e-6f) { Quat i = { 0, 0, 0, 1 }; return i; }
    Quat r = { q.x / l, q.y / l, q.z / l, q.w / l };
    return r;
}

static inline Quat QuatSlerp(Quat a, Quat b, float t) {
    float dot = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
    if (dot < 0) { b.x = -b.x; b.y = -b.y; b.z = -b.z; b.w = -b.w; dot = -dot; }
    if (dot > 0.9995f) {
        Quat r = { a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t,
                   a.z + (b.z - a.z) * t, a.w + (b.w - a.w) * t };
        return QuatNorm(r);
    }
    float th0 = acosf(dot);
    float th = th0 * t;
    float s0 = cosf(th) - dot * sinf(th) / sinf(th0);
    float s1 = sinf(th) / sinf(th0);
    Quat r = { a.x * s0 + b.x * s1, a.y * s0 + b.y * s1,
               a.z * s0 + b.z * s1, a.w * s0 + b.w * s1 };
    return QuatNorm(r);
}

static inline Vec3 QuatRotate(Quat q, Vec3 v) {
    Vec3 u = { q.x, q.y, q.z };
    Vec3 t = V3Scale(V3Cross(u, v), 2.0f);
    return V3Add(V3Add(v, V3Scale(t, q.w)), V3Cross(u, t));
}

// Unity convention: yaw 0 -> +Z, +yaw turns right (+X), +pitch looks down
static inline Quat QuatLookDir(Vec3 dir) {
    dir = V3Norm(dir);
    float yaw = atan2f(dir.x, dir.z) * 180.0f / (float)M_PI;
    float pitch = -asinf(dir.y) * 180.0f / (float)M_PI;
    return QuatEuler(pitch, yaw, 0);
}
