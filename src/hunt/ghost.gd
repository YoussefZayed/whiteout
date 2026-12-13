extends RefCounted
## A recording is a fixed-size array of poses, never scene objects or
## controller commands. Race time is unscaled, including time spent in focus.
## The other wolf has no physics, targets or privileges in the live hunt.
const FORMAT=1042.
const HEAD=8
const STEP=9
const RATE=24.
const LIMIT=600.
const MAX_FLOATS=HEAD+STEP*(int(LIMIT*RATE)+4)
var world
var g
var filename
var record=PackedFloat32Array()
var best=PackedFloat32Array()
var showing=false
var clean=false
var setting=false
var write=HEAD
var next=.0
var cursor=HEAD
var actor
var material
var last_split=0
var split=.0
var split_age=.0
var personal=false
var locations=PackedVector2Array()
var path_size=.0
var path_points=PackedVector2Array()
var location=Vector2.ZERO
var real_files=false

func _init(h=null):
 if !h:return
 world=h
 g=world.g
 filename="user://pack-%d.run"%world.stage
 real_files=g.test.is_empty()
 setting=g.prefs.get_value("options","ghost",false)
 if real_files and FileAccess.file_exists(filename):
  var stream=FileAccess.open(filename,FileAccess.READ)
  if stream and stream.get_length()<=MAX_FLOATS*4:
   var bytes=stream.get_buffer(stream.get_length())
   if bytes.size()%4==0:restore(bytes.to_float32_array(),world.stage)
 if DisplayServer.get_name()=="headless":return
 var bones=g.models.cache.wolffar.surface_get_material(0).get_shader_parameter("bones")
 material=g.models.shader("ghost",{"bones":bones})
 actor=g.models.put(world,"wolffar")
 actor.material_override=material
 actor.cast_shadow=0
 actor.extra_cull_margin=1.62
 actor.visible=false

func duration()->float:
 return best[2] if !best.is_empty() else .0

func restore(data:PackedFloat32Array,district:int)->bool:
 if data.size()<HEAD+2*STEP or data.size()>MAX_FLOATS or (data.size()-HEAD)%STEP!=0:return false
 if data[0]!=FORMAT or data[1]!=float(district):return false
 if !is_finite(data[2]) or data[2]<=.0 or data[2]>LIMIT:return false
 var time=.0
 for i in 3+district:
  var stamp=data[3+i]
  if !is_finite(stamp) or stamp<time or stamp>data[2]:return false
  time=stamp
 time=-1.
 var points=PackedVector2Array()
 for i in range(HEAD,data.size(),STEP):
  if !is_finite(data[i]) or data[i]<=time or data[i]>data[2]:return false
  time=data[i]
  for j in range(1,STEP):
   if !is_finite(data[i+j]) or absf(data[i+j])>8192.:return false
  var point=Vector2(data[i+1],data[i+3])
  if maxf(absf(point.x),absf(point.y))>152. or absf(data[i+2])>60.:return false
  if points.is_empty() or point.distance_squared_to(points[-1])>5.76:points.append(point)
 if data[HEAD]!=.0 or absf(data[2]-time)>.08:return false
 locations=points
 best=data
 cursor=HEAD
 path_size=.0
 return true

func reset(fresh):
 if actor:actor.visible=false
 last_split=world.found
 split_age=.0
 personal=false
 if !fresh:
  clean=false
  return
 showing=setting and !best.is_empty()
 clean=true
 cursor=HEAD
 write=HEAD
 next=.0
 if record.size()!=MAX_FLOATS:record.resize(MAX_FLOATS)
 record[0]=FORMAT
 record[1]=world.stage
 for i in 6:record[2+i]=.0
 location=Vector2(world.start.x,world.start.z)
 sample()

