shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock;
varying vec3 tint;
void vertex(){
 // The stream uses a two-part timestamp. Half precision instance attributes
 // in Compatibility still have sub-frame precision several minutes in.
 float elapsed=clock-(INSTANCE_CUSTOM.r+INSTANCE_CUSTOM.g*4.);
 int style=int(INSTANCE_CUSTOM.b+.5);
 float seed=INSTANCE_CUSTOM.a;
 float life=.273+seed*.59;
 float t=clamp(elapsed/life,0.,1.);
 bool plume=style==2;
 bool large=style>=6;
 vec3 scale=vec3(.044,.14,.034)*(.46+1.39*seed);
 tint=vec3(2.9,1.86,.68);
 if(plume){
  scale=vec3(.117,.414,.029);
  tint=mix(vec3(.007,.013,.029),vec3(.134,.139,.217),NORMAL.x*.51+.42);
 }else if(large){
  scale=vec3(.41,.69,.32)*(.38+seed);
  float edge=clamp(NORMAL.y*.32+.51+NORMAL.z*.18,0.,1.);
  tint=style==6?mix(vec3(.036,.171,.39),vec3(.79,1.19,1.62),edge):mix(vec3(.028,.011,.046),vec3(.41,.029,.013),edge);
 }else if(style==1)tint=vec3(2.14,.139,.026);
 else if(style==3)tint=vec3(1.5,1.65,1.81);
 else if(style==4)tint=vec3(.41,1.03,1.89);
 else if(style==5)tint=vec3(.22,.47,.92)+vec3(.82,1.49,1.86)*max(.0,NORMAL.x+.38);
 float size=(1.-smoothstep(.04,1.,t))*step(.0,elapsed);
 vec3 chip=VERTEX*scale*size;
 float roll=seed*91.+12.*t;
 chip.xy=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*chip.xy;
 vec3 drift=MODEL_MATRIX[1].xyz*(life*t)*(1.-.37*t);
 drift.y-=life*life*t*t*(plume?4.12:11.2);
 vec3 center=MODEL_MATRIX[3].xyz+drift;
 chip*=smoothstep(.34,large?1.98:.81,distance(center,CAMERA_POSITION_WORLD));
 vec3 p=center+normalize(MODEL_MATRIX[0].xyz)*chip.x
                             +normalize(MODEL_MATRIX[1].xyz)*chip.y
                             +normalize(MODEL_MATRIX[2].xyz)*chip.z;
 POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.));
}
void fragment(){
 ALBEDO=tint;
}
