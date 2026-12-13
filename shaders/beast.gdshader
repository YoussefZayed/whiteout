shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/stride.gdshaderinc"
void fragment(){
    if(!FRONT_FACING)NORMAL=-NORMAL;
    float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    vec3 c=fur_color*dye;
    float warmth=deer?.047:.027;
    vec3 tint=vec3(1.,.91,.78);
    if(material_index<.5){
        c*=1.+.085*layer;
        c*=1.-warmth*vec3(.62,.35,.0)*sin(local.z*14.+local.x*18.);
        ALBEDO=c;
        ROUGHNESS=.87;
        SPECULAR=.27;
        RIM=.12;
        if(luminous>.001){
            vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
            EMISSION=vec3(.22,.421,.836)*luminous*(.046+rim*.91)*smoothstep(-.08,.91,n.y-.44*n.x);
        }
        RIM_TINT=.68;
        BACKLIGHT=ALBEDO*(.055+.565*rim+.122*layer)*tint;
        if(foreleg||muzzle){
            ALBEDO*=.61;
            RIM=.063;
            BACKLIGHT=ALBEDO*.132;
        }
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        // WebGL's LDR backlight otherwise clips the whole coat to white.
        // Cool body shadows leave room for a thin warm edge in sunlight.
        if(!deer&&!foreleg&&!muzzle){
            float edge=smoothstep(.18,.83,rim+.13*layer);
            ALBEDO*=mix(vec3(.61,.71,.96),vec3(1.),edge);
            BACKLIGHT*=mix(vec3(.19,.24,.41),vec3(.98,.87,.68),edge);
            RIM=.082;
            EMISSION+=vec3(.025,.042,.08)*layer+edge*vec3(.24,.161,.084);
        }
        if(muzzle||foreleg){
            ALBEDO*=vec3(.79,.87,1.);
            EMISSION+=ALBEDO*vec3(.081,.139,.213);
        }
#endif
        if(!deer&&!foreleg&&!muzzle){
            vec3 socket=vec3((abs(local.x)-.084)/.048,(local.y-1.045)/.031,(local.z+.864)/.047);
            EMISSION+=vec3(.581,.046,.003)*luminous*exp(-dot(socket,socket)*1.73);
        }
    } else {
        ALBEDO=c;
        SPECULAR=.48;
        ROUGHNESS=.39;
        if(material_index>.5 && material_index<1.5 && local.z<-.969 && !deer && !foreleg){
            float glint=pow(max(0.,dot(NORMAL,normalize(vec3(-.31,.69,.748)))),8.);
            EMISSION=vec3(.03,.044,.068)*glint;
            ALBEDO+=vec3(.013,.014,.019)*(.16+.84*rim);
        }
        if(material_index>1.5){
            EMISSION=(material_index>2.5?vec3(1.,.696,.41):vec3(1.,.106,.012))*(.53+.77*luminous);
        }
    }
}