func toggle():
 if best.is_empty():
  g.frames.notice="FINISH WITHOUT ASSIST OR RETRIES TO RECORD A GHOST"
 else:
  setting=!setting
  showing=setting
  if actor:actor.visible=false
  g.prefs.set_value("options","ghost",setting)
  g.save_game()
  g.frames.notice="PERSONAL BEST GHOST    /    "+("ON" if setting else "OFF")
 g.frames.notice_age=2.28

func sample():
 var b=world.body
 var t=g.elapsed
 if !clean or g.assisted or g.attempts>0 or t>LIMIT or write+STEP>MAX_FLOATS:
  clean=false
  return
 if t<next:return
 var heading=b.facing
 var pace=b.v.length()
 record[write]=t
 record[write+1]=b.p.x
 record[write+2]=b.y
 record[write+3]=b.p.y
 record[write+4]=atan2(-heading.x,-heading.y)
 record[write+5]=clampf(b.vy*.016,-.39,.39)
 record[write+6]=g.pack.phase
 record[write+7]=(-1.+smoothstep(.3,7.,pace)) if b.ground else .01+clampf(b.air/.534,.0,.99)
 record[write+8]=b.compressed
 write+=STEP
 next+=1./RATE
 if next<t:next=t+1./RATE

func rescue():
 last_split=world.found
 if clean:record[2+last_split]=g.elapsed
 if !best.is_empty():
  split=g.elapsed-best[2+last_split]
  split_age=3.19

func finish():
 if !clean or g.assisted or g.attempts>0 or (!best.is_empty() and g.elapsed>=duration()):return
 if write<=HEAD or g.elapsed>LIMIT:return
 # Include the finish pose without duplicating the final timestamp.
 if g.elapsed-record[write-STEP]>.001:
  next=.0
  sample()
 if !clean:return
 record[2]=g.elapsed
 if !restore(record.slice(0,write),world.stage):return
 personal=true
 if !real_files:return
 var temp=filename+".next"
 var stream=FileAccess.open(temp,FileAccess.WRITE)
 if !stream:return
 stream.store_buffer(best.to_byte_array())
 var ok=stream.get_error()==OK
 stream.close()
 if ok:DirAccess.rename_absolute(temp,filename)

func advance(t):
 if best.is_empty():return
 if t<best[cursor]:cursor=HEAD
 while cursor+STEP*2<best.size() and t>best[cursor+STEP]:cursor+=STEP
 var i=cursor
 var j=i+STEP
 var f=clampf((t-best[i])/maxf(.000001,best[j]-best[i]),.0,1.)
 location=Vector2(lerpf(best[i+1],best[j+1],f),lerpf(best[i+3],best[j+3],f))
 if !actor:return
 var at=Vector3(location.x,lerpf(best[i+2],best[j+2],f),location.y)
 var distance=world.body.position().distance_to(at)
 actor.visible=t<=duration() and distance>1.1 and distance<86.
 if !actor.visible:return
 actor.position=at
 actor.rotation=Vector3(lerpf(best[i+5],best[j+5],f),lerp_angle(best[i+4],best[j+4],f),.0)
 actor.scale=Vector3(1.,1.-.55*lerpf(best[i+8],best[j+8],f),1.)*1.15
 var pose=lerpf(best[i+7],best[j+7],f)
 actor.set_instance_shader_parameter("gait",lerpf(best[i+6],best[j+6],f))
 actor.set_instance_shader_parameter("rest",maxf(.0,-pose))
 actor.set_instance_shader_parameter("fly",smoothstep(.0,.14,pose))
 actor.set_instance_shader_parameter("arc",maxf(.0,pose))
 material.set_shader_parameter("clock",t)
 material.set_shader_parameter("fade",smoothstep(1.1,3.1,distance)*(1.-smoothstep(63.,86.,distance)))

func tick(seconds):
 sample()
 split_age=maxf(.0,split_age-seconds)
 if showing:advance(g.elapsed)

func route(center,scale):
 if path_size!=scale:
  path_points.resize(locations.size())
  for i in locations.size():path_points[i]=center+locations[i]*scale
  path_size=scale
 return path_points
