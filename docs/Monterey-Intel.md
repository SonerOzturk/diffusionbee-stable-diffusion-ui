# DiffusionBee 2.3.0 for Intel macOS Monterey

This community build targets Intel Macs on macOS Monterey 12.3.1 or later.
Open the DMG and drag DiffusionBee to Applications. The app is ad-hoc signed
and has no Apple notarization.

Stable Diffusion 1.x and 2.x use the bundled TensorFlow CPU backend and
require AVX. The default SD 1.5 model downloads about 2.44 GB on the first
generation. Downloaded models live in `~/.diffusionbee/downloaded_assets`.
Custom models are imported into `~/.diffusionbee/imported_models`.

To build from source, run `bash scripts/monterey/build.sh` on an Intel Mac
with Node.js 16 and the Apple command-line tools. The DMG is written to
`electron_app/dist_electron/`. The build checks the deployment targets of
Intel binaries. The release workflow runs an SD 1.5 generation test on a
GitHub-hosted Intel macOS runner.
