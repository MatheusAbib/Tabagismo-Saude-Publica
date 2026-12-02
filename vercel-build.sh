#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="3.41.6"
FLUTTER_DIR="$PWD/.flutter-sdk"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"

flutter --version
flutter config --enable-web
flutter pub get
flutter build web --release

mkdir -p build/web/assets/images
cp -R assets/images/. build/web/assets/images/
