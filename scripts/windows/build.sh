#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
build_dir="$repo/electron_app/.windows-build"
core="$build_dir/core"
dist="$build_dir/electron"
mkdir -p "$core/python" "$core/backends" "$core/realesrgan" "$dist"

case "$(uname -s)" in
    MINGW*|MSYS*)
        python_cmd=python
        export WINDOWS_CORE_PATH="$(cygpath -m "$core")"
        export WINDOWS_ELECTRON_DIST="$(cygpath -m "$dist")"
        ;;
    *)
        python_cmd=python3
        export WINDOWS_CORE_PATH="$core"
        export WINDOWS_ELECTRON_DIST="$dist"
        ;;
esac

download_verified() {
    local destination="$1"
    local url="$2"
    local checksum="$3"

    if [[ ! -f "$destination" ]] ||
        ! printf '%s  %s\n' "$checksum" "$destination" | sha256sum --check --status; then
        curl --fail --location --retry 2 --silent --show-error "$url" --output "$destination"
    fi
    printf '%s  %s\n' "$checksum" "$destination" | sha256sum --check
}

download_verified "$build_dir/python.zip" \
    https://www.python.org/ftp/python/3.10.11/python-3.10.11-embed-amd64.zip \
    608619f8619075629c9c69f361352a0da6ed7e62f83a0e19c63e0ea32eb7629d
download_verified "$build_dir/realesrgan.zip" \
    https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-windows.zip \
    abc02804e17982a3be33675e4d471e91ea374e65b70167abc09e31acb412802d
download_verified "$dist/electron-v13.6.9-win32-x64.zip" \
    https://github.com/electron/electron/releases/download/v13.6.9/electron-v13.6.9-win32-x64.zip \
    b8dfd2395a685e335484fce1b18bfd5c5481c3ea97a6d6becbffd8beabb658e3

"$python_cmd" -m zipfile -e "$build_dir/python.zip" "$core/python"
printf '%s\n' python310.zip . Lib/site-packages ../backends/stable_diffusion 'import site' \
    > "$core/python/python310._pth"
"$python_cmd" -m pip install --platform win_amd64 --implementation cp --python-version 3.10.11 \
    --abi cp310 --only-binary=:all: --no-deps --no-compile --upgrade \
    --target "$core/python/Lib/site-packages" -r "$repo/scripts/windows/requirements.txt"
cp -R "$repo/backends/stable_diffusion" "$repo/backends/stable_diffusion_tf_models" \
    "$repo/backends/model_converter" "$core/backends/"
"$python_cmd" - "$build_dir/realesrgan.zip" "$core/realesrgan" <<'PY'
import sys
from zipfile import ZipFile

archive_path, destination = sys.argv[1:]
with ZipFile(archive_path) as archive:
    files = ["realesrgan-ncnn-vulkan.exe", "vcomp140.dll", "README_windows.md"]
    files.extend(name for name in archive.namelist() if name.startswith("models/"))
    archive.extractall(destination, files)
PY

cd "$repo/electron_app"
npm ci --ignore-scripts --no-audit --no-fund
# Vue CLI requires an Electron path while registering its build commands.
export ELECTRON_OVERRIDE_DIST_PATH="$WINDOWS_ELECTRON_DIST"
export CSC_IDENTITY_AUTO_DISCOVERY=false
npm run electron:build -- --win nsis --x64 --publish never
