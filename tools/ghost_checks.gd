extends RefCounted
const Ghost=preload("res://src/hunt/ghost.gd")
const Pilot=preload("res://tools/pursuit.gd")
var passed=0
var failed=0

func expect(ok,label):
 if !ok:
  failed+=1
  push_error("GHOST CHECK FAILED "+label)
 else:passed+=1

func run(g,rate):
 var h=g.hunt
 var race=h.ghost
 var pilot=Pilot.new(g)
 var complete=await pilot.trial(rate)
 expect(complete and race.personal and !race.best.is_empty(),"clean run recorded")
 if race.best.is_empty():return
 var saved=race.best.to_byte_array()
 var copy=Ghost.new()
 var data=saved.to_float32_array()
 expect(copy.restore(data,h.stage),"binary round trip")
 expect(absf(copy.duration()-g.elapsed)<.0002,"finish time")
 expect(!Ghost.new().restore(data,(h.stage+1)%3),"wrong district")
 expect(!Ghost.new().restore(data.slice(0,-1),h.stage),"incomplete frame")
 var corrupted=data.duplicate()
 corrupted[Ghost.HEAD+1]=NAN
 expect(!copy.restore(corrupted,h.stage),"non-finite position")
 corrupted=data.duplicate()
 corrupted[Ghost.HEAD+Ghost.STEP]=-3.
 expect(!copy.restore(corrupted,h.stage),"negative time")
 corrupted=data.duplicate()
 corrupted[3]=9999.
 expect(!copy.restore(corrupted,h.stage),"split after finish")
 expect(copy.duration()==data[2],"reject preserves current best")
 copy.advance(10000.)
 expect(copy.location.distance_to(h.body.p)<.05,"last position")
 copy.advance(.0)
 expect(copy.location.distance_to(Vector2(h.start.x,h.start.z))<.05,"rewind")
 var count=data.size()
 var mid=Ghost.HEAD+floori((count-Ghost.HEAD)/(2.*Ghost.STEP))*Ghost.STEP
 copy.advance((data[mid]+data[mid+Ghost.STEP])*.5)
 var expected=Vector2(data[mid+1]+data[mid+Ghost.STEP+1],data[mid+3]+data[mid+Ghost.STEP+3])*.5
 expect(copy.location.distance_to(expected)<.002,"interpolation")
 expect(copy.route(Vector2.ZERO,3.).size()>80,"map trace")
 for i in h.found:expect(data[3+i]>0. and data[3+i]<data[2],"rescue split")
 g.restart()
 race.toggle()
 expect(race.showing and race.clean,"opt in during briefing")
 g.activate()
 for i in 101: g.hunt.drive(1./60.,Vector2.UP)
 expect(!race.personal and race.cursor>Ghost.HEAD,"progress during play")
 h.begin(false)
 expect(!race.clean,"retry invalidates recording")
 race.finish()
 expect(!race.personal and saved==race.best.to_byte_array(),"retry preserves best")
 g.assist=true
 g.restart()
 race.finish()
 expect(!race.personal and saved==race.best.to_byte_array(),"assist preserves best")
 g.assist=false
 g.restart()
 race.toggle()
 expect(!race.showing and !race.setting,"opt out")
 print("GHOST CHECKS ",passed," passed  ",failed," failed")
