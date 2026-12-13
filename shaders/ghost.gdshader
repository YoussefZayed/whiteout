shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
#include "res://shaders/stride.gdshaderinc"
uniform float fade=1.;
void fragment(){
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.81);
 float ripple=.5+.5*sin(local.y*24.-clock*5.91+local.z*7.1);
 float bands=pow(ripple,8.);
 float highlight=.19*bands+.95*edge;
 vec3 ice=mix(vec3(.026,.249,.454),vec3(.307,.93,1.),highlight);
 ALBEDO=ice;
 EMISSION=ice*(.83+highlight*.68);
 ALPHA=(.29+.42*edge+.08*bands)*fade;
}
