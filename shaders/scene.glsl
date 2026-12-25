// ===== escena: raymarching. S = programa (0..7) =====
out vec4 O;
float T;vec3 Q;                 // Q = coordenadas locales para texturas
vec2 res;
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float box(vec3 p,vec3 b,float r){p=abs(p)-b+r;return length(max(p,0.))+min(max(p.x,max(p.y,p.z)),0.)-r;}
float cap(vec3 p,vec3 a,vec3 b,float r,float s){p-=a;b-=a;float h=sat(dot(p,b)/dot(b,b));return length(p-b*h)-mix(r,s,h);}
void u(inout vec2 a,float d,float m){if(d<a.x)a=vec2(d,m);}
vec3 ik(vec3 a,vec3 b,float p,float q,vec3 d){vec3 v=b-a;float l=min(length(v),(p+q)*.999);v=normalize(v);
  float x=(p*p-q*q+l*l)/(2.*l);return a+v*x+normalize(d-v*dot(d,v))*sqrt(max(p*p-x*x,0.));}
// coordenadas locales a un hueso
vec3 bone(vec3 p,vec3 a,vec3 b,vec3 z){vec3 y=normalize(b-a),x=normalize(cross(y,z));z=cross(x,y);p-=a;return vec3(dot(p,x),dot(p,y),dot(p,z));}

// ---------------- protagonista ----------------
vec3 jf[2],jk[2],jh[2],je[2],js[2];float kb,kl;
void kidPose(){
  kb=km==3?.3:km==4?.54:0.;kl=km==0?(sh==12?.2:.05):km==3?.34:km==4?.1:0.;
  for(int i=0;i<2;i++){float s=i*2.-1.,w=kw+i*PI,q=sin(w);
    jf[i]=vec3(.07*s,.06+max(0.,cos(w))*.14,.25*q);
    jh[i]=vec3(.24*s,.7,.04+.17*q);
    if(km==0&&i==1)jh[i]=vec3(.2,.97+.012*cos(w*2.),.31);        // lleva la brasa
    if(km==1||km==5||km==6){jf[i]=vec3(.1*s,.06,-.07*s);jh[i]=vec3(.25*s,.68,.03);
      if(i==1){if(km==1)jh[i]=vec3(.16,1.6,.17);if(km==5)jh[i]=vec3(.2,1.33,.4);if(km==6&&eI>0.)jh[i]=vec3(.22,1.02,.3);}}
    if(km==2){jf[i]=vec3(.17*s,.26-.17*q,.13);jh[i]=vec3(.2*s,1.42+.17*q,.25);}
    if(km==3){jf[i]=i==0?vec3(-.1,.06,.24):vec3(.1,.06,-.36);jh[i]=vec3(.07*s,.46,.5);}
    if(km==4){jf[i]=vec3(.1*s,.07,.52);jh[i]=vec3(.12*s,.42,.36);}
    vec3 hp=vec3(.07*s,.73-kb,0);js[i]=vec3(.158*s,1.13-kb,.94*kl);
    jk[i]=ik(hp,jf[i],.35,.35,vec3(.12*s,0,1));
    je[i]=ik(js[i],jh[i],.27,.26,vec3(.6*s,-.6,-1));
  }
}
// espacio del torso (sin inclinacion) y de la cabeza
vec3 kq(vec3 p){p-=kp;p.xz*=rot(ka);p.y+=kb;p.z-=max(p.y-.66,0.)*kl*2.;return p;}
vec3 kh(vec3 q){q-=vec3(0,1.315,.012);if(km==3||km==4)q.yz*=rot(.4);if(km==1||km==5||km==6)q.yz*=rot(-.22);return q;}
vec2 kid(vec3 p){
  float bd=length(p-kp-vec3(0,.8,0))-1.5;if(bd>.6)return vec2(bd,10);
  vec3 q=kq(p);p-=kp;p.xz*=rot(ka);vec2 a=vec2(9,10);
  float g=atan(q.x,q.z),run=sh==12?1.:.35;
  float fa=9.; // piernas, botas, brazos
  for(int i=0;i<2;i++){vec3 hp=vec3(.07*(i*2-1),.73-kb,0),f=jf[i],k=jk[i],e=je[i],h=jh[i];
    u(a,smin(cap(p,hp,k,.078,.05),cap(p,k,f,.05,.036),.03),13);
    fa=min(fa,cap(p,hp,mix(hp,k,.6),.09,.076));
    vec3 m=mix(k,f,.38);float b=smin(cap(p,m,f,.056,.043),cap(p,f+vec3(0,-.012,-.02),f+vec3(0,-.025,.1),.04,.03),.03);
    u(a,smin(b,cap(p,m,mix(k,f,.45),.062,.058),.01),12);
    u(a,smin(cap(p,js[i],e,.054,.04),cap(p,e,mix(e,h,.3),.041,.038),.02),10);
    vec3 v=mix(e,h,.88);u(a,cap(p,mix(e,h,.28),v,.037,.027),12);
    u(a,smin(cap(p,v,h,.022,.026),cap(p,h,h+normalize(h-e)*.04+vec3(0,.015,0),.022,.012),.02),11);}
  // torso
  vec3 w=q*vec3(1,1,1.32);
  float d=smin(cap(w,vec3(0,.8,0),vec3(0,1.,0),.088,.108),cap(vec3(abs(w.x),w.yz),vec3(0,1.07,0),vec3(.11,1.1,0),.085,.06),.07);
  // faldon de la tunica
  float y=sat((.84-q.y)/.32),l=km==3||km==4?.07:.16;
  float r=.092+.07*y+.012*y*sin(g*7.+sin(g*2.+T*2.));
  vec3 v=q;v.z+=y*(.02+.03*sin(T*4.+q.x*6.)*run);
  float sk=max(length(v.xz*vec2(1,1.12))-r,abs(q.y-.84+l)-l);sk=max(sk,-max(length(v.xz)-r+.03,q.y-.72));
  u(a,min(d,smin(sk*.75,fa,.035)),10);
  u(a,max(length(w.xz)-.108,abs(q.y-.845)-.021),12);
  // capa al viento
  y=sat((1.175-q.y)/.84);
  float wi=sin(T*4.6-y*6.+q.x*3.)*.05+sin(T*7.3-y*9.-q.x*7.)*.025;
  float z=-.1+3.4*q.x*q.x*(1.-y)*(1.-y)-y*(.09+.3*run*y)+wi*y*(run+.4)+.014*sin(q.x*42.+sin(y*4.+T)*2.)*y;
  u(a,box(vec3(q.x,q.y-.755,q.z-z),vec3(.095+.09*ss(0.,.1,y)+.11*y,.42+.018*sin(q.x*19.),.014),.012)*.5,15);
  // cuello vuelto y cola de la bufanda
  v=q-vec3(0,1.165,.004);v.y+=.25*v.z;
  u(a,smin(length(vec2(length(v.xz)-.074,v.y))-.03,length(vec2(length(v.xz*vec2(.9,1))-.095,v.y+.035))-.024,.02)+.004*sin(g*11.+v.y*60.),14);
  y=sat(-(v.z+.05)/.55);v.y-=.02-y*.12+sin(y*7.-T*7.)*.06*y;v.x+=.06+sin(y*5.-T*5.3)*.08*y;
  u(a,box(v-vec3(0,0,-.32),vec3(.01,.034+.014*y,.27),.008)*.55,14);
  // cabeza
  v=kh(q);float hl=length(v);if(hl<.45){
    vec3 m=vec3(abs(v.x),v.yz);
    d=smin(length((v-vec3(0,.022,-.008))*vec3(1.12,.95,.95))-.08,cap(v,vec3(0,-.035,.028),vec3(0,-.062,.044),.042,.024),.05);
    d=smin(d,cap(v,vec3(0,.012,.076),vec3(0,-.018,.09),.006,.0095),.018);
    d=-smin(-d,length(m-vec3(.031,.012,.094))-.017,.018);
    d=smin(d,cap(v,vec3(0,-.16,-.03),vec3(0,-.05,-.02),.04,.036),.02);
    u(a,d,11);
    // melena: casco + mechones peinados por el viento
    float h=length((v-vec3(0,.03,-.016))*vec3(1.07,.92,.93))-.088;
    for(int i=0;i<5;i++){float f=float(i)-2.,o=h1(f+4.);vec3 e=vec3(f*.034+.03*sin(T*3.2+f),-.05-.07*o+.018*abs(f)+.014*sin(T*4.3+f*2.),-.135-.05*o+.03*abs(f));
      h=smin(h,cap(v,vec3(f*.03,.055-.012*abs(f),-.05),e,.042,.005),.022);}             // melena hacia atras
    for(int i=0;i<4;i++){float f=float(i)-1.6;h=smin(h,cap(v,vec3(.022+f*.014,.088,.025),vec3(f*.04-.012,.04-.02*abs(f)-.014*(i&1),.094-.014*f*f)+.004*sin(T*4.+f),.024,.003),.01);} // flequillo
    h=smin(h,cap(m,vec3(.074,.04,.012),vec3(.083,-.045+.012*sign(v.x),.03),.024,.005),.016);
    h-=.011*(n3(vec3(atan(v.x,v.z+.02)*10.,v.y*16.+hl*20.,3))-.4);
    h=max(h,-(length((v-vec3(0,-.03,.105))*vec3(1.08,.72,1))-.066));
    u(a,h*.7,9.5);}
  return a;
}

