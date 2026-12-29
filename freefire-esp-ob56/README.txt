FFESP — Free Fire ESP / Aimbot / Anti-ban (OB56, iOS arm64)
=============================================================

شنو كاين:
  Tweak.xm          نقطة الدخول (%ctor) — كيشعل الـbypass و من بعد الـESP
  Src/Bypass.mm     anti-ban: كيخبي الجيلبريك / frida / substrate / dyld images /
                    DYLD_* env / P_TRACED / fork / URL schemes
  Src/IL2CPP.mm     حل أسماء il2cpp (Camera / Transform / Component) بالاسم، بلا أوفسيت
  Src/Mem.mm        قراية/كتابة فـ الذاكرة (vm_read_overwrite / vm_write)
  Src/Offsets.h     أوفسيتات OB56 (خاصك تعمرهم — شوف تحت)
  Src/Offsets.mm    كيقرا الأوفسيتات من ملف نصي
  Src/ESP.mm        اللاعبين + World2Screen + الرسم (box / line / hp / name / dist)
  Src/Aimbot.mm     كيلف الكاميرا على أقرب هدف (slerp + FOV)
  Src/Overlay.mm    نافذة فوق اللعبة + CADisplayLink
  Src/Menu.mm       زر عايم + بانيل switches + زر AIM

البناء (Theos):
  export THEOS=/opt/theos          # ولا مسار ديالك
  make package FINALPACKAGE=1

  → .theos/obj/FFESP.dylib
  → packages/com.zaka.ffesp_1.0.0_iphoneos-arm64.deb

  rootless (Dopamine / ElleKit):
  فك التعليق على THEOS_PACKAGE_SCHEME = rootless فـ Makefile ومن بعد نفس الأمر.

الأوفسيتات (OB56):
  الحوايج لي كتحتاج: staticGameFacade / facadeToMatch / matchToPlayerList /
  playerTeam / playerHealth / playerMaxHealth / playerDead / playerName.

  طريقتين باش تعمرهم:
  1) عدل Src/Offsets.h وعاود كمبل.
  2) ولا (بلا كمبيل) حط الملف:
     /var/mobile/Documents/ffesp_offsets.txt
     سطر لكل واحد، مثال:
       staticGameFacade=0x...
       facadeToMatch=0x...
       matchToPlayerList=0x...
       playerHealth=0x...
     (القيم إلا بقاو 0: ESP/Aimbot كيبقاو طافيين بلا ما يطيح اللعبة.)

ملاحظة:
  UnityEngine (Camera/Transform/Component) كيتحل بالاسم من il2cpp، ما كيحتاجش أوفسيت.
  الكود ما تكومپلاش فهاد الجهاز — خاصك Theos + iOS SDK.
