shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 n;
void vertex(){
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 gaze=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec2 uv=UV*vec2(.010,.028);
 vec4 field=texture(grain,uv);
 vec2 bend=vec2(sin(.7*UV.y+.31*UV.x)*.12+field.g,.54*field.r);
 vec4 grit=texture(grain,uv*13.+bend*.31);
 float shift=field.b+.32*grit.r;
 vec4 glaze=texture(grain,uv.yx*vec2(6.2,2.3)+vec2(shift*.084,.0));
 vec4 inner=texture(grain,uv*2.14+vec2(.032*gaze.y,.061*gaze.z)*shift);
 vec4 skin=texture(grain,uv*vec2(17.,8.)+inner.gr*.32);
 float fracture=.4*skin.b+.22*grit.b+.8*inner.r;
 float white=1.-smoothstep(.002,.021,abs(fracture-.755));
 float seam=glaze.b+.08*field.g+.04*grit.b+.014*inner.r;
 float fresnel=pow(abs(2.*fract(seam*2.63)-1.),23.);
 float band=pow(.5+.5*sin(39.*shift+4.*grit.b),13.);
 float chimney=pow(.5+.5*sin(UV.x*.22+UV.y*.296+.77*glaze.g+field.r),6.);
 float scatter=pow(max(.0,.57*field.r+.84*inner.r),3.);
 float bright=smoothstep(.52,.98,COLOR.r)*(.61+.39*sin(UV.x*.183+field.b));
 vec3 deep=vec3(.006,.019,.068)+vec3(.017,.18,.29)*inner.r;
 vec3 glass=mix(deep,vec3(.061,.578,.746),scatter*.75);
 float rim=pow(1.-abs(dot(gaze,n)),3.);
 vec3 cracks=vec3(.246,.712,.903)*(.197*white+.076*band+.21*fresnel+.057*grit.b);
 vec3 radiance=vec3(.014,.142,.366)*(.054+scatter)+vec3(.21,.698,.827)*bright*scatter*(.39+chimney)+vec3(.19,.455,.731)*chimney*(.083+.61*COLOR.r*COLOR.b);
 ALBEDO=glass+cracks;
 NORMAL=normalize(NORMAL+.19*vec3(grit.g-.5,skin.r-.5,0.));
 EMISSION=radiance+cracks*(.171+.27*bright)+vec3(.091,.308,.518)*rim*.23;
 ROUGHNESS=.196+.39*field.r;
 SPECULAR=.76;
}
