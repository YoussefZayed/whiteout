shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform sampler2D veil : filter_linear_mipmap,repeat_enable;
uniform float clock=0.;
instance uniform float style=0.;
instance uniform float strength=1.;
varying float kind;
varying float power;
varying float distance_to_eye;
void vertex(){
 kind=style;
 power=strength;
 vec4 center=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
 distance_to_eye=-center.z;
 float height=style>1.5 ? 8. : 29.;
 center.y+=VERTEX.y*height+.5*height;
 float twist=sin(clock*1.12+VERTEX.y*5.)*.34+.12*cos(VERTEX.y*17.+clock*2.);
 center.x+=VERTEX.x*(6.34+5.*VERTEX.y)+twist;
 POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
 vec2 p=UV;
 vec2 n=texture(veil,vec2(p.x*.6,p.y*.74+clock*.092)).br;
 float x=abs(p.x-.5+.017*(n.x-.5)+.014*sin(p.y*38.+clock*1.3));
 float halo=exp(-x*9.7)*.41;
 float core=exp(-x*73.)+exp(-x*262.)*1.1;
 float trail=sin(p.y*28.+clock*1.47)*.128*(.13+.94*p.y);
 float curl=exp(-abs(p.x-.5+trail+.091*(n.y-.5))*141.);
 float sky=smoothstep(.0,.671,p.y)*(1.-smoothstep(.922,1.,p.y));
 float dim=smoothstep(2.,23.,distance_to_eye);
 float luminance=(halo+core*.672+curl*.38)*sky*(.18+1.21*n.x+.39*n.y);
 vec3 gold=vec3(1.,.521,.087);
 vec3 light=kind<.5?vec3(1.,.116,.013):kind>1.5?vec3(.122,.808,1.):gold;
 ALBEDO=light*luminance*(.16+dim*.95)*power;
 ALPHA=1.;
}
