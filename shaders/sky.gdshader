shader_type sky;
uniform sampler2D mountain : filter_linear_mipmap, repeat_disable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 sun = vec3(.24,.16,-.958);
uniform vec3 heaven=vec3(.078,.19,.42);
uniform vec3 horizon=vec3(.78,.57,.51);
uniform vec3 glow=vec3(1.,.61,.28);
uniform float night=0.;
uniform float phase=0.;
uniform float offset=0.;
float hash(vec2 p) {
 vec3 q=fract(vec3(p.xyx)*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void sky(){
 vec3 dir=EYEDIR;
 float d=distance(dir,sun);
 float zenith=clamp(dir.y,0.,1.);
 float a=atan(dir.x,-dir.z);
 float h=dir.y/max(.001,length(dir.xz));
 float peakH=h/(1.+.31*smoothstep(.068,.64,abs(a-.217)));
 float u=abs(a+offset);
 if(u>1.79){u=3.58-u;}
 vec4 mount=texture(mountain,vec2(.5+sign(a+offset)*u/3.6,(.76-peakH)/.83));
 vec3 air=mix(horizon,heaven,1.-exp(-zenith*4.65));
 vec2 cloudUV=dir.xz/(.13+zenith)*vec2(.044,.11)+vec2(phase*.001,0.);
 float cloud=texture(clouds,cloudUV).r*.85+texture(clouds,cloudUV*3.).g*.26;
 air+=smoothstep(.54,.95,cloud)*(.036+glow*.09)*(1.-.84*night)*smoothstep(.01,.4,zenith);
 if(night>.01){
  vec2 p=vec2(a,h);
  float noise=texture(clouds,p*vec2(.245,.034)+phase*.003).b;
  float wave=h-.41-.105*sin(a*5.5+phase*.18)-.042*sin(a*11.+phase*.16)-.08*noise;
  float band=exp(-abs(wave)*mix(24.,5.,step(.0,wave)))*(.15+noise);
  air+=night*band*mix(vec3(.026,.55,.36),vec3(.28,.066,.51),smoothstep(.0,.31,wave));
  vec2 star=p*330.;
  float seed=hash(floor(star));
  air+=night*step(.991,seed)*exp(-37.*dot(fract(star)-.5,fract(star)-.5))*1.85;
 }
 vec3 ridge=pow(mount.r,1.07)*glow*2.17+mount.g*heaven*vec3(1.566,1.24,.711)+heaven*.102;
 float haze=clamp(.053+.261*mount.b+.794*exp(-max(.0,h)*11.),0.,1.);
 haze=mix(1.,haze,smoothstep(-.046,.021,h));
 vec3 col=mix(air,mix(ridge,horizon,haze),mount.a);
 // Lower foothills bridge the mist layer and the geometry below the skyline.
 // Both ridges fold at the same azimuth. Mist softens the lower edge
 // of each range, including the part seen below eye level on a drop.
 float az=sign(a+offset)*u;
 vec2 lowerUV=vec2(.372-az*.181,(.76-(h+.103)*2.28)/.83);
 vec4 lower=texture(mountain,lowerUV);
 vec2 plume=vec2(az*.238+phase*.00057,h*2.84-.08);
 float sea=texture(clouds,plume).g+.42*texture(clouds,plume*3.86).b;
 float edge=h+.026*(sea-.65);
 float lowMask=(1.-smoothstep(-.046,.091,edge))*smoothstep(-.128,-.012,edge);
 vec3 foothills=horizon*.737+lower.r*glow*.418+lower.g*heaven*.44;
 col=mix(col,foothills,lower.a*lowMask*.758);
 float vapour=exp(-abs(edge+.043)*24.)*(.12+.43*sea);
 col=mix(col,horizon*(1.+.05*sea)+glow*.038,vapour);
 col=mix(col,horizon*vec3(1.06,1.03,1.02),1.-smoothstep(-.156,-.083,edge));
 float sun_mask=1.-mount.a;
 col+=glow*(.19*exp(-d*3.84)+.36*exp(-d*7.91))*(.45+.55*sun_mask);
 col+=sun_mask*(glow*vec3(1.,1.24,1.8))*((1.-smoothstep(.0115,.0146,d))*13.+.0017/(.0018+d*d));
 COLOR=col;
}