// ---------------- coloso ----------------
vec3 cP,cC,cH,aS[2],aE[2],aW[2],lH[2],lK[2],lA[2];vec3 hd[2];float hy,hx,curl;
void colPose(){
  float w=cw*2.*PI,sw=cm==1.?1.:cm==2.?.35:0.,br=sin(T*1.1)*.18;
  float r=cr,st=cm==4.?0.:r;
  cP=vec3(sin(w)*-.8*sw,mix(7.,19.,st)+abs(cos(w))*.6*sw,mix(-3.,0.,st));
  cC=cP+vec3(sin(w)*.5*sw,mix(6.5,10.6,st)+br,mix(5.5,1.4,st));
  cH=cC+vec3(0,mix(2.5,7.6,st)+br*.5,mix(6.,2.4,st));
  hy=sin(w*.5)*.08*sw;hx=mix(.75,.08,r);curl=.5;
  if(cm==0.&&sh==11){hx=.12-.38*ss(2.6,3.6,lt)*ss(8.5,6.,lt);cC.z-=1.2*ss(2.,3.4,lt);}
  for(int i=0;i<2;i++){float s=i*2.-1.,g=sin(w+i*PI);
    lH[i]=cP+vec3(3.*s,-.6,0);
    lA[i]=vec3(3.9*s+s*mix(2.,0.,st),1.6,mix(i==0?5.:-2.,0.,st)+(i==0?1.:-1.)*.7);
    if(cm==1.){float q=cw+i*.5,k=floor(q),f=q-k;lA[i].z=14.*(k+ss(.45,1.,f)-i*.5)-46.-cO.z;lA[i].y=1.6+3.4*sin(PI*sat((f-.45)/.55));}
    aS[i]=cC+vec3(7.6*s,2.2,-.4+g*-.7*sw);
    aW[i]=vec3(mix(9.,11.,st)*s,mix(3.,14.5,st)+br,mix(13.,2.8,st)+g*-5.*sw);
    hd[i]=normalize(vec3(-.1*s,-1,.25));
    lK[i]=vec3(.25*s,0,1);
  }
  if(cm==0.){float k=ss(.25,.8,r);aW[0].z=mix(13.,2.8,k);aW[1].z=mix(11.,2.8,r*r);}
  if(cm==3.){hx=.12;aW[0]=vec3(-2.5,32.,9.6)+vec3(0,br,0);hd[0]=normalize(vec3(.12,.05,1));cC.y+=.3;aW[1]=vec3(10.5,15.,4);}
  if(cm==4.){
    cP=vec3(0,4.6,-3);cC=vec3(0,14.4,-1.2);cH=vec3(0,20.6,2.4);hx=.42;curl=.25;
    for(int i=0;i<2;i++){float s=i*2.-1.;lH[i]=cP+vec3(3.*s,-.3,1);lA[i]=vec3(5.2*s,1.4,11.5);aS[i]=cC+vec3(7.4*s,1.8,0);}
    aW[0]=vec3(-9.6,1.1,10.8);hd[0]=normalize(vec3(.12,-.03,1));aW[1]=vec3(7.2,11.8,8.6);hd[1]=normalize(vec3(-.3,-.8,.6));
  }
  for(int i=0;i<2;i++){float s=i*2.-1.;vec3 d=lK[i];lK[i]=ik(lH[i],lA[i],9.6,9.6,d);
    aE[i]=ik(aS[i],aW[i],10.,10.4,vec3(s*.8,-.3,-1));}
  if(cm==3.)aE[0]=ik(aS[0],aW[0],10.,10.4,vec3(-1.,-.8,.1));
}
vec3 headL(vec3 p){p-=cH;p.xz*=rot(hy);p.yz*=rot(-hx);return p;}
vec2 colossus(vec3 p){
  p-=cO;
  float bd=length((p-vec3(0,cm==4.?11.:19.*max(cr,.55),2))*vec3(1,.8,1))-(cm==4.?21.:21.);if(bd>3.)return vec2(bd,2);
  vec2 a=vec2(99,1);float f;vec3 q;
  // torso
  q=p-cC;Q=q;
  f=cap(p,cC+vec3(-4.6,1.2,-.3),cC+vec3(4.6,1.2,-.3),4.1,4.1);
  f=smin(f,cap(p,cC,cP,4.6,3.9),2.5);
  f=smin(f,cap(p,cC+vec3(0,2.5,0),cH+vec3(0,-1,-1),3.4,2.2),1.6);
  float to=f;
  for(int i=0;i<2;i++){float s=i*2.-1.;
    float d=cap(p,aS[i],aE[i],2.9,2.2);if(d<f)Q=bone(p,aS[i],aE[i],vec3(0,0,1));f=smin(f,d,1.6);
    d=cap(p,lH[i],lK[i],3.4,2.5);if(d<f)Q=bone(p,lH[i],lK[i],vec3(0,0,1));f=smin(f,d,1.4);
    d=cap(p,lK[i],lA[i]+vec3(0,1.5,0),2.3,2.2);if(d<f)Q=bone(p,lK[i],lA[i],vec3(0,0,1));f=smin(f,d,.8);
    d=cap(p,aE[i],aW[i],2.,1.5);if(d<f)Q=bone(p,aE[i],aW[i],vec3(0,0,1));f=smin(f,d,.8);
  }
  if(f>=1.2)f-=.75;else{ // pelaje: mechones caidos
    vec3 g=Q;float k=n3(vec3(g.x*1.7,g.y*.42,g.z*1.7)+3.),e=n3(vec3(g.x*6.,g.y*.9+k*2.,g.z*6.)),l=n3(vec3(g.x*15.,g.y*1.8+k*3.,g.z*15.));
    f-=k*.6+e*.32+l*.13-.3;f*=.68;}
  u(a,f,1);
  // placas de piedra
  vec3 Qf=Q;float d;vec2 b=vec2(99,2);
  for(int i=0;i<2;i++){float s=i*2.-1.;
    q=bone(p,aE[i],aW[i],vec3(0,0,1));d=box(q-vec3(0,5.6,0),vec3(2.1,3.4,2.1),.5);
    d=max(d,-box(q-vec3(0,5.6,0),vec3(9,.18,9),.05));if(d<b.x){b.x=d;Q=q;}
    q=bone(p,aS[i],aE[i],vec3(0,0,1));q.x*=1.;d=box(q-vec3(0,.2,0),vec3(3.3,2.6,3.2),.9);
    d=smin(d,box(q-vec3(0,-1.6,0),vec3(2.2,1.6,2.3),.5),.3);d=max(d,-(abs(q.y-1.6)-.14));if(d<b.x){b.x=d;Q=q;}
    q=bone(p,lK[i],lA[i],vec3(0,0,1));d=box(q-vec3(0,5,.3),vec3(2.4,3.,2.4),.6);d=max(d,-(abs(q.y-5.8)-.15));if(d<b.x){b.x=d;Q=q;}
    q=p-lA[i];d=box(q-vec3(0,-.1,1.1),vec3(2.5,1.5,3.7),.7);d=max(d,-box(vec3(mod(q.x+.8,1.6)-.8,q.y,q.z-5.),vec3(.12,3,1.6),.05));if(d<b.x){b.x=d;Q=q;}
    // mano
    vec3 z=normalize(vec3(s*-1.,.3,0));if((cm==3.||cm==4.)&&i==0)z=vec3(0,1,0);
    q=bone(p,aW[i],aW[i]+hd[i],z);
    if(length(q-vec3(0,3,0))<5.6){
      d=box(q-vec3(0,1.9,0),vec3(1.9,1.9,.75),.5);
      float cu=(i==0&&(cm==3.||cm==4.))?.13:curl;
      vec3 g=q;float id=clamp(round((g.x)/1.),-1.5,1.5);id=clamp(floor(g.x/.98)+.5,-1.5,1.5);
      g.x-=id*.98;g.y-=3.6;float len=1.5-.16*abs(id-.3);
      g.yz*=rot(-cu);d=min(d,box(g-vec3(0,len*.6,0),vec3(.43,len*.75,.5),.25));
      g.y-=len*1.15;g.yz*=rot(-cu*1.3);d=min(d,box(g-vec3(0,len*.5,0),vec3(.38,len*.6,.42),.22));
      vec3 h=q-vec3(-s*1.7,1.2,.2);h.xy*=rot(-s*.75);h.yz*=rot(-.3);d=min(d,box(h-vec3(0,1.1,0),vec3(.5,1.4,.5),.28));
      if(d<b.x){b.x=d;Q=q;}
    }else b.x=min(b.x,length(q-vec3(0,3,0))-4.8);
  }
  // peto y cinturon
  q=p-cC;q.yz*=rot(.1);d=box(q-vec3(0,-.4,3.6),vec3(2.9,2.9,1.2),.5);d=max(d,-(abs(length(q.xy+vec2(0,.4))-1.7)-.13));
  if(d<b.x){b.x=d;Q=q;}
  q=p-cP;d=max(abs(length(q.xz)-4.2)-.45,abs(q.y-.2)-.9);d=max(d,-(abs(mod(atan(q.x,q.z)*4.,1.6)-.8)-.06));if(d<b.x){b.x=d;Q=q;}
  // cabeza-mascara
  q=headL(p);vec3 h=q;h.x=abs(h.x);
  d=box(h-vec3(0,.6,-.2),vec3(2.35,2.5,2.4),.8);
  d=min(d,box(h-vec3(0,2.55,-.1),vec3(2.6,.6,2.65),.3));           // corona
  d=smin(d,box(h-vec3(0,1.45,2.2),vec3(2.4,.42,.7),.25),.3);         // ceja
  d=smin(d,box(h-vec3(0,.2,2.3),vec3(.42,1.6,.55),.25),.3);          // nariz
  d=max(d,-box(h-vec3(1.2,.62,2.6),vec3(.78,.42,.8),.25));           // cuencas
  d=smin(d,box(h-vec3(0,-1.75,1.5),vec3(1.6,.7,1.1),.35),.4);        // menton
  d=max(d,-box(h-vec3(0,-1.25,2.7),vec3(1.25,.13,.9),.05));          // boca
  if(q.y>1.){float l=length(q.xz+vec2(0,.1));d=max(d,-max(abs(l-1.25)-.11,2.98-q.y));d=max(d,-max(l-.42,2.8-q.y));
    d=max(d,-max(abs(abs(l-1.9)-.0)-.05,3.05-q.y));}
  if(d<b.x){b.x=d;Q=q;}
  // cuernos (uno roto)
  float hn=cap(h,vec3(2.3,1.4,-.4),vec3(4.4,2.,-.8),.85,.62);
  hn=smin(hn,cap(h,vec3(4.4,2.,-.8),vec3(5.2,4.1,-.4),.62,q.x<0.?.32:.5),.2);
  if(q.x<0.)hn=smin(hn,cap(h,vec3(5.2,4.1,-.4),vec3(4.7,6.2,.6),.34,.06),.2);
  else hn=max(hn,q.y-3.3-.5*n3(q*3.));
  if(hn<b.x){b=vec2(hn,7);Q=q;}
  if(b.x>=.5)b.x-=.12;else{vec3 g=Q;b.x-=.16*(fbm(g*.9)-.5)+.05*(n3(g*4.)-.5);b.x*=.85;}
  if(b.x<a.x)a=b;else Q=Qf;
  // barba
  q=headL(p);d=cap(q,vec3(0,-1.7,.9),vec3(0,-5.2,1.6),1.5,.3);
  if(d>=1.2)d-=.5;else{d-=.6*n3(vec3(q.x*2.2,q.y*.5,q.z*2.2))+.2*n3(q*vec3(6,1,6))-.35;d*=.7;}
  if(d<a.x){a=vec2(d,1);Q=q;}
  u(a,length(vec3(h.x,q.yz)-vec3(1.2,.62,1.75))-.36,3);
  // ruinas sobre los hombros
  q=p-cC-vec3(5.4,6.3,-1.6);
  if(length(q)<5.){d=box(q-vec3(0,0,0),vec3(1.5,1.6,1.5),.1);d=max(d,-box(q-vec3(0,.2,0),vec3(.6,1.1,3),.5));d=max(d,q.y-1.+.8*n3(q*1.7));
    d=min(d,box(q-vec3(0,-1.5,0),vec3(1.9,.4,1.9),.1));if(d<a.x){a=vec2(d,4);Q=q;}}
  return a;
}

