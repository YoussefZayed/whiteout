shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float ice=0.;
varying vec3 world;
varying vec3 wn;
void vertex(){
 world=VERTEX;
 wn=NORMAL;
}
void fragment(){
 vec2 p=world.xz+world.y*vec2(.42,.86);
 vec4 local=texture(grain,p*.26);
 vec4 broad=texture(grain,p*.025);
 vec4 detail=texture(grain,p*1.32);
 float drift=local.b+.24*local.g+.6*broad.r;
 float rock=1.-smoothstep(.38,.78,wn.y+.31*(local.r-.5)+.17*broad.b);
 float cold=ice*(1.-smoothstep(.25,.63,broad.r))*(1.-COLOR.r);
 vec3 snow=mix(vec3(.49,.61,.81),vec3(.96,.98,1.),clamp(drift*.57,0.,1.));
 snow*=.93+.12*local.g+.11*(detail.a-.5);
 snow=mix(snow,vec3(.084,.24,.38)+local.g*.09,cold);
 ALBEDO=mix(snow,vec3(.068,.083,.12)*(.4+1.3*local.r),rock);
 float height=drift*.014+.00035*detail.g+.002*local.g+rock*local.r*.15;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 height+=.00128*detail.g+.003*local.g;
 ALBEDO*=vec3(.87,.89,.98)*(.928+.158*detail.a);
#endif
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
 float det=dot(dx,a);
 vec3 grad=(dFdx(height)*a+dFdy(height)*b)*sign(det);
 NORMAL=normalize(NORMAL*max(abs(det),1e-9)-grad);
 ROUGHNESS=mix(.68,.16,cold)-.08*smoothstep(.63,.73,detail.a);
 SPECULAR=.18;
 RIM=.02;
 RIM_TINT=.48;
}
