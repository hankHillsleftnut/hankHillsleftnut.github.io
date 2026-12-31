#version 300 es
#define QUICK
precision highp float;precision highp int;
// QUICK is the same shader without what only a finished picture or the project view needs: one ray a pixel, as every frame of the entrance already uses. It is ready about twice as fast on Windows,
// so the stones can arrive while the whole shader is still being translated
const int MAXP=44,MAXS=14;
uniform sampler2D uScene;
uniform vec2 uRes,uPage;uniform vec4 uView;
uniform vec3 uCam,uLight;
const int MAXG=12;
uniform highp sampler2D uPl;           // one row of planes per glass piece, n.x <= d
uniform sampler2D uPaper;uniform int uOnly;uniform float uPlain,uPaperV;uniform int uSS,uNW,uSkip;uniform float uCut,uEtOn;uniform int uMov; // samples per pixel and wavelengths per sample: fewer while a piece moves // project view: bare paper, and only one piece drawn
uniform vec4 uEp,uEq,uEr; // how the mark is cut: uEp = ramp start, ramp gain, wall slope, profile; uEq = inner shadow, dark wall, lit wall, floor shade; uEr = floor frost, floor veil, sign (1 cut in, -1 raised), unused
float edp(float b){int m=int(uEp.w+.5);
#ifndef QUICK
  if(m==1)return smoothstep(.08,.92,b);                           // cove: a rounded scoop
  if(m==2)return clamp(1.-abs(b-.5)*uEp.y,0.,1.);                  // line: a groove along the outline only
  if(m==3)return .5*clamp((b-.14)*6.,0.,1.)+.5*clamp((b-.56)*6.,0.,1.); // stepped: two terraces
#endif
  return clamp((b-uEp.x)*uEp.y,0.,1.);}                            // chamfer or V: a straight slope
uniform sampler2D uEtch;               // logo etched into each piece's top face, in the piece's resting page position
uniform sampler2D uInk;                // the name and headline, a mask printed in red ink
uniform sampler2D uGrid;uniform vec4 uGridG; // green graph: origin xy, pitch, on
uniform int uNG;uniform int uNPs[MAXG];
uniform vec3 uPiv[MAXG];uniform mat3 uRs[MAXG]; // glass local -> page space
const float uEtchK=3.6;
uniform vec3 uAbs[MAXG],uGem[MAXG];     // per piece: absorption per unit of path, and the gem's own colour (zero for plain glass)
uniform vec4 uBnd[MAXG];               // centre xy, radius, chamfer
uniform vec4 uVS[6];                   // how present each piece is (uVS[0..2]) and its shadow (uVS[3..5]), four pieces to a vec4: 0 not there yet, 1 fully there (only the intro uses the values between)
float visOf(int g){return uVS[g>>2][g&3];}float shdOf(int g){return uVS[3+(g>>2)][g&3];}
uniform float uIor,uDisp,uFrost,uTpu,uPxU,uLod0;
out vec4 outC;
int G=0,uNP=0;vec3 uPivot;mat3 uR;     // the piece being shaded
float gEL=0.,gS=0.;                     // the mark's mip level, set once a pixel, and which ray of the pixel this is
vec3 gFl;
vec4 pl(int i){return texelFetch(uPl,ivec2(i,G),0);}
void setGlass(int g){G=g;uNP=uNPs[g];uPivot=uPiv[g];uR=uRs[g];}

float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vnoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
// green riso ink: a grid of rounded squares whose strength comes from a small data texture.
// w is the width of the blur footprint in page units, so the grid filters cleanly under frost.

