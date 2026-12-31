import os,sys,json
sys.path.insert(0,os.path.join(os.environ['TEMP'],'capiDesignLib'))
from fontTools.pens.basePen import BasePen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont
os.chdir(os.path.dirname(os.path.abspath(__file__)))
class Pen(BasePen):
 def __init__(self,x=0,y=0,s=1):
  super().__init__(g);self.paths=[];self.x=x;self.y=y;self.s=s
 def pt(self,p):return [round(self.x+self.s*p[0],2),round(self.y-abs(self.s)*p[1] if self.s!=1 else p[1]+self.y,2)]
 def _moveTo(self,p):
  self.d=dict(v=[],i=[],o=[],c=True);self.paths.append(self.d);self._lineTo(p)
 def _lineTo(self,p):
  self.d['v'].append(self.pt(p));self.d['i'].append([0,0]);self.d['o'].append([0,0])
 def _curveToOne(self,a,b,c):
  d=self.d;d['o'][-1]=[round(x-y,2) for x,y in zip(self.pt(a),d['v'][-1])];self._lineTo(c);d['i'][-1]=[round(x-y,2) for x,y in zip(self.pt(b),d['v'][-1])]
 def _closePath(self):pass
def k(v):return dict(a=0,k=v)
def anim(seq):
 def vec(v):return v if isinstance(v,list) else [v]
 return dict(a=1,k=[dict(t=t,s=vec(v),e=vec(seq[min(j+1,len(seq)-1)][1]),i={'x':[.64],'y':[1]},o={'x':[.32],'y':[0]}) for j,(t,v) in enumerate(seq)])
layers=[]
def layer(name,x=0,y=0,r=None,s=None,p=None,start=0,end=360):
 global shapes
 shapes=[]
 layers.insert(0,dict(ty=4,ind=len(layers)+1,nm=name,sr=1,ao=0,ddd=0,ip=start,op=end,st=0,bm=0,ks=dict(o=k(100),r=anim(r) if r else k(0),s=anim(s) if s else k([100,100,100]),a=k([x,y,0]),p=anim(p) if p else k([x,y,0])),shapes=shapes))
def fill(c,paths):
 shapes.insert(0,dict(ty='gr',nm='Forma',it=[dict(ty='sh',nm='Curva',ks=k(d)) for d in paths]+[dict(ty='fl',nm='Cor',c=k([int(c[i:i+2],16)/255 for i in [0,2,4]]+[1]),o=k(100),r=1),dict(ty='tr',p=k([0,0]),a=k([0,0]),s=k([100,100]),r=k(0),o=k(100),sk=k(0),sa=k(0))]))
def path(c,d):
 pen=Pen();parse_path(d,pen);fill(c,pen.paths)
def oval(c,x,y,w,h):
 a=.5523*w;b=.5523*h
 path(c,f'M{x-w} {y}c0 {-b} {w-a} {-h} {w} {-h}c{a} 0 {w} {h-b} {w} {h}c0 {b} {a-w} {h} {-w} {h}c{-a} 0 {-w} {b-h} {-w} {-h}Z')
def rect(c,x,y,w,h,r):
 path(c,f'M{x+r} {y}h{w-2*r}q{r} 0 {r} {r}v{h-2*r}q0 {r} {-r} {r}h{2*r-w}q{-r} 0 {-r} {-r}v{2*r-h}q0 {-r} {r} {-r}Z')
font=TTFont('C:/Windows/Fonts/arialbd.ttf');g=font.getGlyphSet()
def label(txt,x,y,size,color):
 sc=size/font['head'].unitsPerEm;pen=Pen(x,y,sc)
 for ch in txt:
  gl=g[font.getBestCmap()[ord(ch)]];gl.draw(pen);pen.x+=gl.width*sc
 fill(color,pen.paths)
