// ===== acabado: bloom, rayos, profundidad de campo, color, titulo =====
layout(binding=1) uniform sampler2D tH;
layout(location=2) uniform vec4 V;   // rect de salida x y w h
out vec4 O;
float sg(vec2 p,vec2 a,vec2 b){p-=a;b-=a;return length(p-b*clamp(dot(p,b)/dot(b,b),0.,1.));}
float arc(vec2 p,vec2 c,float r,float a,float b){p-=c;float t=atan(p.y,p.x);if(t<a)t+=6.28318;return t<b?abs(length(p)-r):min(length(p-r*vec2(cos(a),sin(a))),length(p-r*vec2(cos(b),sin(b))));}
float title(vec2 p){ // VESTIGIA, trazos tipo cincel
  float d=9.;p.x+=3.72;
  #define G(x0) vec2 q=p-vec2(x0,0)
  {G(0.);d=min(d,min(sg(q,vec2(0,1),vec2(.36,0)),sg(q,vec2(.72,1),vec2(.36,0))));}
  {G(1.15);d=min(d,min(min(sg(q,vec2(0),vec2(0,1)),sg(q,vec2(0),vec2(.5,0))),min(sg(q,vec2(0,1),vec2(.5,1)),sg(q,vec2(0,.52),vec2(.38,.52)))));}
  {G(2.05);d=min(d,min(arc(q,vec2(.27,.74),.25,.5,4.71),arc(q,vec2(.27,.25),.25,3.6,7.85)));}
  {G(2.9);d=min(d,min(sg(q,vec2(0,1),vec2(.7,1)),sg(q,vec2(.35,1),vec2(.35,0))));}
  {G(4.);d=min(d,sg(q,vec2(0),vec2(0,1)));}
  {G(4.4);d=min(d,min(arc(q,vec2(.45,.5),.49,.75,5.7),min(sg(q,vec2(.86,.45),vec2(.86,.2)),sg(q,vec2(.6,.45),vec2(.86,.45)))));}
  {G(5.7);d=min(d,sg(q,vec2(0),vec2(0,1)));}
  {G(6.1);d=min(d,min(sg(q,vec2(0,0),vec2(.37,1)),min(sg(q,vec2(.74,0),vec2(.37,1)),sg(q,vec2(.15,.36),vec2(.59,.36)))));}
  return d;
}
vec3 B(vec2 u,float l){vec2 z=exp2(l)/R;float d=.75;return (textureLod(tH,u+z*vec2(d,d*.4),l).xyz+textureLod(tH,u+z*vec2(-d,-d*.4),l).xyz+textureLod(tH,u+z*vec2(-d*.4,d),l).xyz+textureLod(tH,u+z*vec2(d*.4,-d),l).xyz)*.25;}
void main(){
  vec2 u=(gl_FragCoord.xy-V.xy)/V.zw;
  if(any(lessThan(u,vec2(0)))||any(greaterThan(u,vec2(1)))){O=vec4(0,0,0,1);return;}
  float t=U.x;vec3 ro;mat3 M;float fv;cam(t,ro,M,fv);
  vec2 q=(2.*u-1.)*vec2(R.x/R.y,1);
  float jd=h2(gl_FragCoord.xy+fract(t)*91.);
  vec4 c0=textureLod(tH,u,0.);vec3 c=c0.xyz;
  // nitidez al reescalar
  vec2 e=1./R;vec3 bl=(textureLod(tH,u+vec2(e.x,0),0.).xyz+textureLod(tH,u-vec2(e.x,0),0.).xyz+textureLod(tH,u+vec2(0,e.y),0.).xyz+textureLod(tH,u-vec2(0,e.y),0.).xyz)*.25;
  c=max(c+(c-bl)*.35,min(c,bl)*.6);
  // desenfoque: foco en la criatura en los planos cortos
  float ap=sh==4?1.:sh==16?.8:sh==14?.6:sh==9?.45:sh==19?.45*ss(17.,6.,lt):sh==3?.4:0.;
  if(ap>0.){float fo=length(kp+vec3(0,.8,0)-ro);if(sh==14)fo=8.;if(sh==16)fo=4.6;float co=ap*.013*sat(abs(1./fo-1./c0.w)*fo*1.2-.12);
    if(co>.0004){vec3 a=c;float w=1.;for(int i=0;i<18;i++){float r=sqrt((i+.5)/18.),an=i*2.39996+jd*6.28;vec2 o=vec2(cos(an)*R.y/R.x,sin(an))*r*co;vec4 s=textureLod(tH,u+o,1.);
      float k=s.w>fo*1.15||c0.w<fo?1.:.06;k*=1.+min(dot(s.xyz,vec3(.3)),3.);a+=s.xyz*k;w+=k;}c=a/w;}}
  // rayos crepusculares
  vec3 v=L*M;if(v.z>.05){vec2 s=v.xy/v.z*fv*2.4*vec2(R.y/R.x,1)*.5+.5;vec2 d=(s-u)/13.;vec2 p=u+d*jd;vec3 a=vec3(0);float w=1.;
    for(int i=0;i<13;i++){vec4 z=textureLod(tH,p,3.);a+=min(max(z.xyz-.75,0.),2.5)*w*step(140.,z.w)*step(abs(p.x-.5),.5)*step(abs(p.y-.5),.5);w*=.92;p+=d;}
    c+=a/13.*.8*ss(1.9,.2,length(s-u))*(sh>4&&sh<8?0.:1.);}
  // bloom amplio, marca de la casa
  vec3 b=B(u,2.)*.2+B(u,3.)*.22+B(u,4.)*.24+B(u,5.)*.2+B(u,6.)*.16;
  c=mix(c,b,.13)+max(b-.7,0.)*.3;
  c*=1.-.28*pow(length(q*vec2(.42,.75)),2.4);
  // titulo
  float a=ss(16.,18.5,t)*ss(26.,23.5,t);
  if(sh==1){float w=1.+.02*(t-20.);float d=title(q*6.2/w+vec2(0,.5));c*=1.-.5*a*exp(-d*.8);c+=vec3(1.,.95,.85)*a*(ss(.055,.03,d)*2.2+.05*exp(-d*5.));}
  // curva y gradacion
  float ex=1.;if(sh==11)ex=1.1;c*=ex*.92;
  c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);c=pow(sat(c),vec3(1./2.2));c=mix(c,c*c*(3.-2.*c),.35);
  float l=dot(c,vec3(.3,.59,.11));
  c=mix(vec3(l),c,.84);c=mix(c*vec3(.95,1.,1.02),c*vec3(1.03,1.,.93),l);c=c*.965+vec3(.018,.02,.02);
  // fundidos: entrada, cortes a negro y a blanco
  float f=ss(0.,5.,t)*ss(255.5,250.,t);
  f*=1.-ss(57.2,58.,t)*step(t,58.);f*=t<58.?1.:ss(58.,59.6,t);
  f*=1.-ss(113.,114.,t)*step(t,114.);f*=t<114.?1.:ss(114.,116.,t);
  f*=1.-.96*ss(180.8,182.,t)*step(t,182.);f*=t<182.?1.:ss(182.,183.5,t);
  float wh=ss(219.5,222.,t)*ss(227.,222.,t)+ss(193.,194.,t)*ss(196.2,194.,t);
  c=mix(c,vec3(1.,.97,.9),sat(wh));c*=f;
  c+=(h2(gl_FragCoord.xy*1.7+fract(t*7.)*300.)-.5)*.035*(f*.8+.05);
  O=vec4(c,1);
}
