// ===== VESTIGIA :: comun a todos los pases: ruido, camara, poses, guion =====
layout(location=0) uniform vec4 U;   // tiempo, dt, frame, -
layout(location=1) uniform vec2 R;   // resolucion interna
layout(binding=0) uniform sampler3D tN; // 64^3 ruido blanco
#define sat(x) clamp(x,0.,1.)
#define ss smoothstep
const float PI=3.14159265;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float h1(float n){return fract(sin(n*127.1)*43758.5453);}
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*37.);}
float n3(vec3 p){vec3 i=floor(p),f=p-i;f=f*f*(3.-2.*f);return textureLod(tN,(i+f+.5)/64.,0.).x;}
// ruido 2D exacto con derivadas (terreno)
vec3 nd(vec2 p){
  ivec2 i=ivec2(floor(p));vec2 f=fract(p),u=f*f*f*(f*(f*6.-15.)+10.),d=30.*f*f*(f*(f-2.)+1.);
  float a=texelFetch(tN,ivec3(i&63,7),0).x,b=texelFetch(tN,ivec3((i+ivec2(1,0))&63,7),0).x,
  c=texelFetch(tN,ivec3((i+ivec2(0,1))&63,7),0).x,e=texelFetch(tN,ivec3((i+1)&63,7),0).x;
  float k=a-b-c+e;
  return vec3(a+(b-a)*u.x+(c-a)*u.y+k*u.x*u.y,d*(vec2(b-a,c-a)+k*u.yx));
}
float n2(vec2 p){return nd(p).x;}
float fbm(vec3 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n3(p);p=p*2.03+7.1;a*=.5;}return s;}
float fbm2(vec2 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n2(p);p=mat2(1.6,1.2,-1.2,1.6)*p+3.7;a*=.5;}return s;}

