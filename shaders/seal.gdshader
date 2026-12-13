shader_type spatial;
render_mode cull_disabled;
uniform sampler2D frost:filter_linear_mipmap,repeat_enable;
uniform float clock;
instance uniform float fracture=0.;
instance uniform float heat=0.;
instance uniform float breakup=0.;
instance uniform vec3 impulse=vec3(0.);
varying vec3 p;
varying vec3 edge;
varying vec3 state;
vec3 tumble(vec3 v,vec3 axis,float s,float c){
 return v*c+cross(axis,v)*s+axis*dot(axis,v)*(1.-c);
}
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 edge=COLOR.gba;
 state=vec3(fracture,heat,breakup);
 if(breakup>0.){
  vec3 centre=vec3(UV2.x,(COLOR.r-.25)*8.,UV2.y);
  float k=UV.x;
  vec3 axis=normalize(vec3(cos(k*75.1),sin(k*119.2),.41-k));
  float t=breakup;
  float a=t*(k-.46)*33.;
  float shrink=(1.-smoothstep(.01,.37+.23*k,t))*(.78+.22*exp(-71.*t));
  vec3 launch=normalize(centre+vec3(.0,.24,.0)-impulse+axis*.73);
  vec3 offset=(launch*(3.2+6.1*k)+vec3(.0,2.7+k*3.7,.0))*t;
  offset.y-=t*t*14.8;
  // A dash can cross the whole crystal in three frames. Keep the
  // fragments at the sides of the shot, clear of the near plane.
  float lens=distance((MODEL_MATRIX*vec4(centre+offset,1.)).xyz,CAMERA_POSITION_WORLD);
  shrink*=smoothstep(1.03,2.94,lens);
  VERTEX=centre+offset+tumble(VERTEX-centre,axis,sin(a),cos(a))*shrink;
  NORMAL=tumble(NORMAL,axis,sin(a),cos(a));
 }
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec2 uv=p.xz*vec2(.191,.237)+p.y*vec2(.084,.154);
 vec3 detail=texture(frost,uv*1.23).rgb;
 float ridge=texture(frost,uv*.47).b;
 float r=fract((uv.x+uv.y+.39*ridge+.123*detail.b)*3.1);
 float crack=1.-smoothstep(.006,.037,abs(r-.5));
 float grain=pow(max(.0,1.-abs(detail.r-.5)*7.9),3.);
 float vein=.31*grain+crack*(.72+state.r);
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.51);
 float beat=.78+.32*sin(clock*3.+p.y*2.37);
 vec3 bevel=1.-smoothstep(vec3(.0),max(.014*vec3(1.),fwidth(edge)*1.08),edge);
 float seam=max(bevel.x,max(bevel.y,bevel.z));
 vec3 obsidian=mix(vec3(.006,.016,.047),vec3(.206,.018,.023),detail.r*.69+UV.x*.31);
 float snow=smoothstep(.59,.97,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y+.41*(detail.r-.5));
 float ember=smoothstep(-.16,3.4,UV.y);
 ALBEDO=mix(obsidian,vec3(.49,.67,.85),snow);
 vec3 glow=mix(vec3(.51,.01,.003),vec3(1.,.071,.008),ember);
 float core=(.11+.28*ember*ember+vein+rim*.62+.64*seam)*(beat+1.07*state.r);
 float hit=state.g*(.24+.48*seam+.33*grain+.29*crack);
 EMISSION=(glow*core+hit*vec3(1.,.66,.327)+seam*state.b*vec3(1.,.64,.29))*(1.-snow*.86);
 ROUGHNESS=.144+.37*detail.g+.26*snow;
 SPECULAR=.68;
}
