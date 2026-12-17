import { app } from 'electron'
import { spawn } from 'child_process'
import path from 'path'

export function hasBundledWindowsBackend() {
    return process.platform === 'win32' && app.isPackaged
}

export function startWindowsBackend(args = []) {
    const corePath = path.join(process.resourcesPath, 'core')
    const interpreter = path.join(corePath, 'python', 'python.exe')
    const script = path.join(corePath, 'backends', 'stable_diffusion', 'diffusionbee_backend.py')

    return spawn(interpreter, ['-X', 'utf8', '-u', script, ...args], {
        windowsHide: true,
        env: { ...process.env, CUDA_VISIBLE_DEVICES: '-1' },
    })
}
