shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ground:filter_linear,repeat_disable;
uniform vec3 roam;
uniform bool deer=false;
uniform bool foreleg=false;
uniform bool muzzle=false;
uniform bool herd=false;
uniform float clock=0.;
uniform sampler2D bones:filter_linear,repeat_disable;

instance uniform float gait=0.;
instance uniform float fly=0.;
instance uniform float curl=0.;
instance uniform float arc=.47;
instance uniform float rest=0.;
instance uniform float glance=0.;
instance uniform float coat=1.;
instance uniform float spirit=0.;

varying float dye;
varying float luminous;
varying float layer;
varying vec3 local;
varying float material_index;
varying vec3 fur_color;

// Interpolate a link palette vertically in time. Horizontal texel centres
// are the two transformation rows for each articulated joint.
vec4 row(float column, float frame) {
    return textureLod(bones, vec2((column+.5)/48.,(frame+.5)/107.), 0.);
}

vec4 pose(float column,float frame,float blend,float alt) {
    vec4 tr = row(column, frame);
    if(blend>.001) tr=mix(tr,row(column,alt),blend);
    return tr;
}
void vertex(){
    vec3 p=VERTEX;
    local=p;
    layer=COLOR.a;
    material_index=UV.x;
    dye=herd?INSTANCE_CUSTOM.y:coat;
    luminous=spirit;
    fur_color=COLOR.rgb;
    if(muzzle){
        if(material_index>.5 && p.z<-.243){
            p.y+=.025*max(0.,1.-abs(p.x)*3.5);
            fur_color=vec3(.042,.054,.074);
        }
        fur_color*=.51+.42*smoothstep(.131,.26,-p.z);
    }else if(foreleg){
        material_index=UV.y;
        layer=.13;
        float wrist=smoothstep(.308,.417,-p.z);
        float toes=smoothstep(.411,.501,-p.z);
        float hinge=curl*(wrist+.41*toes);
        mat2 paw=mat2(vec2(cos(hinge),sin(hinge)),vec2(-sin(hinge),cos(hinge)));
        p.zy=vec2(-.354,0.)+paw*(p.zy+vec2(.354,0.));
        NORMAL.zy=paw*NORMAL.zy;
        p.x*=1.+.38*abs(curl)*toes;
        fur_color=vec3(.762,.741,.717)*UV.x;
        if(UV.y>.5)fur_color=vec3(.024);
    }else{
        float t=herd?fract(clock*3.05+INSTANCE_CUSTOM.r):fract(gait);
        float frame=t*64.;
        float blend=fly;
        float alt=65.+clamp(arc,0.,1.)*16.;
        if(rest>.001){
            alt=82.+24.*fract(clock*.268+gait*.04);
            blend=rest;
        }
        float a=floor(UV2.x)*2.;
        float b=floor(UV2.y)*2.;
        float ratio=clamp(fract(UV2.x)*2.,0.,1.);
        vec4 r=pose(a,frame,blend,alt);
        vec4 s=pose(a+1.,frame,blend,alt);
        if(ratio>.0005){
            r=mix(r,pose(b,frame,blend,alt),ratio);
            s=mix(s,pose(b+1.,frame,blend,alt),ratio);
        }
        vec3 q=vec3(p.zy,1.);
        p.zy=vec2(dot(r.xyz,q),dot(s.xyz,q));
        p.x+=r.w;
        vec2 n=vec2(dot(r.xy,NORMAL.zy),dot(s.xy,NORMAL.zy));
        NORMAL.zy=n;
        if(!deer){
            float neck=smoothstep(.357,.684,-VERTEX.z)*smoothstep(.54,.861,VERTEX.y);
            float breath=.5+.5*cos(2.31*clock+gait*.3);
            float crown=smoothstep(.546,.724,-VERTEX.z)*neck;
            p.x*=1.+.076*crown;
            p.y+=rest*neck*(.041+.027*breath);
            p.z-=.041*crown*rest;
            float jaw=smoothstep(.872,1.016,-VERTEX.z)*(1.-smoothstep(.916,.963,VERTEX.y));
            p.y+=jaw*(.016+.019*rest*breath-.008*cos(t*6.283185));
            float inhale=smoothstep(.52,.8,VERTEX.y)*(1.-smoothstep(.295,.59,abs(VERTEX.z+.13)));
            p.x*=1.+rest*inhale*.036*breath;
            p.y+=inhale*rest*.011*breath;
            if(abs(glance)>.0001 && neck>.001){
                vec3 head=vec3(-.704,1.014,1.);
                vec4 h0=pose(8.,frame,blend,alt);
                vec4 h1=pose(9.,frame,blend,alt);
                vec2 origin=vec2(0.,dot(head,h0.xyz)+.062);
                float a0=glance*neck;
                mat2 yaw=mat2(vec2(cos(a0),sin(a0)),vec2(-sin(a0),cos(a0)));
                p.xz=origin+yaw*(p.xz-origin);
                NORMAL.xz=yaw*NORMAL.xz;
                p.y+=neck*.014*abs(glance);
                p.y-=neck*.072*smoothstep(.814,1.115,-VERTEX.z)*luminous;
                p.y+=neck*.028*smoothstep(1.072,1.17,VERTEX.y)*luminous;
            }
            float tail=smoothstep(.53,1.21,VERTEX.z);
            p.x+=rest*tail*.118*sin(clock*1.64+VERTEX.z);
            p.y-=rest*tail*.089;
            p.x+=tail*sin(t*3.14159265*2.+tail*1.22+5.*coat)*.043;
            p.y+=tail*.042*cos(t*6.28318-2.63*tail);
            float fold=smoothstep(1.116,1.255,VERTEX.y);
            float twitch=pow(max(.0,sin(clock*2.1+8.*p.x)),22.);
            p.x+=rest*twitch*fold*.026*sign(p.x);
            p.z+=rest*twitch*fold*.04;
            float snout=smoothstep(.797,1.029,-VERTEX.z);
            p.y+=rest*snout*.018*sin(clock*1.31);
            if(VERTEX.y<.956)p.y+=rest*snout*.009*cos(clock*3.18);
            p.z+=fold*(1.-rest)*.056;
            p.y-=fold*(1.-rest)*.03;
        }
        if(herd&&deer){
            float distanceAlong=92.+roam.x*.432+INSTANCE_CUSTOM.w;
            float lane=INSTANCE_CUSTOM.z+sin(roam.y*.83+INSTANCE_CUSTOM.x*15.)*1.49;
            vec2 coords=(vec2(lane+192.,distanceAlong)/3.+.5)/vec2(129.,132.);
            vec4 base=textureLod(ground,coords,0.);
            float yaw=base.w+.22*sin(INSTANCE_CUSTOM.x*75.3);
            mat2 bend=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
            p.xz=bend*p.xz;
            NORMAL.xz=bend*NORMAL.xz;
            float v=1.-smoothstep(282.,354.,distanceAlong);
            p*=v;
            base.y-=3.*(1.-v);
            p+=base.xyz/length(MODEL_MATRIX[0].xyz);
        }
        if(layer>.5){
            p.z+=.0035*sin(t*6.28318+37.*VERTEX.x+14.*p.z);
        }
    }
    VERTEX=p;
    NORMAL=normalize(NORMAL);
}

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
