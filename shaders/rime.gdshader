shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
void fragment(){
 float rim=pow(1.-abs(dot(VIEW,NORMAL)),2.);
 float frost=texture(grain,UV*vec2(.053,.44)).b;
 float shine=pow(.5+.5*sin(UV.x*3.+.61*frost+UV.y),9.);
 vec3 core=mix(vec3(.008,.049,.144),vec3(.186,.54,.69),frost);
 vec3 reflection=vec3(.58,.89,1.)*(.24*rim+shine*.45+pow(UV.y,7.)*.28);
 ALBEDO=core+reflection;
 EMISSION=.44*core+reflection*.49;
 ROUGHNESS=.19;
 SPECULAR=.68;
}
