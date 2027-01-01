#!/bin/sh
set -eu

SDK="${SDK:-$(xcrun --sdk iphoneos --show-sdk-path)}"
clang -dynamiclib -arch arm64 -march=armv8-a -target arm64-apple-ios14.0 \
  -isysroot "$SDK" -fobjc-arc -framework UIKit -framework QuartzCore \
  -Wl,-undefined,dynamic_lookup -Wl,-install_name,@rpath/hack.dylib \
  hack.c hack_ui.m -o hack.dylib

file hack.dylib
