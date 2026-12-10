#!/bin/bash
# 一键编译并生成可供 TrollStore（巨魔）安装的 IPA
# 前提：本机已安装 Xcode（App Store 免费下载并登录 Apple ID）
set -euo pipefail

cd "$(dirname "$0")"

echo "==> [1/5] 生成 Xcode 工程"
python3 generate_project.py

echo "==> [2/5] 检查 Xcode"
if ! xcodebuild -version >/dev/null 2>&1; then
  echo "错误：未找到 Xcode。请先到 App Store 搜索 Xcode 下载安装。"
  exit 1
fi

echo "==> [3/5] 编译 Release 版本"
xcodebuild \
  -project WatermarkCamera.xcodeproj \
  -scheme WatermarkCamera \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  build

APP_PATH="$(find build -type d -name 'WatermarkCamera.app' | head -1)"
if [ -z "$APP_PATH" ]; then
  echo "错误：编译产物未找到"
  exit 1
fi

echo "==> [4/5] 打包并伪签名（TrollStore 需要）"
rm -rf Payload IPA
mkdir -p Payload IPA
cp -R "$APP_PATH" Payload/

chmod +x tools_ldid
./tools_ldid -S Payload/WatermarkCamera.app/WatermarkCamera

echo "==> [5/5] 生成 IPA"
zip -qr IPA/WatermarkCamera.ipa Payload
echo "完成：IPA/WatermarkCamera.ipa"
ls -lh IPA/WatermarkCamera.ipa
