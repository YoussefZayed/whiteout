shader_type spatial;
render_mode cull_disabled,unshaded,blend_add,depth_draw_never;
varying float k;
void vertex(){
 vec4 pos=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
 float wobble=sin(TIME*4.4+INSTANCE_CUSTOM.y*5.2);
 k=(.91+.09*wobble)*(1.-smoothstep(49.,135.,-pos.z));
 pos.xy+=VERTEX.xy*INSTANCE_CUSTOM.x*4.35;
 pos.z+=.44;
 POSITION=PROJECTION_MATRIX*pos;
}
void fragment(){
 vec2 uv=UV-.5;
 float r=length(uv);
 float soft=exp(-r*10.)*(1.-smoothstep(.35,.5,r));
 ALBEDO=vec3(1.,.396,.112)*(soft*.837+exp(-r*32.)*.49)*k;
 ALPHA=1.;
}
