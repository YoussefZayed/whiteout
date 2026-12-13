shader_type spatial;
render_mode blend_add,cull_disabled,unshaded,depth_draw_never;
instance uniform float age=1.;
instance uniform float hot;
instance uniform float seed;
instance uniform float breadth;
instance uniform float silk=0.;
varying float front;
varying float trail;
varying float strand;
void vertex(){
 float f=UV.x;
 float arm=COLOR.r*2.;
 float len=min(56.,length(MODEL_MATRIX[2].xyz));
 float sw=seed+9.7*f+arm*2.01;
 vec2 curl=vec2(cos(sw),sin(sw));
 vec2 path=vec2(sin(f*TAU+seed),cos(f*5.+seed));
 float spread=mix(.045,.194,hot);
 float radius=arm<.5?mix(.091,.455,hot):mix(.054,.141,hot);
 vec2 axis=abs(arm-1.)<.2?vec2(.0,1.):vec2(1.,.0);
 float envelope=sin(f*PI);
 float width=(radius*(.25+envelope*1.72)+f*breadth*.36)*(1.+f*1.63);
 VERTEX.xy=envelope*(path*.18+curl*spread*(arm+.53)*min(3.4,len*.16));
 VERTEX.xy+=curl*age*.103*arm+axis*width*(2.*UV.y-1.);
 front=age*1.68+.08;
 strand=arm<.5?1.:.48;
 trail=1.-smoothstep(.49,.94,age);
}
void fragment(){
 float x=abs(UV.y-.5)*2.;
 float lag=front-UV.x;
 float segment=smoothstep(-.12,.014,lag)*(1.-smoothstep(.0,.54,lag));
 float head=exp(-lag*lag*941.);
 float broad=1.-smoothstep(.02,1.,x);
 float body=pow(broad,3.3);
 vec3 fresh=mix(vec3(.118,.38,.81),vec3(.72,.94,1.),body);
 vec3 fire=mix(vec3(.73,.077,.013),vec3(1.,.49,.09),body);
 ALBEDO=mix(fresh,fire,hot)*(broad*.19+body*(.51+2.97*head))*strand;
 ALPHA=trail*(segment+.35*head);
 if(silk>.5){
  ALBEDO=mix(vec3(.03,.56,.72),vec3(.39,1.04,1.47),body)*strand*(.5+head*2.5);
  ALPHA=(body+.142*broad)*(.75+.25*sin(41.*UV.x-24.*front));
 }
}
