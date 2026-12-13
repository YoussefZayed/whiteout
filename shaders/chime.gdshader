shader_type spatial;
render_mode cull_disabled;
uniform sampler2D hammer:filter_linear_mipmap,repeat_enable;
instance uniform float ringing=0.;
instance uniform float selected=0.;
varying float energy;
void vertex(){
 energy=.23+ringing*2.41+selected*.87;
}
void fragment(){
 vec3 patina=texture(hammer,UV*vec2(3.,1.3)).rgb;
 float slope=abs(NORMAL.y);
 float band=smoothstep(.19,.24,abs(UV.y-1.11));
 float ridges=1.-smoothstep(.0,.077,abs(fract(UV.x*4.)-.5));
 float mark=abs(fract(UV.x*8.)-.5)*1.18+abs(UV.y-1.13)*2.57;
 float petal=1.-smoothstep(.019,.059,abs(mark-.47));
 float line=1.-smoothstep(.018,.051,abs(abs(UV.y-1.13)-.272));
 float gold=clamp(.39+band*.54-.69*patina.b+patina.g*.44+.26*slope,.0,1.);
 vec3 metal=mix(vec3(.011,.062,.087),vec3(.77,.373,.058),gold);
 metal*=.91+.24*patina.r;
 float glyph=max(line,petal);
 float enamel=max(ridges*.36,glyph);
 ALBEDO=mix(metal,vec3(.23,.88,.91),enamel);
 EMISSION=vec3(.049,.778,1.)*energy*(.38+glyph*3.42+smoothstep(1.61,1.68,UV.y)*1.6);
 ROUGHNESS=.254+patina.r*.242;
 METALLIC=.58;
 SPECULAR=.71;
}
