shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
uniform sampler2D frost:filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying float edge;
uniform float clock=0.;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 edge=UV.y;
}
void fragment(){
 vec2 uv=vec2(world.x+.418*world.z,world.y);
 vec4 n=texture(frost,uv*vec2(.192,.036)-vec2(.0,clock*.061));
 vec4 d=texture(frost,uv*.36);
 float cut=abs(n.b+.115*d.g-.52);
 float vein=(1.-smoothstep(.0,.026,cut));
 float wisp=(1.-smoothstep(.0,.56,edge+.31*n.r-.2));
 float mask=smoothstep(.0,.71,edge+.6*n.b-.18);
 ALBEDO=mix(vec3(.126,.395,.483),vec3(.86,.96,1.),vein);
 EMISSION=vec3(.163,.637,.87)*(.41+vein+pow(n.b,3.)*.86);
 ROUGHNESS=.13;
 ALPHA=(.21+.51*vein+n.r*.16)*mask;
}
