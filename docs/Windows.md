# DiffusionBee for Windows x64

This community build targets 64-bit Windows 10 and 11 on Intel or AMD processors
with AVX support. Stable Diffusion runs on the CPU with the repository's
TensorFlow backend. It supports Stable Diffusion 1.x and 2.x. The first launch
of a generation downloads the selected model. The default SD 1.5 model is
approximately 2.44 GB. Real-ESRGAN upscaling requires a Vulkan-capable GPU.

- Downloaded models: `%USERPROFILE%\.diffusionbee\downloaded_assets`
- Imported models: `%USERPROFILE%\.diffusionbee\imported_models`
- Generated images: `%USERPROFILE%\.diffusionbee\images`

The installer is unsigned. TensorFlow may require the current
[Microsoft Visual C++ x64 Redistributable](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist).

To build the installer from source, run `bash scripts/windows/build.sh` in Git
Bash on Windows with Node.js 16, Python 3.10 or newer with pip, and curl.
On Linux, electron-builder additionally needs Wine. The installer is written to
`electron_app/dist_electron/`. The GitHub Actions workflow also verifies that
the bundled Windows backend reaches its ready state.

The installer contains the upstream Electron, Python and Real-ESRGAN runtimes
and the Python wheels declared in `scripts/windows/requirements.txt`.
