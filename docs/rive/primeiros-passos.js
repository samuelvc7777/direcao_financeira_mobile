// Composição em unidades lógicas de 390 × 812. Os controles HTML acompanham as áreas desenhadas.
function paintWelcome(ctx, logo, scene, page, time) {
  const ink='#091738', blue='#276ef1', muted='#495a71', mint='#5cf1cc';
  const controls=[];
  function box(x,y,w,h,r,color) {
    ctx.beginPath();ctx.roundRect(x,y,w,h,r);ctx.fillStyle=color;ctx.fill();
  }
  function text(str,x,y,size,weight=500,color=ink,align='left'){
    ctx.font=weight+' '+size+'px Inter';ctx.fillStyle=color;
    ctx.textAlign=align;ctx.fillText(str,x,y);
  }
  function line(path,color,width=2){
    ctx.strokeStyle=color;ctx.lineWidth=width;ctx.lineJoin='round';ctx.lineCap='round';
    ctx.beginPath();path.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.stroke();
  }
  function arrow(x,y,color,d=1){
    line([[x-5*d,y-5],[x,y],[x-5*d,y+5]],color);
  }
  function action(name,to,x,y,w,h){controls.push({name,to,x,y,w,h})}
  function button(label,to){
    box(23,708,344,58,17,blue);
    text(label,186,744,17,700,'#fff','center');
    line([[324,737],[343,737]],'#fff');arrow(343,737,'#fff');
    action(label,to,23,708,344,58);
  }
  function choice(y,title,subtitle,work) {
    box(22,y,346,89,20,'#dee6f2');box(23,y+1,344,87,19,'#fff');
    const color=work?blue:'#087c67';
    box(37,y+20,48,48,15,work?'#eaf2ff':'#dbfaf1');
    ctx.save();ctx.translate(61,y+44);
    if(work){
      line([[-12,7],[-12,-2],[-8,-10],[8,-10],[12,-2],[12,7],[-12,7]],color);
      line([[-12,-2],[12,-2]],color);
      for(const x of [-8,8]){box(x-2,1,4,3,1,color);box(x-2,7,4,4,1,color)}
    }else{
      box(-12,-9,24,19,4,color);box(-10,-7,20,15,2,'#dbfaf1');
      line([[-11,-7],[7,-13],[8,-9]],color);
      box(1,-4,13,9,3,color);box(4,-1,3,3,1,'white');
    }
    ctx.restore();
    text(title,98,y+39,16,700);text(subtitle,98,y+61,13,500,muted);
    arrow(346,y+44,muted);action(title,work?2:3,22,y,346,89);
  }
  box(0,0,390,812,0,'#fff');
  const top=page?-73:0;
  box(0,0,390,440+top,0,'#ffac85');
  if(scene)ctx.drawImage(scene,0,57+top,390,390);
  else ctx.clearRect(0,57,390,390);
  box(0,0,390,57,0,'#ffac85');
  ctx.drawImage(logo,22,13,34,34);text('Direção Financeira',65,36,16,700);
  const back=page?'Voltar':'Rever';
  box(290,11,79,37,19,'#ffcfaf');text(back,330,35,14,700,ink,'center');
  action(back,page>1?1:0,284,6,94,48);
  box(0,422+top,390,465,31,'#fff');
  if(page===0){
    const stage=time<3.35?0:time<6.1?1:2;
    const slides=[
      ['BEM-VINDO, SAMUEL!','Seu trabalho,','suas finanças.','Acompanhe suas corridas e organize','seu dinheiro em um só lugar.'],
      ['CONTROLE DE TRABALHO','Quanto rendeu','sua jornada?','Registre corridas, acompanhe os custos','e veja quanto sobrou no fim do dia.'],
      ['GESTÃO FINANCEIRA','Do volante','à carteira.','Organize suas contas, acompanhe os','gastos e planeje o próximo mês.']
    ];
    const [tag,h1,h2,p1,p2]=slides[stage];
    const t=Math.min(1,(time-[0,3.35,6.1][stage])/.32);
    ctx.save();ctx.globalAlpha=stage?t:1;ctx.translate(0,stage?10*(1-t):0);
    text(tag,25,466,12,700,blue);
    text(h1,23,513,36,800);text(h2,23,554,36,800);
    text(p1,25,597,16,500,muted);text(p2,25,622,16,500,muted);
    ctx.restore();
    let x=25;
    for(let i=0;i<3;i++){const w=stage===i?29:8;box(x,661,w,8,4,stage===i?blue:'#d6deea');x+=w+7}
    button('Bora começar',1);
  }else if(page===1){
    text('PRIMEIROS PASSOS',24,393,12,700,blue);
    text('Por onde você quer',23,438,32,800);text('começar?',23,475,32,800);
    text('Você configura uma área de cada vez.',24,513,16,500,muted);
    choice(548,'Controle de trabalho','Jornadas, corridas e ganhos',true);
    choice(650,'Gestão financeira','Contas, cartões e despesas',false);
    text('Você pode configurar a outra área depois.',195,772,13,500,muted,'center');
  }else{
    const work=page===2;
    text('SEUS PRIMEIROS PASSOS',24,394,12,700,blue);
    text(work?'Vamos simular':'Vamos preparar',23,440,32,800);
    text(work?'uma jornada?':'sua carteira?',23,479,32,800);
    text(work?'Aprenda a iniciar uma jornada, registrar':'Escolha uma conta ou carteira para',24,523,16,500,muted);
    text(work?'uma corrida e conferir o resultado.':'registrar suas entradas e despesas.',24,548,16,500,muted);
    box(23,588,344,82,17,ink);
    text('Progresso geral',40,620,15,700,'white');text('0%',340,620,15,700,mint,'right');
    box(40,638,310,7,4,'#31446d');
    button('Rever apresentação',0);
  }
  return controls;
}
