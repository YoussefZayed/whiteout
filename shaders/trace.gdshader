shader_type spatial;
render_mode blend_add,cull_disabled,unshaded,depth_draw_never;
instance uniform float age;
instance uniform float hot;
varying float strength;
varying float front;
varying float trail;
varying float strand;
void vertex(){
 front=age*1.81-.016;
 strand=COLOR.r;
 trail=1.-smoothstep(.43,.94,age);
 VERTEX+=NORMAL*age*.255*COLOR.b;
}
void fragment(){
 float x=abs(UV.y-.5)*2.;
 float lag=front-UV.x;
 float segment=smoothstep(-.10,.014,lag)*(1.-smoothstep(.0,.37,lag));
 float head=exp(-lag*lag*1411.);
 float broad=1.-smoothstep(.02,1.,x);
 float body=pow(broad,3.3);
 vec3 fresh=mix(vec3(.126,.316,.57),vec3(.663,.85,1.),body);
 vec3 fire=mix(vec3(.73,.077,.013),vec3(1.,.49,.09),body);
 ALBEDO=mix(fresh,fire,hot)*(broad*.13+body*(.31+2.83*head))*strand;
 ALPHA=trail*(segment+.24*head);
}
