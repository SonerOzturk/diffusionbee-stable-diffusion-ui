try {
    var build_config = require('./build_config.json');
    console.log(build_config + "\n\n\n\n\n")
} catch (err) {
    var build_config = {}
}

const windowsCore = process.env.WINDOWS_CORE_PATH;
const montereyCore = process.env.MONTEREY_CORE_PATH;
const electronDist = process.env.MONTEREY_ELECTRON_DIST || process.env.WINDOWS_ELECTRON_DIST;
const macMinimumVersion = montereyCore ? "12.3.1" : (build_config.min_os_version || "12.6.0");

module.exports = {
    
    pluginOptions: {
        electronBuilder: {
            preload: './src/preload.js',
            
            // Or, for multiple preload files:
            // preload: { preload: 'src/preload.js', otherPreload: 'src/preload2.js' }
            builderOptions: {
                appId: 'com.diffusionbee.diffusionbee',
                artifactName: windowsCore ? "DiffusionBee-Windows-x64-${version}.${ext}" :
                    montereyCore ? "DiffusionBee-Monterey-Intel-${version}.${ext}" :
                        "DiffusionBee"+(build_config.build_name||"")+"-${version}.${ext}",

                ...(windowsCore || montereyCore ? {} : { afterSign: "./afterSignHook.js" }),
                ...(electronDist ? { electronDist } : {}),
                "extraResources": [{
                    "from": windowsCore || montereyCore || process.env.BACKEND_BUILD_PATH ,
                    "to": "core",
                    "filter": [
                        "**/*"
                    ]
                }], // access via path.join(path.dirname(__dirname), 'liner_core' );

                ...(windowsCore ? {} : { "mac": {
                    "icon" : "build/Icon-1024.png" , 
                    ...(montereyCore ? { identity: null, hardenedRuntime: false } : {
                        "hardenedRuntime": true,
                        "entitlements": "build/entitlements.mac.plist",
                        "entitlementsInherit": "build/entitlements.mac.plist"
                    }),
                    "minimumSystemVersion": macMinimumVersion,
                    "extendInfo": {
                        "LSMinimumSystemVersion": macMinimumVersion
                    } , 
                    
                    "target": {
                        "target": montereyCore ? "dir" : "dmg",
                        "arch": [
                            montereyCore ? "x64" : process.env.BUILD_ARCH
                        ]
                    }
                } }),

                "win": {
                    "icon" : "build/Icon-1024.png" , 
                    ...(windowsCore ? { signAndEditExecutable: false } : {}),
                    "target": {
                        "target": "nsis",
                        "arch": [
                            windowsCore ? "x64" : process.arch
                        ]
                    }
                }
            }


        }
    }
}
