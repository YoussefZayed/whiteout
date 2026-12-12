shader_type spatial;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 wp;
varying vec3 wn;
uniform bool bark=false;
uniform bool snowcap=false;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec2 p=wp.xz+wp.y*vec2(.64,.39);
 vec4 n=texture(grain,p*vec2(.22,.27));
 vec4 d=texture(grain,p*1.02);
 float h=wn.y+.64*(n.r-.5)+.19*(d.g-.5);
 float snow=smoothstep(.38,.48,h);
 vec3 rock=vec3(.074,.086,.112)*(.32+1.1*n.r+.58*d.g);
 if(bark){
  float pattern=texture(grain,wp.xy*vec2(1.1,.28)+wp.zy*vec2(.68,.07)).b;
  rock=vec3(.085,.059,.051)*(.42+1.37*pattern);
  snow+=smoothstep(.69,.92,pattern)*.44;
 }
 if(snowcap)snow=1.;
 ALBEDO=mix(rock,vec3(.79,.86,.97)*(.79+.36*n.g),clamp(snow,0.,1.));
 ROUGHNESS=.84;
 NORMAL=normalize(NORMAL+(vec3(n.g,d.r,n.b)-.5)*.39);
}
