shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform float blue;
void fragment(){
 vec2 uv=UV;
 vec4 raw=texture(grain,uv*vec2(.042,.112));
 vec4 detail=texture(grain,uv*vec2(.47,.818));
 vec4 strata=texture(grain,uv.yx*vec2(.14,.053)+raw.r*.075);
 float sediment=fract(raw.g+strata.b*.93+detail.g*.162);
 float seam=uv.y+.34*(raw.r-.5)+.068*(detail.g-.5);
 float vein=exp(-abs(seam)*6.)*(.51+.9*sediment);
 float snow=smoothstep(.3,.52,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y+.57*(strata.r-.5)+.4*(raw.b-.5));
 vec3 stone=mix(vec3(.069,.081,.106),vec3(.062,.241,.374),blue)*(.43+.26*sediment+raw.r*.72+detail.g*.32);
 ALBEDO=mix(stone,vec3(.91,.912,1.)*(.78+detail.g*.28),snow);
 ALBEDO=mix(ALBEDO,vec3(.971,.818,.535),vein*.68);
 EMISSION=vec3(1.,.478,.16)*vein*.68;
 SPECULAR=.22+blue*.23;
 ROUGHNESS=.72-.34*blue;
 NORMAL=normalize(NORMAL+vec3(raw.g-.5,strata.r-.5,detail.g-.5)*.68);
}
