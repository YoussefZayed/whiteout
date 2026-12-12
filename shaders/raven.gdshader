shader_type spatial;
render_mode cull_disabled;
uniform float clock;
instance uniform float offset;
instance uniform float charge;
instance uniform float king;
varying float shade;
varying float side;
varying float edge;
varying vec3 local;
void vertex(){
 float t=clock*(10.56-king*3.6)+offset;
 float phase=sin(t);
 vec3 p=VERTEX;
 float x=abs(p.x);
 side=sign(p.x);
 shade=UV.x;
 edge=clamp(fract(UV.y)*3.,0.,1.);
 p.y+=.042*sin(t-1.83);
 if(UV.y>.9){
  float a=.09+.813*phase+.21*cos(t*2.-.716);
  float b=.143+.772*sin(t-.87)-.07*cos(t*2.-.9);
  a*=1.-charge*.58;
  b*=1.-charge*.47;
  float u=min(1.,x);
  float v=max(0.,x-1.);
  p.x=side*(u*cos(a)+v*cos(b));
  p.y+=u*sin(a)+v*sin(b)+p.z*.165*cos(t-.83)*min(1.,x);
  p.z+=.138*x*cos(t+.16)+v*.118*sin(t*2.-p.z*4.);
  float angle=side*mix(a,b,smoothstep(.9,1.1,x));
  NORMAL.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*NORMAL.xy;
 }else{
  p.y+=.066*sin(t*.68+1.2)*smoothstep(.41,.98,-p.z);
 }
 VERTEX=p;
 local=p;
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 float rim=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
 vec3 color=mix(vec3(.009,.008,.016),vec3(.101,.149,.191),shade*shade);
 color+=vec3(.027,.015,.024)*sin(local.x*21.+local.z*18.)*edge;
 ALBEDO=max(vec3(.004),color);
 ROUGHNESS=.36+edge*.26;
 SPECULAR=.46;
 vec3 sun=vec3(1.,.105,.017);
 float halo=pow(max(0.,1.-distance(local,vec3(.098*side,.245,.595))*5.),3.);
 float heart=pow(max(0.,1.-length((local-vec3(0.,.02,.344))*vec3(5.6,4.7,3.2))),.73);
 EMISSION=vec3(.074,.141,.212)*rim+sun*(halo*(3.+charge*1.8)+heart*(.81+charge*5.9)+edge*charge*.12);
 if(shade>1.)EMISSION=sun*(shade>2.5?10.:3.7);
}
