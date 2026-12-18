import * as THREE from "three";
import "./style.css";
const mount=document.querySelector("#scene"),intro=document.querySelector("#intro"),hud=document.querySelector("#hud"),cross=document.querySelector("#crosshair"),toast=document.querySelector("#loading");
const scene=new THREE.Scene();scene.background=new THREE.Color("#b7a39a");scene.fog=new THREE.FogExp2("#b7a39a",.0052);
const camera=new THREE.PerspectiveCamera(67,innerWidth/innerHeight,.1,650);camera.position.set(0,2,12);
const renderer=new THREE.WebGLRenderer({antialias:true,powerPreference:"high-performance"});renderer.setPixelRatio(Math.min(devicePixelRatio,1.65));renderer.setSize(innerWidth,innerHeight);renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.outputColorSpace=THREE.SRGBColorSpace;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.12;mount.appendChild(renderer.domElement);
scene.add(new THREE.HemisphereLight("#d9e8e4","#293b2b",1.45));
const sun=new THREE.DirectionalLight("#ffe2b6",3.1);sun.position.set(-65,95,45);sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);sun.shadow.camera.left=-85;sun.shadow.camera.right=85;sun.shadow.camera.top=85;sun.shadow.camera.bottom=-85;scene.add(sun);
function rng(seed){let s=seed>>>0;return()=>((s=(s*1664525+1013904223)>>>0)/4294967296)}const random=rng(81377),clamp=THREE.MathUtils.clamp;
function height(x,z){return Math.sin(x*.035)*1.05+Math.cos(z*.042)*.8+Math.sin((x+z)*.022)*1.35+Math.cos((x-z)*.018)*.8}
const geo=new THREE.PlaneGeometry(420,420,180,180);geo.rotateX(-Math.PI/2);const p=geo.attributes.position,cols=[];const a=new THREE.Color("#263b2b"),b=new THREE.Color("#536747"),c=new THREE.Color("#8a8060");
for(let i=0;i<p.count;i++){const x=p.getX(i),z=p.getZ(i),h=height(x,z);p.setY(i,h);const n=clamp((h+2.5)/6,0,1),col=a.clone().lerp(b,n);if(h>1.8)col.lerp(c,clamp((h-1.8)/2.5,0,.55));cols.push(col.r,col.g,col.b)}geo.setAttribute("color",new THREE.Float32BufferAttribute(cols,3));geo.computeVertexNormals();const ground=new THREE.Mesh(geo,new THREE.MeshStandardMaterial({vertexColors:true,roughness:.96}));ground.receiveShadow=true;scene.add(ground);
const sky=new THREE.Mesh(new THREE.SphereGeometry(500,32,18),new THREE.ShaderMaterial({side:THREE.BackSide,uniforms:{top:{value:new THREE.Color("#465d78")},horizon:{value:new THREE.Color("#f3b78c")}},vertexShader:`varying vec3 v;void main(){vec4 w=modelMatrix*vec4(position,1.);v=normalize(w.xyz-cameraPosition);gl_Position=projectionMatrix*viewMatrix*w;}`,fragmentShader:`uniform vec3 top,horizon;varying vec3 v;void main(){float h=pow(max(v.y*.5+.5,0.),.72);gl_FragColor=vec4(mix(horizon,top,h),1.);}`}));scene.add(sky);
const grassGeo=new THREE.BufferGeometry();grassGeo.setAttribute("position",new THREE.Float32BufferAttribute([-.045,0,0,.045,0,0,.012,.62,0,-.045,0,0,.012,.62,0,-.02,.48,0],3));grassGeo.computeVertexNormals();const grass=new THREE.InstancedMesh(grassGeo,new THREE.MeshStandardMaterial({color:"#81945d",side:THREE.DoubleSide,roughness:1}),10500),dummy=new THREE.Object3D(),gc=new THREE.Color();
for(let i=0;i<10500;i++){const x=(random()-.5)*250,z=(random()-.5)*250;dummy.position.set(x,height(x,z)+.02,z);dummy.rotation.y=random()*Math.PI*2;dummy.scale.setScalar(.45+random()*1.25);dummy.updateMatrix();grass.setMatrixAt(i,dummy.matrix);gc.setHSL(.22+random()*.045,.24+random()*.24,.28+random()*.2);grass.setColorAt(i,gc)}scene.add(grass);
const bark=new THREE.MeshStandardMaterial({color:"#514335",roughness:1}),leaf=["#294735","#34553b","#3f6040","#4d6946"].map(x=>new THREE.MeshStandardMaterial({color:x,roughness:.94})),trunkGeo=new THREE.CylinderGeometry(.18,.42,8.5,9),crownGeo=new THREE.IcosahedronGeometry(1,2),forest=new THREE.Group();
for(let i=0;i<185;i++){const ang=random()*Math.PI*2,r=19+random()*160,x=Math.cos(ang)*r,z=Math.sin(ang)*r;if(Math.abs(x)<11&&z>-12&&z<22)continue;const size=.72+random()*1.5,tree=new THREE.Group(),trunk=new THREE.Mesh(trunkGeo,bark);trunk.position.y=4.1*size;trunk.scale.setScalar(size);trunk.castShadow=true;tree.add(trunk);const mat=leaf[Math.floor(random()*leaf.length)];for(let j=0;j<5;j++){const crown=new THREE.Mesh(crownGeo,mat),q=j*2.4;crown.position.set(Math.cos(q)*1.05*size,(6.2+(j%2)*1.2)*size,Math.sin(q)*.85*size);crown.scale.set((1.7+random()*.5)*size,(1.55+random()*.45)*size,(1.6+random()*.45)*size);crown.rotation.y=random()*Math.PI*2;crown.castShadow=true;tree.add(crown)}tree.position.set(x,height(x,z),z);tree.rotation.y=random()*Math.PI;forest.add(tree)}scene.add(forest);
const fernGeo=new THREE.BufferGeometry();fernGeo.setAttribute("position",new THREE.Float32BufferAttribute([0,0,0,-.18,.62,.04,-.02,.95,0,0,0,0,.2,.66,-.02,-.02,.95,0,0,0,0,-.4,.4,.08,-.02,.95,0,0,0,0,.4,.42,-.06,-.02,.95,0],3));fernGeo.computeVertexNormals();const ferns=new THREE.Group();for(let i=0;i<75;i++){const x=(random()-.5)*95,z=(random()-.5)*95,m=new THREE.Mesh(fernGeo,new THREE.MeshStandardMaterial({color:"#58764a",roughness:.9,side:THREE.DoubleSide}));m.position.set(x,height(x,z)+.04,z);m.rotation.y=random()*Math.PI*2;m.scale.setScalar(.65+random()*.9);ferns.add(m)}scene.add(ferns);
const hazeMat=new THREE.MeshBasicMaterial({color:"#d8d1b8",transparent:true,opacity:.075,depthWrite:false});for(let i=0;i<5;i++){const haze=new THREE.Mesh(new THREE.PlaneGeometry(360,20+i*4),hazeMat);haze.position.set(-65+i*30,8+i*3,-95-i*13);scene.add(haze)}

