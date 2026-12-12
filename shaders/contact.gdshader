shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
varying vec2 shade;
void vertex(){
 shade=INSTANCE_CUSTOM.ra;
}
void fragment(){
 vec2 p=UV*2.-1.;
 float body=exp(-dot(p,p)*4.38);
 vec2 paws=(abs(p)-vec2(.152,.276))*vec2(6.25,4.56);
 float feet=exp(-dot(paws,paws)*1.49);
 ALBEDO=vec3(.018,.04,.1)*shade.x;
 ALPHA=(.372*body+.283*feet)*shade.y;
}