vec3 tex(vec2 p,float lod){
#ifndef QUICK
  if(uPlain>.5)return textureLod(uPaper,p/uPage*vec2(1.,uPaperV),lod).rgb;
#endif
  vec2 uv=clamp(p/uPage,0.,1.);
  vec3 c=textureLod(uScene,uv,lod).rgb;
  float w=exp2(lod)/uTpu,sharp=1.-clamp(w*.6,0.,1.);
  vec2 pj=p;float sp=1.;
  if(sharp>.01){
    pj+=(vec2(vnoise(p*1.4),vnoise(p*1.4+31.))-.5)*1.1*sharp;        // rough drum edges
    sp=1.-.55*smoothstep(.56,.82,vnoise(p*2.7+3.))*sharp;            // speckle where ink did not take
    sp*=1.-.25*sharp*(hash(floor(p*4.))-.5);
  }
  { // red type and the logo stamp, same press
    // two inks in one mask: red channel is the type, printed near black; green is the logo stamp, a pinkish red
    const vec3 TXT=vec3(.035,.031,.029),STP=vec3(.72,.045,.13);
    vec2 m=textureLod(uInk,pj/uPage,lod).rg;
    if(m.r>.003)c*=mix(vec3(1.),TXT,clamp(m.r*mix(1.,sp,.8),0.,1.)*.93);
    if(m.g>.003)c*=mix(vec3(1.),STP,clamp(m.g*mix(1.,sp,.8),0.,1.)*.95);
    if(sharp>.01){vec2 m2=textureLod(uInk,(pj+vec2(1.3,.9))/uPage,lod).rg;c*=mix(vec3(1.),TXT,m2.r*.12*sharp)*mix(vec3(1.),STP,m2.g*.16*sharp);}
  }
  return c;
}
// the same at the blurriest level, where the ragged edges and speckle are all off
vec3 tex7(vec2 p){
#ifndef QUICK
  if(uPlain>.5)return textureLod(uPaper,p/uPage*vec2(1.,uPaperV),7.).rgb;
#endif
  vec3 c=textureLod(uScene,clamp(p/uPage,0.,1.),7.).rgb;vec2 m=textureLod(uInk,p/uPage,7.).rg;
  if(m.r>.003)c*=mix(vec3(1.),vec3(.035,.031,.029),clamp(m.r,0.,1.)*.93);
  if(m.g>.003)c*=mix(vec3(1.),vec3(.72,.045,.13),clamp(m.g,0.,1.)*.95);
  return c;
}
// light that reaches the paper: soft shadow of the glass, a darker band under the chamfer,
// and the thin bright line the chamfer throws inward
vec3 lightAt(vec2 p,float detail){
  vec3 m=vec3(1.);
  for(int g=0;g<uNG;g++){if((uOnly!=-1&&g!=uOnly)||g==uSkip||visOf(g)<=0.)continue;
    vec4 b=uBnd[g];vec3 piv=uPiv[g];
    mat3 R=uRs[g];
    vec3 o3=(vec3(p,0.)-piv)*R,d3=uLight*R;
    float t=-o3.z/d3.z;if(t<0.||distance(p,b.xy)>b.z+piv.z*1.2+12.)continue;
    vec2 q=o3.xy+t*d3.xy;
    float sd=-1e9;int ns=(uNPs[g]-2)/3;
    for(int i=0;i<ns;i++){vec4 P=texelFetch(uPl,ivec2(2+3*i,g),0);sd=max(sd,dot(P.xy,q)-P.w);}
    float soft=.8+.2*t,ch=b.w;
    float sh=1.-smoothstep(-soft,soft,sd);
    float ra=(sd+ch*.4)/(ch*.45+soft*.7),ha=(sd+ch*1.9)/(ch*.4+soft*.5);
    float rim=exp(-ra*ra);vec3 hs=vec3(ha)+vec3(-1.,0.,1.)*uDisp*26.,hot=exp(-hs*hs); // the caustic line splits into its colours too
    vec3 gc=uGem[g];float gk=step(.01,gc.r+gc.g+gc.b);
    vec3 k=mix(vec3(1.),mix(vec3(.85,.87,.92),.5+.62*gc,gk*.8),sh);   // a gem's shadow is filled with its own colour
    k*=1.-.26*rim*mix(.5,1.,detail);
    k+=(.14+uDisp*2.2)*hot*detail*mix(vec3(1.),.6+1.6*gc,gk);
    m*=mix(vec3(1.),k,shdOf(g));
  }
  return m;
}

