const {app,BrowserWindow,shell}=require("electron");
const path=require("node:path");
function createWindow(){
 const win=new BrowserWindow({width:1600,height:900,minWidth:1100,minHeight:680,backgroundColor:"#101712",title:"VOXELIUM: WILDERNESS",autoHideMenuBar:true,webPreferences:{preload:path.join(__dirname,"preload.cjs"),contextIsolation:true,nodeIntegration:false,sandbox:true}});
 const dev=process.env.VITE_DEV_SERVER_URL;
 if(dev) win.loadURL(dev); else win.loadFile(path.join(__dirname,"..","dist","index.html"));
 win.webContents.setWindowOpenHandler(({url})=>{if(url.startsWith("https://"))shell.openExternal(url);return {action:"deny"};});
}
app.whenReady().then(()=>{createWindow();app.on("activate",()=>{if(BrowserWindow.getAllWindows().length===0)createWindow();});});
app.on("window-all-closed",()=>{if(process.platform!=="darwin")app.quit();});