// ---------------- arquitectura ----------------
float win(vec3 p,vec3 b){p.y-=max(0.,0.);return max(p.y>b.y?length(vec2(p.x,p.y-b.y))-b.x:max(abs(p.x)-b.x,-p.y-b.y),abs(p.z)-b.z);} // hueco con arco
vec2 bridge(vec3 p){
  if(p.y>5.||abs(p.x)>9.)return vec2(length(max(vec2(abs(p.x)-4.5,p.y-2.),0.)),4);
  vec2 a=vec2(99,4);float z=mod(p.z+20.,40.)-20.,x=abs(p.x);
  if(p.z>6.)return vec2(length(vec2(p.z-6.,max(max(x-4.,p.y),0.)))+.5,4);
  float d=box(vec3(x,p.y+1.6,0),vec3(3.1,1.6,9),.05);
  d=min(d,box(vec3(x-2.85,p.y-.32,0),vec3(.24,.42,9),.06));                       // pretil
  float zz=mod(p.z,5.)-2.5;d=min(d,box(vec3(x-2.9,p.y-.45,zz),vec3(.36,.75,.34),.06));
  d=min(d,box(vec3(x-2.9,p.y+2.,mod(p.z,2.5)-1.25),vec3(.5,.35,.3),.05));          // canecillos
  // arcada
  float w=max(x-2.3,p.y+2.);
  float ar=length(vec2(z-0.,max(p.y+22.,0.)))-16.2;
  float pr=max(w,-ar);float t=2.3+max(0.,-p.y-30.)*.035;
  pr=max(pr,(20.-abs(z))-(3.8+t*.35));pr=p.y>-22.?max(w,-ar):pr;
  d=min(d,pr);
  d=min(d,box(vec3(x,p.y+24.,abs(z)-20.),vec3(3.2,1.,5.),.1));
  d=max(d,-win(vec3(0*x+abs(z)-20.,p.y+34.,p.x).xyz,vec3(1.4,4.,9)));
  return vec2(d,4);
}
float tower(vec3 p,float w,float h){
  float t=w*(1.-.12*p.y/h);vec3 q=p;q.xz=abs(q.xz);
  float d=max(max(q.x,q.z)-t,abs(p.y)-h);
  d=max(d,(q.x+q.z)*.7071-t*1.2);
  float m=max(q.x,q.z),n=min(q.x,q.z);
  d=min(d,max(max(m-t-1.1,n-w*.16),p.y-h*.82));                       // contrafuertes
  float hh=h*2.;float yy=mod(p.y,h*.4)-h*.2;
  d=max(d,-max(win(vec3(abs(n-w*.45)-0.,yy,0),vec3(w*.09,h*.1,9)),t-m-1.6));
  d=min(d,max(max(q.x,q.z)-t-.8,abs(p.y-h*.86)-1.2));
  return d;
}
vec2 citadel(vec3 p){
  float bd=box(p-vec3(0,20,95),vec3(105,170,92),1.);if(bd>12.)return vec2(bd,4);
  vec3 q=p;q.x=abs(q.x);
  float d=box(p-vec3(0,-60,75),vec3(50,72,62),2.);                         // basamento
  d=min(d,tower(p-vec3(0,40,58),20.,62.));
  d=min(d,tower(q-vec3(34,18,40),10.,50.));
  d=min(d,tower(p-vec3(-20,60,112),13.,82.));
  d=min(d,tower(p-vec3(40,40,120),16.,66.));
  d=min(d,box(q-vec3(20,14,20),vec3(16,16,4),.4));                         // muralla
  d=min(d,box(vec3(q.x-20.,p.y-31.,p.z-17.),vec3(17,1.2,2.4),.2));
  d=min(d,box(vec3(mod(q.x,4.)-2.,p.y-33.,p.z-16.),vec3(1.1,1.5,1.),.1)+step(37.,q.x)*9.);
  float g=box(p-vec3(0,14,18),vec3(10,22,8),.4);                            // portada
  g=max(g,-win(p-vec3(0,8,9),vec3(5.,8.,12)));g=min(g,max(box(p-vec3(0,14,15),vec3(10,22,2),.3),-win(p-vec3(0,8,9),vec3(3.4,8.,12))));
  d=min(d,g);
  d=max(d,-max(48.+50.*n3(vec3(p.xz*.05,1.))+24.*n3(vec3(p.xz*.16,9.))-p.y,abs(p.x-40.)-24.));
  return vec2(d*.9,4);
}
float spires(vec2 p,out float id){ // altura de agujas de roca
  float n=nd(p*.0065+4.).x,m=ss(.56,.95,n);id=n;
  return -95.+m*150.+fbm2(p*.045)*26.*(.3+m)+fbm2(p*.2)*6.;
}
#if S==3||S==4||S==7
float ter(vec2 p){
#if S==3
  float r=length(p-vec2(-20,150));
  vec3 a=nd(p*.012+1.7);float h=(a.x-.5)*9.*ss(20.,90.,length(p-vec2(0,25)))+n2(p*.07)*.8;
  float m=ss(170.,560.,length(p-vec2(0,10)));
  if(m>0.)h+=m*(fbm2(p*.0055+2.)*190.-46.)+m*n2(p*.05)*14.;
  h+=15.*exp(-dot(p-vec2(34,205),p-vec2(34,205))/900.)*(.75+.5*n2(p*.11))+8.*exp(-dot(p-vec2(-4,200),p-vec2(-4,200))/260.);
  return h;
#elif S==4
  float l=length(p-vec2(0,20)),m=ss(75.,300.,l);
  float h=(n2(p*.05)-.5)*2.4*ss(8.,30.,l)+n2(p*.3)*.35+n2(p*1.1)*.09;
  if(m>0.)h+=m*(fbm2(p*.009+6.)*110.-26.);
  if(sh==10)h+=(1.-ss(.0,.75,cr))*11.*exp(-dot(p,p)/190.)*(.7+.6*n2(p*.22));
  return h-.25;
#else
  float l=length(p),m=ss(90.,420.,l);
  float h=(n2(p*.03)-.5)*5.*ss(16.,50.,l)+n2(p*.21)*.7;
  if(m>0.)h+=m*(fbm2(p*.007+3.)*130.-40.);
  return h-.3;
#endif
}
#endif
#if S==7
float blo; // flores del arbol
vec2 tree(vec3 p){
  p-=vec3(6.6,18.2,-2.6);float bd=length(p-vec3(0,5,0))-7.5;if(bd>1.)return vec2(bd,17);
  vec2 a=vec2(cap(p,vec3(0,-2,0),vec3(-.6,2.6,.2),.55,.36),17);
  u(a,smin(a.x,cap(p,vec3(-.6,2.6,.2),vec3(-3,5.4,.6),.3,.14),.3),17);
  u(a,smin(a.x,cap(p,vec3(-.6,2.6,.2),vec3(1.8,5.8,-.6),.32,.14),.3),17);
  u(a,smin(a.x,cap(p,vec3(-.3,1.8,.2),vec3(2.9,4.2,1.4),.22,.1),.3),17);
  p.x+=.12*sin(T*.9+p.y);
  float d=length((p-vec3(-3,6.2,.6))*vec3(1,1.35,1))-2.2;d=smin(d,length((p-vec3(1.4,7,-.6))*vec3(1,1.3,1))-2.7,.8);
  d=smin(d,length((p-vec3(3.6,4.9,1.6))*vec3(1,1.4,1))-1.6,.6);d=smin(d,length((p-vec3(-1,8,.4))*vec3(1,1.4,1))-1.7,.7);
  if(d<1.6)d+=.9-1.5*n3(p*1.5)-.75*n3(p*4.7);
  u(a,d*.5,16);return a;
}
#endif

