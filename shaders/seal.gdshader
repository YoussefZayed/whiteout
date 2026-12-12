shader_type spatial;
render_mode cull_disabled;
uniform sampler2D frost:filter_linear_mipmap,repeat_enable;
uniform float clock;
instance uniform float fracture=0.;
instance uniform float heat=0.;
varying vec3 p;
varying float gloss;
varying float flash;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 gloss=fracture;
 flash=heat;
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec2 uv=p.xz*vec2(.191,.237)+p.y*vec2(.084,.154);
 vec3 detail=texture(frost,uv*1.23).rgb;
 float ridge=texture(frost,uv*.47).b;
 float r=fract((uv.x+uv.y+.39*ridge+.123*detail.b)*3.1);
 float edge=1.-smoothstep(.006,.037,abs(r-.5));
 float grain=pow(max(.0,1.-abs(detail.r-.5)*7.9),3.);
 float vein=.27*grain+edge*1.41;
 float rim=pow(1.-max(.0,dot(NORMAL,VIEW)),2.51);
 float beat=.77+.36*sin(clock*3.+p.y*2.37);
 vec3 obsidian=mix(vec3(.014,.025,.067),vec3(.153,.035,.042),detail.r);
 float snow=smoothstep(.73,.97,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y+.33*(detail.r-.5));
 ALBEDO=mix(obsidian,vec3(.46,.61,.8),snow);
 EMISSION=(vec3(.76,.024,.003)*(.093+.93*vein+rim*.361)*(beat+1.23*gloss)+flash*vec3(.885,.738,.362))*(1.-snow*.86);
 ROUGHNESS=.161+.39*detail.g+.22*snow;
 SPECULAR=.64;
}
