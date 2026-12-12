shader_type spatial;
render_mode cull_disabled;
uniform sampler2D image:filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool far_tree=false;
varying float bias;
void vertex(){
 bias=COLOR.r;
}
void fragment(){
 vec4 t=texture(image,UV);
 if(t.a<.34){discard;}
 float snow=smoothstep(.31,.89,t.r);
 vec3 leaf=mix(vec3(.019,.043,.06),vec3(.77,.86,1.)*t.r,snow)*bias;
 ALBEDO=leaf;
 ROUGHNESS=.87;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
 NORMAL=normalize(mix(NORMAL,up,far_tree?.67:.44));
 BACKLIGHT=leaf*.32;
}
