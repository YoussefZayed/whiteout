shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
varying float shade;
void vertex(){shade=INSTANCE_CUSTOM.x;}
void fragment(){
 vec2 p=UV*2.-1.;
 float d=length((p-vec2(.0,.26))*vec2(1.5,1.85));
 for(int i=0;i<4;i++){
  float a=float(i)-1.5;
  vec2 q=p-vec2(a*.405,-.61+.107*a*a);
  d=min(d,length(q*vec2(5.48,4.)));
 }
 ALBEDO=mix(vec3(.064,.082,.18),vec3(.24,.32,.48),smoothstep(.2,.9,d))*shade;
 ALPHA=(1.-smoothstep(.58,1.08,d))*.55;
}