float rectL(vec3 d,vec3 L,vec2 sz,float soft){
  float z=dot(d,L);if(z<=.02)return 0.;
  vec3 U=normalize(cross(vec3(0,0,1),L)),V=cross(L,U);
  vec2 uv=vec2(dot(d,U),dot(d,V))/z;
  vec2 a=smoothstep(sz+soft,sz-soft,abs(uv));return a.x*a.y;
}
// a small studio: key softbox, a tall cool strip, a low warm fill, one overhead box
vec3 env(vec3 d,float r){
  float s=.04+r;
  vec3 c=mix(vec3(.34,.33,.35),vec3(.05,.055,.07),smoothstep(-.1,.8,d.z));
  for(int i=0;i<5;i++){
    vec3 k=vec3(.92,.94,1.)*10.,L=normalize(vec3(-.5,-.62,.6));vec3 z=vec3(.5,.3,1.);
    if(i==1){k=vec3(.9,.93,1.)*14.;L=normalize(vec3(.95,.12,.3));z=vec3(.09,.55,1.);}
    if(i==2){k=vec3(.96,.9,1.)*6.;L=normalize(vec3(-.25,.95,.22));z=vec3(.6,.1,1.);}
    if(i==3){k=vec3(4.4,4.6,5.4);L=normalize(vec3(.22,-.16,.96));z=vec3(.2,.2,1.5);}
    if(i==4){k=vec3(1.,.98,.94)*70.;L=normalize(vec3(-.3,-.38,.87));z=vec3(.035,.035,.5);} // one small hard lamp, for the sharp glint
    c+=k*rectL(d,L,z.xy,s*z.z);
  }
  if(d.z<0.)c=mix(c,gFl,smoothstep(0.,-.3,d.z));
  return c;
}

bool hitGlass(vec3 o,vec3 d,out float tN,out int idN){
  tN=-1e9;float tF=1e9;idN=0;bool miss=false;
  for(int i=0;i<uNP;i++){
    vec4 f=pl(i);float dn=dot(f.xyz,d),ds=f.w-dot(f.xyz,o);
    if(dn<-1e-6){float t=ds/dn;if(t>tN){tN=t;idN=i;}}
    else if(dn>1e-6){tF=min(tF,ds/dn);}
    else if(ds<0.)miss=true;
  }
  return !miss&&tN<tF&&tN>0.;
}
// follow a ray inside the glass until it leaves, bouncing on total internal reflection
vec3 exitTrace(vec3 p,vec3 d,float ior,out float len,out vec3 pe){
  len=0.;bool out1=false;
  for(int b=0;b<5&&!out1;b++){
    float tF=1e9;
    vec3 n=vec3(0.);for(int i=0;i<uNP;i++){vec4 f=pl(i);float dn=dot(f.xyz,d);
      if(dn>1e-5){float t=(f.w-dot(f.xyz,p))/dn;if(t<tF){tF=t;n=f.xyz;}}}
    tF=max(tF,0.);p+=d*tF;len+=tF;
    vec3 r=refract(d,-n,ior);
    out1=dot(r,r)>.5;if(out1)d=r;else{d=reflect(d,n);p-=n*2e-3;}
  }
  pe=p;return d;
}

