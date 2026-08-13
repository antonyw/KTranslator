#!/bin/bash
set -e

# 设置开发者目录与构建参数
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
BUILD_DIR="./build"
APP_NAME="KTranslator"
DMG_NAME="KTranslator.dmg"
ZIP_NAME="KTranslator.zip"

echo "🚀 开始编译 $APP_NAME Release 版本..."

# 清理旧构建产物
rm -rf "$BUILD_DIR"
rm -f "$DMG_NAME" "$ZIP_NAME"

# 编译 Release .app
xcodebuild -project KTranslator.xcodeproj \
  -scheme KTranslator \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR" \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

APP_PATH="$BUILD_DIR/Build/Products/Release/$APP_NAME.app"

echo "🔏 进行 Ad-Hoc 本地自签名..."
codesign --force --deep --sign - "$APP_PATH"

echo "📦 正在打包 ZIP 压缩包..."
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$ZIP_NAME"

echo "📦 正在准备 DMG 打包镜像..."
STAGING_DIR="$BUILD_DIR/Staging"
mkdir -p "$STAGING_DIR"

# 复制生成的 .app 到临时目录并创建 Applications 快捷方式
cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

echo "💿 生成 DMG 安装包..."
hdiutil create -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov -format UDZO \
  "$DMG_NAME"

# 清理临时目录
rm -rf "$STAGING_DIR"

echo "✅ 构建完成！"
echo "  - DMG 包: $(pwd)/$DMG_NAME"
echo "  - ZIP 包: $(pwd)/$ZIP_NAME"
