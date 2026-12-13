shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never;
uniform sampler2D soft_tex:filter_linear_mipmap;
uniform sampler2D billow:filter_linear_mipmap;
uniform int mode=0;
uniform float clock=0.;
uniform float amount=1.;
uniform float motion=0.;
uniform vec3 light=vec3(1.);
uniform sampler2D depth_tex:hint_depth_texture,filter_nearest;
varying float plane_depth;
varying float opacity;
varying float seed;
varying float sun;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 seed=INSTANCE_CUSTOM.x;
 float size=INSTANCE_CUSTOM.y;
 opacity=INSTANCE_CUSTOM.z*amount;
 vec2 q=VERTEX.xy;
 vec3 eye=INV_VIEW_MATRIX[3].xyz;
 if(mode==0){
  vec3 box=vec3(31.,17.,31.);
  vec3 offset=vec3(clock*(1.1+seed)+sin(clock+seed*56.)*.7,clock*(-1.62+seed),clock*.6);
  p=mod(p-eye+offset+box*.5,box)-box*.5+eye;
  float d=length(p-eye);
  opacity*=smoothstep(.18,1.45,d)*(1.-smoothstep(12.,15.4,d));
 }else if(mode==1){
  q=mat2(vec2(cos(seed),sin(seed)),vec2(-sin(seed),cos(seed)))*q;
 }
 vec4 pos=VIEW_MATRIX*vec4(p,1.);
 if(mode==0||mode==3){
  vec2 line=normalize(pos.xy+vec2(.001));
  float f=mode==3?2.5:4.4;
  q+=line*dot(line,q)*motion*f*smoothstep(.06,1.,length(pos.xy)/max(1.,-pos.z));
 }
 sun=pow(max(0.,dot(normalize(p-eye),normalize(vec3(.33,.13,-1.)))),8.);
 plane_depth=-pos.z;
 pos.xy+=q*size;
 POSITION=PROJECTION_MATRIX*pos;
}
void fragment(){
 vec2 p=UV-.5;
 float r2=dot(p,p);
 if(r2>.29) discard;
 float val=1.;
 vec3 tint=light;
 if(mode==0||mode==3){
  val=exp(-r2*32.);
  float glitter=sin(seed*312.21+clock*7.);
  tint*=(1.53+4.5*pow(abs(glitter),9.)+1.7*sun);
 }else if(mode==2){
  vec2 idx=vec2(mod(floor(seed*.25),2.),mod(floor(seed*.125),2.));
  vec2 curl=vec2(sin(3.*UV.y+clock*.72+seed),sin(7.*UV.x+clock*.55-seed))*.026;
  vec2 at=UV+curl;
  at.x=mix(at.x,1.-at.x,step(.0,sin(3.*seed)));
  vec4 cloud=texture(billow,(idx+clamp(at,.001,.999))*.5);
  float shade=cloud.g;
  float thickness=cloud.b;
  float skyLight=smoothstep(.28,.93,1.-UV.y);
  float g=.89*cloud.r+.91*shade;
  // Light collects on individual curls. The shelf below stays in the
  // valley's cool shadow even as the upper edge catches the sun.
  vec3 blue=vec3(.213,.344,.628)*(.47+g*.43+.26*skyLight);
  vec3 rim=vec3(1.,.863,.615)*(.071+1.24*g+.58*sun*thickness);
  tint=light*(blue+rim*(.19+.708*skyLight)+.063*sun);
  tint=tint/(vec3(1.)+tint*vec3(.256,.294,.39));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
  // Transparent snow is composited after the opaque scene's colour
  // conversion. Restore the diffuse skylight in the bottom of the plume.
  float noon=smoothstep(.07,.52,max(light.x,light.y));
  tint=sqrt(max(tint,vec3(0.)));
  tint+=vec3(.126,.175,.234)*noon;
  tint=mix(tint,vec3(dot(tint,vec3(.24,.66,.1))),.26*noon);
#endif
  val=cloud.a;
 }else{
  float a=texture(soft_tex,UV*.82+.1).a;
  val=texture(soft_tex,UV).a*(.76+.39*a);
  tint*=.58+val*.42+sun*.66;
  tint+=light*vec3(.37,.22,.02)*sun;
 }
 if(val*opacity<.0025)discard;
 float depth=texture(depth_tex,SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 depth=depth*2.-1.;
#endif
 vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
 float fade=smoothstep(.0,mode==2?5.2:mode==1?.482:.052,-scene.z/scene.w-plane_depth);
 ALPHA=clamp(val*opacity*fade,0.,1.);
 ALBEDO=tint;
}
