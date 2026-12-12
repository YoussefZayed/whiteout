extends CompositorEffect
# The opaque layer has a real motion buffer, including the camera transform
# and the pack's individual poses in world space. Photographic exposure time
# stays constant as the display rate changes. Translucent snow is drawn later.
const CODE = """
#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0) uniform sampler2D image;
layout(set=0,binding=1) uniform sampler2D vectors;
layout(set=0,binding=2) uniform sampler2D depth;
layout(rgba16f,set=0,binding=3) uniform writeonly image2D result;
layout(push_constant, std430) uniform Lens {
    vec2 size;
    float shutter;
    float focus;
    float aperture;
    float seed;
    float fast;
    float nearPlane;
} lens;
float gradientNoise(vec2 pos){
    return fract(52.982*fract(dot(pos,vec2(.06711056,.00583715))));
}
void main(){
    ivec2 px=ivec2(gl_GlobalInvocationID.xy);
    if(any(greaterThanEqual(px,ivec2(lens.size))))return;
    vec2 center=(vec2(px)+.5)/lens.size;
    vec4 base=texelFetch(image,px,0);
    if(lens.shutter < -.5){imageStore(result,px,base);return;}
    float rev=texelFetch(depth,px,0).r;
    float inverseDepth=rev/lens.nearPlane;
    float blur=max(0.,inverseDepth-1.45)*.008;
    blur=max(blur,abs(inverseDepth-1./lens.focus)*lens.aperture);
    blur=min(.026,blur)*lens.size.y;
    vec2 v=texelFetch(vectors,px,0).xy*lens.shutter*lens.size;
    float magnitude=length(v);
    float limit=lens.size.y*(.062+.04*lens.fast);
    v*=limit/max(limit,magnitude);
    float width=length(v);
    if(max(width,blur)<.7){
        imageStore(result,px,base);
        return;
    }
    float seed=gradientNoise(vec2(px)+lens.seed);
    vec2 motion=v/lens.size;
    float spread=(blur+.26*smoothstep(.8,7.,width));
    float resolution=min(1.,1440./lens.size.y);
    int taps=clamp(6+int(max(width,blur*6.)*.31*resolution),7,lens.size.y>1500.?17:24);
    vec4 sum=base*.46;
    float weight=.46;
    float theta=6.2831853*seed;
    vec2 spoke=vec2(cos(theta),sin(theta));
    mat2 golden=mat2(-.737369,.67549,-.67549,-.737369);
    for(int i=0;i<taps;i++){
        float t=(float(i)+seed)/float(taps);
        vec2 uv=center+motion*(t-.47)+spoke*(spread*sqrt(fract(t*3.711))/lens.size);
        spoke=golden*spoke;
        float rev2=textureLod(depth,uv,0.).r;
        vec4 c=textureLod(image,uv,0.);
        float foreground=smoothstep(.045,.37,(rev2-rev)/max(.00012,rev));
        float w=(1.-.49*abs(2.*t-1.))*(1.-.87*foreground);
        sum+=min(c,vec4(13.))*w;
        weight+=w;
    }
    imageStore(result,px,mix(base,sum/weight,smoothstep(.61,2.2,max(width,3.*blur))));
}
"""
var device:RenderingDevice
var shader_id:RID
var pipeline:RID
var linear:RID
var nearest:RID
var values=Vector4(0,6,0,0)
var sequence=0
func _init():
 effect_callback_type=EFFECT_CALLBACK_TYPE_POST_SKY
 access_resolved_color=true
 access_resolved_depth=true
 needs_motion_vectors=true
 RenderingServer.call_on_render_thread(setup)
func setup():
 device=RenderingServer.get_rendering_device()
 if device==null:return
 var src=RDShaderSource.new()
 src.source_compute=CODE
 var compiled=device.shader_compile_spirv_from_source(src)
 if compiled.compile_error_compute!="":
  push_error(compiled.compile_error_compute)
  return
 shader_id=device.shader_create_from_spirv(compiled)
 pipeline=device.compute_pipeline_create(shader_id)
 var s=RDSamplerState.new()
 s.repeat_u=RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
 s.repeat_v=RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
 nearest=device.sampler_create(s)
 s.min_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
 s.mag_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
 linear=device.sampler_create(s)
func binding(slot:int,tex:RID,sampler:RID=RID())->RDUniform:
 var u=RDUniform.new()
 u.binding=slot
 if sampler.is_valid():
  u.uniform_type=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
  u.add_id(sampler)
 else:u.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE
 u.add_id(tex)
 return u
func _render_callback(kind:int,data:RenderData):
 if !pipeline.is_valid() or kind!=EFFECT_CALLBACK_TYPE_POST_SKY:return
 var b:RenderSceneBuffersRD=data.get_render_scene_buffers()
 if !b:return
 var size=b.get_internal_size()
 if size.x<1 or size.y<1:return
 if !b.has_texture(&"whiteout",&"work"):
  var flags=RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
  b.create_texture(&"whiteout",&"work",RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,flags,RenderingDevice.TEXTURE_SAMPLES_1,size,1,1,true,false)
 var temp=b.get_texture(&"whiteout",&"work")
 var lens=values
 sequence=(sequence+29)%127
 var constants=PackedFloat32Array([size.x,size.y,lens.x,lens.y,lens.z,sequence,lens.w,.04]).to_byte_array()
 for eye in b.get_view_count():
  var color=b.get_color_layer(eye)
  var velocity=b.get_velocity_layer(eye)
  if !velocity.is_valid():return
  var group=UniformSetCacheRD.get_cache(shader_id,0,[binding(0,color,linear),binding(1,velocity,nearest),binding(2,b.get_depth_layer(eye),nearest),binding(3,temp)])
  var back=UniformSetCacheRD.get_cache(shader_id,0,[binding(0,temp,nearest),binding(1,velocity,nearest),binding(2,b.get_depth_layer(eye),nearest),binding(3,color)])
  var cmd=device.compute_list_begin()
  device.compute_list_bind_compute_pipeline(cmd,pipeline)
  device.compute_list_bind_uniform_set(cmd,group,0)
  device.compute_list_set_push_constant(cmd,constants,constants.size())
  device.compute_list_dispatch(cmd,(size.x+7)>>3,(size.y+7)>>3,1)
  device.compute_list_add_barrier(cmd)
  device.compute_list_bind_uniform_set(cmd,back,0)
  var copy_parameters=constants.duplicate()
  copy_parameters.encode_float(8,-1.)
  device.compute_list_set_push_constant(cmd,copy_parameters,copy_parameters.size())
  device.compute_list_dispatch(cmd,(size.x+7)>>3,(size.y+7)>>3,1)
  device.compute_list_end()
func _notification(what):
 if what==NOTIFICATION_PREDELETE and device:
  for id in [shader_id,linear,nearest]:
   if id.is_valid():device.free_rid(id)
