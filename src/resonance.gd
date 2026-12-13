extends Node
var tracks={}
var effects={}
var current
var muted=DisplayServer.get_name()=="headless"
var web_audio=OS.has_feature("web")
var master=.71
var music=.59
var rng=RandomNumberGenerator.new()
var previous=-1
var breath=0.
var cadence=0
var layer=0.
var passing=0.
var reflections=AudioEffectReverb.new()
var was_focus=false
var tempo=1.
const SCORES=["summit","chase","eclipse","chase_flow","eclipse_flow","prelude"]
const LAYERED=["chase","eclipse"]
const BEDS=["wind","pressure","storm","aether","ski"]
const VOICES=["step0","step1","step2","step3","step4","step5","land","breath","pass0","pass1","boost","suspend","cry","paw","shot","break","hit","leap","rush","light","tick","chime","lost","howl","bronze"]
func _ready():
 if muted:return
 var ceiling=AudioEffectHardLimiter.new()
 ceiling.ceiling_db=-1.25
 ceiling.release=.105
 AudioServer.add_bus_effect(0,ceiling)
 # Fractures, paws and breath pick up the room around the player.
 # The score and the continuous wind layers keep their own stereo image.
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"Valley")
 AudioServer.set_bus_send(bus,"Master")
 reflections.room_size=.733
 reflections.damping=.537
 reflections.dry=1.
 reflections.wet=.037
 reflections.predelay_msec=37.
 if !web_audio:AudioServer.add_bus_effect(bus,reflections)
 for key in SCORES+BEDS+VOICES:
  var player=AudioStreamPlayer.new()
  var stream=load("res://sound/"+key+".ogg")
  if key!="prelude" and (key in SCORES or key in BEDS):stream.loop=true
  if web_audio:
   # Keep long synchronized music stems streamed. Decode short cues and
   # ambient loops once so the first shot, smash, or call never has to.
   if key in SCORES:player.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
   else:
    player.playback_type=AudioServer.PLAYBACK_TYPE_SAMPLE
    if !AudioServer.is_stream_registered_as_sample(stream):
     AudioServer.register_stream_as_sample(stream)
  player.stream=stream
  add_child(player)
  if key in SCORES or key in BEDS:
   tracks[key]=player
   player.volume_db=-76.
   if key in BEDS:player.play()
  else:
   effects[key]=player
   if !web_audio:player.bus="Valley"
   player.max_polyphony=6 if key in ["shot","light","paw"] else 3
func track(name):
 if muted or current==name:return
 if current!=null:
  tracks[current].stop()
  if current in LAYERED:tracks[current+"_flow"].stop()
 current=name
 tracks[current].play()
 if name in LAYERED:tracks[name+"_flow"].play()
func play(key,volume=.6,pitch=1.):
 if muted or master<.001:return
 var p=effects[key]
 p.volume_db=linear_to_db(volume*master*(.66 if web_audio else .79))
 p.pitch_scale=pitch*rng.randf_range(.973,1.026)
 p.play()
func brush(side,intensity):
 if passing>.0:return
 play("pass0" if side<0. else "pass1",intensity,rng.randf_range(.867,1.098))
 passing=.186
func start_prologue():
 if muted:return
 track("prelude")
 play("rush",.31,.61)
func end_prologue(next):
 if muted:return
 track(next)
 for key in ["rush","howl","break","cry","hit","paw","breath","pass0","pass1","land"]:
  effects[key].stop()
func mix_game(g,dt):
 if muted:return
 var live=g.state=="run"
 var pace=g.speed/45. if live else 0.
 var stream=g.fluid if live else 0.
 var scale_time=g.dilation if live else 1.
 var scene=g.pack.front_amount if live else 0.
 if g.state=="intro":
  var t=g.intro.time
  scene=smoothstep(4.36,8.22,t)*(1.-smoothstep(10.82,12.,t))
  pace=.84*smoothstep(6.53,8.58,t)*(1.-smoothstep(10.91,12.18,t))
 var danger=g.danger if live else 0.
 var crouch=g.slide if live else 0.
 var glide=float(g.glide or g.ridge_air) if live else 0.
 var pulse=g.charge_level() if live else 0.
 var grip=absf(g.lean) if live else 0.
 var wall=absf(g.wall_roll) if live else 0.
 var falling=1.-scale_time
 var skim=maxf(crouch,clampf(grip*2.41+wall*.71,0.,1.))
 passing=maxf(0.,passing-dt)
 layer=lerpf(layer,stream,1.-exp(-dt*4.8))
 if live:
  if g.ground and crouch<.46 and pace>.2:
   # Physical stride phase is the same clock that drives the lower body.
   var step=floori((g.pack.phase-.08)*2.)
   if step!=previous:
    cadence=posmod(cadence+1,6)
    var pitch=clampf(.56+scale_time*.37+pace*.091,.62,1.16)
    play("step"+str(cadence),(.295 if step%2 else .498)*clampf(.24+pace,.28,1.)*scale_time,pitch)
   previous=step
   breath-=dt*scale_time
   if breath<0.:
    play("breath",.132+minf(.14,pace*.1),.94+stream*.13)
    breath=rng.randf_range(1.87,3.23)
  if g.in_focus and !was_focus:play("suspend",.24,1.44)
  was_focus=g.in_focus
 var keys=BEDS+[current]
 if current in LAYERED:keys.append(current+"_flow")
 var slip=1.-exp(-dt*6.3)
 var inside=g.cave_fill if live else .0
 if !web_audio:reflections.wet=lerpf(reflections.wet,.037+.302*inside+.103*falling,slip)
 var tone=.815+.185*scale_time
 tempo=lerpf(tempo,tone,slip)
 for k in keys:
  var gain=0.
  var pitch=1.
  match k:
   "wind":
    gain=(.051+pace*(.245+.057*glide)*scale_time+.098*pulse)*(1.-.48*inside)
    pitch=.714+.35*pace*scale_time
   "pressure":
    gain=.034+pace*(.241+.082*inside)*scale_time+scene*.147+pulse*.133
    pitch=.703+.24*scale_time+.15*pace
   "storm":
    gain=(.035+.41*scene+.66*danger)*(.33+scale_time*.67)
    if g.state=="lost":gain=.32
   "ski":
    gain=skim*.37*pace*scale_time
    pitch=.84+wall*.33+pace*.2
   "aether":
    gain=music*(.048+.55*falling+.122*glide)
   "chase_flow","eclipse_flow":
    gain=music*pow(layer,1.56)*.641*pow(scale_time,1.24)
    pitch=tempo
   "chase","eclipse":
    gain=music*(.661-.178*layer if live else .207)*pow(scale_time,1.14)
    pitch=tempo
   "summit":gain=music*.431
   "prelude":gain=music*.72
  var p=tracks[k]
  if absf(p.pitch_scale-pitch)>.0001:p.pitch_scale=pitch
  p.volume_db=lerpf(p.volume_db,linear_to_db(maxf(.00008,master*gain)),slip)
func hush():
 for p in get_children():
  p.stop()
  p.stream=null
