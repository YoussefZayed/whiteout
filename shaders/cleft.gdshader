shader_type spatial;
render_mode cull_disabled;
uniform sampler2D veins:filter_linear_mipmap,repeat_enable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec4 strata=texture(veins,p.xy*.073+p.z*.067);
 vec4 flake=texture(veins,p.xz*.43+p.y*.213);
 vec4 bend=texture(veins,UV*vec2(.112,.76)+vec2(.0,.034*flake.g));
 float h=max(.0,UV.y);
 float cover=exp(-h*3.5);
 float map=.24*strata.b+.57*bend.r+.11*flake.b;
 float thin=1.-smoothstep(.001,.013,abs(map-.546));
 float chip=1.-smoothstep(.005,.1,abs(map-.537));
 vec3 strataColor=mix(vec3(.015,.056,.116),vec3(.063,.302,.481),bend.g+strata.g*.23);
 vec3 milk=vec3(.17,.51,.86)*thin+vec3(.22,.38,.56)*chip;
 float snow=1.-smoothstep(.0,.018,h-.007*(strata.r+.17));
 vec3 ice=(strataColor+milk*.36)*(.45+.87*flake.r);
 ALBEDO=mix(ice,vec3(.79,.87,.97)*(.79+.38*flake.b),snow);
 vec3 deep=vec3(.014,.082,.172);
 EMISSION=mix(deep,vec3(.049,.265,.45)*(.41+.52*bend.g)+milk*.63,cover)*(1.-snow);
 ROUGHNESS=.219+snow*.41;
 SPECULAR=.55;
}