// ---------------- mapa ----------------
vec2 map(vec3 p){
  vec2 a=vec2(1e3,0);
#if S==0
  float id;
  a=bridge(p);vec2 c=citadel(p);if(c.x<a.x)a=c;
  if(p.y<90.){float k=spires(p.xz,id);float o=p.x>20.?ss(120.,210.,p.x):ss(28.,70.,20.-p.x);k=mix(-120.,k,o);u(a,(p.y-k)*.33,6);}else u(a,p.y-80.,6);
#endif
#if S==1
  a=bridge(p);vec2 c=citadel(p);if(c.x<a.x)a=c;
  c=kid(p);if(c.x<a.x)a=c;
#endif
#if S==2
  float x=abs(p.x),z=mod(p.z,10.)-5.;
  float d=p.y+.02*n3(p*2.);                                                     // suelo
  d=min(d,-(length(vec2(x-0.,max(p.y-15.,0.)))-0.)+16.);
  d=max(min(16.5-x,d),-99.);
  d=min(p.y,16.-x);
  d=max(d,-win(vec3(z,p.y-10.,x-17.),vec3(1.5,4.5,3.5)));                      // ventanas
  float v=8.-length(vec2(x-8.,max(p.y-15.,0.)));v=x<16.?v:99.;                  // boveda triple
  float v2=5.6-length(vec2(abs(x)-0.,max(p.y-15.,0.)));
  float ce=min(max(-(length(vec2(abs(x-8.*step(4.,x)*1.),max(p.y-14.,0.)))-7.),p.y-14.),0.);
  float arc=length(vec2(z,max(p.y-13.,0.)))-3.9;                                // arcos entre columnas
  float wl=max(max(abs(x-8.)-.8,12.-p.y),-arc);
  d=min(d,wl);
  float vz=length(vec2(min(x,abs(x-12.)*2.),max(p.y-14.,0.)))-7.2;
  d=min(d,max(-vz,14.-p.y)*.7);
  d=min(d,max(max(abs(z-5.*sign(z))-.5,-(length(vec2(x,p.y-13.))-7.)),12.-p.y));
  vec3 q=vec3(x-8.,p.y,abs(z)-5.);q.xz=abs(q.xz);
  float o=max(max(q.x,q.z),(q.x+q.z)*.7071);
  d=min(d,max(o-1.05+.05*ss(.3,.5,abs(fract(atan(q.x,q.z)*5.)-.5)),p.y-12.));   // fustes
  d=min(d,max(max(q.x,q.z)-1.6+.0*p.y,min(p.y-.9,99.)));
  d=min(d,max(max(q.x,q.z)-1.1-ss(10.6,12.2,p.y)*.8,abs(p.y-11.6)-.8));
  a=vec2(d,4);
  // muro del relieve
  if(p.z>40.){
    float k=60.-p.z;
    if(k<1.2&&x<8.&&p.y<16.){ // relieve tallado
      vec2 w=p.xy-vec2(0,1.2);float g;
      vec2 m=vec2(abs(w.x),w.y);
      g=length((w-vec2(0,8.1))*vec2(1,1))-3.1;                                  // hombros
      g=min(g,max(m.x-2.1-.12*w.y*.5,abs(w.y-5.4)-3.));
      g=min(g,cap(vec3(m,0),vec3(3.2,9,0),vec3(4.9,5.6,0),1.05,.7));g=min(g,cap(vec3(m,0),vec3(4.9,5.6,0),vec3(3.6,2.5,0),.75,.6));
      g=min(g,cap(vec3(m,0),vec3(1.3,3,0),vec3(1.6,.2,0),1.1,.9));
      g=min(g,box(vec3(w-vec2(0,11.6),0),vec3(1.25,1.4,1),.4));
      g=min(g,cap(vec3(m,0),vec3(1.2,12.3,0),vec3(2.6,13.4,0),.35,.12));
      float ln=min(abs(fract(w.y*.9)-.5)*.6,1.);
      float r=length(w-vec2(0,12.1));
      float rl=.45*ss(.1,-.12,g)-.06*ss(.1,.02,ln)*step(g,-.15);
      rl-=.5*ss(.62,.55,r);                                                     // hueco: la luz que falta
      rl+=.16*ss(.09,.03,abs(r-.85));
      rl-=.1*ss(.07,.02,abs(abs(m.x-.55)-.0)+max(0.,abs(w.y-11.4)-.12))*0.+.3*ss(.05,.0,box(vec3(m-vec2(.55,11.1),0),vec3(.26,.1,1),.05));
      float an=atan(w.x,w.y-12.1);
      rl+=.13*ss(.14,.05,abs(fract(an*3.8197)-.5)*r*.27)*ss(.1,.5,g)*step(1.9,r)*step(r,9.);  // rayos
      // pequena figura con su luz
      vec2 f=w-vec2(-5.9,1.);float kd=min(cap(vec3(f,0),vec3(0,.2,0),vec3(0,.9,0),.35,.15),length(f-vec2(0,1.35))-.2);
      kd=min(kd,cap(vec3(f,0),vec3(.1,.9,0),vec3(.6,1.5,0),.08,.07));rl+=.25*ss(.05,-.05,kd)+.25*ss(.05,-.03,length(f-vec2(.75,1.8))-.2);
      k-=rl;k*=.7;}
    k=min(k,max(max(9.-x,x-10.),58.8-p.z));
    u(a,k,4);}
  u(a,p.z+60.,4);
  vec2 c=kid(p);if(c.x<a.x)a=c;
#endif
#if S==3
  float h=ter(p.xz),y=p.y-h;
  float g=0.;if(y<1.5&&length(p-kp)<60.){vec2 w=p.xz*vec2(1.)+vec2(sin(T*1.7+p.x*.3+p.z*.2),cos(T*1.3+p.z*.35))*.14*y;
    g=(.4*n2(w*vec2(9,8))+.75*pow(n2(w*21.),1.5))*(.35+.65*n2(p.xz*.4))*.72*(1.-.8*exp(-dot(p.xz-kp.xz,p.xz-kp.xz)*5.));}
  u(a,(y-g*.75)*.62,5);
  vec3 q=p-vec3(34,ter(vec2(34,205))+1.,205);
  if(length(q)<40.){q.xz*=rot(.5);float d=99.;for(int i=0;i<4;i++){vec3 w=q-vec3(i*6-9,0,sin(i*2.)*3.);w.xy*=rot(.08*sin(i*5.));d=min(d,box(w,vec3(1.,4.+3.*h1(i+2.),1.),.1));}
    d=min(d,box(q-vec3(-6,6.3,.5),vec3(4.6,.7,1.1),.1));u(a,d,4);}else u(a,length(q)-30.,4);
  vec2 c=kid(p);if(c.x<a.x)a=c;
#endif
#if S==4
  float h=ter(p.xz);u(a,(p.y-h)*.75,5);
  vec2 c=colossus(p);if(c.x<a.x)a=c;
  c=kid(p);if(c.x<a.x)a=c;
#endif
#if S==5||S==6
  a=colossus(p);
  vec2 c=kid(p);if(c.x<a.x)a=c;
#endif
#if S==7
  float h=ter(p.xz),y=p.y-h,g=0.;
  if(y<1.&&length(p-kp)<70.){vec2 w=p.xz+vec2(sin(T*1.1+p.x*.4),cos(T*.9+p.z*.3))*.1*y;g=(.35*n2(w*9.)+.7*pow(n2(w*22.),1.5))*(.3+.7*n2(p.xz*.5))*.75;}
  u(a,(y-g*.6)*.62,5);
  vec2 c=colossus(p);if(c.x<a.x)a=c;
  c=tree(p);if(c.x<a.x)a=c;
  c=kid(p);if(c.x<a.x)a=c;
#endif
  return a;
}
vec3 nor(vec3 p,float e){vec3 n=vec3(0);for(int i=min(int(U.z),0);i<4;i++){vec3 s=.5773*(2.*vec3((((i+3)>>1)&1),((i>>1)&1),(i&1))-1.);n+=s*map(p+s*e).x;}return normalize(n);}
float shadow(vec3 p,vec3 l,float mt){float r=1.,t=.04;for(int i=0;i<(S==3||S==4?14:S==7?15:22);i++){float d=map(p+l*t).x;r=min(r,10.*d/t);t+=clamp(d,.05+t*.08,mt*.16);if(r<.005||t>mt)break;}r=sat(r);return r*r*(3.-2.*r);}
float ao(vec3 p,vec3 n,float k){float o=0.,w=1.;for(int i=1;i<5;i++){float h=k*i*i*.12;o+=(h-map(p+n*h).x)/k*w;w*=.62;}return sat(1.-o*1.1);}