// Cinematic landmark: a small lakeside settlement, built as original 3D scene geometry.
const village=new THREE.Group();
const cabinWood=new THREE.MeshStandardMaterial({color:"#554536",roughness:.92});
const cabinDark=new THREE.MeshStandardMaterial({color:"#302c26",roughness:1});
const roofMat=new THREE.MeshStandardMaterial({color:"#343a32",roughness:.95});
const windowGlow=new THREE.MeshStandardMaterial({color:"#ffc879",emissive:"#e99a3f",emissiveIntensity:2.1,roughness:.35});
const stoneMat=new THREE.MeshStandardMaterial({color:"#68685b",roughness:1});
function makeCabin(x,z,scale=1){
 const g=new THREE.Group();
 const base=new THREE.Mesh(new THREE.BoxGeometry(7,4.1,6),cabinWood);base.position.y=2.05;g.add(base);
 const roof=new THREE.Mesh(new THREE.ConeGeometry(5.15,3.3,4),roofMat);roof.position.y=5.65;roof.rotation.y=Math.PI/4;roof.scale.z=.88;g.add(roof);
 for(const side of [-1,1]){const win=new THREE.Mesh(new THREE.PlaneGeometry(.95,1.05),windowGlow);win.position.set(side*3.51,2.25,.25);win.rotation.y=side*Math.PI/2;g.add(win);const backWin=new THREE.Mesh(new THREE.PlaneGeometry(.9,.95),windowGlow);backWin.position.set(.4,2.2,side*3.02);if(side===-1)backWin.rotation.y=Math.PI;g.add(backWin)}
 const door=new THREE.Mesh(new THREE.BoxGeometry(1.05,2.35,.14),cabinDark);door.position.set(0,1.18,3.08);g.add(door);
 const chimney=new THREE.Mesh(new THREE.BoxGeometry(.8,2,.8),stoneMat);chimney.position.set(2.4,6.1,-1.2);g.add(chimney);
 g.position.set(x,height(x,z),z);g.scale.setScalar(scale);g.rotation.y=.12;g.traverse(o=>{if(o.isMesh){o.castShadow=true;o.receiveShadow=true}});village.add(g);
}
makeCabin(34,-47,1.0);makeCabin(47,-57,.82);makeCabin(21,-62,.76);
const pathMat=new THREE.MeshStandardMaterial({color:"#81765c",roughness:1});
for(let i=0;i<9;i++){const stone=new THREE.Mesh(new THREE.CylinderGeometry(.8,.95,.12,7),pathMat);stone.position.set(33+i*1.1,height(33+i*1.1,-40-i*2.8)+.1,-40-i*2.8);stone.rotation.y=random()*Math.PI;village.add(stone)}
const fireRing=new THREE.Mesh(new THREE.TorusGeometry(1.25,.22,7,18),stoneMat);fireRing.rotation.x=Math.PI/2;fireRing.position.set(29,height(29,-55)+.18,-55);village.add(fireRing);
const fireCore=new THREE.Mesh(new THREE.ConeGeometry(.65,1.8,7),new THREE.MeshBasicMaterial({color:"#ff9a43"}));fireCore.position.set(29,height(29,-55)+1,-55);village.add(fireCore);
const fireLight=new THREE.PointLight("#ff9a52",8,22,2);fireLight.position.set(29,height(29,-55)+2,-55);village.add(fireLight);
for(let i=0;i<12;i++){const post=new THREE.Mesh(new THREE.BoxGeometry(.16,1.1,.16),cabinDark);post.position.set(17+i*2.8,height(17+i*2.8,-69)+.55,-69);village.add(post)}
scene.add(village);

