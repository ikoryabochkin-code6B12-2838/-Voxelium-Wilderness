const {contextBridge}=require("electron");
contextBridge.exposeInMainWorld("voxelium",Object.freeze({platform:process.platform,version:"0.1.0"}));