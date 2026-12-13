shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock=0.;
varying vec3 place;
varying vec3 up;
varying float variation;
varying flat int kind;
float hash(vec2 a){
 vec3 v=fract(a.xyx*vec3(.1213,.1031,.1137));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
float stroke(float t,float w,float blur){return 1.-smoothstep(w,w+blur,abs(t));}
void vertex(){
 place=VERTEX;
 up=NORMAL;
 kind=int(floor(COLOR.r*16.+.5));
 variation=COLOR.b;
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec2 uv=UV;
 vec2 face=min(uv,UV2-uv);
 float border=min(face.x,face.y);
 vec3 rock=texture(grain,(place.xz+vec2(.545,.771)*place.y)*.087).rgb;
 vec4 n=texture(grain,uv*vec2(.39,.32)+variation);
 vec4 grit=texture(grain,(uv+variation)*2.12);
 vec3 col=vec3(.079,.098,.137);
 vec3 shine=vec3(0.);
 float rough=.69;
 float metallic=.0;
 float snow=0.;
 float h=.002*(grit.g-.5);
 float v=variation*.17+.893;
 float lip=1.-smoothstep(.006,.038,border);
 float fillet=1.-smoothstep(.004,.018,border+.011*(grit.r-.5));
 float w=max(.002,fwidth(uv.x)+fwidth(uv.y));
 // Dressed basalt with split faces and ice packed in the mortar.
 if(kind==0 || kind==4){
  vec2 q=uv*vec2(.684,1.56)+.029*(rock.xy-.5)+.046*(n.bg-.5);
  q.x+=.5*mod(floor(q.y),2.);
  float noise=hash(floor(q)+variation);
  vec2 edge=(.5-abs(fract(q)-.5))*vec2(1.47,.639);
  float joint=min(edge.x,edge.y)+.027*(grit.b-.5);
  float m=smoothstep(.003,.042,joint);
  float fleck=smoothstep(.48,.61,n.r+.11*grit.b);
  col=kind==0?mix(vec3(.049,.061,.074),vec3(.171,.186,.205),noise):
              mix(vec3(.342,.34,.321),vec3(.727,.681,.576),noise);
  col*=.56+.31*fleck+.43*rock.r;
  col=mix(vec3(.023,.026,.038)+.042*n.g,col,.29+.71*m);
  col+=vec3(.085,.102,.117)*stroke(joint-.044,.002,w+.005);
  h+=.032*m+.025*n.r+.021*rock.g;
  snow+=.49*(1.-m)*smoothstep(.5,.73,n.b)+.21*smoothstep(.75,.82,grit.g);
  rough=.86;
 }else if(kind==1 || kind==2 || kind==5 || kind==11){
  // Grain follows the length of the beam, including the rafters.
  vec2 wood=UV2.x>UV2.y?uv.yx:uv;
  float stripe=wood.x/.264+.021*n.b;
  float crack=1.-smoothstep(.006,.041,abs(fract(stripe)-.5));
  float plank=hash(vec2(floor(stripe+.5),variation));
  vec4 rings=texture(grain,wood*vec2(1.14,.129)+variation);
  float fiber=.5+.5*sin(143.*wood.x+33.*rings.r+6.*grit.g);
  vec3 base=vec3(.107,.056,.031)*(.45+.42*rings.b+.86*plank+.44*fiber);
  vec3 paint=kind==2?vec3(.469,.041,.021):kind==11?vec3(.023,.131,.148):base;
  float wear=clamp(.87*fillet+.78*smoothstep(.65,.84,rock.r+.28*rings.g+.08*grit.b),0.,1.);
  col=mix(paint*(.72+.47*n.g+.17*fiber),base+vec3(.08,.041,.02),wear);
  if(kind==5)col+=vec3(.046,.038,.023);
  col*=1.-crack*.57;
  h+=.011*rings.g+.0009*fiber-.015*crack;
  rough=.56+.36*wear;
 }else if(kind==3 || kind==9 || kind==10 || kind==8){
  metallic=kind==9?.39:.71;
  rough=.27+.31*rock.g;
  vec3 bronze=mix(vec3(.561,.255,.066),vec3(.864,.579,.232),grit.r);
  float patina=smoothstep(.52,.81,n.b*.65+grit.g*.12+rock.r*.32);
  col=mix(bronze,vec3(.132,.211,.193),patina);
  if(kind==8 || kind==10)col=vec3(.044,.057,.089)*(.73+.61*n.r);
  if(kind==8){
   float pc=.5+.5*sin(uv.x*20.);
   h+=pc*.032;
   col*=.65+pc*.75;
   rough=.61;
  }
  if(kind==9){
   shine=vec3(1.42,.495,.046)*(.41+.58*grit.a);
   col=mix(col,vec3(.966,.32,.055),.85);
  }else if(kind==3)shine=vec3(.166,.073,.009)*(.31+lip);
  h+=.003*n.r;
 }else if(kind==6 || kind==12){
  vec2 unit=abs(fract(uv*vec2(2.53,1.78))-.5);
  float slat=smoothstep(.417,.465,max(unit.x,unit.y));
  vec3 fire=mix(vec3(1.,.187,.032),vec3(1.,.635,.216),.31+.65*n.g);
  col=fire*(1.-slat)*.61+vec3(.036,.014,.006);
  // Light filters through shoji from a hearth below the window. The
  // deep side and top frames cast an interior shadow on the paper.
  vec2 pane=uv/max(vec2(.01),UV2);
  float shutter=smoothstep(.0,.31,pane.x)*smoothstep(.0,.37,1.-pane.x);
  shutter*=smoothstep(.02,.35,1.-pane.y);
  float flame=sin(clock*3.93+variation*61.)*.035+sin(clock*9.4+variation*36.)*.019;
  float inside=.31+.52*shutter+.18*pane.y+flame;
  shine=fire*(.39+1.58*variation)*(1.-.79*slat)*inside;
  shine*=vec3(1.,.72+.26*shutter,.54+.31*shutter);
  col*=inside;
  if(kind==12)shine=fire*3.43;
  rough=.29;
  h-=slat*.03;
 }else if(kind==13){
  float band=.5+.5*sin(place.y*17.+n.b*3.1+rock.r*1.17);
  float fissure=stroke(rock.b-.516+.09*(n.b-.5),.019,.036);
  float pale=smoothstep(-1.4,-.08,place.y);
  col=mix(vec3(.014,.058,.164),vec3(.081,.35,.535),band*.33+n.g*.53+.099*rock.b);
  col=mix(col,vec3(.401,.821,.918),fissure*.639+pale*.212);
  float abyss=smoothstep(-5.51,-.14,place.y);
  col*=.134+.866*abyss;
  shine=vec3(.009,.124,.241)*(.184+.27*band+fissure+.79*pale)*abyss;
  snow=pale*pale*.478;
  rough=.192;
  h+=.027*n.g+.02*band;
 }else if(kind==14){
  // The roof is planked over joists. Melt and foot traffic expose dark
  // wood in wind-scoured patches. Raised seams give scale at speed.
  float seam=uv.x*2.38+.021*(n.b-.5);
  float end=uv.y*.257+hash(vec2(floor(seam),variation));
  vec2 groove=abs(fract(vec2(seam,end))-.5);
  float cut=1.-smoothstep(.434,.493,max(groove.x,groove.y));
  float wood=texture(grain,uv*vec2(.88,.086)+variation).g;
  col=mix(vec3(.024,.021,.035),vec3(.238,.159,.104),wood*cut);
  col+=.086*grit.g;
  float bank=texture(grain,place.xz*vec2(.119,.064)).g;
  float frost=.34*bank+.32*n.b+.14*grit.b+.37*rock.r+.074*cut;
  snow=smoothstep(.41,.602,frost);
  snow=max(snow,1.-smoothstep(.0,.51,border));
  h+=.023*cut+.008*wood+.054*snow+.028*n.r;
  rough=.473;
 }else if(kind==15){
  vec3 ice=mix(vec3(.031,.19,.332),vec3(.423,.78,.955),n.g);
  col=ice*(.59+.43*rock.r);
  float rim=pow(clamp(1.-abs(dot(VIEW,NORMAL)),0.,1.),2.);
  shine=vec3(.064,.181,.328)*(.478+rim*1.71+grit.b*.22);
  rough=.178;
  h+=.003*n.b;
 }else if(kind==16){
  float rib=smoothstep(.28,.481,abs(fract((place.y+.013*n.g)*14.)-.5));
  vec3 paper=mix(vec3(.64,.073,.009),vec3(1.,.586,.146),.27+.66*n.g);
  col=paper*(.9-.48*rib);
  shine=col*(1.92+.224*sin(clock*3.11+place.x+place.z)+.077*sin(clock*8.23+place.x));
  rough=.81;
 }else if(kind==7){
  snow=1.;
  h+=.014*n.r;
 }
 float edge=smoothstep(.0,.026,border);
 h+=edge*.008;
 float bright=pow(max(.0,up.y),3.);
 if(kind!=6&&kind!=12&&kind!=9&&kind<14){
  snow+=smoothstep(.54,.922,bright+.43*(n.r-.5)+.37*(rock.b-.5)+fillet*.39)*(.68+.29*rock.r);
  snow+=.66*smoothstep(.61,.875,n.b+grit.r*.18)*(1.-smoothstep(.07,.74,max(.0,place.y)));
 }
 snow=clamp(snow,.0,1.);
 vec3 powder=mix(vec3(.55,.69,.91),vec3(.992,.993,1.),.17+.43*rock.r+.52*n.g);
 col=mix(col*(.9+.1*edge)+fillet*.029,powder*(.97+.08*grit.b),snow);
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
 float det=dot(dx,a);
 vec3 grad=(dFdx(h)*a+dFdy(h)*b)*sign(det);
 NORMAL=normalize(NORMAL*max(abs(det),1e-9)-grad);
 ALBEDO=col*(.38+.62*COLOR.g)*v;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.807,.812,.84));
 if(kind==6||kind==12)shine*=vec3(1.,1.31,1.84);
 if(kind==3)shine+=vec3(.069,.033,.009);
#endif
 EMISSION=shine;
 ROUGHNESS=mix(rough,.71,snow);
 METALLIC=metallic*(1.-snow);
 SPECULAR=.38;
}
