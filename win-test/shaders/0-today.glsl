#version 300 es
precision highp float;precision highp int;
const int MAXP=44,MAXS=14;
uniform sampler2D uScene;
uniform vec2 uRes,uPage;uniform vec4 uView;
uniform vec3 uCam,uLight;
const int MAXG=12;
uniform highp sampler2D uPl;           // one row of planes per glass piece, n.x <= d
uniform sampler2D uPaper;uniform int uOnly;uniform float uPlain,uPaperV;uniform int uSS,uNW,uSkip;uniform float uCut,uEtOn;uniform int uMov; // samples per pixel and wavelengths per sample: fewer while a piece moves // project view: bare paper, and only one piece drawn
uniform vec4 uEp,uEq,uEr; // how the mark is cut: uEp = ramp start, ramp gain, wall slope, profile; uEq = inner shadow, dark wall, lit wall, floor shade; uEr = floor frost, floor veil, sign (1 cut in, -1 raised), unused
float edp(float b){int m=int(uEp.w+.5);
  if(m==1)return smoothstep(.08,.92,b);                           // cove: a rounded scoop
  if(m==2)return clamp(1.-abs(b-.5)*uEp.y,0.,1.);                  // line: a groove along the outline only
  if(m==3)return .5*clamp((b-.14)*6.,0.,1.)+.5*clamp((b-.56)*6.,0.,1.); // stepped: two terraces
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
vec4 pl(int i){return texelFetch(uPl,ivec2(i,G),0);}
void setGlass(int g){G=g;uNP=uNPs[g];uPivot=uPiv[g];uR=uRs[g];}

float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vnoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
// green riso ink: a grid of rounded squares whose strength comes from a small data texture.
// w is the width of the blur footprint in page units, so the grid filters cleanly under frost.
float cellInk(vec2 p,float w){
  float pitch=uGridG.z;vec2 gs=vec2(64.),gp=(p-uGridG.xy)/pitch;
  if(gp.x<0.||gp.y<0.||gp.x>54.||gp.y>54.)return 0.;
  float vB=textureLod(uGrid,gp/gs,0.).r,vS=textureLod(uGrid,(floor(gp)+.5)/gs,0.).r;
  if(vB+vS<.002)return 0.;
  vec2 f=(fract(gp)-.5)*pitch,q=abs(f)-pitch*.39+1.7;
  float sd=length(max(q,0.))+min(max(q.x,q.y),0.)-1.7;
  float m=smoothstep(w*.5+.22,-w*.5-.22,sd);
  return mix(vS*m,vB*.61,clamp(w/pitch,0.,1.));
}
vec3 tex(vec2 p,float lod){
  if(uPlain>.5)return textureLod(uPaper,p/uPage*vec2(1.,uPaperV),lod).rgb;
  vec2 uv=clamp(p/uPage,0.,1.);
  vec3 c=textureLod(uScene,uv,lod).rgb;
  float w=exp2(lod)/uTpu,sharp=1.-clamp(w*.6,0.,1.);
  vec2 pj=p;float sp=1.;
  if(sharp>.01){
    pj+=(vec2(vnoise(p*1.4),vnoise(p*1.4+31.))-.5)*1.1*sharp;        // rough drum edges
    sp=1.-.55*smoothstep(.56,.82,vnoise(p*2.7+3.))*sharp;            // speckle where ink did not take
    sp*=1.-.25*sharp*(hash(floor(p*4.))-.5);
  }
  if(uGridG.w>.5){
    float d=cellInk(pj,w);
    if(d>0.)c*=mix(vec3(1.),vec3(.0,.33,.075),clamp(d*sp,0.,1.)*.94);
    if(sharp>.01){float d2=cellInk(pj+vec2(1.5,-1.),w);c*=mix(vec3(1.),vec3(.0,.33,.075),d2*.2*sharp);} // misregistered ghost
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
// light that reaches the paper: soft shadow of the glass, a darker band under the chamfer,
// and the thin bright line the chamfer throws inward
vec3 lightAt(vec2 p,float detail){
  vec3 m=vec3(1.);
  for(int g=0;g<uNG;g++){if((uOnly!=-1&&g!=uOnly)||g==uSkip||visOf(g)<=0.)continue;
    vec4 b=uBnd[g];vec3 piv=uPiv[g];
    if(distance(p,b.xy)>b.z+piv.z*1.2+12.)continue;
    mat3 R=uRs[g];
    vec3 o3=(vec3(p,0.)-piv)*R,d3=uLight*R;
    float t=-o3.z/d3.z;if(t<0.)continue;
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
  c+=vec3(.92,.94,1.)*10.*rectL(d,normalize(vec3(-.5,-.62,.6)),vec2(.5,.3),s);
  c+=vec3(.9,.93,1.)*14.*rectL(d,normalize(vec3(.95,.12,.3)),vec2(.09,.55),s);
  c+=vec3(.96,.9,1.)*6.*rectL(d,normalize(vec3(-.25,.95,.22)),vec2(.6,.1),s);
  c+=vec3(4.4,4.6,5.4)*rectL(d,normalize(vec3(.22,-.16,.96)),vec2(.2,.2),s*1.5);
  c+=vec3(1.,.98,.94)*70.*rectL(d,normalize(vec3(-.3,-.38,.87)),vec2(.035,.035),s*.5); // one small hard lamp, for the sharp glint
  if(d.z<0.)c=mix(c,tex(uPivot.xy,7.)*.7,smoothstep(0.,-.3,d.z));
  return c;
}

bool hitGlass(vec3 o,vec3 d,out float tN,out int idN){
  tN=-1e9;float tF=1e9;idN=0;
  for(int i=0;i<uNP;i++){
    float dn=dot(pl(i).xyz,d),ds=pl(i).w-dot(pl(i).xyz,o);
    if(dn<-1e-6){float t=ds/dn;if(t>tN){tN=t;idN=i;}}
    else if(dn>1e-6){tF=min(tF,ds/dn);}
    else if(ds<0.)return false;
  }
  return tN<tF&&tN>0.;
}
// follow a ray inside the glass until it leaves, bouncing on total internal reflection
vec3 exitTrace(vec3 p,vec3 d,float ior,out float len,out vec3 pe){
  len=0.;
  for(int b=0;b<5;b++){
    float tF=1e9;int id=0;
    for(int i=0;i<uNP;i++){float dn=dot(pl(i).xyz,d);
      if(dn>1e-5){float t=(pl(i).w-dot(pl(i).xyz,p))/dn;if(t<tF){tF=t;id=i;}}}
    tF=max(tF,0.);p+=d*tF;len+=tF;
    vec3 n=pl(id).xyz,r=refract(d,-n,ior);
    if(dot(r,r)>.5){pe=p;return r;}
    d=reflect(d,n);p-=n*2e-3;
  }
  pe=p;return d;
}
vec3 clearPath(vec3 p,vec3 d,vec3 n,float ior){
  vec3 dr=refract(d,n,1./ior);float len;vec3 pe;
  vec3 dx=exitTrace(p-n*2e-3,dr,ior,len,pe);
  vec3 pw=uPivot+uR*pe,dw=uR*dx;
  vec3 ab=exp(-len*uAbs[G]);
  // gems: colour deepens with the length of the path through the stone (Beer-Lambert), and a little light scattered inside keeps long paths glowing instead of going black
  vec3 glow=uGem[G]*(1.-exp(-len*.018))*.07;
  if(dw.z>-1e-3)return env(dw,.06)*ab+glow;
  float t=-pw.z/dw.z;vec2 h=pw.xy+t*dw.xy;
  return tex(h,uLod0)*lightAt(h,1.)*ab+glow;
}
vec3 shadeGlass(vec3 o,vec3 d,float tN,int id,vec2 px){
  vec3 p=o+d*tN,n=pl(id).xyz,dw=uR*d;
  bool frosted=n.z>.9;
  // distance to the nearest facet edge, for the bright line where two facets meet
  float e=1e9;vec3 n2=n;
  for(int i=0;i<uNP;i++){if(i==id)continue;
    float s=pl(i).w-dot(pl(i).xyz,p),c=dot(n,pl(i).xyz);
    float de=s/sqrt(max(1.-c*c,1e-4));if(de<e){e=de;n2=pl(i).xyz;}}
  float F0=pow((uIor-1.)/(uIor+1.),2.),gemK=step(.01,uGem[G].r+uGem[G].g+uGem[G].b); // a denser stone mirrors more of the room
  vec3 col;
  if(frosted){
    // etching: the mark is cut a little into the face. Its floor takes the opposite finish to the face around it
    // (ground matt in polished glass, polished in frosted glass) and its cut walls lean, so they catch the light
    vec2 eu=(p.xy+uBnd[G].xy)/uPage,ed=vec2(.2)/uPage;
    // chamfered deboss: depth is the middle of the softened mark's ramp, so the floor and the face are flat and the wall between them is one straight slope with a hard crease at each end
    #define ED(u) (edp(textureLod(uEtch,u,gEL).r)*uEtOn)
    float e1=ED(eu+vec2(ed.x,0.)),e2=ED(eu-vec2(ed.x,0.)),e3=ED(eu+vec2(0.,ed.y)),e4=ED(eu-vec2(0.,ed.y));
    float et=ED(eu);
    vec2 eg=vec2(e1-e2,e3-e4)*uEp.z;eg*=min(1.,.62/max(length(eg),1e-4))*uEr.z;
    // the wall nearest the light throws a short shadow across the floor: the cue that the mark sits below the face
    vec2 eL=normalize(uLight.xy+1e-4);float esh=et*(1.-.5*(ED(eu-eL*uEr.z*.9/uPage)+ED(eu-eL*uEr.z*1.7/uPage)));
    float fq=mix(uFrost,uFrost>.12?.015:uEr.x,et); // the floor is etched: ground matt where the face is polished
    float fr=min(fq*2.5,1.);
    float g=vnoise(p.xy*1.7)*.6+vnoise(p.xy*5.3)*.4;
    vec3 nn=normalize(n+vec3((vec2(vnoise(p.xy*3.1+7.),vnoise(p.xy*3.1+19.))-.5)*.1*fr+eg*mix(.3,.55,min(uFrost*8.,1.))*uEtchK,0.));
    float F=F0+(1.-F0)*pow(1.-max(-dot(d,nn),0.),5.);
    vec3 tr;
    if(fq<.02&&uDisp>1e-4){ // a polished face: the same spectrum as the cut edges, so the pavilion facets under it throw rainbows
      float u0=fract(uSS<4?.5+(ign(px)-.5)*.4+gS*.5:ign(px)+.5*hash(px*.37)+gS*.61803);vec3 acc=vec3(0.),ws=vec3(1e-4);
      for(int k=0;k<5;k++){if(k>=uNW)break;float l=(float(k)+u0)/float(uNW);
        vec3 w=vec3(exp(-pow((l-.12)/.2,2.))+.25*exp(-pow((l-1.)/.12,2.)),exp(-pow((l-.47)/.19,2.)),exp(-pow((l-.8)/.19,2.)));
        acc+=clearPath(p,d,nn,uIor+uDisp*2.2*l)*w;ws+=w;}
      tr=acc/ws;
    }else{
    vec3 dr=refract(d,nn,1./uIor);float len;vec3 pe;
    vec3 dx=exitTrace(p-n*2e-3,dr,uIor,len,pe);
    vec3 pw=uPivot+uR*pe,dxw=uR*dx;
    vec3 ab=exp(-len*uAbs[G]);
    if(dxw.z>-1e-3)tr=env(dxw,.4);
    else{
      float t=-pw.z/dxw.z;vec2 h=pw.xy+t*dxw.xy;
      float rad=fq*(len/uIor+t);            // scatter cone times distance to the paper
      float lod=max(uLod0,log2(max(rad*uTpu*.5,1.)));
      float a0=(ign(px)+gS*.61803)*6.2832;vec3 acc=vec3(0.);float ws=0.;
      for(int k=0;k<10;k++){float fk=float(k)+.5,rr=sqrt(fk/10.),a=a0+fk*2.39996,w=exp(-1.6*rr*rr);
        acc+=tex(h+rad*rr*vec2(cos(a),sin(a)),lod)*w;ws+=w;}
      tr=acc/ws*lightAt(h,0.);
    }
    tr=tr*ab+uGem[G]*(1.-exp(-len*.018))*.07;}
    vec3 nw=uR*nn;
    float lit=pow(max(dot(nw,uLight),0.),3.);
    vec3 veil=vec3(.9,.925,.95)*(.6+.85*lit);  // milky scatter of the room light in the frosted face
    tr=mix(tr,veil,(.075+.06*g)*fr+et*(uFrost>.12?0.:uEr.y));
    col=tr*(1.-F)+env(reflect(dw,nw),mix(.012,.12,min(uFrost*8.,1.))+.3*fr)*F*mix(1.,.42,gemK);
    {float eh=dot(eg,normalize(uLight.xy+1e-4))/.62;col*=1.-(uEq.w*et+uEq.x*esh+uEq.y*max(eh,0.))*(uEtchK-1.)*.5;col+=uEq.z*pow(max(-eh,0.),1.6)*(uEtchK-1.)*.5;} // a deeper cut: a shaded floor, one wall in shadow and the facing wall lit
    // Dec 21 2026, Shaurya: "it should feel etched like everything else is on the page" (it had been stained a flat grey, which read as print). A clear stone has no colour for the white frost
    // to stand against, so its mark gets the same frost, only whiter, and the same edges, only deeper: the wall in shadow is a cool slate and the facing wall is lit
    if(uAbs[G].r+uAbs[G].g+uAbs[G].b<.012){float wl=min(length(eg)/.62,1.),eh=dot(eg,normalize(uLight.xy+1e-4))/.62;
      col=mix(col,vec3(.955,.965,.985)*(.92+.08*g+.05*(hash(floor(p.xy*2.6))-.5)),et*.74*(1.-.5*wl));
      col*=mix(vec3(1.),vec3(.22,.26,.36),min(.8*max(eh,0.)+.12*wl,1.));
      col+=.4*max(-eh,0.);}
    float sp=step(.9965,hash(floor(p.xy*2.2)))*fr;
    col+=sp*.22*lit;
  }else{
    float F=F0+(1.-F0)*pow(1.-max(-dot(d,n),0.),5.);
    vec3 tr;
    if(uDisp>1e-4){
      // a prism's spectrum: five wavelengths per sample, red bent least and violet most, weighted so that they add up to white.
      // Flat areas stay neutral and every edge seen through the glass opens into a rainbow.
      // The wavelengths are jittered per sample, so the bands blend into a continuous spectrum instead of five steps
      float u0=fract(uSS<4?.5+(ign(px)-.5)*.4+gS*.5:ign(px)+.5*hash(px*.37)+gS*.61803);vec3 acc=vec3(0.),ws=vec3(1e-4);
      for(int k=0;k<5;k++){if(k>=uNW)break;float l=(float(k)+u0)/float(uNW);
        vec3 w=vec3(exp(-pow((l-.12)/.2,2.))+.25*exp(-pow((l-1.)/.12,2.)),exp(-pow((l-.47)/.19,2.)),exp(-pow((l-.8)/.19,2.)));
        acc+=clearPath(p,d,n,uIor+uDisp*2.2*l)*w;ws+=w;}
      tr=acc/ws;
    }else tr=clearPath(p,d,n,uIor);
    col=tr*(1.-F)+env(reflect(dw,uR*n),0.)*F;
  }
  float w=max(.42,uPxU*1.15);
  float gl=smoothstep(w,0.,e);
  vec3 bis=normalize(uR*(n+n2));
  col+=gl*(env(reflect(dw,bis),.14)*.2+.09)*(1.+1.6*gemK);
  return col;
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
  vec3 c=vec3(0.);float vv=0.;
  if(hit){setGlass(bg);gS=s;c=tmL(shadeGlass((cam-uPivot)*uR,dw*uR,best,bid,gl_FragCoord.xy));vv=visOf(bg);}
  if(vv<1.){ // the paper, or the paper showing through a stone that is still arriving: one place lights it, so the shader stays as small as it was
    vec3 L=lightAt(P,1.);
    if(!hit&&uCut>.5){accL+=L;return dot(L,vec3(.3,.55,.15));}
    vec3 pc=tmL(tex(P,uLod0)*L);c=hit?mix(pc,c,vv):pc;}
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
  for(int s=0;s<4;s++){
    if(s>=uSS)break;
    vec2 off=uSS==1?vec2(0.):s==0?vec2(.125,.375):s==1?vec2(-.375,.125):s==2?vec2(.375,-.125):vec2(-.125,-.375);
    float y=smp(off,float(s),acc,accL,nh);n+=1.;lo=min(lo,y);hi=max(hi,y);
  }
  // at rest, a pixel whose four rays disagree (an edge between facets, a refracted edge, the rim of a stone) takes 16 more on a
  // jittered 4x4 grid: 20 levels across an edge instead of 5, so long shallow edges read as smooth lines, not stairs
  if(uSS>=4&&(hi-lo>.035||(nh>0.&&nh<n))){
    vec2 jr=vec2(hash(gl_FragCoord.xy*.71),hash(gl_FragCoord.yx*1.37+3.1));
    for(int k=0;k<16;k++){
      vec2 cell=vec2(float(k-4*(k/4)),float(k/4));
      vec2 off=(cell+fract(jr+vec2(hash(cell+jr),hash(cell.yx+jr*1.9))))/4.-.5;
      smp(off,float(4+k),acc,accL,nh);n+=1.;
    }
  }
  if(uCut>.5){
    // project view: this canvas holds only the piece and its shadow, see-through elsewhere, so the piece can travel over the layers beneath
    vec2 Pc=uView.xy+vec2(gl_FragCoord.x/uRes.x,1.-gl_FragCoord.y/uRes.y)*uView.zw;
    float cov=nh/n;vec3 gcol=nh>0.?pow(acc/nh,vec3(1./2.2)):vec3(0.);
    vec3 pl=tex(Pc,uLod0),L=nh<n?accL/(n-nh):vec3(1.),d0=tm(pl),f=tm(pl*L)/max(d0,vec3(1e-3));
    float a=clamp(1.-min(f.r,min(f.g,f.b)),0.,1.);
    vec3 bgc=d0*max(f-(1.-a),0.);
    outC=vec4(gcol*cov+(1.-cov)*bgc,cov+(1.-cov)*a);return;
  }
  outC=vec4(pow(acc/n,vec3(1./2.2))+(ign(gl_FragCoord.xy+7.)-.5)/255.,1.);
}