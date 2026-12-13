shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D vapour : filter_linear_mipmap;
uniform float clock=0.0;
uniform float night=0.0;
varying float alpha;
varying vec3 tint;
void vertex(){
 vec3 base=MODEL_MATRIX[3].xyz;
 float phase=INSTANCE_CUSTOM.y*6.283;
 float u=fract(INSTANCE_CUSTOM.x+INSTANCE_CUSTOM.y+clock*(.203+.05*INSTANCE_CUSTOM.y));
 float gust=sin(clock*1.43+phase+u*5.);
 vec3 p=base+vec3(9.0*u*u,6.2*u-.63*u*u,-3.68*u*u);
 p+=u*vec3(gust,sin(phase+u*7.3),cos(clock*1.82+phase));
 float radius=.64+u*(4.8+2.9*INSTANCE_CUSTOM.z);
 float r=phase+u*3.+INSTANCE_CUSTOM.w*4.;
 vec2 q=mat2(vec2(cos(r),sin(r)),vec2(-sin(r),cos(r)))*VERTEX.xy;
 vec4 view=VIEW_MATRIX*vec4(p,1.);
 view.xy+=q*radius;
 POSITION=PROJECTION_MATRIX*view;
 float dist=length(INV_VIEW_MATRIX[3].xyz-base);
 alpha=smoothstep(.0,.083,u)*(1.-smoothstep(.24,1.,u))*.381;
 alpha*=smoothstep(1.5,6.7,dist)*(1.-smoothstep(108.,179.,dist));
 tint=mix(vec3(.31,.357,.462),vec3(.992,.833,.707),u);
 tint=mix(tint,vec3(.193,.347,.617)*(.45+u),night);
}
void fragment(){
 ALBEDO=tint;
 ALPHA=texture(vapour,UV).a*alpha;
}
