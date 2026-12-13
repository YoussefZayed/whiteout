shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/stride.gdshaderinc"
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;

// Cast bronze underneath a windward cap of snow. A brushed band on the
// shoulder catches the rim of the evening sun even on the unlit side.
void fragment(){
 if (!FRONT_FACING) NORMAL=-NORMAL;
 vec3 n=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
 vec3 flank=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if (dot(flank,NORMAL)<0.) flank=-flank;
 NORMAL=normalize(mix(NORMAL,flank,.73));
 vec2 q=local.zy+local.x*vec2(.53,.79);
 vec3 a=texture(grit,q*2.82).rgb;
 vec3 fine=texture(grit,q*21.7).rgb;
 float jade=smoothstep(.347,.704,a.r*.71+fine.b*.18+.21*a.g);
 float layer0=smoothstep(.30,.59,n.y+.58*(a.b-.5)+.23*(fine.r-.5));
 vec3 metal=mix(vec3(.224,.081,.026),vec3(.024,.156,.139),jade);
 float neck=abs(local.z+local.y*.47+.052+abs(local.x)*.234);
 float band=(1.-smoothstep(.047,.054,neck))*smoothstep(.51,.57,local.y);
 float line=(1.-smoothstep(.004,.008,abs(neck-.067)))*smoothstep(.54,.61,local.y);
 float gap=1.-smoothstep(.002,.012,abs(neck-.027));
 metal=mix(metal,vec3(.932,.426,.097),band+line);
 metal*=.68+.44*fine.g+.12*a.r-.11*gap;
 if (material_index>.5) {
  layer0=0.;
  metal=vec3(.052,.022,.014);
 }
 float light=material_index>1.5 ? 1. : .0;
 ALBEDO=mix(metal,vec3(.765,.849,.977)*(.7+.53*fine.b),layer0);
 ROUGHNESS=mix(.388+.17*a.g,.81,layer0);
 METALLIC=.62*(1.-layer0);
 SPECULAR=.51;
 EMISSION=vec3(1.,.396,.083)*(3.51*light+.48*line+.124*band)*(1.-layer0);
 RIM=.18*(1.-layer0);
}