// A quiet lake and layered mountain silhouettes give the menu a recognizable horizon.
const lake=new THREE.Mesh(new THREE.CircleGeometry(31,72),new THREE.MeshPhysicalMaterial({color:"#54716c",metalness:.18,roughness:.2,clearcoat:.8,clearcoatRoughness:.16,transparent:true,opacity:.88}));
lake.rotation.x=-Math.PI/2;lake.scale.set(1.55,.62,1);lake.position.set(-18,-1.55,-112);scene.add(lake);
const shoreMat=new THREE.MeshStandardMaterial({color:"#9a9277",roughness:1});
const shore=new THREE.Mesh(new THREE.TorusGeometry(32,.75,8,90),shoreMat);shore.rotation.x=Math.PI/2;shore.scale.set(1.55,.62,1);shore.position.set(-18,-1.42,-112);scene.add(shore);
const mountainMats=["#596a62","#718077","#8c9180"].map(color=>new THREE.MeshStandardMaterial({color,roughness:1}));
for(let i=0;i<13;i++){const x=-145+i*24,z=-190-(i%3)*12,rad=24+(i%4)*8,h=44+(i%5)*13;const peak=new THREE.Mesh(new THREE.ConeGeometry(rad,h,7),mountainMats[i%mountainMats.length]);peak.position.set(x,h*.48-3,z);peak.rotation.y=i*.37;scene.add(peak)}

