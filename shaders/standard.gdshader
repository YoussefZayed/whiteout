shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric:repeat_enable,filter_linear_mipmap;
uniform float clock;
varying float fold;
varying float style;
varying float panel;
void vertex(){
 vec3 p=VERTEX;
 float a=p.x*.17+p.z*.13;
 float wave=clock*4.21+a+UV.y*9.86;
 float flap=sin(wave)*.61+.16*sin(2.1*wave+UV.x*1.34)+.27*sin(clock*6.38+a-UV.y*19.);
 fold=flap;
 style=COLOR.b;
 panel=COLOR.r;
 if(panel>.1){
  VERTEX+=NORMAL*(.021+.098*UV.y)*(.48*flap+.4*sin(UV.x*6.1+a+clock*2.14));
  VERTEX.y+=.04*UV.y*flap;
 }else{
 VERTEX+=vec3(1.,.14,-.66)*UV.y*COLOR.g*1.57*(.87+flap);
 VERTEX+=NORMAL*(.081+.04*UV.y)*sin(UV.x*16.6+UV.y*6.1+clock*2.87+a);
 VERTEX.y+=.11*UV.y*flap;
 }
}
void fragment(){
 if (!FRONT_FACING)NORMAL=-NORMAL;
 vec2 q=vec2(UV.x-.5,(UV.y-.37)*2.34);
 vec3 grit=texture(fabric,UV*vec2(2.,6.)).rgb;
 if(panel<.1 && UV.y>1.-.23*(1.-2.*abs(q.x))+.03*(grit.b-.5))discard;
 float sun=1.-smoothstep(.153,.162,length(q));
 sun=max(sun,1.-smoothstep(.009,.018,abs(length(q)-.241)));
 float slash=abs(abs(q.x)-.271+q.y*.51);
 float stripe=(1.-smoothstep(.023,.03,slash))*step(.132,q.y)*step(q.y,.52);
 float inlay=max(max(sun,stripe),1.-smoothstep(.007,.016,abs(abs(q.x)-.443)));
 if(panel>.1){
  vec2 p=vec2((round((panel-.31)/.167)+UV.x-2.)*.563,UV.y-.54);
  float ring=1.-smoothstep(.013,.022,abs(length(p)-.321));
  float peak=abs(p.y-.121+abs(p.x)*1.19);
  inlay=max(ring,(1.-smoothstep(.031,.04,peak))*step(abs(p.x),.203));
  inlay=max(inlay,1.-smoothstep(.012,.029,abs(UV.y-.912)));
 }
 vec3 dye=mix(vec3(.797,.029,.008),vec3(.986,.134,.014),grit.g);
 if(style>.72)dye=vec3(.012,.176,.233);
 vec3 col=mix(dye,vec3(.956,.687,.322),inlay);
 ALBEDO=col*(.789+.18*fold+.25*grit.b);
 ROUGHNESS=.83;
 BACKLIGHT=col*.87;
 EMISSION=col*(.122+.28*inlay);
}
