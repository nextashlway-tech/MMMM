# ============================================================
#  FFESP — Free Fire ESP / Aimbot / Anti-ban (OB56)
#  Build:  make package FINALPACKAGE=1
#  Out:    .theos/obj/FFESP.dylib  +  packages/com.zaka.ffesp_*.deb
# ============================================================

TARGET := iphone:clang:latest:14.0
ARCHS = arm64 arm64e

# إلا كنتي على جيلبريك rootless (Dopamine / ElleKit) فك التعليق:
# THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FFESP

FFESP_FILES = Tweak.xm $(wildcard Src/*.mm)
FFESP_CFLAGS = -fobjc-arc -std=c++17 -ISrc -Wno-deprecated-declarations -Wno-unused-function -Wno-unused-variable -Wno-shorten-64-to-32
FFESP_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore
# MSHookFunction كيتجاب بـ dlsym فالرانتايم، ماشي خاصنا نلينكو substrate (كيطيح لينك على CI)
# FFESP_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 'Free Fire' || true"
