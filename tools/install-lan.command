#!/bin/zsh
set -eu
cd "${0:A:h}"
out="$PWD/../发行包"
mkdir -p "$out/扫码工具"
touch "$out/.gdignore"
xcrun clang -fobjc-arc -framework Foundation -framework CoreImage -framework CoreGraphics -framework ImageIO lan/扫码工具/QR.m -o "$out/扫码工具/makeQR"
cp lan/扫码工具/android_lan.py "$out/扫码工具/"
cp lan/{开启安卓下载,停止安卓下载}.command "$out/"
echo '请将 Android APK 放在发行包目录，命名为 WindFarm.apk，再运行「开启安卓下载」。'