ink='091738';blue='276EF1';mint='5CF1CC';white='FFFFFF'
fur='C57442';dark='592D24';black='241611'
layer('Fundo');rect('F0F5FF',0,0,960,540,0);oval('D8E4FA',211,477,137,11)
layer('Braco - apresentar',266,257,[(0,29),(13,-18),(22,3),(31,-13),(45,0),(94,6),(114,-9),(134,0),(189,7),(209,-9),(230,0),(275,7),(295,-10),(317,0),(344,0),(360,29)])
path(fur,'M240 218Q269 239 302 244L346 199L367 220Q327 311 284 292L238 278Z')
path(dark,'M340 206Q336 199 359 179Q373 173 367 193Q407 180 410 196Q412 209 367 222Q351 222 340 206')
path(black,'M364 194Q376 190 385 201Q407 193 410 198Q405 196 384 204Q377 194 364 194')
layer('Corpo');path(fur,'M122 161Q134 214 93 330Q70 392 115 438L119 470H162Q164 444 183 433L214 434L230 470H272Q271 446 291 425Q344 371 286 277Q242 213 246 166Z')
oval('E69F69',210,339,81,93)
path(dark,'M102 477Q105 445 153 459Q164 463 163 477ZM224 477Q222 464 262 456Q295 451 302 477Z')
path(fur,'M137 212Q12 279 53 315L100 350L117 323L86 292L142 267Z')
path(dark,'M98 349L115 320Q157 317 141 347Q128 371 116 360Z')
nod=[(0,0),(13,-5),(28,0),(88,0),(102,5),(118,0),(182,0),(201,4),(219,0),(270,0),(291,-4),(312,0),(360,0)]
layer('Cabeca',187,180,nod)
oval(dark,180,65,17,22)
path(fur,'M114 212Q104 191 116 159L105 165Q118 128 139 100Q153 56 244 65L308 79Q353 89 344 154Q339 197 249 201L191 199L148 230Z')
path(dark,'M142 104C99 83 131 25 161 91Z')
path(dark,'M266 142C256 82 336 50 345 112C364 202 282 221 266 142')
oval(black,315,115,7,5);oval(black,341,113,4,6)
path(black,'M224 153Q242 173 266 170Q248 181 224 157L219 159Q222 152 229 152Z')
path('924327','M178 89Q188 75 206 81Q194 81 178 89')
path(black,'M188 103Q190 98 216 97Q222 101 188 103')
blink=[]
for t in [53,148,246,332]:blink.extend([(t,[100,100,100]),(t+3,[100,2,100]),(t+6,[100,100,100])])
import math
layer('Olho',202,101,s=blink,p=[(t,[187+15*math.cos(math.radians(a))+79*math.sin(math.radians(a)),180+15*math.sin(math.radians(a))-79*math.cos(math.radians(a)),0]) for t,a in nod])
oval(black,202,102,6,6)
layer('Marca');label('DIREÇÃO FINANCEIRA',452,85,18,blue)
for i,(t,end,title,sub,line,tag,value) in enumerate([
 (0,90,'Oi, eu sou a Capi!','Vamos acompanhar o que sobra','depois de um dia de corridas?','Comece em','Transações'),
 (90,185,'Recebeu uma corrida?','Em Transações, toque em + e','escolha Nova entrada.','Nova entrada','R$ 150,00'),
 (185,275,'Abasteceu?','Toque em + e escolha Nova saída.','Preencha e toque em Salvar transação.','Nova saída','R$ 40,00'),
 (275,360,'Sobraram R$ 110!','Volte ao Início e confira o Saldo atual.','Neste exemplo, começamos do zero.','Saldo atual','R$ 110,00')]):
 layer('Passo '+str(i+1),p=[(t,[44,0,0]),(t+12,[0,0,0]),(end,[0,0,0])],start=t,end=end)
 label(title,450,157,37,ink);label(sub,452,202,22,ink);label(line,452,233,22,ink)
 rect(ink,450,272,442,128,24);label(tag,478,315,19,mint);label(value,478,365,36,white)
 for j in range(4):rect(blue if j<=i else 'CBD9ED',452+54*j,448,46,6,3)
json.dump(dict(v='5.9.0',fr=30,ip=0,op=360,w=960,h=540,nm='Capi - Direcao Financeira',ddd=0,assets=[],layers=layers),open('Capi.json','w'),separators=(',',':'))
