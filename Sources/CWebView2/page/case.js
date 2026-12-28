// The Pokédex case, painted by a fragment shader one art dot (2 css px) at a time: lit plastic, a glass
// lens, status lamps and keys that press in. The page's text and lists sit on top as normal HTML.
const Case=(()=>{
const FS=`#version 300 es
precision highp float;
uniform vec2 R;uniform vec3 cD,cB,cL,kD,kB,kL,oD,oB,oL,zB;uniform float sel,hov,lamp,glint,lid,press;uniform vec2 K[5];out vec4 o;
const float B[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
float by;
vec3 ramp(vec3 d,vec3 b,vec3 l,float v){v=clamp(floor(clamp(v,0.,1.)*8.+.15+by*.7)/8.,0.,1.);return v<.5?mix(d,b,v*2.):mix(b,l,v*2.-1.);}
bool cut(float a,float b){return a<0.||b<0.||(a<1.&&b<4.)||(a<2.&&b<2.)||(a<4.&&b<1.);}
float topY(float x){x-=lid;return x<0.?0.:x<2.?2.:x<4.?4.:x<6.?6.:8.;}
bool ins(vec2 q){float r=R.x-1.-q.x,b=R.y-1.-q.y,t=q.y-topY(q.x);
 return !(t<0.||cut(q.x,q.y)||cut(r,t)||cut(q.x,b)||cut(r,b));}
// distance to a box's edge, positive inside, with one-dot corners
float box(vec2 q,vec2 a,vec2 b){vec2 m=min(q-a,b-q);return (m.x<1.&&m.y<1.)?-1.:min(m.x,m.y);}
float edge(vec2 q,vec2 a,vec2 b){vec2 lo=q-a,hi=b-q;float m=min(min(lo.x,lo.y),min(hi.x,hi.y));return (lo.y==m||lo.x==m)?1.:-1.;}
void main(){
 vec2 q=floor(vec2(gl_FragCoord.x,R.y-gl_FragCoord.y));
 by=(B[int(mod(q.x,4.))+4*int(mod(q.y,4.))]+.5)/16.;
 if(!ins(q)){o=vec4(cD*.4,1);return;}
 vec3 ink=cD*.42;
 // --- body: rim, then a softly domed face
 float d=9.;vec2 n=vec2(0);
 for(int i=-4;i<=4;i++)for(int j=-4;j<=4;j++){vec2 v=vec2(i,j);if(!ins(q+v)){d=min(d,max(abs(v.x),abs(v.y)));n+=v/dot(v,v);}}
 float face=.56-.17*q.y/R.y-.07*q.x/R.x;
 float sh=q.x*.55+q.y;                                   // broad diagonal sheen
 face+=.16*exp(-pow((sh-62.)/15.,2.))+.08*exp(-pow((sh-92.)/5.,2.));
 float rim=d<9.?dot(normalize(n+1e-5),normalize(vec2(-.55,-1.))):0.;
 if(d<4.5)face+=rim*(d<2.5?.5:d<3.5?.27:.11);
 // --- lid seam: a moulded groove that climbs to the right, like the hinge line
 float gx=q.x-lid+36.,gy=gx<0.?31.:gx<9.?31.-gx:22.;
 if(d>1.5){float g=q.y-gy;if(q.y<gy)face+=.05;if(g==0.)face=.06;else if(g==1.)face+=.24;else if(g==-1.)face-=.12;}
 // speaker slots
 if(q.x>=R.x-42.&&q.x<R.x-12.&&q.y>=25.&&q.y<32.){float g=mod(q.y-25.,3.);float e=(q.x<R.x-41.||q.x>R.x-14.)?.5:0.;face=g<1.?.04+e*.4:g<2.?face+.16:face;}
 vec3 c=d<1.5?ink:ramp(cD,cB,cL,face);
 // --- lens
 vec2 p=q-vec2(19.5,16.5);float r=length(p);
 float sd=length(p-vec2(1.5,2.5));if(d>1.5&&sd<13.5&&r>=12.)c=mix(c,cD*.6,.55);
 if(r<12.4){
  if(r>=11.4)c=ink;
  else if(r>=8.6)c=ramp(vec3(.42,.44,.5),vec3(.8,.82,.84),vec3(1),.6-dot(p,vec2(.5,.8))*.052);
  else if(r>=7.6)c=vec3(.05,.1,.2);
  else{vec3 N=vec3(p/8.2,0.);N.z=sqrt(max(0.,1.-dot(N.xy,N.xy)));
   float l=dot(N,normalize(vec3(-.5,-.7,.6)));
   float v=.36+.42*l+.4*pow(max(0.,dot(N.xy,normalize(vec2(.6,.8)))),3.);
   c=ramp(vec3(.03,.16,.42),vec3(.13,.52,.86),vec3(.62,.9,1.),v);
   vec2 h=p-vec2(-3.,-3.5);if(length(h*vec2(.75,1.))<2.1)c=vec3(.93,.99,1.);
   if(length(p-vec2(3.5,4.))<1.)c=vec3(.66,.93,1.);
   float s=p.x+p.y-glint;if(abs(s)<1.6)c=mix(c,vec3(1),.75);}
 }
 // --- lamps
 for(int i=0;i<3;i++){vec3 k=i==0?vec3(1.,.27,.2):i==1?vec3(1.,.76,.2):vec3(.3,.9,.42);
  vec2 e=q-vec2(42.+float(i)*12.,12.);float a=length(e);bool on=float(i)==lamp;
  if(on&&a>=4.6&&a<10.&&d>1.5){float g=(10.-a)/5.4;if(g*g>by*.95)c=mix(c,k,.5);}
  if(a<4.6){if(a>=3.6)c=ink;else{float v=.5-dot(e,vec2(.5,.8))*.13;
   c=on?ramp(k*.75,k,mix(k,vec3(1),.75),v+.2):ramp(k*.16,k*.34,k*.6,v);
   if(e.x<0.&&e.y<0.&&a<2.4)c=on?vec3(1):mix(c,vec3(1),.35);}}}
 // --- screen surround
 vec2 a=vec2(6.,34.),b=vec2(R.x-7.,R.y-34.);
 float z=box(q,a-1.,b+1.);
 if(z<0.&&box(q,a-2.,b+3.)>=0.&&q.y>b.y)c=mix(c,cD*.5,.5);
 if(z>=0.){
  if(z<1.)c=ink;
  else{float s=edge(q,a-1.,b+1.);
   float v=.52-.1*q.y/R.y;if(z<2.)v+=s*.42;else if(z>=3.)v-=s*.4;
   c=ramp(zB*.5,zB,vec3(1),v);
   if(z>=4.)c=vec3(.02);}
 }
 // --- keys
 for(int i=0;i<5;i++){float x0=K[i].x,x1=K[i].y;if(x1<=0.)continue;
  bool on=float(i)==sel;float dn=on?2.*press:0.;vec2 ka=vec2(x0,R.y-26.),kb=vec2(x1,R.y-6.);
  float w=box(q,ka-1.,kb+1.);if(w<0.)continue;
  if(w<1.){c=ink;continue;}
  float fy=q.y-ka.y-dn;                               // 0 at the top of the cap
  vec3 kd=on?oD:kD,kb2=on?oB:kB,kl=on?oL:kL;
  if(fy<0.){c=ink*.7;continue;}                        // well above a pressed key
  float cap=17.;                                       // cap face, then its front side
  if(fy>=cap){c=fy<cap+1.?kd*.5:ramp(kd*.45,kd*.8,kb2,.5-(fy-cap)*.12);continue;}
  float v=.56-.016*fy+(hov==float(i)&&!on?.16:0.);
  float e=min(min(q.x-x0,x1-q.x),min(fy,cap-1.-fy));
  if(e<1.)v+=(fy<1.||q.x==x0)?.4:-.22;else if(e<2.&&fy<2.)v+=.14;
  c=ramp(kd,kb2,kl,v);}
 o=vec4(c,1);}`;
const VS=`#version 300 es
void main(){vec2 p=vec2(gl_VertexID&1,gl_VertexID>>1)*4.-1.;gl_Position=vec4(p,0,1);}`;
const rgb=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16)/255);
const LOOK={red:{cD:'#6d0f18',cB:'#c12a30',cL:'#ff8a7c',kD:'#4e0a12',kB:'#8e1b24',kL:'#d9565a',oD:'#1f5f9c',oB:'#5fb0f0',oL:'#d3f0ff',zB:'#dcd9cc'},
 black:{cD:'#0e0f14',cB:'#33363f',cL:'#8d93a3',kD:'#08090c',kB:'#1f2128',kL:'#5a5f6d',oD:'#6d0f18',oB:'#cc3338',oL:'#ff9a8c',zB:'#b4b8c2'}};
