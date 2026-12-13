extends RefCounted
## Isolated takes at the western house and the courtyard wall. The tests
## choose a starting point, then use the same buttons as a player.
var g
var h
var wall
var t=.0
var death=""
func _init(game):
 g=game
 h=game.hunt
 wall=g.test.has("seam")
 h.body.p=Vector2(-5.13,49.) if wall else Vector2(3.,73.)
 g.aim=Vector2(.0,-.038) if wall else Vector2(-PI*.5,-.114)
 h.preview(.0,true)

func next(dt):
 var jump=.436 if wall else .524
 var release=1.14 if wall else 1.16
 if t<=jump and t+dt>jump:g.jump_buf=.15
 g.jump_down=t+dt>jump and t<release
 if wall:
  g.low=t>1.319 and t<2.21
  g.firing=t>.69 and t<.921
  g.aim.y=lerpf(g.aim.y,.011,dt*6.)
 else:
  if t<=1.286 and t+dt>1.286:h.flip()
  g.aim.y=lerpf(g.aim.y,.181 if t>.731 else -.311,dt*7.)
  g.low=t>1.97 and t<2.34
 g.clock+=dt
 h.drive(dt,Vector2.UP)
 for e in h.body.events:print("MOVE ",t," ",e[0]," ",h.body.position())
 t+=dt
func summary():
 print("TECHNIQUE ",h.body.walls," walls, ",h.body.climbs," climbs, ",h.body.slides," slides, yaw ",g.aim.x)
