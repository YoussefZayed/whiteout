shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flecks:filter_linear_mipmap,repeat_enable;
uniform float fracture=0.;
varying vec3 wp;
varying vec3 n;
varying vec3 self;
void vertex(){
 self=VERTEX;
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec2 uv=vec2(wp.x+wp.z*.69,wp.y*.42+wp.z*.04);
 vec4 ore=texture(flecks,uv*.038);
 vec4 detail=texture(flecks,uv*.34);
 float seam=smoothstep(.47,.494,ore.r+.055*detail.g)*(1.-smoothstep(.498,.51,ore.r+.055*detail.g));
 float frozen=smoothstep(.28,.59,n.y+ore.r*.22+detail.g*.11);
 float inner=clamp(.45+.35*self.y-.33*ore.b+.16*n.x,0.,1.);
 vec3 ice=mix(vec3(.012,.073,.17),vec3(.15,.58,.84),inner);
 ice=mix(ice,vec3(.018,.026,.047)*(.64+inner),fracture);
 ALBEDO=mix(ice*(.45+.62*ore.g),vec3(.88,.92,.97)*(.8+.2*detail.g),frozen);
 EMISSION=ice*((.10+seam*.48)*(.45+.55*inner));
 EMISSION+=vec3(.95,.108,.038)*fracture*seam*(1.-frozen);
 ROUGHNESS=.19+.5*frozen;
 SPECULAR=.49;
 RIM=.071;
 RIM_TINT=.56;
}