// ---------------- cielo y luz ----------------
vec3 SC,LC,FC,ZC,GC;float cloudy,storm;
void pal(){ // paleta por plano: polvorienta, sobreexpuesta, melancolica
  LC=vec3(1.25,.92,.62)*2.7;if(sh==4)LC*=.62;SC=vec3(.42,.5,.56)*.7;FC=vec3(.86,.76,.62)*.62;ZC=vec3(.32,.43,.5);GC=vec3(.32,.28,.22)*.5;cloudy=.6;storm=0.;
  if(sh<2){FC=vec3(.92,.7,.5)*.62;ZC=vec3(.2,.29,.38);}
  if(sh>4&&sh<8){LC=vec3(1.2,1.05,.78)*5.;SC=vec3(.34,.42,.42)*.42;FC=vec3(.5,.56,.5)*.4;ZC=vec3(1.3,1.35,1.2)*1.6;GC=vec3(.3,.28,.2)*.4;}
  if(sh==8||sh==9){LC=vec3(1.3,.95,.6)*2.6;FC=vec3(.93,.76,.55)*.5;ZC=vec3(.24,.35,.42);}
  if(sh==10||sh==11){LC=vec3(1.2,1.,.8)*2.4;SC=vec3(.4,.46,.48)*.7;FC=vec3(.74,.72,.62)*.42;ZC=vec3(.24,.3,.32);cloudy=.8;}
  if(sh>11&&sh<17){storm=1.;LC=vec3(.8,.92,1.)*1.7;SC=vec3(.34,.42,.48)*.62;FC=vec3(.36,.43,.46)*.52;ZC=vec3(.12,.16,.19);GC=vec3(.14,.16,.16)*.5;cloudy=1.;}
  if(sh==16){float k=ss(5.,12.,lt)*.35;LC=mix(LC,vec3(1.3,.9,.5)*2.6,k);FC=mix(FC,vec3(.9,.7,.45),k*.6);}
  if(sh==17){float k=ss(2.5,9.,lt);storm=1.-k;LC=mix(vec3(.8,.92,1.)*1.2,vec3(1.35,.95,.55)*3.2,k);SC=mix(SC,vec3(.5,.48,.44)*.8,k);FC=mix(FC,vec3(1.,.72,.42)*.6,k);ZC=mix(ZC,vec3(.2,.29,.36),k);}
  if(sh==18){LC=vec3(1.4,.9,.48)*3.4;FC=vec3(1.05,.7,.4)*.62;ZC=vec3(.24,.32,.38);SC=vec3(.46,.46,.46)*.8;}
  if(sh>18){LC=vec3(1.25,1.02,.74)*1.9;SC=vec3(.48,.56,.6)*.5;FC=vec3(.86,.82,.68)*.52;ZC=vec3(.2,.36,.48);GC=vec3(.26,.32,.18)*.6;}
}
vec3 sky(vec3 d){
  float y=max(d.y,0.),s=max(dot(d,L),0.);
  vec3 c=mix(FC,ZC,1.-exp(-y*3.6));
  if(d.y>.005){vec2 q=d.xz/(d.y+.12);float w=T*.012*(1.+3.*storm);
    float n=fbm2(q*1.1+w)*.75+.3*fbm2(q*4.+w*2.);float k=ss(.62-.3*storm,.95-.12*storm,n+cloudy*.22)*ss(0.,.18,d.y);
    c=mix(c,mix(FC*1.12+LC*.05,ZC*(.75-.25*storm)+.02,ss(.4,.95,n)*(.35+.5*storm)),k*.85);}
  c+=LC*(.05*pow(s,5.)+.13*pow(s,40.)+.5*pow(s,700.))*(1.-storm*.75);
  c+=LC*3.*ss(.9994,.9998,s)*(1.-storm);
  return c;
}
// luz puntual integrada en el rayo (resplandor de la brasa)
float glow(vec3 ro,vec3 rd,vec3 c,float t){vec3 q=ro-c;float b=dot(rd,q),h=sqrt(max(dot(q,q)-b*b,1e-5));return (atan((t+b)/h)-atan(b/h))/h;}
float flash(){if(storm<.5||sh>14&&sh!=15)return 0.;float k=floor(T*1.3),f=fract(T*1.3);return step(.8,h1(k))*exp(-f*7.)*(.6+.4*sin(f*60.));}
float tear=0.; // frente de luz en runas
float runes(vec3 p,vec3 n){ // circuitos tallados
  vec3 q=p+.35*vec3(n3(p*2.3),n3(p*2.3+9.),n3(p*2.3+17.));
  float a=abs(n3(q*.62+4.)-.5),b=abs(n3(q*.95+23.)-.5)*1.4+.10*ss(.12,.2,a),c=abs(length(p.xy)-1.7);
  return ss(.03,.006,min(a,b));
}
vec3 stone(vec3 p,vec3 n,out float bump){ // sillares envejecidos
  vec3 a=abs(n);vec2 q=a.y>a.x&&a.y>a.z?p.xz:a.x>a.z?p.zy:p.xy;
#if S<2
  q*=.8;
#endif
  float r=floor(q.y*1.25);q.x+=.5*mod(r,2.)*1.6+h1(r)*.4;vec2 f=abs(fract(vec2(q.x/1.6,q.y*1.25))-.5);
  float id=h2(vec2(floor(q.x/1.6),r)+7.);
  float j=max(ss(.47,.5,f.x),ss(.455,.5,f.y));bump=j;
  float d=fbm(p*.7),e=n3(p*5.);
  vec3 c=mix(vec3(.4,.37,.31),vec3(.6,.56,.47),d*1.2+.25*id-.1)*(.8+.35*e);
  c=mix(c,vec3(.2,.2,.13),ss(.5,.75,fbm(p*.33+9.))*.6*sat(n.y+.7));
  return c*(1.-.45*j);
}

