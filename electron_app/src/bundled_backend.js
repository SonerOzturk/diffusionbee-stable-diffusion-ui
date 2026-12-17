import { app } from 'electron'
import { spawn } from 'child_process'
import { existsSync } from 'fs'
import path from 'path'

const isWindows = process.platform === 'win32'
const corePath = path.join(process.resourcesPath, 'core')
const interpreter = isWindows
    ? path.join(corePath, 'python', 'python.exe')
    : path.join(corePath, 'python', 'bin', 'python3')

export function hasBundledPythonBackend() {
    return app.isPackaged && (isWindows || (process.platform === 'darwin' && existsSync(interpreter)))
}

export function startBundledPythonBackend(args = []) {
    const script = path.join(corePath, 'backends', 'stable_diffusion', 'diffusionbee_backend.py')

    return spawn(interpreter, ['-X', 'utf8', '-B', '-u', script, ...args], {
        windowsHide: true,
        env: { ...process.env, PYTHONNOUSERSITE: '1', CUDA_VISIBLE_DEVICES: '-1' },
    })
}