// Sunset archipelago: layered islands rise from the lake beneath a warm low sun.
const islandRock=new THREE.MeshStandardMaterial({color:"#394b4b",roughness:.96});
const islandGreen=["#405e48","#58734e","#6e8055"].map(color=>new THREE.MeshStandardMaterial({color,roughness:1}));
for(let i=0;i<7;i++){
 const x=-118+i*38+(i%2)*7,z=-174-(i%3)*13,scale=.72+(i%4)*.16;
 const land=new THREE.Mesh(new THREE.SphereGeometry(1,18,12),islandRock);
 land.position.set(x,1.5+(i%3)*1.8,z);land.scale.set(18*scale,5.5*scale,11*scale);scene.add(land);
 const crown=new THREE.Mesh(new THREE.ConeGeometry(9*scale,18*scale,7),islandGreen[i%3]);
 crown.position.set(x+2,10*scale,z);crown.rotation.z=(i%2?.13:-.13);scene.add(crown);
 for(let j=0;j<4;j++){const tree=new THREE.Mesh(crownGeo,leaf[(i+j)%leaf.length]);tree.position.set(x-8*scale+j*4*scale,8*scale,z+((j%2)*3-1)*scale);tree.scale.set(2.4*scale,3.8*scale,2.4*scale);scene.add(tree)}
}
const sunsetSun=new THREE.Mesh(new THREE.SphereGeometry(10,32,24),new THREE.MeshBasicMaterial({color:"#ffe0ad"}));
sunsetSun.position.set(-34,34,-224);scene.add(sunsetSun);
const sunHalo=new THREE.Mesh(new THREE.SphereGeometry(16,32,24),new THREE.MeshBasicMaterial({color:"#ffb879",transparent:true,opacity:.16,depthWrite:false}));
sunHalo.position.copy(sunsetSun.position);scene.add(sunHalo);



const inventoryPanel=document.querySelector("#inventory"),dialogue=document.querySelector("#dialogue"),dialogueName=document.querySelector("#dialogue-name"),dialogueText=document.querySelector("#dialogue-text"),interactHint=document.querySelector("#interact-hint"),objectiveTitle=document.querySelector("#objective-title"),objectiveText=document.querySelector("#objective-text");
let inventoryOpen=false,dialogueOpen=false,nearbyNpc=null;
const inventory=[{name:"Дерево",count:3,icon:"▥"},{name:"Камень",count:2,icon:"◆"},{name:"Ягоды",count:4,icon:"●"}];
const npcData=[
 {name:"Мира",role:"Путница",x:8,z:-29,color:"#718c79",hair:"#342a25",lines:["Эй! Ты меня слышишь? Я уже думала, что в этом лесу никого не осталось.","Меня зовут Мира. Я шла к старой сторожке, но потеряла тропу. Ночью здесь лучше не оставаться одному.","У меня неподалёку есть небольшой костёр. Собери немного сухих веток и еды — встретимся там. Я расскажу, что здесь произошло."]},
 {name:"Элиас",role:"Лесной смотритель",x:-34,z:-82,color:"#8a765c",hair:"#b8a17c",lines:["Элиас. Не помню, чтобы приглашал тебя сюда.","Ты уже разговаривал с Мирой? Тогда будь осторожен с тем, что она рассказывает.","У старой станции ничего нет. И я бы на твоём месте туда не ходил. Забудь, что видел свет."]}
];
const npcs=[];
function makeNpc(data){
 const g=new THREE.Group(),skin=new THREE.MeshStandardMaterial({color:"#c99d7b",roughness:.9}),coat=new THREE.MeshStandardMaterial({color:data.color,roughness:.95}),pants=new THREE.MeshStandardMaterial({color:"#343b37",roughness:1}),hair=new THREE.MeshStandardMaterial({color:data.hair,roughness:1}),dark=new THREE.MeshStandardMaterial({color:"#242a25"});
 const torso=new THREE.Mesh(new THREE.CapsuleGeometry(.34,.62,4,8),coat);torso.position.y=1.18;g.add(torso);
 const head=new THREE.Mesh(new THREE.SphereGeometry(.24,12,10),skin);head.position.y=1.92;g.add(head);
 const haircap=new THREE.Mesh(new THREE.SphereGeometry(.245,12,8,0,Math.PI*2,0,Math.PI*.56),hair);haircap.position.y=2.02;g.add(haircap);
 const legs=new THREE.Mesh(new THREE.BoxGeometry(.42,.68,.28),pants);legs.position.set(0,.48,0);g.add(legs);
 const pack=new THREE.Mesh(new THREE.BoxGeometry(.42,.55,.2),dark);pack.position.set(0,1.3,.28);g.add(pack);
 const marker=new THREE.Mesh(new THREE.SphereGeometry(.09,10,8),new THREE.MeshBasicMaterial({color:"#d9edaa"}));marker.position.y=2.55;g.add(marker);
 g.position.set(data.x,height(data.x,data.z),data.z);g.rotation.y=Math.PI;if(data.name==="Элиас")g.visible=false;g.traverse(o=>{if(o.isMesh){o.castShadow=true;o.receiveShadow=true}});scene.add(g);npcs.push({data,group:g,marker,met:false,dialogueIndex:0});
}
npcData.forEach(makeNpc);
function renderInventory(){
 inventoryPanel.innerHTML='<div class="panel-top"><span>РЮКЗАК · ИНВЕНТАРЬ</span><button id="inventory-close">✕</button></div><p class="panel-sub">СОБРАННЫЕ РЕСУРСЫ</p><div class="inventory-grid">'+inventory.map((item,i)=>'<div class="inventory-slot"><b>'+item.icon+'</b><span>'+item.name+'</span><strong>'+item.count+'</strong><small>СЛОТ '+(i+1)+'</small></div>').join('')+Array.from({length:5},(_,i)=>'<div class="inventory-slot empty"><span>Пусто</span><small>СЛОТ '+(i+4)+'</small></div>').join('')+'</div><p class="panel-foot">Нажми E, чтобы закрыть инвентарь</p>';
 document.querySelector("#inventory-close").addEventListener("click",toggleInventory);
}
function toggleInventory(){if(!playing||dialogueOpen)return;inventoryOpen=!inventoryOpen;inventoryPanel.classList.toggle("visible",inventoryOpen);if(inventoryOpen){renderInventory();document.exitPointerLock?.()}else if(playing)renderer.domElement.requestPointerLock()}
function openDialogue(npc){
 dialogueOpen=true;nearbyNpc=null;interactHint.classList.remove("visible");dialogueName.textContent=npc.data.name+" · "+npc.data.role;
 const line=npc.data.lines[Math.min(npc.dialogueIndex, npc.data.lines.length-1)];dialogueText.textContent=line;
 dialogue.classList.add("visible");document.exitPointerLock?.();npc.met=true;const lastLine=npc.dialogueIndex>=npc.data.lines.length-1;npc.dialogueIndex=Math.min(npc.dialogueIndex+1,npc.data.lines.length-1);if(npc.data.name==="Мира"&&lastLine){const elias=npcs.find(n=>n.data.name==="Элиас");if(elias)elias.group.visible=true;}
 if(npc.data.name==="Мира"){objectiveTitle.textContent=lastLine?"Найди следы у старой тропы":"Поговори с Мирой ещё раз";objectiveText.textContent=lastLine?"После разговора с Мирой вдали появился незнакомец.":"Мира хочет рассказать тебе больше. Подойди к ней снова."}
 else {objectiveTitle.textContent="Вернись к Мире";objectiveText.textContent="Незнакомец явно что-то скрывает. Расскажи Мире о встрече."}
}
document.querySelector("#dialogue-continue").addEventListener("click",()=>{dialogue.classList.remove("visible");dialogueOpen=false;if(playing)renderer.domElement.requestPointerLock()});


