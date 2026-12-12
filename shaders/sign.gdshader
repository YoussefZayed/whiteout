shader_type spatial;
render_mode blend_add,unshaded,depth_draw_never,cull_disabled;
uniform float clock;
uniform float mode=0.;
varying float seed;
void vertex(){
 seed=INSTANCE_CUSTOM.r;
}
void fragment(){
 vec2 p=UV*2.-1.;
 float r2=dot(p,p);
 float strength=exp(-r2*5.);
 vec3 col=vec3(1.,.49,.139);
 if(mode<1.){
   float d=length((p-vec2(.0,.21))*vec2(2.2,2.87));
   for(int i=0;i<4;i++){
    float a=float(i)-1.5;
    vec2 q=p-vec2(a*.246,-.331+.071*a*a);
    d=min(d,length(q*vec2(9.,6.65)));
   }
   strength=.52*(1.-smoothstep(.35,1.32,d))+.118*exp(-r2*1.94);
 }else if(mode>1.5)col=vec3(1.,.22,.038);
 ALBEDO=col*strength;
 ALPHA=.754+.24*sin(clock*4.+seed);
}