vec3 tmL(vec3 c){vec3 x=max(c-.8,0.);return min(c,.8)+.2*(1.-exp(-x*5.));} // soft shoulder, still linear
vec3 tm(vec3 c){return pow(tmL(c),vec3(1./2.2));}
// one ray through the pixel at offset off. Glass and paper are tone mapped per sample, before they are averaged, so a bright
// glint next to a dark facet blends into a soft edge instead of a hard stair step
float smp(vec2 off,float s,inout vec3 acc,inout vec3 accL,inout float nh){
  vec2 fc=gl_FragCoord.xy+off;
  vec2 P=uView.xy+vec2(fc.x/uRes.x,1.-fc.y/uRes.y)*uView.zw;
  vec3 cam=vec3(uCam.x,P.y,uCam.z);   // the eye travels down the page with the row it looks at
  vec3 dw=normalize(vec3(P,0.)-cam);
  bool hit=false;
  float best=1e9;int bg=0,bid=0;
  for(int g=0;g<uNG;g++){if((uOnly!=-1&&g!=uOnly)||g==uSkip||visOf(g)<=0.)continue;
    vec4 b=uBnd[g];float tz=(uPiv[g].z-cam.z)/dw.z;
    if(distance(cam.xy+dw.xy*tz,b.xy)>b.z*1.12+uPiv[g].z+8.)continue;
    setGlass(g);float tN;int id;
    if(hitGlass((cam-uPivot)*uR,dw*uR,tN,id)&&tN<best){best=tN;bg=g;bid=id;hit=true;}
  }
  vec3 c=vec3(0.),pc=vec3(0.),cutL=vec3(-1.);float vv=0.;vec2 px=gl_FragCoord.xy;
  // what the ray meets on a stone, worked out once
  vec3 o,d,p,n,n2,nn,spec=vec3(0.),ws=vec3(1e-4);vec2 eg=vec2(0.);float e=1e9,et=0.,esh=0.,fq=0.,fr=0.,g=0.,F0=0.,gemK=0.,u0=0.;bool frosted=false,matte=false,mono=false;
  if(hit){
    setGlass(bg);gS=s;gFl=tex7(uPivot.xy)*.7;vv=visOf(bg);o=(cam-uPivot)*uR;d=dw*uR;

  p=o+d*best;n=pl(bid).xyz;
  frosted=n.z>.9;
  // distance to the nearest facet edge, for the bright line where two facets meet
  n2=n;nn=n;
  for(int i=0;i<uNP;i++){if(i==bid)continue;
    vec4 f=pl(i);float s=f.w-dot(f.xyz,p),c=dot(n,f.xyz);
    float de=s/sqrt(max(1.-c*c,1e-4));if(de<e){e=de;n2=f.xyz;}}
  F0=pow((uIor-1.)/(uIor+1.),2.);gemK=step(.01,uGem[G].r+uGem[G].g+uGem[G].b); // a denser stone mirrors more of the room
  if(frosted){
    // etching: the mark is cut a little into the face. Its floor takes the opposite finish to the face around it
    // (ground matt in polished glass, polished in frosted glass) and its cut walls lean, so they catch the light
    vec2 eu=(p.xy+uBnd[G].xy)/uPage,ed=vec2(.2)/uPage;
    // chamfered deboss: depth is the middle of the softened mark's ramp, so the floor and the face are flat and the wall between them is one straight slope with a hard crease at each end
    // seven looks at the mark: its middle, its four sides, and two steps toward the light for the shadow the wall throws
    vec2 eL=normalize(uLight.xy+1e-4),el=vec2(0.);float es=0.;
    for(int i=0;i<7;i++){vec2 u=i==1?vec2(ed.x,0.):i==2?vec2(-ed.x,0.):i==3?vec2(0.,ed.y):i==4?vec2(0.,-ed.y):i==5?-eL*uEr.z*.9/uPage:i==6?-eL*uEr.z*1.7/uPage:vec2(0.);
      float v=edp(textureLod(uEtch,eu+u,gEL).r)*uEtOn;if(i==0)et=v;else if(i==1)el.x+=v;else if(i==2)el.x-=v;else if(i==3)el.y+=v;else if(i==4)el.y-=v;else es+=v;}
    esh=et*(1.-.5*es);
    eg=el*uEp.z;eg*=min(1.,.62/max(length(eg),1e-4))*uEr.z;
    // the wall nearest the light throws a short shadow across the floor: the cue that the mark sits below the face
    fq=mix(uFrost,uFrost>.12?.015:uEr.x,et); // the floor is etched: ground matt where the face is polished
    fr=min(fq*2.5,1.);
    g=vnoise(p.xy*1.7)*.6+vnoise(p.xy*5.3)*.4;
    nn=normalize(n+vec3((vec2(vnoise(p.xy*3.1+7.),vnoise(p.xy*3.1+19.))-.5)*.1*fr+eg*mix(.3,.55,min(uFrost*8.,1.))*uEtchK,0.));
  }
  matte=frosted&&!(fq<.02&&uDisp>1e-4);mono=matte||uDisp<=1e-4;
    u0=fract(uSS<4?.5+(ign(px)-.5)*.4+gS*.5:ign(px)+.5*hash(px*.37)+gS*.61803);
  }
  // every look at the paper, through a stone (one per wavelength) or straight at it (the last one), goes through this loop, so the ink and the light on the paper are written once
  for(int k=hit?0:uNW;k<=uNW;k++){
    bool bare=k==uNW;vec2 h=P;vec3 w=vec3(1.);float len=0.,rad=0.,lod=uLod0;
    if(bare){if(vv>=1.)break;}
    else{
      if(mono&&k>0)continue;
      float l=(float(k)+u0)/float(uNW);
      if(!mono)w=vec3(exp(-pow((l-.12)/.2,2.))+.25*exp(-pow((l-1.)/.12,2.)),exp(-pow((l-.47)/.19,2.)),exp(-pow((l-.8)/.19,2.)));
      float ior=mono?uIor:uIor+uDisp*2.2*l;vec3 pe,dx=exitTrace(p-(matte?n:nn)*2e-3,refract(d,nn,1./ior),ior,len,pe);
      vec3 pw=uPivot+uR*pe,dxw=uR*dx;
      if(dxw.z>-1e-3){spec+=(env(dxw,matte?.4:.06)*exp(-len*uAbs[G])+uGem[G]*(1.-exp(-len*.018))*.07)*w;ws+=w;continue;}
      float t=-pw.z/dxw.z;h=pw.xy+t*dxw.xy;
      if(matte){rad=fq*(len/uIor+t);lod=max(uLod0,log2(max(rad*uTpu*.5,1.)));}
    }
    vec3 lt=lightAt(h,matte&&!bare?0.:1.);
#ifndef QUICK
    if(bare&&!hit&&uCut>.5){accL+=lt;cutL=lt;continue;}
#endif
    vec3 ac=vec3(0.);float wt=0.,a0=(ign(px)+gS*.61803)*6.2832;
    int J=matte&&!bare?10:1;for(int j=0;j<J;j++){float fk=float(j)+.5,rr=sqrt(fk/10.),a=a0+fk*2.39996,wj=matte&&!bare?exp(-1.6*rr*rr):1.;
      ac+=tex(h+rad*rr*vec2(cos(a),sin(a)),lod)*wj;wt+=wj;}
    vec3 q=ac/wt*lt;
    if(bare)pc=tmL(q);else{spec+=(q*exp(-len*uAbs[G])+uGem[G]*(1.-exp(-len*.018))*.07)*w;ws+=w;}
  }
  if(hit){
    if(!mono)spec/=ws;
    vec3 col;
  float F=F0+(1.-F0)*pow(1.-max(-dot(d,nn),0.),5.);
  vec3 tr=spec,nw=uR*nn,mir=vec3(0.),mi2=vec3(0.);
  // the room is mirrored twice: by the face, and by the bright line where two facets meet
  for(int k=0;k<2;k++){vec3 m=env(reflect(dw,k==0?nw:normalize(uR*(n+n2))),k==1?.14:frosted?mix(.012,.12,min(uFrost*8.,1.))+.3*fr:0.);if(k==0)mir=m*F;else mi2=m;}
  if(frosted){
    float lit=pow(max(dot(nw,uLight),0.),3.);
    vec3 veil=vec3(.9,.925,.95)*(.6+.85*lit);  // milky scatter of the room light in the frosted face
    tr=mix(tr,veil,(.075+.06*g)*fr+et*(uFrost>.12?0.:uEr.y));
    col=tr*(1.-F)+mir*mix(1.,.42,gemK);
    {float eh=dot(eg,normalize(uLight.xy+1e-4))/.62;col*=1.-(uEq.w*et+uEq.x*esh+uEq.y*max(eh,0.))*(uEtchK-1.)*.5;col+=uEq.z*pow(max(-eh,0.),1.6)*(uEtchK-1.)*.5;} // a deeper cut: a shaded floor, one wall in shadow and the facing wall lit
    // Dec 21 2026, Shaurya: "it should feel etched like everything else is on the page" (it had been stained a flat grey, which read as print). A clear stone has no colour for the white frost
    // to stand against, so its mark gets the same frost, only whiter, and the same edges, only deeper: the wall in shadow is a cool slate and the facing wall is lit
    if(uAbs[G].r+uAbs[G].g+uAbs[G].b<.012){float wl=min(length(eg)/.62,1.),eh=dot(eg,normalize(uLight.xy+1e-4))/.62;
      col=mix(col,vec3(.955,.965,.985)*(.92+.08*g+.05*(hash(floor(p.xy*2.6))-.5)),et*.74*(1.-.5*wl));
      col*=mix(vec3(1.),vec3(.22,.26,.36),min(.8*max(eh,0.)+.12*wl,1.));
      col+=.4*max(-eh,0.);}
    float sp=step(.9965,hash(floor(p.xy*2.2)))*fr;
    col+=sp*.22*lit;
  }else col=tr*(1.-F)+mir;
  float w=max(.42,uPxU*1.15);
  float gl=smoothstep(w,0.,e);
  col+=gl*(mi2*.2+.09)*(1.+1.6*gemK);
    c=tmL(col);if(vv<1.)c=mix(pc,c,vv);
  }else c=pc;
  if(cutL.x>=0.)return dot(cutL,vec3(.3,.55,.15));
  acc+=c;if(hit)nh+=1.;
  return dot(c,vec3(.3,.55,.15));
}
// while pieces move, uMov is the set of moving ones, and a pixel none of them can change is left exactly as it was drawn at rest:
// not under a moving piece, not near its edge, and not in its shadow or the light it throws on the paper
bool still(){
  vec2 P=uView.xy+vec2(gl_FragCoord.x/uRes.x,1.-gl_FragCoord.y/uRes.y)*uView.zw;
  vec3 cam=vec3(uCam.x,P.y,uCam.z),dw=normalize(vec3(P,0.)-cam);
  for(int g=0;g<uNG;g++){if(((uMov>>g)&1)==0)continue;
    vec3 piv=uPiv[g];mat3 R=uRs[g];float ch=uBnd[g].w;int ns=(uNPs[g]-2)/3;
    vec2 qv=((cam+dw*((piv.z-cam.z)/dw.z)-piv)*R).xy;                 // where the eye's ray crosses the piece's own height
    vec3 o3=(vec3(P,0.)-piv)*R,d3=uLight*R;float t=-o3.z/d3.z;vec2 ql=o3.xy+t*d3.xy; // where the lamp's ray to this bit of paper crosses it
    float sv=-1e9,sl=-1e9;
    for(int i=0;i<ns;i++){vec4 pl4=texelFetch(uPl,ivec2(2+3*i,g),0);sv=max(sv,dot(pl4.xy,qv)-pl4.w);sl=max(sl,dot(pl4.xy,ql)-pl4.w);}
    if(sv<6.+1.2*piv.z)return false;
    if(t>0.&&sl<3.*(.8+.2*t)+1.4*ch+26.)return false;                 // 26: a neighbour refracts paper from a little to the side
  }
  return true;
}
void main(){
  if(uMov!=0&&still())discard;
  // the carved mark is read at a set level of its texture, never the one the GPU would guess: inside these loops and branches
  // that guess is undefined, and it used to pick blurry levels at random, which showed as speckle and stepped curves in the marks
  gEL=max(0.,log2(uPxU*float(textureSize(uEtch,0).x)/uPage.x)-1.);
  vec3 acc=vec3(0.),accL=vec3(0.);float nh=0.,n=0.,lo=9.,hi=-9.;
  vec2 jr=vec2(hash(gl_FragCoord.xy*.71),hash(gl_FragCoord.yx*1.37+3.1));
#ifdef QUICK
  smp(vec2(0.),0.,acc,accL,nh);n=1.;
#else
  int S=uSS<4?uSS:20;for(int s=0;s<S;s++){
    vec2 off;
    if(s<4){
      off=uSS==1?vec2(0.):s==0?vec2(.125,.375):s==1?vec2(-.375,.125):s==2?vec2(.375,-.125):vec2(-.125,-.375);
    }else{
      if(s==4&&!(uSS>=4&&(hi-lo>.035||(nh>0.&&nh<n))))break;
      int k=s-4;vec2 cell=vec2(float(k-4*(k/4)),float(k/4));
      off=(cell+fract(jr+vec2(hash(cell+jr),hash(cell.yx+jr*1.9))))/4.-.5;
    }
    float y=smp(off,float(s),acc,accL,nh);n+=1.;
    if(s<4){lo=min(lo,y);hi=max(hi,y);}
  }
  if(uCut>.5){
    // project view: this canvas holds only the piece and its shadow, see-through elsewhere, so the piece can travel over the layers beneath
    vec2 Pc=uView.xy+vec2(gl_FragCoord.x/uRes.x,1.-gl_FragCoord.y/uRes.y)*uView.zw;
    float cov=nh/n;vec3 gcol=nh>0.?pow(acc/nh,vec3(1./2.2)):vec3(0.);
    vec3 pl=textureLod(uPaper,Pc/uPage*vec2(1.,uPaperV),uLod0).rgb,L=nh<n?accL/(n-nh):vec3(1.),d0=tm(pl),f=tm(pl*L)/max(d0,vec3(1e-3));
    float a=clamp(1.-min(f.r,min(f.g,f.b)),0.,1.);
    vec3 bgc=d0*max(f-(1.-a),0.);
    outC=vec4(gcol*cov+(1.-cov)*bgc,cov+(1.-cov)*a);return;
  }
#endif
  outC=vec4(pow(acc/n,vec3(1./2.2))+(ign(gl_FragCoord.xy+7.)-.5)/255.,1.);
}