const mapPanel=document.querySelector("#world-map"),mapCanvas=document.querySelector("#map-canvas"),mapCtx=mapCanvas.getContext("2d"),mapCoords=document.querySelector("#map-coords");
let mapOpen=false;
const MAP_SIZE=420,MAP_CELLS=84,MAP_CELL=MAP_SIZE/MAP_CELLS,explored=new Set();
function cellAt(v){return Math.max(0,Math.min(MAP_CELLS-1,Math.floor((v+MAP_SIZE/2)/MAP_CELL)))}
function revealAt(x,z){const cx=cellAt(x),cz=cellAt(z),radius=4;for(let dz=-radius;dz<=radius;dz++)for(let dx=-radius;dx<=radius;dx++){if(dx*dx+dz*dz>radius*radius)continue;const gx=cx+dx,gz=cz+dz;if(gx>=0&&gx<MAP_CELLS&&gz>=0&&gz<MAP_CELLS)explored.add(gz*MAP_CELLS+gx)}}
function worldToMap(x,z){return {x:(x+MAP_SIZE/2)/MAP_SIZE*640,y:(z+MAP_SIZE/2)/MAP_SIZE*640}}
function drawMap(){
 const ctx=mapCtx,w=640;ctx.clearRect(0,0,w,w);ctx.fillStyle="#111b17";ctx.fillRect(0,0,w,w);
 for(let gz=0;gz<MAP_CELLS;gz++)for(let gx=0;gx<MAP_CELLS;gx++){if(!explored.has(gz*MAP_CELLS+gx))continue;const wx=(gx+.5)*MAP_CELL-MAP_SIZE/2,wz=(gz+.5)*MAP_CELL-MAP_SIZE/2,h=height(wx,wz),shade=clamp((h+3)/8,0,1);ctx.fillStyle=h>2?"#77765c":shade>.55?"#536b49":"#344d39";ctx.fillRect(gx*640/MAP_CELLS,gz*640/MAP_CELLS,640/MAP_CELLS+1,640/MAP_CELLS+1)}
 ctx.strokeStyle="#c8d7b344";ctx.lineWidth=1;for(let n=0;n<=4;n++){const p=n*160;ctx.beginPath();ctx.moveTo(p,0);ctx.lineTo(p,640);ctx.moveTo(0,p);ctx.lineTo(640,p);ctx.stroke()}
 for(const tree of forest.children){const q=worldToMap(tree.position.x,tree.position.z),gx=cellAt(tree.position.x),gz=cellAt(tree.position.z);if(explored.has(gz*MAP_CELLS+gx)){ctx.fillStyle="#1d3024";ctx.beginPath();ctx.arc(q.x,q.y,2.5,0,Math.PI*2);ctx.fill()}}
 for(const n of npcs){if(!n.group.visible)continue;const q=worldToMap(n.group.position.x,n.group.position.z),gx=cellAt(n.group.position.x),gz=cellAt(n.group.position.z);if(explored.has(gz*MAP_CELLS+gx)){ctx.fillStyle=n.data.name==="Мира"?"#e3d5a0":"#d18b70";ctx.beginPath();ctx.arc(q.x,q.y,6,0,Math.PI*2);ctx.fill();ctx.strokeStyle="#18251d";ctx.lineWidth=2;ctx.stroke()}}
 const player=worldToMap(camera.position.x,camera.position.z);ctx.save();ctx.translate(player.x,player.y);ctx.rotate(-yaw);ctx.fillStyle="#f0efdc";ctx.beginPath();ctx.moveTo(0,-10);ctx.lineTo(7,8);ctx.lineTo(0,5);ctx.lineTo(-7,8);ctx.closePath();ctx.fill();ctx.strokeStyle="#17241b";ctx.lineWidth=2;ctx.stroke();ctx.restore();
 mapCoords.textContent="X "+Math.round(camera.position.x)+"  ·  Z "+Math.round(camera.position.z);
}
function toggleMap(){if(!playing||dialogueOpen||inventoryOpen)return;mapOpen=!mapOpen;mapPanel.classList.toggle("visible",mapOpen);if(mapOpen){revealAt(camera.position.x,camera.position.z);drawMap();document.exitPointerLock?.()}else if(playing)renderer.domElement.requestPointerLock()}
document.querySelector("#map-close").addEventListener("click",toggleMap);