void main(){
  vec2 px=gl_FragCoord.xy;T=U.x;
  // jitter temporal R2
  vec2 ji=fract(vec2(.7548777,.5698403)*mod(U.z,64.))-.5;
  vec2 uv=(2.*(px+ji)-R)/R.y;
  vec3 ro;mat3 M;float fv;cam(T,ro,M,fv);
  vec3 rd=normalize(M*vec3(uv,fv*2.4));   // focales largas: aire cinematografico
  pal();kidPose();
#if S>=4
  colPose();
#endif
#if S==5
  // pegar la criatura a la superficie viva del coloso
  if(sh<16){vec3 a=vec3(kp.xy+vec2(cC.x,.0),-16.);for(int i=0;i<28;i++){float d=colossus(a+vec3(0,.6,0)).x;a.z+=d;if(d<.02)break;}kp=a-vec3(0,0,.34);}
  else{vec3 q=vec3(0,3.13,-.95);q.z+=.0;q.yz*=rot(hx);kp=cH+q+vec3(.0,0,0);ro+=cH-vec3(0,39.4,0);}
#endif
#if S==6
  if(sh==18){}
#endif
#if S==3||S==4
  kp.y=ter(kp.xz)-.02;
#endif
  float al=ka;vec3 hp=km==3?vec3(0,.38,.5):jh[1]+vec3(.0,.09,.05);if(km==2)hp=vec3(-.3,.95,-.25);
#if S==5
  if(sh==16)hp=mix(hp,vec3(0,.02,.96),ss(5.,8.5,lt)); // la entrega
#endif
  hp.y+=.02*sin(T*2.3);hp.xz*=rot(-al);eP=kp+hp;
#if S==0
  eI=0.;
#endif
#if S==6
  if(sh==17){eP=cH+vec3(0,3.6,.0);}
#endif
  float di=fract(52.9829189*fract(dot(px,vec2(.06711056,.00583715)))+.61803399*mod(U.z,64.));
  // --- marcha ---
  float far=S==0?1500.:S==1?520.:S==3?900.:S==2?130.:S==6||S==5?170.:420.,t=.05+di*.02,d=1.;vec2 h=vec2(0);
  int i=0;for(;i<(S==7||S==4?105:150);i++){h=map(ro+rd*t);if(abs(h.x)<(S==3||S==4||S==7?.0016:.0009)*t+.0002||t>far)break;t+=h.x*.92;}
  bool hit=t<far;vec3 c,p=ro+rd*t;float dep=min(t,far);
  float gl=0.;
  if(sh==17){tear=mix(42.,-6.,ss(2.,9.,lt));gl=ss(1.,2.5,lt);}
  if(sh>17){tear=-9.;gl=sh==18?.55+.15*sin(T*1.6):.16+.12*sin(T*1.57);}
  if(sh==16){gl=ss(8.,12.,lt);tear=42.;}
  vec3 WG=vec3(1.5,.82,.3); // luz calida
  vec3 bg=sky(rd);
  if(hit){
    float m=h.y;h=map(p);m=h.y;vec3 q=Q;vec3 n=nor(p,max(.0012*t,.003));float bu=0.,sp=.0,fz=0.,em=0.,ak=S==0?14.:m>9.&&m<16.?.25:m==5?1.2:2.5;
    vec3 al=vec3(.5),E=vec3(0);
    if(m==4.){al=stone(S==5||S==6?q:p,n,bu);
#if S==2
      if(n.y>.8&&p.y<.3){vec2 g=abs(fract(p.xz/2.5)-.5);al*=.75+.25*ss(.5,.47,max(g.x,g.y));sp=.5*ss(.45,.7,fbm(p*.4));}
      al*=.85;if(p.z>58.&&abs(p.x)<8.&&p.y<16.)al*=mix(.42,1.25,ss(60.05,59.62,p.z));
#endif
    }
    if(m==6.){al=mix(vec3(.3,.28,.25),vec3(.5,.46,.38),fbm(p*vec3(.05,.3,.05)));al=mix(al,vec3(.27,.29,.15),ss(.6,.85,n.y));}
    if(m==5.){
      float g=n2(p.xz*5.5),k=fbm2(p.xz*.05);
#if S==3
      al=mix(vec3(.3,.23,.12),vec3(.5,.39,.23),g);al=mix(al,vec3(.25,.26,.11),k*.8);al*=.45+.9*ss(-.02,.4,p.y-ter(p.xz));
      al=mix(al,vec3(.34,.33,.28),ss(.8,.6,n.y)*ss(120.,260.,t));fz=.45;
      if(t<80.)n=normalize(mix(n,vec3(0,1,0),.55));
#elif S==7
      al=mix(vec3(.13,.17,.06),vec3(.25,.27,.11),g)*(.5+.9*ss(-.02,.4,p.y-ter(p.xz)));
      float fl=ss(.8,.9,n2(p.xz*7.+3.))*ss(.45,.6,n2(p.xz*.35));al=mix(al,vec3(.95,.92,.82),fl*ss(90.,20.,t));fz=.4;
      al=mix(al,vec3(.36,.37,.33),ss(.8,.6,n.y)*ss(120.,260.,t));
      if(t<90.)n=normalize(mix(n,vec3(0,1,0),.5));
#else
      al=mix(vec3(.23,.21,.15),vec3(.3,.31,.17),k*1.3)*(.6+.6*fbm(p*2.));al=mix(al,vec3(.3,.29,.27),ss(.85,.65,n.y));sp=storm*.35;
#endif
    }
    if(m==1.){float k=n3(vec3(q.x*6.,q.y*.9,q.z*6.)),e=n3(vec3(q.x*21.,q.y*2.,q.z*21.));
      al=mix(vec3(.1,.08,.06),vec3(.36,.29,.2),k*.75+e*.35-.08);fz=.5;
      n=normalize(n+.5*(vec3(n3(q*vec3(13,1.3,13)),.3,n3(q*vec3(13,1.3,13)+31.))-.5));
      if(cm==4.)al=mix(al,vec3(.17,.2,.08)*(.5+.8*e),ss(.4,.7,fbm(q*.3)+n.y*.25));}
    if(m==2.||m==7.){float k=fbm(q*.8),e=n3(q*6.);al=mix(vec3(.34,.33,.29),vec3(.58,.55,.46),k*1.1)*(.7+.5*e);
      al=mix(al,vec3(.22,.24,.12),ss(.45,.7,fbm(q*.45+4.)+n.y*.12)*.8);if(m==7.)al*=vec3(.8,.74,.66)*(.7+.3*sin(length(q)*9.));
      float r=m==2.?runes(q,n):0.;al*=1.-.55*r;
      if(cm==4.)al=mix(al,vec3(.19,.23,.09)*(.5+.8*e),ss(.5,.75,fbm(q*.4)+n.y*.25));
      E+=WG*r*gl*ss(tear-1.,tear+3.,p.y)*(2.2+6.*exp(-abs(p.y-tear)*.5)*step(-5.,tear));}
    if(m==1.&&gl>0.)E+=WG*.25*gl*ss(tear-1.,tear+4.,p.y)*exp(-abs(p.y-tear)*.3)*step(-5.,tear);
#if S>=5
    {vec3 g=headL(p-cO);float l=length(g.xz+vec2(0,.1));if(g.y>2.6&&g.y<3.2)E+=WG*mix(vec3(1),vec3(1),0.)*(gl*3.*ss(.2,.0,min(abs(l-1.25),max(l-.42,0.)))+.16*eI*exp(-l*1.2)*step(sh,17)*step(5.,lt)*step(15,sh)*step(sh,16)*ss(5.,9.,lt));
     if(sh==16)E+=vec3(.25,.5,.7)*.35*ss(.1,.0,abs(l-1.25))*step(2.6,g.y)*(1.-gl)*(1.+sin(T*2.));}
#endif
    if(m==3.){float on=sh==10?0.:sh==11?ss(2.4,3.,lt):1.;vec3 cold=vec3(.35,.8,1.25);E+=mix(cold*4.,WG*3.4,sh>17?1.:sh==17?ss(3.,5.,lt):0.)*on*(cm==4.?.05:1.);al=vec3(.05);}
    if(m>9.&&m<16.){vec3 w=kq(p),v=kh(w);float y=w.y,k=n3(w*70.);
      if(m==9.5){al=mix(vec3(.035,.02,.015),vec3(.12,.062,.038),n3(vec3(atan(v.x,v.z)*22.,length(v)*30.,1)));fz=.3;}
      if(m==10.){al=vec3(.12,.18,.2)*(.85+.3*k);al=mix(al,vec3(.5,.42,.28),ss(.012,.008,abs(y-.545))+ss(.02,.015,abs(w.x)-.004)*step(1.,y)*step(0.,w.z));
        al=mix(al,vec3(.13,.08,.05),ss(.02,.016,abs(w.x*.72+(y-1.)*.7))*step(.86,y)*step(abs(w.x),.13));fz=.2;} // tahali
      if(m==11.){al=vec3(.7,.47,.34);fz=.25;
        if(v.z>.03&&length(v)<.13){vec2 e=vec2(abs(v.x)-.031,v.y-.01);float bl=step(.04,fract(T*.31));if(km==3||km==4)bl=0.;
          al*=1.-.9*ss(.0125,.009,length(e*vec2(1,mix(4.,1.5,bl))));al*=1.-.75*ss(.005,.002,abs(e.y-.021+e.x*.12))*ss(.02,.014,abs(e.x));
          al*=1.-.4*ss(.004,.001,abs(v.y+.04))*ss(.017,.01,abs(v.x));}}
      if(m==12.)al=vec3(.16,.1,.06)*(.7+.6*k);
      if(m==15.){float h=1.15-y;al=vec3(.5,.13,.07)*(.9+.2*k);float b=ss(.012,.008,abs(h-.7))+ss(.008,.004,abs(h-.61))+ss(.02,.014,abs(h-.655)+abs(fract(w.x*14.)-.5)*.05);al=mix(al,vec3(.78,.62,.38),sat(b));fz=.35;}
    }
    if(m==13.)al=vec3(.2,.16,.12);
    if(m==14.){al=vec3(.82,.78,.68);fz=.4;}
    if(m==16.){al=mix(vec3(.85,.62,.62),vec3(1.,.9,.88),n3(p*3.));fz=.7;}
    if(m==17.)al=vec3(.2,.15,.11);
    // relieve fino
    if(m<8.&&m!=5.&&m!=3.&&m!=1.){vec3 w=(S>=4?q:p);float fr=S==0?1.2:7.;w*=fr;float b=n3(w);n=normalize(n+(.22)*(vec3(n3(w+vec3(.3,0,0)),n3(w+vec3(0,.3,0)),n3(w+vec3(0,0,.3)))-b)*-2.2);}
    float o=ao(p,n,ak),sd=0.,nl=dot(n,L);
    float w=max(nl,0.)*(1.-fz)+fz*sat(nl*.5+.5);
#if S==2
    // sol recortado por las ventanas
    if(nl>0.){vec3 a=p+L*((16.2-p.x)/L.x);float z=mod(a.z,10.)-5.;sd=ss(.12,-.12,max(win(vec3(z,a.y-10.,0),vec3(1.45,4.5,1)),0.*z));if(sd>0.)sd*=shadow(p+n*.03,L,16.);}
#else
    if(w>0.)sd=shadow(p+n*.004*t+L*.02,L,S==0?160.:S==1?60.:S==3?26.:30.);
#endif
    if(m==1.||m==16.||m==5.)sd=mix(sd,1.,.12);
    vec3 li=LC*w*sd;
    li+=(mix(GC,SC,n.y*.5+.5)*1.5+LC*.04*max(0.,dot(n,normalize(vec3(-L.x,.2,-L.z)))))*o;
    li+=SC*flash()*7.*o*max(0.,.4+.6*n.y+.3*n.x);
    c=al*li;
    vec3 r=reflect(rd,n);
    float fr=pow(1.-max(dot(n,-rd),0.),4.);
    c+=(fr*.32+sp*.3)*mix(FC,sky(vec3(r.x,abs(r.y),r.z))*.6,sp>0.?1.:.3)*o*(S==2?.35:1.);
    if(fz>.0)c+=al*LC*.5*pow(max(dot(rd,L),0.),4.)*sd*fz*2.; // transluz
#if S==2
    // rebote de los charcos de luz
    c+=al*vec3(1.,.85,.6)*.12*o*ss(14.,0.,p.y);
#endif
    if(eI>0.){vec3 v=eP-p;float d2=dot(v,v);float a=max(dot(n,normalize(v)),0.)*.8+.2;c+=al*WG*eI*a/(d2*1.6+.5)*(S==2?1.5:.75)*(.4+.6*o)*(m>9.&&m<16.?.3:1.);
#if S==2
      if(sh==7)c+=al*WG*eI*(.25+.75*max(0.,dot(n,normalize(v))))*3.2/(d2*.35+6.);
#endif
    }
    if(gl>0.&&sh<18)c+=al*WG*gl*4./(1.+.05*dot(p-eP,p-eP));
    c+=E;
    // niebla
    vec3 fc=mix(FC,FC+LC*.1,pow(max(dot(rd,L),0.),6.)*(1.-.7*storm));
    float fd=S==0?.0011:S==1?.0032:S==2?.006:S==3?.003:S==4?(sh>11?.0095:.0055):S==5?.012:S==6?(sh==17?.0045:.006):.0042;
    float fo=1.-exp(-pow(t*fd,1.35));
    c=mix(c,fc,fo);
  }else c=bg;
  // --- nubes / polvo volumetrico ---
#if S==0||S==1||S==6||S==5
  {
    float top=S<2?-34.:S==6?9.:12.,bot=top-(S<2?46.:14.),sc=S<2?.016:.055;
    if(sh==18)top=17.,bot=3.;
    float a=(top-ro.y)/rd.y,b=(bot-ro.y)/rd.y;if(a>b){float x=a;a=b;b=x;}a=max(a,0.);b=min(b,S==0?3500.:S==1?1500.:400.);b=min(b,hit?t:1e4);
    float tr=1.;vec3 ac=vec3(0);
    if(b>a&&(rd.y<0.||ro.y<top)){float st=(b-a)/36.,x=a+st*di;st=max(st,.5);
      float ph=.35+1.5*pow(max(dot(rd,L),0.),5.);
      for(int i=0;i<36&&x<b&&tr>.02;i++,x+=st){vec3 q=ro+rd*x;float e=(q.y-bot)/(top-bot);
        vec3 w=q*sc+vec3(T*.02,0,T*.03);float n=fbm(w)+.18*n3(w*.35);
        float de=sat((n-.30-.42*e*e)*4.)*ss(1.,.8,e);
        if(de>.01){float l=sat(.62+(n-fbm(w+L*.5))*3.4)*(.35+.65*e);
          vec3 cc=SC*1.05+LC*l*ph*.32;cc=mix(cc,mix(FC,bg,.7),1.-exp(-x*(S<2?.0016:.007)));
          if(gl>0.)cc+=WG*gl*.3*exp(-length(q-vec3(0,12,0))*.06);
          float k=1.-exp(-de*st*(S<2?.12:.3));ac+=tr*k*cc;tr*=1.-k;}}
      c=c*tr+ac;if(tr<.4)dep=min(dep,x);}
  }
#endif
#if S==2
  { // haces de luz con motas de polvo
    float st=min(t,60.)/36.,x=st*di;vec3 a=vec3(0);float ph=.35+1.2*pow(max(dot(rd,L),0.),3.);
    for(int i=0;i<36;i++,x+=st){vec3 q=ro+rd*x;if(q.x>15.9)break;vec3 w=q+L*((16.2-q.x)/L.x);float z=mod(w.z,10.)-5.;
      float v=ss(.25,-.25,win(vec3(z,w.y-10.,0),vec3(1.45,4.5,1)));
      a+=v*(.55+.9*n3(q*.5+vec3(T*.1,-T*.06,T*.05)));}
    c+=a*st*LC*.011*ph;
    for(int i=1;i<5;i++){vec3 q=ro+rd*(i*2.2);vec3 g=q*2.2+vec3(T*.12,-T*.1,0);vec3 f=fract(g)-.5;float id=h2(floor(g.xy)+floor(g.z)*17.);
      vec3 w=q+L*((16.2-q.x)/L.x);float z=mod(w.z,10.)-5.;if(i*2.2<t)c+=LC*.06*step(.86,id)*ss(.05,.0,length(f+vec3(id-.9)*2.))*(.1+ss(.2,-.2,win(vec3(z,w.y-10.,0),vec3(1.45,4.5,1))));}
  }
#endif
#if S==4||S==3||S==7
  { // bruma baja y polvo del despertar
    float am=S==4?(sh==10?ss(1.,5.,lt)*.55*(1.-.5*ss(9.,14.,lt))+.08:sh==11?.2:.18+.6*qk*ss(0.,.35,fract(lt*.5))):S==3?.12:.1;
    float mx=min(t,130.),st=mx/14.,x=st*di,tr=1.;vec3 ac=vec3(0);
    for(int i=0;i<14;i++,x+=st){vec3 q=ro+rd*x;float g=exp(-max(q.y,0.)*(S==4&&sh==10?.1:.22));
      float n=fbm(q*.09+vec3(T*.12,-T*(sh==10?.14:.03),T*.05));float de=sat(n*2.2-.75)*g*am*.075;if(S==4)de*=ss(75.,20.,length(q.xz))+.2;
      float k=1.-exp(-de*st);vec3 cc=SC*.8+FC*.35+LC*(.06+.22*pow(max(dot(rd,L),0.),4.));ac+=tr*k*cc;tr*=1.-k;}
    c=c*tr+ac;
  }
#endif
  // brasa
  if(eI>0.){float g=glow(ro,rd,eP,t);c+=WG*eI*g*(S==2?.022:S==6?.12:.016);
    vec3 v=eP-ro;float b=dot(v,rd);if(b<t+.1&&sh!=17){float d2=dot(v,v)-b*b;c+=vec3(1.6,1.15,.6)*ss(.0022,.0006,d2)*6.*min(eI,1.5);}}
#if S==3
  if(sh==9){ // haz de la brasa hacia el durmiente
    vec3 a=eP,b=normalize(vec3(34,17,205)-a);float k=ss(3.,5.5,lt);
    vec3 w=a-ro;float bd=dot(rd,b),x=dot(w,rd),y=dot(w,b),dn=1.-bd*bd+1e-4;float s=max((bd*x-y)/dn,0.);float tt=max(dot(a+b*s-ro,rd),0.);
    float ds=length(ro+rd*tt-a-b*s),wd=.02+s*.008;if(tt<t+4.)c+=WG*k*(2.6*exp(-ds*ds/(wd*wd))+.4*exp(-ds/wd*.35))*exp(-s*.006)*(1.+.2*sin(s*2.-T*9.))*step(s,190.*k);}
#endif
#if S==6
  if(sh==17){ // onda expansiva de luz
    float k=ss(1.5,2.,lt),a=max(lt-2.,0.);float pl=(cH.y+2.-ro.y)/rd.y;vec3 q=ro+rd*pl;float r=length(q.xz-cH.xz);
    if(pl>0.&&pl<t)c+=WG*k*exp(-a*.7)*1.6*exp(-pow((r-a*26.)/(1.5+a*2.),2.));
    vec3 v=normalize(eP-ro);float co=dot(rd,v);c+=WG*k*(exp(-a*.45)+.12)*(pow(max(co,0.),900.)*3.+.5*pow(max(co,0.),60.));
    vec2 z=(rd.xy-v.xy);c+=WG*k*.8*exp(-a*.3)*exp(-abs(z.x)*60.)*ss(-.05,.4,z.y);}
#endif
  // aves
  if(sh<3||sh==8||sh==10||sh>16){
    for(int i=0;i<14;i++){float f=float(i),a=T*(.1+.02*h1(f))+f*.4,rr=sh<3?46.:26.;vec3 b=vec3(sin(a)*rr*(1.+h1(f)*.6),h1(f+9.)*12.,cos(a)*rr);
      b+=sh==0?vec3(-190,-4,-500):sh==1?vec3(75,14,-250):sh==2?vec3(20,8,kp.z+40.):sh==8?vec3(20,16,kp.z+60.):sh==10?vec3(0,14.+lt*2.,0):sh==17?vec3(0,24,-10):sh==18?vec3(-60,38,0):vec3(0,26,0);
      vec3 v=(b-ro)*M;if(v.z<1.||v.z>t)continue;vec2 q=(vec2(dot(rd,M[0]),dot(rd,M[1]))/dot(rd,M[2])-v.xy/v.z)*v.z;
      float fl=sin(T*(6.+2.*h1(f))+f*2.),x=abs(q.x);float y=q.y-x*(.35*fl+.12)+x*x*.25;float s=S==0?1.5:.75;
      c=mix(c,FC*.25,.75*ss(.12*s,.05*s,abs(y)+.0*x)*ss(s,s*.8,x)*sat(1.3-v.z*.002));}}
  // lluvia
  if(storm>.3&&sh<16){for(int i=0;i<3;i++){vec2 q=uv*(5.+4.*i);q.x+=q.y*(.18+.03*i);q.y=q.y*.22+T*(3.4+i*.6);q.x*=5.;vec2 id=floor(q);q=fract(q)-.5;
      float r=h2(id+i*31.);c+=storm*(FC*.5+.1)*.32*step(.72,r)*ss(.09,.0,abs(q.x+r-.85))*ss(.5,.1,abs(q.y));}}
  c+=flash()*vec3(.5,.6,.7)*.25*(hit?.3:1.);
  if(!(dot(c,c)<1e9))c=vec3(0);
  O=vec4(clamp(c,0.,60.),dep);
}
