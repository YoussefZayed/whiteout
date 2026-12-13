// Compatibility receives an LDR screen texture and reverse-Z depth.
// Camera-relative reprojection gives the browser version a physical shutter
// even without the velocity attachment used by the desktop compositor.
uniform mat4 previous_view;
uniform vec3 lens;

float luma601(vec3 color){return dot(color,vec3(.299,.587,.114));}
vec3 edge_filter(vec2 uv,vec2 px,vec3 center){
 vec3 a=textureLod(screen,uv+px*vec2(-.75,-.75),0.).rgb;
 vec3 b=textureLod(screen,uv+px*vec2(.75,-.75),0.).rgb;
 vec3 c=textureLod(screen,uv+px*vec2(-.75,.75),0.).rgb;
 vec3 d=textureLod(screen,uv+px*vec2(.75,.75),0.).rgb;
 vec4 l=vec4(luma601(a),luma601(b),luma601(c),luma601(d));
 float hi=max(max(l.x,l.y),max(l.z,l.w));
 float lo=min(min(l.x,l.y),min(l.z,l.w));
 float contrast=max(hi,luma601(center))-min(lo,luma601(center));
 float strength=smoothstep(.035,.215,contrast);
 vec2 tangent=vec2(l.z+l.w-l.x-l.y,l.x+l.z-l.y-l.w);
 tangent=clamp(tangent/(min(abs(tangent.x),abs(tangent.y))+.067),vec2(-3.3),vec2(3.3))*px;
 vec3 along=.5*(textureLod(screen,uv-.32*tangent,0.).rgb+textureLod(screen,uv+.32*tangent,0.).rgb);
 return mix(center,.58*along+.105*(a+b+c+d),strength*.86);
}
float contact_tap(vec2 uv,float center,float inv_radius,vec2 coeff){
 float tap=textureLod(depth,uv,0.).r;
 float diff=(center-1./max(.00001,dot(coeff,vec2(tap,1.))))*inv_radius;
 return diff*inversesqrt(1.+diff*diff)*(1.-smoothstep(1.56,6.1,abs(diff)));
}
float contact_shadow(vec2 uv,vec2 px,float z,vec2 coeff,float noise){
 // Opposed horizons cancel on inclined roofs, but add at a corner.
 vec2 spoke=vec2(cos(noise*3.14159),sin(noise*3.14159));
 float shade=.0;
 for (int i=0;i<5;i++){
  float t=(float(i)+.77)*.2;
  float span=.051+.77*t*t;
  vec2 delta=spoke*px*clamp(span/(z*px.y*1.62),1.41,41.);
  float a=contact_tap(uv+delta,z,1./span,coeff);
  float b=contact_tap(uv-delta,z,1./span,coeff);
  shade+=max(.0,a+b-.095);
  spoke=mat2(vec2(.362358,.932039),vec2(-.932039,.362358))*spoke;
 }
 return 1.-min(.39,shade*.126)*(1.-smoothstep(34.,67.,z));
}
vec3 glass(vec2 uv,vec2 px,float rev,vec4 pos,mat4 proj,mat4 inv,vec3 original,float j,float seed){
 if(grade<=1)return original;
 vec3 center=edge_filter(uv,px,original);
 float z=-pos.z/max(.00001,pos.w);
 vec4 old=proj*previous_view*pos;
 vec2 shift=vec2(0.);
 if(lens.x>.0&&old.w>.0001){
  shift=(old.xy*.5/old.w+.5-uv)*lens.x*smoothstep(.47,.97,z);
 }
 float extent=length(shift/px)*px.y;
 float cap=.052+.029*rush;
 shift*=cap/max(extent,cap);
 float coc=min(.026,max(max(.0,1./z-1.45)*.008,abs(1./z-1./lens.y)*lens.z));
 float width=max(min(extent,cap),coc)/px.y;
 vec3 col=center;
 if(!ultra){
  // Four taps only at fast-moving silhouettes. Keep the sense of speed
  // without the depth gather and local occlusion of the full shutter.
  if(width>1.2){
   vec2 tap=shift*.133;
   vec3 pair=textureLod(screen,uv+tap,0.).rgb+textureLod(screen,uv-tap,0.).rgb;
   vec3 ends=textureLod(screen,uv+tap*2.68,0.).rgb+textureLod(screen,uv-tap*2.68,0.).rgb;
   col=mix(center,.28*pair+.22*ends,.68*smoothstep(1.2,6.4,width));
  }
  return col;
 }
 if(width>.65){
  int taps=clamp(4+int(width*.23),5,12);
  vec3 total=center*1.14;
  float w=1.14;
  vec2 spoke=vec2(cos(j*6.2831853),sin(j*6.2831853));
  for(int i=0;i<taps;i++){
   float t=(float(i)+j)/float(taps);
   vec2 pt=uv+shift*(t-.47)+spoke*px/px.y*sqrt(fract(t*3.71))*(coc+px.y*.24);
   spoke=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369))*spoke;
   float other=textureLod(depth,pt,0.).r;
   float near=smoothstep(.049,.351,(other-rev)/max(.00012,rev));
   float weight=(1.-.41*abs(2.*t-1.))*(1.-.85*near);
   total+=textureLod(screen,pt,0.).rgb*weight;
   w+=weight;
  }
  col=mix(center,total/w,smoothstep(.58,1.91,width));
 }
 if(z>.48&&z<67.){
  vec2 coeff=vec2(2.*inv[2][3],inv[3][3]-inv[2][3]);
  float shade=contact_shadow(uv,px,z,coeff,seed);
  col*=vec3(shade*shade*.26+.74*shade,shade,mix(shade,1.,.132));
 }
 return col;
}
