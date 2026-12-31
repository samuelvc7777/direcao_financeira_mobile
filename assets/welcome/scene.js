// The whole diorama uses the same units. Cars face +Z and the camera looks down a little.
(() => {
  'use strict';
  const T = THREE;
  const canvas = document.querySelector('canvas');
  const poster = document.querySelector('#poster');
  let renderer;
  try {
    renderer = new T.WebGLRenderer({canvas, alpha: true, antialias: true, powerPreference:'low-power'});
  } catch {
    return; // Keep the still illustration if WebGL 2 is unavailable.
  }
  const scene = new T.Scene();
  const camera = new T.OrthographicCamera(-5,5,4,-4,.1,60);
  camera.position.set(0,6.4,20);
  camera.lookAt(0,0,0);
  const pi = Math.PI;
  const materials = new Map();
  function paint(color, gloss = 15) {
    const id = color + '/' + gloss;
    if (!materials.has(id)) materials.set(id, new T.MeshPhongMaterial({
      color, shininess: 35, specular: gloss * 0x010101
    }));
    return materials.get(id);
  }
  const ink = paint(0x101c33), glass = paint(0x123261,38);
  const white = paint(0xeaf7ff), sky = paint(0x57c6ff,42);
  const blue = paint(0x147bff,48), cobalt = paint(0x124bca,36);
  const fur = paint(0xd88649,6), dark = paint(0x673624,5);
  const gold = paint(0xffba21,38), lemon = paint(0xffe57b,28);
  const coral = paint(0xff4247,32);
  function place(parent, obj,x,y,z) {
    obj.position.set(x,y,z);
    parent.add(obj);
    return obj;
  }
  function group(parent,x=0,y=0,z=0) {
    return place(parent,new T.Group(),x,y,z);
  }
  function mesh(parent,shape,material,x,y,z) {
    return place(parent,new T.Mesh(shape,material),x,y,z);
  }
  const sphere = new T.SphereGeometry(1,32,20);
  function oval(parent,material,x,y,z,w,h,d) {
    const m = mesh(parent,sphere,material,x,y,z);
    m.scale.set(w,h,d);
    return m;
  }
  function box(parent,material,x,y,z,w,h,d,r=0) {
    const shape = r ? new T.RoundedBoxGeometry(w,h,d,3,r) : new T.BoxGeometry(w,h,d);
    return mesh(parent,shape,material,x,y,z);
  }
  function cylinder(parent,material,x,y,z,r,h,top=r) {
    return mesh(parent,new T.CylinderGeometry(top,r,h,48),material,x,y,z);
  }
  function ring(parent,material,x,y,z,r,t) {
    return mesh(parent,new T.TorusGeometry(r,t,12,48),material,x,y,z);
  }
  function line(parent,material,points,r) {
    const curve = new T.CatmullRomCurve3(points.map(coords => new T.Vector3(...coords)));
    return mesh(parent,new T.TubeGeometry(curve,20,r,8),material,0,0,0);
  }
  const shade = document.createElement('canvas');
  shade.width = shade.height = 128;
  const ctx = shade.getContext('2d');
  const gradient = ctx.createRadialGradient(64,64,5,64,64,64);
  gradient.addColorStop(0,'#030b22ef');
  gradient.addColorStop(1,'#030b2200');
  ctx.fillStyle = gradient;
  ctx.fillRect(0,0,128,128);
  const shadowMaterial = new T.MeshBasicMaterial({
    map:new T.CanvasTexture(shade),transparent:true,depthWrite:false
  });
  function shadow(parent,x,y,z,w,d) {
    mesh(parent,new T.PlaneGeometry(w,d),shadowMaterial,x,y,z).rotation.x = -pi/2;
  }
  scene.add(new T.HemisphereLight(0xfffaff,0x89aeff,1.67));
  place(scene,new T.DirectionalLight(0xffedd4,2.14),-5,8,5);
  place(scene,new T.DirectionalLight(0x95dbff,2.8),3,5,-6);
  const world = group(scene,0,-1.72,0);
  const street = group(world);
  street.rotation.y = -.68;
  box(street,paint(0x153f96),0,-.42,0,5.9,.64,6.45,.32);
  box(street,sky,0,-.235,0,5.94,.25,6.5,.12);
  box(street,paint(0x354765),0,-.14,0,6,.28,6.58,.14);
  const sides = [-1,1];
  for (const side of sides) {
    box(street,white,side*2.27,.008,0,.065,.01,6.25);
    for(let i=-3;i<=3;i++) {
      box(street,i%2 ? white : cobalt,side*2.73,.085,i*.86,.42,.19,.86,.05);
    }
    for(let i=-2;i<=2;i++) box(street,paint(0xffcc56),side*1.86,.01,i*1.24,.1,.01,.63);
  }
  function tree(x,z,h) {
    const p = group(street,x,.17,z);
    p.scale.setScalar(h);
    cylinder(p,dark,0,.28,0,.075,.55);
    for(let i=0;i<3;i++) {
      cylinder(p,paint([0x038b88,0x08ada0,0x27cfad][i]),0,.65+i*.37,0,.49-i*.075,.85,.05);
    }
    shadow(street,x,.195,z,1.1,1.1);
  }
  tree(2.62,-2.33,1.04);
  tree(2.68,-1.58,.66);
  tree(-2.6,-.81,.94);
  shadow(street,0,.022,0,4.8,6.4);
  shadow(street,0,.023,0,4.1,5.5);

  function buildCar() {
    const car = group(street);
    const wheels = [];
    box(car,ink,0,.46,0,2.64,.39,4.12,.18);
    box(car,blue,0,.93,0,2.87,1.08,4.49,.43);
    box(car,blue,0,1.3,1.25,2.69,.49,1.73,.24);
    box(car,glass,0,1.71,-.29,2.48,1.3,2.84,.49);
    box(car,blue,0,2.26,-.32,2.37,.27,2.46,.135);
    box(car,ink,0,2.39,-.23,1.73,.08,1.52,.04);
    const sheen = paint(0x366698,26);
    for (const x of [-.59,-.32]) {
      box(car,sheen,x,1.82,1.13,x<-.5 ? .2 : .074,.53,.018).rotation.z = -.43;
    }
    for (const s of sides) {
      box(car,blue,s*1.09,1.85,.955,.14,1.12,.18,.07).rotation.x = -.42;
      box(car,cobalt,s*1.239,1.8,-.32,.08,1.02,.14,.04);
      box(car,ink,s*1.395,.53,0,.12,.16,1.63,.06);
      box(car,sky,s*1.437,1.28,-.35,.035,.067,.36,.017);
      box(car,blue,s*1.41,1.56,.81,.45,.24,.27,.118);
      box(car,ink,s*1.41,1.49,.81,.46,.12,.28,.06);
      box(car,coral,s*1.23,1.09,-2.08,.29,.41,.22,.1);
      for (const z of [-1.34,1.34]) {
        const wheel = group(car,s*1.32,.565,z);
        wheel.rotation.y = s*pi/2;
        wheels.push(wheel);
        ring(wheel,ink,0,0,0,.398,.17);
        cylinder(wheel,ink,0,0,0,.45,.32).rotation.x = pi/2;
        ring(wheel,white,0,0,.169,.305,.036);
        cylinder(wheel,paint(0x476286),0,0,.17,.289,.04).rotation.x = pi/2;
        for (let i=0;i<3;i++) box(wheel,white,0,0,.196,.564,.073,.045,.022).rotation.z = pi*i/3;
        oval(wheel,cobalt,0,0,.208,.115,.115,.033);
        shadow(street,s*1.35,.03,z,1.32,1.52);
      }
      const lamp = group(car,s*.91,1.116,2.212);
      lamp.rotation.y = s*.18;
      box(lamp,ink,0,0,0,.72,.36,.15,.075);
      box(lamp,new T.MeshBasicMaterial({color:0xfffbd9}),0,.015,.065,.57,.21,.102,.05);
      box(car,sky,s*1.02,.625,2.146,.37,.1,.092,.045);
    }
    box(car,ink,0,.71,2.212,1.63,.4,.19,.095);
    box(car,white,0,.727,2.311,.79,.245,.041,.02);
    box(car,ink,0,1.095,2.24,1.26,.22,.09,.045);
    oval(car,white,0,1.121,2.31,.136,.136,.039);
    oval(car,cobalt,0,1.121,2.342,.088,.088,.02);
    return {car,wheels};
  }
  const {car,wheels} = buildCar();

  function buildCapi() {
    const capi = group(world,0,2.39,-.26);
    const head = group(capi,0,.93,0);
    const eyes = [];
    oval(capi,fur,0,.17,0,.67,.77,.51);
    oval(capi,paint(0xffb574),0,.14,.34,.47,.61,.2);
    oval(head,fur,0,0,0,.94,.805,.77);
    const paw = group(capi,.54,.26,.29);
    oval(paw,fur,.46,0,0,.55,.17,.17);
    oval(paw,dark,.97,.02,0,.239,.2,.17);
    oval(capi,fur,-.55,.09,.34,.26,.2,.39);
    oval(capi,dark,-.56,.042,.63,.245,.142,.19);
    for (const s of sides) {
      oval(head,fur,s*.598,.571,-.13,.218,.256,.174).rotation.z = -s*.4;
      oval(head,dark,s*.622,.612,-.018,.124,.142,.082).rotation.z = -s*.4;
      const eye = group(head,s*.52,.093,.633);
      oval(eye,paint(0x261820,24),0,0,0,.075,.113,.068);
      oval(eye,white,-.018,.042,.061,.021,.024,.014);
      eyes.push(eye);
      oval(head,paint(0xf28a60),s*.617,-.091,.559,.133,.064,.055);
      oval(head,dark,s*.52,.297,.553,.104,.032,.047).rotation.z = -s*.23;
    }
    oval(head,paint(0x9d512c,5),0,-.122,.696,.467,.36,.275);
    for(const s of sides) oval(head,paint(0x351b20),s*.149,-.043,.954,.062,.05,.038);
    line(head,dark,[[-.185,-.202,.933],[0,-.27,.954],[.185,-.202,.933]],.024);
    return {capi,head,eyes,paw};
  }
  const {capi,head,eyes,paw} = buildCapi();

  function buildPin() {
    const pin = group(world,-2.84,2.03,-.96);
    const outline = new T.Shape();
    outline.moveTo(0,-.96);
    outline.bezierCurveTo(-.18,-.76,-.72,-.13,-.72,.29);
    outline.absarc(0,.29,.72,pi,0,true);
    outline.bezierCurveTo(.72,-.13,.18,-.76,0,-.96);
    const hole = new T.Path();
    hole.absarc(0,.29,.32,0,2*pi,false);
    outline.holes.push(hole);
    mesh(pin,new T.ExtrudeGeometry(outline,{depth:.21,bevelSize:.076,bevelThickness:.078,bevelSegments:5}),coral,0,0,-.1);
    ring(pin,white,0,.29,.157,.315,.057);
    pin.rotation.z = .18;
    return pin;
  }
  const pin = buildPin();
  function coin(x,y,z,size) {
    const c = group(world,x,y,z);
    c.scale.setScalar(size);
    cylinder(c,gold,0,0,0,.615,.185).rotation.x = pi/2;
    ring(c,lemon,0,0,.096,.541,.061);
    line(c,lemon,[[.196,.214,.12],[.047,.286,.12],[-.183,.223,.12],[-.19,.086,.12],
      [.157,-.069,.12],[.19,-.197,.12],[-.03,-.276,.12],[-.21,-.193,.12]],.052);
    box(c,lemon,0,0,.121,.078,.747,.077,.038);
    c.rotation.z = x>0 ? -.24 : .36;
    c.userData.home = y;
    return c;
  }
  const coins = [coin(2.62,2.94,-.6,1.1),coin(-3.46,.83,1.39,.78),coin(3.35,1.12,1.12,.72)];

  const wallet = group(world,0,.34,0);
  wallet.rotation.y = -.43;
  box(wallet,cobalt,0,1.19,-.39,4.2,2.6,.57,.284);
  for (const s of sides) {
    const card = group(wallet,s*.57,1.79,-.05+s*.105);
    card.rotation.z = -s*.24;
    box(card,s===1 ? coral : gold,0,0,0,2.73,1.88,.13,.06);
    box(card,ink,0,.513,.07,2.68,.34,.02);
  }
  box(wallet,blue,0,1.01,.37,4.25,2.34,.46,.226);
  box(wallet,cobalt,1.65,1.15,.69,1.33,.78,.28,.14);
  oval(wallet,gold,1.37,1.155,.853,.194,.194,.063);
  for(let i=0;i<4;i++) box(wallet,white,-1.51+i*.307,.854+i*.115,.62,.181,.39+i*.23,.08,.04);
  wallet.visible = false;
  const flag = group(world,-2.87,1.15,-1);
  cylinder(flag,white,0,.295,0,.049,3.4);
  for(let i=0;i<5;i++) for(let j=0;j<3;j++)
    box(flag,(i+j)%2 ? ink : white,.17+i*.32,1.84-j*.32,Math.sin(i*1.3)*.07,.327,.323,.07);
  flag.rotation.z = .18;
  flag.visible = false;

  let stage = 0;
  let reduced = matchMedia('(prefers-reduced-motion: reduce)').matches || document.body.classList.contains('reduced');
  let frame, last = 0, time = 0, entered = -2;
  const draw = now => {
    frame = null;
    if (document.hidden || renderer.getContext().isContextLost()) return;
    if (!reduced && now - last < 32) {
      frame = requestAnimationFrame(draw);
      return;
    }
    time += Math.min(.05,(now-last)/1000);
    last = now;
    const t = reduced ? 0 : time;
    const transition = reduced ? 0 : Math.max(0,1-(time-entered)*2);
    world.rotation.y = -.34*transition**2 + .043*Math.sin(t*.93);
    world.scale.setScalar(1-.16*transition**2);
    world.position.y = (stage===2 ? -2.22 : -1.72)+.043*Math.sin(t*1.6);
    street.rotation.y = stage===1 ? .52 : -.68;
    street.visible = stage!==2;
    pin.visible = stage===0;
    flag.visible = stage===1;
    wallet.visible = stage===2;
    wallet.rotation.y = -.43+Math.sin(t)*.09;
    capi.position.set(stage===2 ? -.34 : 0,stage===2 ? 2.85 : 2.39,-.26);
    capi.rotation.y = stage===1 ? .29 : -.285;
    head.rotation.z = -.075+Math.sin(t*2)*.048;
    paw.rotation.z = .68+Math.sin(t*5)*.24;
    eyes.forEach(e => e.scale.y = !reduced && t%3.45 > 3.32 ? .08 : 1);
    car.position.y = Math.sin(4*t)*.019;
    wheels.forEach((w,i) => w.rotation.z = stage===1 ? (i<2 ? 1 : -1)*t*2.5 : 0);
    pin.position.y = 2.22+Math.sin(t*2.3)*.128;
    pin.rotation.y = .4+Math.sin(t*1.4)*.27;
    coins.forEach((c,i) => {
      c.visible = i!==2 || stage===2;
      c.position.y = c.userData.home + Math.sin(t*2.3+i)*.137;
      c.rotation.y = (i===1 ? .44 : -.44)+Math.sin(t*1.6+i)*.31;
    });
    renderer.render(scene,camera);
    poster.hidden = true;
    if (!reduced) frame = requestAnimationFrame(draw);
  };
  function invalidate() {
    if (frame) cancelAnimationFrame(frame);
    frame = requestAnimationFrame(draw);
  }
  new ResizeObserver(() => {
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!w || !h) return;
    renderer.setPixelRatio(Math.min(devicePixelRatio,2,1250/Math.max(w,h)));
    renderer.setSize(w,h,false);
    const width = Math.max(9.32,7.52*w/h);
    camera.right = width/2;
    camera.left = -camera.right;
    camera.top = width*h/w/2;
    camera.bottom = -camera.top;
    camera.updateProjectionMatrix();
    invalidate();
  }).observe(canvas);
  window.addEventListener('moment', event => {
    stage = event.detail;
    entered = time;
    invalidate();
  });
  window.addEventListener('motionchange', event => {
    reduced = event.detail;
    invalidate();
  });
  document.addEventListener('visibilitychange',invalidate);
  canvas.addEventListener('webglcontextlost',() => poster.hidden = false);
  canvas.addEventListener('webglcontextrestored',invalidate);
})();
