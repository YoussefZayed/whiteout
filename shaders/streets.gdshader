shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float ice=0.;
varying vec3 world;
varying vec3 wn;
float hash(vec2 id){
 vec3 a=fract(id.xyx*vec3(.132,.138,.191));
 a+=dot(a,a.yxz+33.3);
 return fract((a.x+a.y)*a.z);
}
void vertex(){
 world=VERTEX;
 wn=NORMAL;
}
void fragment(){
 vec2 p=world.xz+world.y*vec2(.246,.732);
 vec4 swirl=texture(grain,p*.197);
 vec4 bank=texture(grain,p*.039);
 vec4 grit=texture(grain,p*1.41);
 vec4 rind=texture(grain,p*vec2(.853,.41)+.124*swirl.rg);
 float churn=COLOR.g+swirl.r*.58+bank.b*.291-.439;
 float road=smoothstep(.0,1.,churn);
 float trail=clamp(COLOR.a-.16,0.,1.)*(.51+.61*swirl.b);
 float shadow=COLOR.r;
 float depth=swirl.b+.28*swirl.g+.59*bank.r;
 float cliff=1.-smoothstep(.22,.74,wn.y+.27*(swirl.r-.5)+.17*bank.b);
 float cold=ice*(1.-smoothstep(.23,.73,bank.r))*(1.-shadow*.77);
 vec3 snow=mix(vec3(.461,.606,.852),vec3(.974,.991,1.),clamp(depth*.57,0.,1.));
 snow*=.899+.16*swirl.g+.107*(grit.a-.5);
 vec3 glazed=mix(vec3(.11,.249,.374),vec3(.369,.516,.699),rind.g);
 snow=mix(snow,glazed,cold);
 // In the busiest lanes the edges of worn basalt pavers show through.
 vec2 q=(p+vec2(.061,-.068)*(swirl.bg-.5))*vec2(.84,1.36);
 q.x+=.5*mod(floor(q.y),2.);
 float chip=hash(floor(q));
 vec2 unit=(.5-abs(fract(q)-.5))*vec2(1.19,.735);
 float joint=min(unit.x,unit.y)+.034*(grit.r-.5);
 float stone=smoothstep(.006,.049,joint);
 float fault=1.-smoothstep(.0,.036,abs(joint-.045));
 float scuff=road*(.37*bank.g+.41*swirl.r+.33*rind.b+.21*chip+.27*trail+.15*grit.r);
 float clear=smoothstep(.801,1.012,scuff);
 vec3 basalt=mix(vec3(.124,.137,.17),vec3(.35,.355,.38),chip)*(.741+.51*rind.r);
 basalt*=.7+.28*stone+.177*fault;
 snow*=1.-.078*road-.108*trail;
 snow=mix(snow,basalt,clear*(.24+.71*stone));
 vec3 ground=mix(snow,vec3(.049,.07,.121)*(.4+1.3*swirl.r),cliff);
 ground*=mix(vec3(1.),vec3(.52,.66,.811),shadow);
 float slip=clamp(cold+.24*trail+.63*clear,.0,1.);
 float h=depth*.019+.00064*grit.g+.0027*swirl.g+.143*cliff*swirl.r;
 h-=trail*.039;
 h+=(stone*.024+.029*rind.g-.058)*clear;
 ALBEDO=ground;
 EMISSION=COLOR.b*vec3(.452,.163,.046)*(.54+.641*grit.r);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.843,.833,.84))*.882;
 EMISSION*=vec3(1.,1.41,1.8);
 h+=.00118*grit.g+.003*swirl.g;
#endif
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
 float det=dot(dx,a);
 vec3 gradient=(dFdx(h)*a+dFdy(h)*b)*sign(det);
 NORMAL=normalize(NORMAL*max(abs(det),1e-9)-gradient);
 ROUGHNESS=mix(.734,.218,slip)-.079*smoothstep(.63,.73,grit.a);
 SPECULAR=.224+.124*slip;
 RIM=.027;
 RIM_TINT=.48;
}
