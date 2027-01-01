#version 300 es
precision highp float;precision highp int;
const int MAXP=44,MAXS=14;
uniform vec2 uRes;uniform vec4 uView;
uniform vec3 uCam,uLight;
const int MAXG=1;
uniform vec4 uPl[MAXP];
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
float gEL=0.,gS=0.;bool gClr=false;
vec3 gFl;
vec4 pl(int i){return uPl[i];}
void setGlass(int g){G=g;uNP=uNPs[g];uPivot=uPiv[g];uR=uRs[g];}
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vnoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
uniform vec3 uPap;
vec3 lightAt(vec2 p,float detail){
  vec3 m=vec3(1.);
  for(int g=0;g<uNG;g++){if((uOnly!=-1&&g!=uOnly)||g==uSkip||visOf(g)<=0.)continue;
    vec4 b=uBnd[g];vec3 piv=uPiv[g];
    mat3 R=uRs[g];
    vec3 o3=(vec3(p,0.)-piv)*R,d3=uLight*R;
    float t=-o3.z/d3.z;if(t<0.||distance(p,b.xy)>b.z+piv.z*1.8+60.)continue;
    vec2 q=o3.xy+t*d3.xy;
    float sd=-1e9;int ns=(uNPs[g]-2)/3;
    for(int i=0;i<ns;i++){vec4 P=uPl[2+3*i];sd=max(sd,dot(P.xy,q)-P.w);}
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
  for(int i=0;i<5;i++){
    vec3 k=vec3(.92,.94,1.)*10.,L=normalize(vec3(-.5,-.62,.6));vec3 z=vec3(.5,.3,1.);
    if(i==1){k=vec3(.9,.93,1.)*14.;L=normalize(vec3(.95,.12,.3));z=vec3(.09,.55,1.);}
    if(i==2){k=vec3(.96,.9,1.)*6.;L=normalize(vec3(-.25,.95,.22));z=vec3(.6,.1,1.);}
    if(i==3){k=vec3(4.4,4.6,5.4);L=normalize(vec3(.22,-.16,.96));z=vec3(.2,.2,1.5);}
    if(i==4){k=vec3(1.,.98,.94)*70.;L=normalize(vec3(-.3,-.38,.87));z=vec3(.035,.035,.5);}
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
  vec3 c,cutL=vec3(0.);vec2 px=gl_FragCoord.xy;
  vec3 o,d,p,n,n2,nn,spec=vec3(0.),ws=vec3(1e-4);vec2 eg=vec2(0.);float e=1e9,et=0.,esh=0.,fq=0.,fr=0.,g=0.,F0=0.,gemK=0.,u0=0.;bool frosted=false,matte=false,mono=false;
  if(hit){
    setGlass(bg);gS=s;gFl=uPap*.7;o=(cam-uPivot)*uR;d=dw*uR;
  p=o+d*best;n=pl(bid).xyz;
  frosted=n.z>.9;
  n2=n;nn=n;
  for(int i=0;i<uNP;i++){if(i==bid)continue;
    vec4 f=pl(i);float s=f.w-dot(f.xyz,p),c=dot(n,f.xyz);
    float de=s/sqrt(max(1.-c*c,1e-4));if(de<e){e=de;n2=f.xyz;}}
  F0=pow((uIor-1.)/(uIor+1.),2.);gemK=step(.01,uGem[G].r+uGem[G].g+uGem[G].b);
  if(frosted){
    vec2 eu=(p.xy+uBnd[G].xy-uE.xy)/uE.zw,ed=vec2(.2)/uE.zw;
    vec2 eL=normalize(uLight.xy+1e-4),el=vec2(0.);float es=0.;
    for(int i=0;i<7;i++){vec2 u=i==1?vec2(ed.x,0.):i==2?vec2(-ed.x,0.):i==3?vec2(0.,ed.y):i==4?vec2(0.,-ed.y):i==5?-eL*uEr.z*.9/uE.zw:i==6?-eL*uEr.z*1.7/uE.zw:vec2(0.);
      float v=edp(textureLod(uEtch,eu+u,gEL).r)*uEtOn;if(i==0)et=v;else if(i==1)el.x+=v;else if(i==2)el.x-=v;else if(i==3)el.y+=v;else if(i==4)el.y-=v;else es+=v;}
    esh=et*(1.-.5*es);
    eg=el*uEp.z;eg*=min(1.,.62/max(length(eg),1e-4))*uEr.z;
    fq=mix(uFrost,uFrost>.12?.015:uEr.x,et);
    fr=min(fq*2.5,1.);
    g=vnoise(p.xy*1.7)*.6+vnoise(p.xy*5.3)*.4;
    nn=normalize(n+vec3((vec2(vnoise(p.xy*3.1+7.),vnoise(p.xy*3.1+19.))-.5)*.1*fr+eg*mix(.3,.55,min(uFrost*8.,1.))*uEtchK,0.));
  }
  matte=frosted&&!(fq<.02&&uDisp>1e-4);mono=matte||uDisp<=1e-4;
    u0=fract(uSS<4?.5+(ign(px)-.5)*.4+gS*.5:ign(px)+.5*hash(px*.37)+gS*.61803);
  }
  for(int k=hit?0:uNW;k<=uNW;k++){
    bool bare=k==uNW;vec2 h=P;vec3 w=vec3(1.),ab=w,glow=vec3(0.);
    if(bare){if(hit)break;}
    else{
      if(mono&&k>0)continue;
      float l=(float(k)+u0)/float(uNW);
      if(!mono)w=vec3(exp(-pow((l-.12)/.2,2.))+.25*exp(-pow((l-1.)/.12,2.)),exp(-pow((l-.47)/.19,2.)),exp(-pow((l-.8)/.19,2.)));
      float len,ior=mono?uIor:uIor+uDisp*2.2*l;vec3 pe,dx=exitTrace(p-(matte?n:nn)*2e-3,refract(d,nn,1./ior),ior,len,pe);
      vec3 pw=uPivot+uR*pe,dxw=uR*dx;ab=exp(-len*uAbs[G]);glow=uGem[G]*(1.-exp(-len*.018))*.07;
      if(dxw.z>-1e-3){spec+=(env(dxw,matte?.4:.06)*ab*(matte?vec3(1.):vec3(.6,1.2,2.6))+glow*(matte?1.:2.2))*w;ws+=w;continue;}
      h=pw.xy-pw.z/dxw.z*dxw.xy;
    }
    vec3 lt=vec3(1.);if(!(bare&&gClr))lt=lightAt(h,matte&&!bare?0.:1.);
    if(bare)cutL=lt;else{spec+=(uPap*lt*ab+glow)*w;ws+=w;}
  }
  if(hit){
    if(!mono){spec/=ws;spec.b=max(spec.b,max(spec.r,spec.g)*.8);spec.rg=min(spec.rg,spec.b*vec2(.55,.85));}
    vec3 col;
  float F=F0+(1.-F0)*pow(1.-max(-dot(d,nn),0.),5.);
  vec3 tr=spec,nw=uR*nn,mir=vec3(0.),mi2=vec3(0.);
  for(int k=0;k<2;k++){if(k==1&&e>=max(.42,uPxU*1.15))break;vec3 m=env(reflect(dw,k==0?nw:normalize(uR*(n+n2))),k==1?.14:frosted?mix(.012,.12,min(uFrost*8.,1.))+.3*fr:0.);if(k==0)mir=m*F;else mi2=m;}
  if(frosted){
    float lit=pow(max(dot(nw,uLight),0.),3.);
    vec3 veil=vec3(.9,.925,.95)*(.6+.85*lit);
    tr=mix(tr,veil,(.075+.06*g)*fr+et*(uFrost>.12?0.:uEr.y));
    col=tr*(1.-F)+mir*mix(1.,.42,gemK);
    {float eh=dot(eg,normalize(uLight.xy+1e-4))/.62;col*=1.-(uEq.w*et+uEq.x*esh+uEq.y*max(eh,0.))*(uEtchK-1.)*.5;col+=uEq.z*pow(max(-eh,0.),1.6)*(uEtchK-1.)*.5;}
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
    c=tmL(col);acc+=c;nh+=1.;
  }else{accL+=cutL;c=cutL;}
  return dot(c,vec3(.3,.55,.15));
}
void main(){
  gEL=max(0.,log2(uPxU*float(textureSize(uEtch,0).x)/uE.z)-1.);
  vec3 acc=vec3(0.),accL=vec3(0.);float nh=0.,n=0.,lo=9.,hi=-9.;
  vec2 jr=vec2(hash(gl_FragCoord.xy*.71),hash(gl_FragCoord.yx*1.37+3.1));
  int S=uSS<4?uSS:20;for(int s=0;s<S;s++){
    vec2 off;
    if(s<4){
      gClr=uSS<4&&s>0&&nh<.5&&lo>.9999;
      off=uSS==1?vec2(0.):s==0?vec2(.125,.375):s==1?vec2(-.375,.125):s==2?vec2(.375,-.125):vec2(-.125,-.375);
    }else{
      if(s==4&&!(uSS>=4&&(hi-lo>.035||(nh>0.&&nh<n))))break;
      int k=s-4;vec2 cell=vec2(float(k-4*(k/4)),float(k/4));
      off=(cell+fract(jr+vec2(hash(cell+jr),hash(cell.yx+jr*1.9))))/4.-.5;
    }
    float y=smp(off,float(s),acc,accL,nh);n+=1.;
    if(s<4){lo=min(lo,y);hi=max(hi,y);}
  }
  vec2 Pc=uView.xy+vec2(gl_FragCoord.x/uRes.x,1.-gl_FragCoord.y/uRes.y)*uView.zw;
  float cov=nh/n;vec3 gcol=nh>0.?pow(acc/nh,vec3(1./2.2)):vec3(0.);
  vec3 pl=uPap,L=nh<n?accL/(n-nh):vec3(1.),d0=tm(pl),f=tm(pl*L)/max(d0,vec3(1e-3));
  float a=clamp(1.-min(f.r,min(f.g,f.b)),0.,1.);
  vec3 bgc=d0*max(f-(1.-a),0.);
  float oa=cov+(1.-cov)*a,di=(ign(gl_FragCoord.xy+7.)-.5)/255.*step(.004,oa);outC=vec4(clamp(gcol*cov+(1.-cov)*bgc+di,0.,oa),oa);
}