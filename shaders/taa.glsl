// ===== acumulacion temporal con reproyeccion =====
layout(binding=1) uniform sampler2D tC;
layout(binding=2) uniform sampler2D tH;
out vec4 O;
vec3 tm(vec3 c){return c/(1.+max(c.x,max(c.y,c.z)));}
vec3 itm(vec3 c){return c/max(1.-max(c.x,max(c.y,c.z)),1e-3);}
void main(){
  ivec2 p=ivec2(gl_FragCoord.xy);vec4 c=texelFetch(tC,p,0);
  vec3 cc=tm(c.xyz),m=vec3(0),s=vec3(0);float z=1e5;
  for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){vec4 q=texelFetch(tC,clamp(p+ivec2(x,y),ivec2(0),ivec2(R)-1),0);q.xyz=tm(q.xyz);m+=q.xyz;s+=q.xyz*q.xyz;z=min(z,q.w);}
  m/=9.;s=sqrt(max(s/9.-m*m,0.));
  vec3 a,b;mat3 M,N;float f,g;
  cam(U.x,a,M,f);int k=sh;
  vec2 uv=(2.*gl_FragCoord.xy-R)/R.y;
  vec3 w=a+normalize(M*vec3(uv,f*2.4))*z;
  cam(U.x-U.y,b,N,g);
  vec3 v=(w-b)*N;vec2 q=v.xy/v.z*g*2.4;q=(q*R.y+R)*.5;
  float al=.09;
  if(k!=sh||U.z<1.||v.z<0.||q.x<0.||q.y<0.||q.x>R.x||q.y>R.y)al=1.;
  vec3 h=tm(max(textureLod(tH,q/R,0.).xyz,0.));if(!(h.x+h.y+h.z<9.))h=cc;
  h=clamp(h,m-s*1.35,m+s*1.35);
  O=vec4(itm(mix(h,cc,al)),c.w);
}
