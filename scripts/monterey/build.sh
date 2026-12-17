#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s):$(uname -m)" != "Darwin:x86_64" ]]; then
    echo "Run this build on Intel macOS." >&2
    exit 1
fi

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
app_dir="$repo/electron_app"
build="$app_dir/.monterey-build"
export MONTEREY_CORE_PATH="$build/core"
export MONTEREY_ELECTRON_DIST="$build/electron"
mkdir -p "$MONTEREY_CORE_PATH/backends" "$MONTEREY_ELECTRON_DIST"

download() {
    local destination="$1"
    local url="$2"
    local checksum="$3"

    if [[ ! -f "$destination" ]] ||
        ! printf '%s  %s\n' "$checksum" "$destination" | shasum -a 256 -c -s; then
        curl --fail --location --retry 2 --silent --show-error "$url" --output "$destination"
    fi
    printf '%s  %s\n' "$checksum" "$destination" | shasum -a 256 -c
}

download "$build/python.tar.gz" \
    'https://github.com/astral-sh/python-build-standalone/releases/download/20260414/cpython-3.10.20%2B20260414-x86_64-apple-darwin-install_only_stripped.tar.gz' \
    b5688c34e20cff37e2cd65ef968633801e6c4e126736eeb01121f0f139b99a03
download "$build/realesrgan.zip" \
    https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-macos.zip \
    e0ad05580abfeb25f8d8fb55aaf7bedf552c375b5b4d9bd3c8d59764d2cc333a
download "$MONTEREY_ELECTRON_DIST/electron-v13.6.9-darwin-x64.zip" \
    https://github.com/electron/electron/releases/download/v13.6.9/electron-v13.6.9-darwin-x64.zip \
    3393f0e87f30be325b76fb2275fe2d5614d995457de77fe00fa6eef2d60f331e

tar -xzf "$build/python.tar.gz" -C "$MONTEREY_CORE_PATH"
python_home="$MONTEREY_CORE_PATH/python"
"$python_home/bin/python3" -m pip install --platform macosx_12_3_x86_64 \
    --implementation cp --python-version 3.10.20 --abi cp310 --only-binary=:all: \
    --no-deps --no-compile --upgrade --target "$python_home/lib/python3.10/site-packages" \
    -r "$repo/scripts/monterey/requirements.txt"
cp -R "$repo/backends/stable_diffusion" "$repo/backends/stable_diffusion_tf_models" \
    "$repo/backends/model_converter" "$MONTEREY_CORE_PATH/backends/"
unzip -qo "$build/realesrgan.zip" 'models/*' 'README_macos.md' -d "$MONTEREY_CORE_PATH"
unzip -p "$build/realesrgan.zip" realesrgan-ncnn-vulkan > "$MONTEREY_CORE_PATH/realesrgan_ncnn_macos"
chmod +x "$MONTEREY_CORE_PATH/realesrgan_ncnn_macos"

cd "$app_dir"
npm ci --ignore-scripts --no-audit --no-fund
export ELECTRON_OVERRIDE_DIST_PATH="$MONTEREY_ELECTRON_DIST"
export CSC_IDENTITY_AUTO_DISCOVERY=false
npm run electron:build -- --mac dir --x64 --publish never

app="$app_dir/dist_electron/mac/DiffusionBee.app"
test -d "$app"
python3 "$repo/scripts/monterey/check_target.py" "$app"
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"

stage="$(mktemp -d "$build/dmg.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/DiffusionBee.app"
ln -s /Applications "$stage/Applications"
version="$(node -p 'require("./package.json").version')"
installer="$app_dir/dist_electron/DiffusionBee-Monterey-Intel-$version.dmg"
hdiutil create -ov -fs HFS+ -format UDZO -volname "DiffusionBee" -srcfolder "$stage" "$installer"
hdiutil verify "$installer"
