TARGET := iphone:clang:latest:15.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BannerStudio
BannerStudio_FILES = Tweak.x BannerStudioEngine.swift
BannerStudio_CFLAGS = -fobjc-arc
BannerStudio_SWIFTFLAGS = -target arm64-apple-ios15.0
BannerStudio_FRAMEWORKS = UIKit CoreGraphics CoreImage PhotosUI QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