// ---- guion: 20 planos ----
const float ST[21]=float[](0.,14.,28.,40.,50.,58.,72.,80.,90.,102.,114.,128.,140.,152.,160.,172.,182.,194.,206.,222.,256.);
int sh;float lt,ld,s01;           // plano, tiempo local, duracion, progreso
vec3 L;                           // direccion al sol
vec3 kp;float ka,kw;int km;       // criatura: pos, angulo, fase de paso, modo (0 anda 1 alza 2 escala 3 arrodilla 4 sentada 5 toca)
vec3 cO;float cw,cr,cm;           // coloso: origen, fase, erguido, modo
float eI;vec3 eP;                 // brasa
float qk;                         // temblor
void script(float t){
  sh=0;for(int i=1;i<20;i++)if(t>=ST[i])sh=i;
  lt=t-ST[sh];ld=ST[sh+1]-ST[sh];s01=lt/ld;
  kp=vec3(0);ka=0.;kw=t*6.2832;km=0;cO=vec3(0);cw=0.;cr=1.;cm=0.;eI=1.;qk=0.;
  L=vec3(.42,.16,.86);
  if(sh<5){kp=vec3(0,0,-230.+t*1.15);if(sh>1)L=sh==4?vec3(-.75,.3,.5):vec3(.42,.2,.86);}
  else if(sh<8){L=vec3(.72,.62,.1);
    kp=sh==5?vec3(1.5,0,-14.+lt*1.15):sh==6?vec3(1.5,0,14.+lt*1.15):vec3(.6,0,54.3);
    if(sh==7){km=5;eI=1.+2.2*ss(1.5,6.,lt)+.3*sin(lt*5.);}}
  else if(sh<10){L=vec3(.62,.2,.76);kp=vec3(0,0,lt*1.25);
    if(sh==9){kp.z=22.;km=1;eI=1.+4.*ss(2.,4.,lt);}}
  else if(sh<12){L=vec3(.42,.3,-.86);kp=vec3(2.4,0,46);cr=sh==11?1.:ss(1.5,13.5,lt);km=6;
    qk=sh==10?ss(.5,3.,lt)*.6:ss(3.,3.6,lt)*ss(8.,5.,lt)*1.3;}
  else if(sh<14){L=vec3(-.5,.45,-.74);cm=1.;cw=(t-140.)/4.;cO.z=14.*(cw-.25)-46.;
    kp=sh==12?vec3(5,0,5.+lt*1.7):vec3(6.4,0,25.4+lt*.12);ka=sh==13?2.6:0.;kw=t*(sh==12?9.5:2.);
    qk=exp(-4.*fract(lt*.5))*(sh==13?1.1:.45);if(sh==13&&lt<4.)qk*=.5;}
  else if(sh<16){L=vec3(-.45,.35,-.82);cm=2.;cw=t/5.;kw=t*2.6;km=2;
    kp=sh==14?vec3(1.6,26.2+lt*.42,-9.):vec3(2.6,32.+lt*.2,-9.);}
  else if(sh==16){L=vec3(-.5,.3,-.8);km=3;cm=2.;cw=t/9.;kp=vec3(.2,0,-.2);ka=0.;eI=1.+2.*ss(5.,11.,lt);}
  else if(sh==17){L=vec3(.13,.2,-.97);cm=2.;cw=0.;eI=6.;kp=vec3(0,41,0);}
  else if(sh==18){L=normalize(vec3(-.97,.1,-.13));cm=3.;kp=vec3(-1.,33.6,15.2);ka=PI;km=6;eI=0.;}
  else{L=vec3(-.55,.42,.72);cm=4.;kp=vec3(-9.3,1.75,14.);ka=.5;km=4;eI=0.;}
  L=normalize(L);
}
vec3 mx(vec3 a,vec3 b){return mix(a,b,s01);}
vec3 bz(vec3 a,vec3 b,vec3 c,vec3 d){return mix(mx(mx(a,b),mx(b,c)),mx(mx(b,c),mx(c,d)),s01);}
// camara: usa script() ya evaluado
void cam(float t,out vec3 ro,out mat3 M,out float fv){
  script(t);vec3 a,b;fv=1.5;float e=ss(0.,1.,s01),z=kp.z;
  if(sh==0){ro=mx(vec3(-330,-12,-760),vec3(-250,-20,-610));b=mx(vec3(-60,-6,-200),vec3(-20,6,-150));}
  if(sh==1){ro=mix(vec3(150,-22,-470),vec3(95,34,-395),e);b=mix(vec3(40,-6,-160),vec3(18,26,0),e);fv=1.6;}
  if(sh==2){ro=vec3(-74.+lt*.5,17,z-40.);b=vec3(0,-9,z+7.);fv=1.45;}
  if(sh==3){ro=vec3(1.1,.55,z-4.2);b=vec3(-.3,2.3+e*.8,z+10.);fv=1.35;}
  if(sh==4){ro=vec3(-1.5+lt*.05,1.2,z+2.3);b=vec3(.1,1.06,z);fv=1.8;}
  if(sh==5){ro=mx(vec3(-6.4,1.1,-27.6),vec3(-5.6,3.2,-23.4));b=vec3(1.5,6.5,0);fv=1.15;}
  if(sh==6){ro=vec3(-5.5,.9,z+7.);b=vec3(1.5,1.9,z-1.);fv=1.4;}
  if(sh==7){ro=mix(vec3(2.6,1.2,48),vec3(1.2,2.6,41),e);b=mix(vec3(.2,2.2,60),vec3(0,7.6,60),ss(.1,.75,s01));fv=mix(1.4,1.,e);}
  if(sh==8){ro=vec3(-7.+lt*.2,2.1,z-9.);b=vec3(3,3.4,z+12.);fv=1.4;}
  if(sh==9){ro=mix(vec3(-1.3,1.7,18.6),vec3(-2.4,2.5,15.),e);b=vec3(3.6,3.,45);fv=1.35;}
  if(sh==10){ro=mix(vec3(5.5,.9,54),vec3(6.5,1.7,57),e);b=vec3(0,mix(6.,21.,e),0);fv=mix(1.15,.95,e);}
  if(sh==11){ro=mix(vec3(-10,20,30),vec3(-7,25,24),e);b=vec3(0,35.5,1);fv=1.35;}
  if(sh==12){ro=vec3(34,2.2,38);b=vec3(1,mix(13.,17.,e),cO.z+14.);fv=1.15;}
  if(sh==13){ro=vec3(9.6-lt*.1,.75,31.5);b=vec3(4.4,3.9,16);fv=1.05;}
  if(sh==14){ro=vec3(6.6-lt*.12,kp.y-1.7,-10.8);b=vec3(1.3,kp.y+1.3,-4);fv=1.25;}
  if(sh==15){ro=mix(vec3(17,30,-19),vec3(13,37,-20),e);b=vec3(.5,35,-2);fv=1.3;}
  if(sh==16){float w=.55+lt*.075;ro=vec3(0,44.,0)+vec3(sin(w)*4.7,1.3-e*.75,cos(w)*4.7);b=vec3(0,43.45,-.6);fv=1.4;}
  if(sh==17){ro=mix(vec3(-7,33,34),vec3(-14,17,92),ss(0.,.75,s01));b=mix(vec3(0,37,0),vec3(0,25,0),ss(0.,.6,s01));fv=1.35;}
  if(sh==18){ro=mix(vec3(26,35.6,21),vec3(17,35.7,17.5),e);b=mix(vec3(0,35.7,8.),vec3(-.5,35.9,9.4),e);fv=1.35;}
  // epilogo: un unico alejamiento continuo (bezier)
  if(sh==19){ro=bz(vec3(-13.2,3.,20.5),vec3(-15.5,3.4,27),vec3(-24,8,48),vec3(-52,34,120));b=bz(vec3(-8.4,2.7,12.5),vec3(-3.5,8.6,6),vec3(0,11,0),vec3(0,24,-20));fv=1.4-.9*s01*(1.-s01);}
  // respiracion de camara en mano + temblor
  vec3 w=vec3(sin(t*.7)+sin(t*1.13),sin(t*.9+2.)+sin(t*.53),0)*.004*length(b-ro)*.35;
  w+=qk*.02*length(b-ro)*.4*(vec3(n3(vec3(t*9.,0,0)),n3(vec3(0,t*11.,9)),0)-.5);
  b+=w;
  vec3 f=normalize(b-ro),r=normalize(cross(vec3(0,1,0),f));M=mat3(r,cross(f,r),f);
}
