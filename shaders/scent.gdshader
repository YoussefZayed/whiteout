shader_type spatial;
render_mode blend_add,unshaded,depth_draw_never,cull_disabled;
uniform float clock=0.;
uniform int kind=0; // prints, rising draft, high draft, glacier, wing shadow
varying float life;
varying float key;
varying float energy;
varying float depth;
void vertex(){
 float r=INSTANCE_CUSTOM.r;
 float j=INSTANCE_CUSTOM.g;
 float k=INSTANCE_CUSTOM.b;
 float l=INSTANCE_CUSTOM.a;
 vec3 p=vec3(0.);
 vec2 sz=vec2(.027+.057*j*j);
 float t=fract(clock*(.52+j*.38)+r);
 float a=6.28318*(j+.476*t);
 key=j;
 life=sin(3.14159265*t);
 energy=1.;
 if(kind==0){
  float fade=1.-smoothstep(.1,.94,t);
  p=vec3((k-.5)*.72+.61*t*t,t*(.25+l*.56)+.06,(j-.5)*2.26+.19*sin(clock*2.+j*7.));
  sz*=.56+.19*sin(a);
  sz.y*=1.+.64*j;
  energy*=.36+.98*fade;
 }else if(kind==1){
  p=vec3((k-.5)*2.51+.23*sin(a*2.),.041+t*t*(.32+l*.9),5.77*(1.-t));
  energy=1.02;
  sz*=vec2(.63,1.37);
 }else if(kind==2){
  p=vec3((k-.5)*2.85+.44*sin(a),-1.4+2.84*t+.62*sin(a+2.*t),(l-.5)*2.31);
  sz*=vec2(.9,1.53);
  energy=1.27;
 }else if(kind==3){
  p=vec3((k-.5)*14.63,.13+t*t*(2.+l*6.4),(j-.5)*2.);
  sz*=vec2(.78,1.+l*2.);
 }else{
  p=vec3((k-.5)*(2.5+t*2.),.16+t*(.25+l*.89),.4-3.2*t);
  sz*=1.54;
  energy=.9;
 }
 vec4 eye=MODELVIEW_MATRIX*vec4(p,1.);
 depth=-eye.z;
 eye.xy+=VERTEX.xy*sz*4.8*(1.+min(.87,depth*.021));
 POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
 vec2 p=UV-.5;
 float d=dot(p,p);
 vec3 col=mix(vec3(1.,.295,.033),vec3(1.,.84,.42),key);
 if(kind==3)col=vec3(.19,.71,1.);
 if(kind==4)col=vec3(1.,.137,.011);
 float glow=exp(-d*28.)*.16+exp(-d*259.)*4.4;
 ALBEDO=col*life*energy*glow*smoothstep(.04,1.76,depth);
 ALPHA=1.;
}