// In dots: where the raised lid ends, and each key's first and last column.
const POPUP={lid:134,keys:[6,47,51,93,97,139,143,185,189,231]},NOTICE={lid:100,keys:[6,116,120,183,0,0,0,0,0,0]},LAY=location.hash==='#notice'?NOTICE:POPUP;
let cv,g,U,st={sel:0,hov:-1,lamp:-1,look:'red',glint:99,press:1},raf;
function init(){cv=document.getElementById('case');g=cv.getContext('webgl2',{alpha:false,antialias:false,preserveDrawingBuffer:true});if(!g)return false;
 const p=g.createProgram();for(const[t,s]of[[g.VERTEX_SHADER,VS],[g.FRAGMENT_SHADER,FS]]){const h=g.createShader(t);g.shaderSource(h,s);g.compileShader(h);
  if(!g.getShaderParameter(h,g.COMPILE_STATUS)){console.error(g.getShaderInfoLog(h));return false}g.attachShader(p,h)}
 g.linkProgram(p);if(!g.getProgramParameter(p,g.LINK_STATUS))return false;g.useProgram(p);U=n=>g.getUniformLocation(p,n);return true}
function draw(){if(!g||g.isContextLost())return;const w=Math.ceil(innerWidth/2),h=Math.ceil(innerHeight/2);
 if(cv.width!==w||cv.height!==h){cv.width=w;cv.height=h;cv.style.width=w*2+'px';cv.style.height=h*2+'px'}
 g.viewport(0,0,w,h);g.uniform2f(U('R'),w,h);for(const[k,v]of Object.entries(LOOK[st.look]))g.uniform3fv(U(k),rgb(v));
 g.uniform1f(U('lid'),LAY.lid);g.uniform2fv(U('K'),LAY.keys);
 for(const k of['sel','hov','lamp','glint','press'])g.uniform1f(U(k),st[k]);g.drawArrays(g.TRIANGLES,0,3)}
let ok;
return{set(o){if(ok===undefined){ok=init();if(ok){cv.addEventListener('webglcontextlost',e=>e.preventDefault());cv.addEventListener('webglcontextrestored',()=>{ok=init();draw()})}}
  if(!ok)return false;let ch=false;for(const k in o)if(st[k]!==o[k]){st[k]=o[k];ch=true}
  if(ch||cv.width!==Math.ceil(innerWidth/2)||cv.height!==Math.ceil(innerHeight/2))draw();return true},
 // one glint across the lens when the popup opens
 shine(){if(!ok||matchMedia('(prefers-reduced-motion:reduce)').matches)return;cancelAnimationFrame(raf);const t0=performance.now();
  const f=t=>{const k=(t-t0-150)/520;st.glint=k<0?99:k>1?99:-14+28*k;draw();if(k<=1)raf=requestAnimationFrame(f)};raf=requestAnimationFrame(f)}}
})();
