shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
instance uniform float amount=0.;
instance uniform float saved=0.;
instance uniform float style=0.;
varying float k;
varying float w;
varying float t;
void vertex(){
 k=amount; w=saved; t=style;
}
void fragment(){
 vec2 p=UV-.5;
 float r=length(p)*2.;
 float a=atan(p.y,p.x+.0001);
 float glow=exp(-abs(r-.844)*33.)+.116*exp(-abs(r-.846)*7.);
 float detail=1.-smoothstep(.39,.48,abs(sin(a*8.+k*.583)));
 float dial=exp(-abs(r-.76)*57.)*detail;
 float pulse=exp(-abs(r-.728*(1.-k))*32.);
 float flicker=pow(abs(sin(a*8.-TIME*4.)),5.)*exp(-abs(r-.885)*36.);
 float heat=glow*.81+dial*.66+flicker*.57;
 if(t<.5)heat+=pulse*1.37+.26*k*exp(-r*r*2.);
 else heat+=.21*exp(-r*r*3.);
 vec3 ink=mix(vec3(1.,.071,.006),vec3(1.,.58,.123),w);
 if(t>1.5)ink=vec3(.217,.763,1.);
 ALBEDO=ink*heat*(1.24+.93*k);
 ALPHA=1.-smoothstep(.92,1.,r);
}
