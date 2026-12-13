shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never;
uniform sampler2D dust:filter_linear_mipmap,repeat_enable;
uniform float clock;
instance uniform float amount=0.;
instance uniform float saved=0.;
instance uniform float style=0.;
varying float k;
varying float w;
varying float t;
varying vec3 world;
void vertex(){
 k=amount; w=saved; t=style;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float line(float value,float width){return 1.-smoothstep(.0,width,abs(value));}
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 vec3 grain=texture(dust,world.xz*.86+clock*.035).rgb;
 float ink=.49+grain.g*.93;
 float bite=grain.r-.5;
 float edge=r+.034*bite;
 vec3 light;
 float heat;
 if(t<.5){
  // Six curved flights of feathers close toward the impact.
  float sectors=a*.95492966+.131*k;
  float curl=sectors+.241*r*r;
  float quill=fract(curl);
  float vane=.827-.071*quill;
  float arc=exp(-abs(edge-vane)*44.)*smoothstep(.0,.46,quill);
  float threads=abs(fract((curl+edge*.46)*13.)-.5);
  float feather=1.-smoothstep(.021,.207,abs(edge-vane));
  feather*=smoothstep(.17,.57,quill)*line(threads,.29);
  float front=(1.-k)*.812;
  float pulse=line(edge-front,.042)+.24*line(edge-front,.141);
  float loops=line(edge-.872,.032)*(.48+.33*sin(a*3.11+clock));
  float cut=1.-smoothstep(.012,.051,abs(fract(curl+.5)-.5));
  heat=.84*arc+.747*feather+loops+cut*line(edge-.782,.166)+1.05*pulse;
  heat+=.123*k*exp(-r*r*2.);
  light=mix(vec3(1.,.058,.009),vec3(1.,.27,.034),pulse*.41+k*.22);
  heat*=1.18+.74*k;
 }else{
  // Interlaced broken strokes distinguish a scent seal from a strike.
  float curve=sin(a*4.+.16*sin(clock*1.36));
  float height=.709+.073*curve;
  float knot=line(edge-height,.021)+line(edge+height-1.418,.018);
  float stem=line(edge-.817,.017)+line(edge-.868,.009);
  float diamond=abs(abs(fract(a*1.27323954)-.5)*.51+abs(edge-.728)-.126);
  float rune=line(diamond,.02);
  heat=(knot*.49+rune*1.13+stem*.79+.141*exp(-abs(edge-.73)*9.))*(.87+k);
  light=mix(vec3(1.,.101,.006),vec3(1.,.601,.16),w);
 }
 ALBEDO=light*heat*ink;
 ALPHA=1.-smoothstep(.932,.994,r);
}