const keys=new Set();let playing=false,yaw=0,pitch=-.06,mouseSensitivity=.0021;const velocity=new THREE.Vector3(),move=new THREE.Vector3(),clock=new THREE.Clock();
function startGame(){playing=true;camera.position.set(0,2,12);yaw=0;pitch=-.06;[".main-header",".menu-copy",".feature-cards",".social-links",".tagline"].forEach(s=>document.querySelector(s).classList.add("menu-hidden"));document.querySelector("#story-screen").classList.remove("visible");document.querySelector("#settings-screen").classList.remove("visible");hud.classList.add("visible");cross.classList.add("visible");localStorage.setItem("voxelium-save","started");renderer.domElement.requestPointerLock()}
document.querySelector("#enter").addEventListener("click",startGame);document.querySelector("#continue-game").addEventListener("click",startGame);document.querySelector("#story-start").addEventListener("click",startGame);document.querySelector("#card-forest").addEventListener("click",startGame);document.querySelector("#card-mountains").addEventListener("click",()=>document.querySelector("#story-screen").classList.add("visible"));
document.querySelector("#open-story").addEventListener("click",()=>document.querySelector("#story-screen").classList.add("visible"));document.querySelector("#close-story").addEventListener("click",()=>document.querySelector("#story-screen").classList.remove("visible"));document.querySelector("#open-settings").addEventListener("click",()=>document.querySelector("#settings-screen").classList.add("visible"));document.querySelector("#close-settings").addEventListener("click",()=>document.querySelector("#settings-screen").classList.remove("visible"));document.querySelector("#exit-game").addEventListener("click",()=>{if(confirm("Выйти из VOXELIUM?"))window.close()});
document.querySelector("#fullscreen-setting").addEventListener("click",()=>{if(!document.fullscreenElement)document.documentElement.requestFullscreen?.();else document.exitFullscreen?.()});document.querySelector("#sensitivity-setting").addEventListener("input",e=>{mouseSensitivity=Number(e.target.value)/10000});document.querySelector("#quality-setting").addEventListener("change",e=>{const v=e.target.value;renderer.setPixelRatio(Math.min(devicePixelRatio,v==="high"?1.65:v==="medium"?1.25:.9));sun.shadow.mapSize.set(v==="high"?2048:v==="medium"?1024:512);sun.shadow.needsUpdate=true});
renderer.domElement.addEventListener("click",()=>{if(playing&&document.pointerLockElement!==renderer.domElement)renderer.domElement.requestPointerLock()});
document.addEventListener("mousemove",e=>{if(document.pointerLockElement!==renderer.domElement)return;yaw-=e.movementX*mouseSensitivity;pitch=clamp(pitch-e.movementY*mouseSensitivity*.86,-1.15,1.15)});
document.addEventListener("keydown",e=>{if(e.code==="KeyM"&&!e.repeat){toggleMap();return}if(e.code==="Escape"&&mapOpen){toggleMap();return}if(e.code==="KeyE"&&!e.repeat){if(inventoryOpen){toggleInventory();return}if(!dialogueOpen)toggleInventory();return}if(e.code==="KeyF"&&!e.repeat&&nearbyNpc&&!dialogueOpen&&!inventoryOpen){openDialogue(nearbyNpc);return}keys.add(e.code)});document.addEventListener("keyup",e=>keys.delete(e.code));
function loop(){requestAnimationFrame(loop);const dt=Math.min(clock.getDelta(),.04),t=clock.elapsedTime;sun.position.x=-65+Math.sin(t*.018)*8;sky.rotation.y=t*.00012;if(!playing){camera.position.set(Math.sin(t*.045)*5,13+Math.sin(t*.12)*.45,88);camera.lookAt(0,0,-58);fireLight.intensity=7.2+Math.sin(t*4.1)*1.25;fireCore.scale.y=.82+Math.sin(t*6.4)*.16;}
if(playing&&document.pointerLockElement===renderer.domElement){const crouching=keys.has("ControlLeft")||keys.has("ControlRight"),slow=keys.has("AltLeft")||keys.has("AltRight"),sprinting=keys.has("ShiftLeft")||keys.has("ShiftRight");move.set((keys.has("KeyD")?1:0)-(keys.has("KeyA")?1:0),0,(keys.has("KeyS")?1:0)-(keys.has("KeyW")?1:0)).normalize().applyAxisAngle(new THREE.Vector3(0,1,0),yaw);velocity.lerp(move.multiplyScalar(crouching?1.65:slow?2.45:sprinting?8.0:5.2),1-Math.exp(-9*dt));camera.position.x+=velocity.x*dt;camera.position.z+=velocity.z*dt;camera.position.y=height(camera.position.x,camera.position.z)+(crouching?1.15:2.05);revealAt(camera.position.x,camera.position.z);
 nearbyNpc=null;let nearest=3.2;for(const n of npcs){if(!n.group.visible)continue;const d=Math.hypot(camera.position.x-n.group.position.x,camera.position.z-n.group.position.z);n.marker.visible=d<12;if(d<nearest){nearest=d;nearbyNpc=n}}interactHint.classList.toggle("visible",!!nearbyNpc&&!inventoryOpen&&!dialogueOpen);
 }
camera.rotation.order="YXZ";camera.rotation.y=yaw;camera.rotation.x=pitch;renderer.render(scene,camera)}loop();
addEventListener("resize",()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight);renderer.setPixelRatio(Math.min(devicePixelRatio,1.65))});
setTimeout(()=>toast.classList.add("done"),650);