shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,depth_test_disabled,fog_disabled;
uniform sampler2D screen: hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D depth: hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 sunpos;
uniform vec3 air;
uniform vec3 sunlight;
uniform float velocity;
uniform float veil;
uniform float time;
uniform float hit;
uniform float rush;
uniform float danger;
uniform float light;
uniform float twilight;
uniform float stage_night;
uniform float heat;
uniform bool ultra=true;
uniform int grade=3;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#include "res://shaders/web_lens.gdshaderinc"
#endif
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
float rnd(vec2 x){return fract(52.982*fract(dot(x,vec2(.06711056,.00583715))));}
float sky_at(vec2 uv) {
 return 1.-smoothstep(.000023,.00012,textureLod(depth,uv,0.).r);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 float z=texture(depth,uv).r;
 float ndc_depth=z;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc_depth=z*2.-1.;
#endif
 vec4 pos=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,ndc_depth,1.);
 float dist=length(pos.xyz)/max(.000001,pos.w);
 float j=rnd(FRAGCOORD.xy+fract(time)*546.);
 vec2 p=uv-.5;
 vec2 s=sunpos-uv;
 vec2 aspect=vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
 float edge=dot(p,p)*2.25;
 float radius=length(s*aspect);
 vec3 col=textureLod(screen,uv,0.).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 col=glass(uv,1./VIEWPORT_SIZE,z,pos,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,col,j,rnd(FRAGCOORD.xy));
#else
 // Small wavelength separation increases with lens radius.
 if(ultra){
  vec2 fringing=p*edge*(.00137+.0025*rush+.00041*velocity);
  col.r=textureLod(screen,uv+fringing,0.).r;
  col.b=textureLod(screen,uv-fringing,0.).b;
 }
#endif
 // The muzzle sits well inside the minimum focus distance. Gather
 // overlapping circles of confusion to soften its silhouette against snow.
 if(grade>0 && uv.y>.689 && abs(p.x)<.357){
  float nearField=smoothstep(.056,.142,z);
  vec2 border=vec2(.013/aspect.x,.014);
  float other=textureLod(depth,uv+vec2(0.,border.y),0.).r;
  other=max(other,textureLod(depth,uv+vec2(border.x,border.y*.45),0.).r);
  other=max(other,textureLod(depth,uv+vec2(-border.x,border.y*.45),0.).r);
  if(nearField>.015||other>.064){
   vec3 nearSum=vec3(0.);
   float total=.0;
   vec2 dir=vec2(cos(j*6.283),sin(j*6.283));
   int gather=grade==3?18:(grade==2?10:5);
   for(int i=0;i<gather;i++){
    float len=sqrt((float(i)+j)/float(gather));
    vec2 tap=uv+dir*len*border*1.55;
    dir=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369))*dir;
    vec3 sample_col=textureLod(screen,tap,0.).rgb;
    float valid=smoothstep(.066,.121,textureLod(depth,tap,0.).r);
    nearSum+=sample_col*valid;
    total+=valid;
   }
   col=mix(col,nearSum/max(1.,total),.89*min(1.,total/(float(gather)*.89)));
  }
 }
 float fog=(1.-exp(-dist*veil))*step(.0000001,z);
 fog=mix(fog,1.,smoothstep(358.,689.,dist));
 // In dense timber the distant skyline shares the same mist as the
 // farthest branches, even where there is no depth sample behind them.
 if(z<.0000001){
  vec3 dir=(INV_VIEW_MATRIX*vec4(normalize(pos.xyz),0.)).xyz;
  fog=.91*smoothstep(.009,.027,veil)*(1.-smoothstep(.087,.6,dir.y));
 }
 vec3 haze=air+sunlight*.35*exp(-radius*4.7);
 col=mix(col,haze,fog);
 if(radius<1.64&&light>.014&&grade>0){
  float shafts=0.;
  float visible=0.;
  int probes=grade==3?8:(grade==2?4:1);
  for(int i=0;i<probes;i++){
   float a=6.2831853*float(i)/float(probes);
   visible+=sky_at(sunpos+vec2(cos(a),sin(a))*.009/aspect);
  }
  visible/=float(probes);
  if(ultra){
   int taps=VIEWPORT_SIZE.y>1500.?16:28;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
   taps=VIEWPORT_SIZE.y>1500.?9:14;
#endif
   for(int i=0;i<taps;i++){
    float a=(float(i)+j)/float(taps);
    vec2 tap=uv+s*(1.-pow(1.-a,1.58))*.985;
    shafts+=sky_at(tap);
   }
   col+=sunlight*(.2212/float(taps))*shafts*exp(-radius*4.3)*(.55+.45*visible);
  }
  float fl=exp(-radius*4.6)*light*visible;
  float angle=atan(s.y,(s.x+.00001)*aspect.x);
  float beams=pow(abs(cos(angle*7.+.34)),88.)+.56*pow(abs(cos(angle*5.)),165.);
  vec3 tint=mix(sunlight,vec3(1.,.874,.624),.27);
  col+=tint*fl*(.121+(.48*beams+.14)*exp(-radius*8.));
  col+=tint*fl*.187*exp(-abs(s.y)*470.)*exp(-radius*8.);
  vec2 ghost=(p+(sunpos-.5)*.58)*aspect;
  float disk=length(ghost);
  col+=vec3(.33,.73,.75)*light*visible*.018*(1.-smoothstep(.016,.023,disk));
  col+=tint*fl*.079*exp(-radius*3.);
 }
 // Toe lift, restrained grain and cool occlusion keep moving shadows legible.
 float luma=dot(col,vec3(.24,.65,.11));
 float lightness=smoothstep(.01,.45,luma);
 col*=mix(vec3(.87,.962,1.079),vec3(1.02,1.,.949),lightness);
 col+=mix(vec3(.0025,.0038,.0087),vec3(.001,.003,.009),twilight);
 col*=1.-(.36+.07*velocity)*edge;
 col=mix(col,col*vec3(1.08,.87,.69)+vec3(.154,.025,.018),hit*edge);
 col+=edge*edge*(rush+heat*.102)*vec3(.112,.135,.16);
 col=mix(col,vec3(.74,.829,1.)*(1.-.56*stage_night),smoothstep(.3,1.48,danger)*(.26+.94*edge));
 col+=vec3(1.,.96,.87)*(.0031+.023*sqrt(max(0.,luma)))*(j-.5);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 // The compatibility renderer has already clipped the HDR shoulder.
 // Lift the toe and add the low-frequency scatter lost in that conversion.
 vec3 glint=sunlight*max(.0,light)*exp(-radius*3.06);
 col+=glint*(.077+.074*(1.-smoothstep(.0,.61,edge)));
 float shadow=1.-smoothstep(.038,.36,luma);
 col+=vec3(.006,.011,.024)*shadow*(1.-stage_night*.53);
 float silver=smoothstep(.28,.66,luma);
 col*=mix(vec3(.963,.974,1.031),vec3(1.,.963,.919),silver);
 col+=vec3(.052,.054,.066)*smoothstep(.2,.68,fog);
 col=max(col,vec3(.0));
 col=mix(col,vec3(dot(col,vec3(.29,.63,.08))),.087);
 col=pow(col,vec3(.561,.565,.547))*vec3(.994,.991,1.012);
 col-=.138*max(vec3(.0),col-.73);
#endif
 ALBEDO=max(col,vec3(0.));
}
