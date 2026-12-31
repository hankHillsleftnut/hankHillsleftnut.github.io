#version 300 es
precision highp float;precision highp int;
const int MAXP=44,MAXS=14;
uniform vec2 uRes;uniform vec4 uView;
uniform vec3 uCam,uLight;
const int MAXG=1;
uniform highp sampler2D uPl;
uniform int uOnly;uniform int uSS,uNW,uSkip;uniform float uCut,uEtOn;
uniform vec4 uEp,uEq,uEr;
float edp(float b){int m=int(uEp.w+.5);
  if(m==1)return smoothstep(.08,.92,b);
  if(m==2)return clamp(1.-abs(b-.5)*uEp.y,0.,1.);
  if(m==3)return .5*clamp((b-.14)*6.,0.,1.)+.5*clamp((b-.56)*6.,0.,1.);
  return clamp((b-uEp.x)*uEp.y,0.,1.);}
uniform sampler2D uEtch;
uniform int uNG;uniform int uNPs[MAXG];
uniform vec3 uPiv[MAXG];uniform mat3 uRs[MAXG];
uniform vec4 uE;const float uEtchK=3.6;
uniform vec3 uAbs[MAXG],uGem[MAXG];
uniform vec4 uBnd[MAXG];
float visOf(int g){return 1.;}float shdOf(int g){return 1.;}
uniform float uIor,uDisp,uFrost,uTpu,uPxU,uLod0;
out vec4 outC;
int G=0,uNP=0;vec3 uPivot;mat3 uR;
float gEL=0.,gS=0.;
vec3 gFl;
vec4 pl(int i){return texelFetch(uPl,ivec2(i,G),0);}
void setGlass(int g){G=g;uNP=uNPs[g];uPivot=uPiv[g];uR=uRs[g];}
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vnoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
uniform vec3 uPap;
vec3 tex(vec2 p,float lod){return uPap;}
vec3 lightAt(vec2 p,float detail){
  vec3 m=vec3(1.);
  for(int g=0;g<uNG;g++){if((uOnly!=-1&&g!=uOnly)||g==uSkip||visOf(g)<=0.)continue;
    vec4 b=uBnd[g];vec3 piv=uPiv[g];
    if(distance(p,b.xy)>b.z+piv.z*1.8+60.)continue;
    mat3 R=uRs[g];
    vec3 o3=(vec3(p,0.)-piv)*R,d3=uLight*R;
    float t=-o3.z/d3.z;if(t<0.)continue;
    vec2 q=o3.xy+t*d3.xy;
    float sd=-1e9;int ns=(uNPs[g]-2)/3;
    for(int i=0;i<ns;i++){vec4 P=texelFetch(uPl,ivec2(2+3*i,g),0);sd=max(sd,dot(P.xy,q)-P.w);}
    float soft=.8+.2*t,ch=b.w;
    float sh=1.-smoothstep(-soft,soft,sd);
    float ra=(sd+ch*.4)/(ch*.45+soft*.7),ha=(sd+ch*1.9)/(ch*.4+soft*.5);
    float rim=exp(-ra*ra);vec3 hs=vec3(ha)+vec3(-1.,0.,1.)*1.17,hot=exp(-hs*hs);
    vec3 gc=uGem[g];float gk=step(.01,gc.r+gc.g+gc.b);
    vec3 k=mix(vec3(1.),mix(vec3(.85,.87,.92),.5+.62*gc,gk*.8),sh);
    k*=1.-.26*rim*mix(.5,1.,detail);
    k+=.44*hot*vec3(.38,.93,1.18)*detail*mix(vec3(1.),.6+1.6*gc,gk);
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
vec3 env(vec3 d,float r){
  float s=.04+r;
  vec3 c=mix(vec3(.34,.33,.35),vec3(.05,.055,.07),smoothstep(-.1,.8,d.z));
  c+=vec3(.92,.94,1.)*10.*rectL(d,normalize(vec3(-.5,-.62,.6)),vec2(.5,.3),s);
  c+=vec3(.9,.93,1.)*14.*rectL(d,normalize(vec3(.95,.12,.3)),vec2(.09,.55),s);
  c+=vec3(.96,.9,1.)*6.*rectL(d,normalize(vec3(-.25,.95,.22)),vec2(.6,.1),s);
  c+=vec3(4.4,4.6,5.4)*rectL(d,normalize(vec3(.22,-.16,.96)),vec2(.2,.2),s*1.5);
  c+=vec3(1.,.98,.94)*70.*rectL(d,normalize(vec3(-.3,-.38,.87)),vec2(.035,.035),s*.5);
  if(d.z<0.)c=mix(c,gFl,smoothstep(0.,-.3,d.z));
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
  vec3 glow=uGem[G]*(1.-exp(-len*.018))*.07;
  if(dw.z>-1e-3)return env(dw,.06)*ab*vec3(.6,1.2,2.6)+glow*2.2;
  float t=-pw.z/dw.z;vec2 h=pw.xy+t*dw.xy;
  return tex(h,uLod0)*lightAt(h,1.)*ab+glow;
}
vec3 shadeGlass(vec3 o,vec3 d,float tN,int id,vec2 px){
  vec3 p=o+d*tN,n=pl(id).xyz,dw=uR*d;
  bool frosted=n.z>.9;
  float e=1e9;vec3 n2=n;
  for(int i=0;i<uNP;i++){if(i==id)continue;
    float s=pl(i).w-dot(pl(i).xyz,p),c=dot(n,pl(i).xyz);
    float de=s/sqrt(max(1.-c*c,1e-4));if(de<e){e=de;n2=pl(i).xyz;}}
  float F0=pow((uIor-1.)/(uIor+1.),2.),gemK=step(.01,uGem[G].r+uGem[G].g+uGem[G].b);
  vec3 col;
  if(frosted){
    vec2 eu=(p.xy+uBnd[G].xy-uE.xy)/uE.zw,ed=vec2(.2)/uE.zw;
    #define ED(u) (edp(textureLod(uEtch,u,gEL).r)*uEtOn)
    float e1=ED(eu+vec2(ed.x,0.)),e2=ED(eu-vec2(ed.x,0.)),e3=ED(eu+vec2(0.,ed.y)),e4=ED(eu-vec2(0.,ed.y));
    float et=ED(eu);
    vec2 eg=vec2(e1-e2,e3-e4)*uEp.z;eg*=min(1.,.62/max(length(eg),1e-4))*uEr.z;
    vec2 eL=normalize(uLight.xy+1e-4);float esh=et*(1.-.5*(ED(eu-eL*uEr.z*.9/uE.zw)+ED(eu-eL*uEr.z*1.7/uE.zw)));
    float fq=mix(uFrost,uFrost>.12?.015:uEr.x,et);
    float fr=min(fq*2.5,1.);
    float g=vnoise(p.xy*1.7)*.6+vnoise(p.xy*5.3)*.4;
    vec3 nn=normalize(n+vec3((vec2(vnoise(p.xy*3.1+7.),vnoise(p.xy*3.1+19.))-.5)*.1*fr+eg*mix(.3,.55,min(uFrost*8.,1.))*uEtchK,0.));
    float F=F0+(1.-F0)*pow(1.-max(-dot(d,nn),0.),5.);
    vec3 tr;
    if(fq<.02&&uDisp>1e-4){
      float u0=fract(uSS<4?.5+(ign(px)-.5)*.4+gS*.5:ign(px)+.5*hash(px*.37)+gS*.61803);vec3 acc=vec3(0.),ws=vec3(1e-4);
      for(int k=0;k<9;k++){if(k>=uNW)break;float l=(float(k)+u0)/float(uNW);
        vec3 w=vec3(exp(-pow((l-.12)/.2,2.))+.25*exp(-pow((l-1.)/.12,2.)),exp(-pow((l-.47)/.19,2.)),exp(-pow((l-.8)/.19,2.)));
        acc+=clearPath(p,d,nn,uIor+uDisp*2.2*l)*w;ws+=w;}
      tr=acc/ws;tr.b=max(tr.b,max(tr.r,tr.g)*.8);tr.rg=min(tr.rg,tr.b*vec2(.55,.85));
    }else{
    vec3 dr=refract(d,nn,1./uIor);float len;vec3 pe;
    vec3 dx=exitTrace(p-n*2e-3,dr,uIor,len,pe);
    vec3 pw=uPivot+uR*pe,dxw=uR*dx;
    vec3 ab=exp(-len*uAbs[G]);
    if(dxw.z>-1e-3)tr=env(dxw,.4);
    else{
      float t=-pw.z/dxw.z;vec2 h=pw.xy+t*dxw.xy;
      float rad=fq*(len/uIor+t);
      float lod=max(uLod0,log2(max(rad*uTpu*.5,1.)));
      float a0=(ign(px)+gS*.61803)*6.2832;vec3 acc=vec3(0.);float ws=0.;
      for(int k=0;k<10;k++){float fk=float(k)+.5,rr=sqrt(fk/10.),a=a0+fk*2.39996,w=exp(-1.6*rr*rr);
        acc+=tex(h+rad*rr*vec2(cos(a),sin(a)),lod)*w;ws+=w;}
      tr=acc/ws*lightAt(h,0.);
    }
    tr=tr*ab+uGem[G]*(1.-exp(-len*.018))*.07;}
    vec3 nw=uR*nn;
    float lit=pow(max(dot(nw,uLight),0.),3.);
    vec3 veil=vec3(.9,.925,.95)*(.6+.85*lit);
    tr=mix(tr,veil,(.075+.06*g)*fr+et*(uFrost>.12?0.:uEr.y));
    col=tr*(1.-F)+env(reflect(dw,nw),mix(.012,.12,min(uFrost*8.,1.))+.3*fr)*F*mix(1.,.42,gemK);
    {float eh=dot(eg,normalize(uLight.xy+1e-4))/.62;col*=1.-(uEq.w*et+uEq.x*esh+uEq.y*max(eh,0.))*(uEtchK-1.)*.5;col+=uEq.z*pow(max(-eh,0.),1.6)*(uEtchK-1.)*.5;}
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
      float u0=fract(uSS<4?.5+(ign(px)-.5)*.4+gS*.5:ign(px)+.5*hash(px*.37)+gS*.61803);vec3 acc=vec3(0.),ws=vec3(1e-4);
      for(int k=0;k<9;k++){if(k>=uNW)break;float l=(float(k)+u0)/float(uNW);
        vec3 w=vec3(exp(-pow((l-.12)/.2,2.))+.25*exp(-pow((l-1.)/.12,2.)),exp(-pow((l-.47)/.19,2.)),exp(-pow((l-.8)/.19,2.)));
        acc+=clearPath(p,d,n,uIor+uDisp*2.2*l)*w;ws+=w;}
      tr=acc/ws;tr.b=max(tr.b,max(tr.r,tr.g)*.8);tr.rg=min(tr.rg,tr.b*vec2(.55,.85));
    }else tr=clearPath(p,d,n,uIor);
    col=tr*(1.-F)+env(reflect(dw,uR*n),0.)*F;
  }
  float w=max(.42,uPxU*1.15);
  float gl=smoothstep(w,0.,e);
  vec3 bis=normalize(uR*(n+n2));
  col+=gl*(env(reflect(dw,bis),.14)*.2+.09)*(1.+1.6*gemK);
  return col;
}
vec3 tmL(vec3 c){vec3 x=max(c-.8,0.);return min(c,.8)+.2*(1.-exp(-x*5.));}
vec3 tm(vec3 c){return pow(tmL(c),vec3(1./2.2));}
float smp(vec2 off,float s,inout vec3 acc,inout vec3 accL,inout float nh){
  vec2 fc=gl_FragCoord.xy+off;
  vec2 P=uView.xy+vec2(fc.x/uRes.x,1.-fc.y/uRes.y)*uView.zw;
  vec3 cam=vec3(uCam.x,P.y,uCam.z);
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
  if(hit){setGlass(bg);gS=s;gFl=tex(uPivot.xy,7.)*.7;c=tmL(shadeGlass((cam-uPivot)*uR,dw*uR,best,bid,gl_FragCoord.xy));vv=visOf(bg);}
  if(vv<1.){
    vec3 L=lightAt(P,1.);
    if(!hit&&uCut>.5){accL+=L;return dot(L,vec3(.3,.55,.15));}
    vec3 pc=tmL(tex(P,uLod0)*L);c=hit?mix(pc,c,vv):pc;}
  acc+=c;if(hit)nh+=1.;
  return dot(c,vec3(.3,.55,.15));
}
void main(){
  gEL=max(0.,log2(uPxU*float(textureSize(uEtch,0).x)/uE.z)-1.);
  vec3 acc=vec3(0.),accL=vec3(0.);float nh=0.,n=0.,lo=9.,hi=-9.;
  vec2 jr=vec2(hash(gl_FragCoord.xy*.71),hash(gl_FragCoord.yx*1.37+3.1));
  for(int s=0;s<20;s++){
    vec2 off;
    if(s<4){
      if(s>=uSS)break;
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
    vec2 Pc=uView.xy+vec2(gl_FragCoord.x/uRes.x,1.-gl_FragCoord.y/uRes.y)*uView.zw;
    float cov=nh/n;vec3 gcol=nh>0.?pow(acc/nh,vec3(1./2.2)):vec3(0.);
    vec3 pl=tex(Pc,uLod0),L=nh<n?accL/(n-nh):vec3(1.),d0=tm(pl),f=tm(pl*L)/max(d0,vec3(1e-3));
    float a=clamp(1.-min(f.r,min(f.g,f.b)),0.,1.);
    vec3 bgc=d0*max(f-(1.-a),0.);
    float oa=cov+(1.-cov)*a,di=(ign(gl_FragCoord.xy+7.)-.5)/255.*step(.004,oa);outC=vec4(clamp(gcol*cov+(1.-cov)*bgc+di,0.,oa),oa);return;
  }
  outC=vec4(pow(acc/n,vec3(1./2.2))+(ign(gl_FragCoord.xy+7.)-.5)/255.,1.);
}