(() => {
  'use strict';
  const canvas = document.querySelector('#game');
  const ctx = canvas.getContext('2d');
  const $ = (id) => document.getElementById(id);
  const stageNames = ['INTAKE', 'REACTOR', 'CORE ACCESS', 'SECURITY', 'EXTRACTION'];
  const stageTitles = ['INTAKE CORRIDOR', 'REACTOR WALKWAY', 'CORE ACCESS', 'SECURITY GRID', 'EXTRACTION BAY'];
  const segment = 1080, stageCount = 5, worldEnd = segment * stageCount;
  const platforms = [[0,270,0],[320,575,-30],[630,855,0],[910,1080,-40]];
  let W=innerWidth,H=innerHeight,dpr=1,camera=0,last=0,elapsed=0,toastTimer=0;
  let started=false,won=false,keys={},touch={left:false,right:false};
  let stage=0, checkpoint=0, boostUntil=0, deaths=0, skipUsed=new Set();
  const player={x:46,y:0,w:24,h:54,vx:0,vy:0,grounded:false,jumps:0,face:1,invuln:0};
  const baseY=()=>H*.75;
  const screenY=(offset)=>baseY()+offset;

  function resize(){W=innerWidth;H=innerHeight;dpr=Math.min(devicePixelRatio||1,2);canvas.width=Math.round(W*dpr);canvas.height=Math.round(H*dpr);canvas.style.width=W+'px';canvas.style.height=H+'px';ctx.setTransform(dpr,0,0,dpr,0,0);}
  addEventListener('resize',resize);resize();
  function showToast(text){const el=$('toast');el.textContent=text;el.classList.add('show');clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove('show'),1800);}
  function updateHud(){
    $('stageNumber').textContent=String(stage+1).padStart(2,'0');$('stageTotal').textContent=String(stageCount).padStart(2,'0');$('stageName').textContent=stageNames[stage];
    $('chapterLabel').innerHTML=`<span>SECTOR 0${stage+1}</span><i></i> ${stageTitles[stage]}`;
    $('progressFill').style.width=`${((stage+1)/stageCount)*100}%`;
    $('objectiveText').textContent=stage===stageCount-1?'Reach the extraction lift':'Reach the next checkpoint';
    $('checkpointText').textContent='ONLINE';
    $('skipBtn').style.opacity=skipUsed.has(stage)?'.45':'1';$('skipBtn').disabled=skipUsed.has(stage);
  }
  function spawn(at=checkpoint){player.x=at*segment+42;player.y=screenY(-54);player.vx=0;player.vy=0;player.grounded=false;player.jumps=0;player.invuln=1.1;camera=Math.max(0,player.x-W*.38);}
  function sectorForX(x){return Math.min(stageCount-1,Math.floor(Math.max(0,x)/segment));}
  function platformAt(x){const local=((x%segment)+segment)%segment;const s=sectorForX(x);for(const [a,b,off] of platforms){if(local>=a&&local<=b)return {top:screenY(off),start:s*segment+a,end:s*segment+b};}return null;}
  function resetPlayer(reason='LASER CONTACT — POSITION RESET'){deaths++;showToast(reason);spawn();}
  function jump(){if(!started||won)return;if(player.jumps<2){player.vy=player.jumps===0?-650:-590;player.grounded=false;player.jumps++;}}
  function startGame(){started=true;$('introOverlay').classList.add('hidden');spawn(0);showToast('ESCAPE ROUTE INITIALIZED');}
  $('startBtn').addEventListener('click',startGame);
  $('replayBtn').addEventListener('click',()=>{won=false;started=true;stage=0;checkpoint=0;deaths=0;skipUsed.clear();$('victoryOverlay').classList.add('hidden');updateHud();spawn(0);});
  $('skipBtn').addEventListener('click',()=>{if(skipUsed.has(stage)||!started)return;skipUsed.add(stage);stage=Math.min(stage+1,stageCount-1);checkpoint=stage;spawn(checkpoint);updateHud();showToast(`OVERRIDE ACCEPTED · SECTOR 0${stage+1}`);});
  const keyMap={ArrowLeft:'left',KeyA:'left',ArrowRight:'right',KeyD:'right'};
  addEventListener('keydown',e=>{if(['ArrowLeft','ArrowRight','ArrowUp','Space'].includes(e.code))e.preventDefault();if(e.code==='Space'||e.code==='ArrowUp'||e.code==='KeyW'){if(!keys[e.code])jump();}if(e.code==='Enter'&&!started)startGame();keys[e.code]=true;});
  addEventListener('keyup',e=>{keys[e.code]=false;});
  document.querySelectorAll('[data-control]').forEach(btn=>{const c=btn.dataset.control;const on=e=>{e.preventDefault();if(c==='jump')jump();else touch[c]=true;};const off=e=>{e.preventDefault();if(c!=='jump')touch[c]=false;};btn.addEventListener('pointerdown',on);btn.addEventListener('pointerup',off);btn.addEventListener('pointercancel',off);btn.addEventListener('pointerleave',off);});
  let soundOn=true; $('soundBtn').addEventListener('click',()=>{soundOn=!soundOn;$('soundBtn').textContent=soundOn?'◖))':'◖×';showToast(soundOn?'AUDIO ENABLED':'AUDIO MUTED');});

  function drawBackground(t){
    const g=ctx.createLinearGradient(0,0,0,H);g.addColorStop(0,'#0a1120');g.addColorStop(.5,'#101c2a');g.addColorStop(1,'#080d17');ctx.fillStyle=g;ctx.fillRect(0,0,W,H);
    // distant reactor haze
    const haze=ctx.createRadialGradient(W*.55,H*.43,4,W*.55,H*.43,W*.62);haze.addColorStop(0,'rgba(34,126,139,.17)');haze.addColorStop(.45,'rgba(19,69,85,.08)');haze.addColorStop(1,'rgba(4,10,17,0)');ctx.fillStyle=haze;ctx.fillRect(0,0,W,H);
    // tiny floating dust
    for(let i=0;i<38;i++){const x=((i*173-camera*.12)%(W+40)+W+40)%(W+40)-20;const y=(i*97%Math.max(1,H*.68));ctx.fillStyle=`rgba(113,245,238,${.08+.1*Math.sin(t*1.2+i)})`;ctx.fillRect(x,y,1.5,1.5);}
    // massive distant bulkheads
    const shift=(camera*.22)%300;
    for(let i=-1;i<Math.ceil(W/300)+2;i++){let x=i*300-shift;ctx.fillStyle=i%2?'rgba(23,39,53,.48)':'rgba(18,32,46,.57)';ctx.fillRect(x,178,274,H*.56);ctx.fillStyle='rgba(105,141,163,.08)';ctx.fillRect(x+18,193,2,H*.48);ctx.fillRect(x+255,193,1,H*.48);ctx.fillStyle='rgba(36,66,79,.24)';ctx.fillRect(x+25,223,214,1);ctx.fillStyle=`rgba(67,229,222,${.18+.1*Math.sin(t*2+i)})`;ctx.fillRect(x+40,211,27,2);ctx.fillRect(x+221,211,10,2);ctx.fillStyle='rgba(8,16,26,.66)';ctx.fillRect(x+76,250,122,Math.max(40,H*.3));}
    // ceiling rails and strip lights
    ctx.fillStyle='rgba(4,9,16,.66)';ctx.fillRect(0,0,W,100);ctx.fillStyle='rgba(69,101,122,.19)';ctx.fillRect(0,95,W,2);
    for(let i=0;i<W+100;i+=170){let x=i-(camera*.35%170);ctx.fillStyle='rgba(60,99,116,.24)';ctx.fillRect(x,93,2,54);ctx.fillStyle='rgba(76,240,231,.58)';ctx.shadowBlur=12;ctx.shadowColor='#5ff5e9';ctx.fillRect(x+2,134,48,2);ctx.shadowBlur=0;}
    // distant grid floor
    ctx.fillStyle='rgba(14,25,37,.6)';ctx.fillRect(0,baseY()+8,W,H);ctx.strokeStyle='rgba(68,110,128,.1)';ctx.lineWidth=1;
    for(let x=-(camera%90);x<W;x+=90){ctx.beginPath();ctx.moveTo(x,baseY()+8);ctx.lineTo(x-110,H);ctx.stroke();}for(let y=baseY()+35;y<H;y+=32){ctx.beginPath();ctx.moveTo(0,y);ctx.lineTo(W,y);ctx.stroke();}
  }
  function drawPlatform(x1,x2,top){let sx=x1-camera,ex=x2-camera;if(ex< -30||sx>W+30)return;let y=top;ctx.fillStyle='#273746';ctx.fillRect(sx,y,ex-sx,H-y+10);ctx.fillStyle='#405566';ctx.fillRect(sx,y,ex-sx,5);ctx.fillStyle='#172536';ctx.fillRect(sx,y+5,ex-sx,12);ctx.fillStyle='rgba(95,242,231,.24)';ctx.fillRect(sx,y,ex-sx,1);ctx.fillStyle='rgba(4,9,16,.6)';ctx.fillRect(sx,y+17,ex-sx,H-y);for(let x=Math.ceil(sx/48)*48;x<ex;x+=48){ctx.fillStyle='rgba(127,159,178,.14)';ctx.fillRect(x,y+8,17,2);ctx.fillStyle='rgba(8,16,25,.55)';ctx.fillRect(x+22,y+8,19,2);}}
  function drawWorld(t){
    const first=Math.max(0,Math.floor(camera/segment)-1),lastS=Math.min(stageCount-1,Math.ceil((camera+W)/segment));
    for(let s=first;s<=lastS;s++){
      const origin=s*segment;for(const [a,b,off] of platforms)drawPlatform(origin+a,origin+b,screenY(off));
      // checkpoint arch and luminous pad
      const cx=origin+48-camera,ground=screenY(0);if(cx>-80&&cx<W+80){ctx.save();ctx.translate(cx,ground);ctx.fillStyle='rgba(59,238,171,.14)';ctx.fillRect(-19,-3,38,6);ctx.shadowColor='#48f6b1';ctx.shadowBlur=17;ctx.fillStyle='#65ffc0';ctx.fillRect(-18,-3,36,3);ctx.shadowBlur=0;ctx.fillStyle='rgba(54,220,158,.22)';ctx.fillRect(-13,-86,3,83);ctx.fillRect(10,-86,3,83);ctx.fillStyle='rgba(111,255,197,.42)';ctx.fillRect(-13,-88,26,2);ctx.fillStyle='#b9ffe0';ctx.font='8px monospace';ctx.textAlign='center';ctx.fillText('CHECKPOINT',0,-100);ctx.restore();}
      // speed pads along the safe runway
      const bx=origin+128-camera,by=screenY(0);if(bx>-60&&bx<W+60){ctx.save();ctx.translate(bx,by);ctx.shadowColor='#40aaff';ctx.shadowBlur=15;ctx.fillStyle='rgba(35,130,245,.75)';ctx.fillRect(-21,-5,42,5);ctx.shadowBlur=0;ctx.strokeStyle='rgba(168,225,255,.9)';ctx.lineWidth=1;ctx.beginPath();ctx.moveTo(-12,-7);ctx.lineTo(-5,-12);ctx.lineTo(1,-7);ctx.lineTo(8,-12);ctx.lineTo(14,-7);ctx.stroke();ctx.restore();}
      // sequential overhead defense beams (red neon; jump through the gap)
      for(const local of [218,472,756,1000]){let hx=origin+local-camera;let p=platformAt(origin+local);let floor=p?p.top:screenY(0);let beamY=floor-48+Math.sin(t*2.2+s*2+local*.03)*5;if(hx<-100||hx>W+100)continue;ctx.save();ctx.shadowColor='#ff354b';ctx.shadowBlur=12;ctx.fillStyle='#d93244';ctx.fillRect(hx-40,beamY-2,80,4);ctx.shadowBlur=20;ctx.fillStyle='#ff4657';ctx.fillRect(hx-40,beamY-1,80,2);ctx.shadowBlur=0;ctx.fillStyle='#3a252e';ctx.fillRect(hx-44,floor-39,7,39);ctx.fillRect(hx+37,floor-39,7,39);ctx.fillStyle='#ff6870';ctx.fillRect(hx-45,floor-40,9,2);ctx.fillRect(hx+36,floor-40,9,2);ctx.fillStyle='rgba(255,70,83,.28)';ctx.fillRect(hx-42,beamY-10,3,8);ctx.fillRect(hx+39,beamY-10,3,8);ctx.restore();}
      // sector identification beacon
      if(s>0){const labelX=origin-camera+16;if(labelX>-150&&labelX<W){ctx.fillStyle='rgba(113,245,238,.12)';ctx.fillRect(labelX,screenY(-165),144,22);ctx.fillStyle='#83c9cf';ctx.font='9px monospace';ctx.fillText(`SECTOR 0${s+1}  //  ${stageNames[s]}`,labelX+10,screenY(-150));}}
    }
    // extraction portal
    let gx=worldEnd-100-camera;if(gx>-140&&gx<W+140){let gy=screenY(-198);ctx.save();ctx.shadowColor='#70f6ed';ctx.shadowBlur=28;ctx.strokeStyle='#75fff0';ctx.lineWidth=4;ctx.beginPath();ctx.ellipse(gx,gy+100,50,100,0,0,Math.PI*2);ctx.stroke();ctx.shadowBlur=0;ctx.fillStyle='rgba(71,229,222,.1)';ctx.beginPath();ctx.ellipse(gx,gy+100,43,94,0,0,Math.PI*2);ctx.fill();ctx.strokeStyle='rgba(143,255,246,.7)';ctx.lineWidth=1;ctx.beginPath();ctx.ellipse(gx,gy+100,35,83,0,0,Math.PI*2);ctx.stroke();ctx.textAlign='center';ctx.fillStyle='#d9fffb';ctx.font='9px monospace';ctx.fillText('EXTRACTION',gx,gy-17);ctx.fillText('LIFT  //  ONLINE',gx,gy-4);ctx.restore();}
  }
  function drawPlayer(t){let x=player.x-camera,y=player.y;if(x<-70||x>W+70)return;ctx.save();ctx.translate(x+player.w/2,y+player.h/2);if(player.invuln>0&&Math.floor(t*14)%2===0)ctx.globalAlpha=.45;ctx.scale(player.face,1);
    // shadow / suit silhouette
    ctx.fillStyle='rgba(0,0,0,.35)';ctx.beginPath();ctx.ellipse(0,player.h/2+3,15,4,0,0,Math.PI*2);ctx.fill();
    const running=Math.abs(player.vx)>18&&player.grounded;let swing=running?Math.sin(t*15)*5:0;
    ctx.fillStyle='#152638';ctx.fillRect(-9,-2,18,23);ctx.fillStyle='#72dcd9';ctx.fillRect(-8,-1,16,20);ctx.fillStyle='#b2fff6';ctx.fillRect(-7,3,3,9);ctx.fillStyle='#15364a';ctx.fillRect(-7,17,14,5);
    // head and visor
    ctx.fillStyle='#a9cbd0';ctx.beginPath();ctx.roundRect(-9,-20,18,18,5);ctx.fill();ctx.fillStyle='#132b3c';ctx.fillRect(-7,-16,14,8);ctx.fillStyle='#79fff1';ctx.shadowColor='#71fff0';ctx.shadowBlur=8;ctx.fillRect(-5,-14,10,3);ctx.shadowBlur=0;
    ctx.fillStyle='#18293a';ctx.fillRect(-10,1,5,13);ctx.fillRect(5,1,5,13);ctx.fillStyle='#4dc9c4';ctx.fillRect(-10,12+swing,6,12);ctx.fillRect(4,12-swing,6,12);ctx.fillStyle='#bfd9de';ctx.fillRect(-11,22+swing,9,4);ctx.fillRect(3,22-swing,9,4);
    ctx.fillStyle='#ebc768';ctx.fillRect(-11,-6,3,7);ctx.restore();}
  function collisionStep(dt,t){
    if(!started||won)return;let axis=(keys.ArrowRight||keys.KeyD||touch.right?1:0)-(keys.ArrowLeft||keys.KeyA||touch.left?1:0);let boosting=elapsed<boostUntil;let max=boosting?430:265;player.vx+=(axis*max-player.vx)*Math.min(1,dt*12);if(!axis)player.vx*=Math.max(0,1-dt*9);if(axis)player.face=axis;
    let oldBottom=player.y+player.h;player.vy=Math.min(950,player.vy+1700*dt);player.x=Math.max(0,Math.min(worldEnd-35,player.x+player.vx*dt));player.y+=player.vy*dt;player.grounded=false;
    let p=platformAt(player.x+player.w*.5);if(p&&player.vy>=0&&oldBottom<=p.top+8&&player.y+player.h>=p.top){player.y=p.top-player.h;player.vy=0;player.grounded=true;player.jumps=0;}
    // sector checkpoints become active as soon as the runner crosses the green pad
    const passed=sectorForX(player.x+player.w/2);if(passed>stage){stage=passed;checkpoint=passed;updateHud();showToast(`CHECKPOINT SAVED · SECTOR 0${stage+1}`);}
    // blue pads grant a four-second speed boost once per contact, per visit
    const local=((player.x+player.w/2)%segment+segment)%segment;const padDistance=Math.abs(local-128);if(player.grounded&&padDistance<23&&elapsed>=boostUntil){boostUntil=elapsed+4;showToast('SPEED BOOST · 4 SECONDS');}
    // moving red laser bars; touching one simulates instant health reset at the saved checkpoint
    if(player.invuln<=0){const s=sectorForX(player.x+player.w/2);for(const localX of [218,472,756,1000]){let center=s*segment+localX;let plat=platformAt(center);let floor=plat?plat.top:screenY(0);let by=floor-48+Math.sin(t*2.2+s*2+localX*.03)*5;let px=player.x+player.w/2,py=player.y+player.h/2;if(Math.abs(px-center)<48&&Math.abs(py-by)<player.h/2+4){resetPlayer();return;}}}
    if(player.y>H+170){resetPlayer('FALL DETECTED — CHECKPOINT RESTORED');return;}
    if(player.x>=worldEnd-145){won=true;$('victoryOverlay').classList.remove('hidden');}
    camera=Math.max(0,Math.min(worldEnd-W,player.x-W*.39));
  }
  function draw(t){drawBackground(t);drawWorld(t);drawPlayer(t);if(started&&!won){const v=elapsed<boostUntil?4-(boostUntil-elapsed):0;if(v>0){ctx.save();ctx.fillStyle='rgba(89,174,255,.8)';ctx.font='10px monospace';ctx.textAlign='right';ctx.fillText(`BOOST  ${v.toFixed(1)}s`,W-28,H-92);ctx.restore();}}}
  function frame(now){let dt=Math.min(.032,(now-last)/1000||0);last=now;elapsed+=dt;collisionStep(dt,elapsed);draw(elapsed);requestAnimationFrame(frame);}
  updateHud();spawn(0);requestAnimationFrame(frame);
})();
