extends SceneTree
const Terrain=preload("res://src/hunt/space.gd")
const Motor=preload("res://src/hunt/motor.gd")
var body
var place
var rate=60
var passed=0
var failed=0
var events=[]
var high=.0
var duration=.0
func expect(ok,msg):
 if ok:passed+=1
 else:
  failed+=1
  push_error("%d Hz  %s at %s, %s"%[rate,msg,str(body.position()),str(events)])
func reset():
 place=Terrain.new()
 body=Motor.new(place,Vector3.ZERO)
 events.clear()
 high=.0
 duration=.0
func play(sec,move=Vector2.UP,yaw=.0,held=false,low=false):
 for i in roundi(rate*sec):
  body.drive(1./rate,move,yaw,held,low,.0,false)
  high=maxf(high,body.y)
  if !body.ground:duration+=1./rate
  for pair in body.events:events.append(pair[0])
func check():
 reset()
 play(2.)
 expect(body.p.y< -38. and absf(body.p.x)<.01,"unobstructed sprint")
 play(.61,Vector2.ZERO)
 expect(body.v.length()<.01,"stop without drift")
 play(.8,Vector2.UP,PI*.5)
 expect(body.p.x>12.,"turn 90 degrees")
 play(1.,Vector2.UP,PI*1.5)
 expect(body.p.x<4.,"turn 180 degrees")
 play(1.,Vector2.LEFT,PI)
 expect(body.p.x>12.,"strafe independent of view")
 play(1.,Vector2.DOWN,PI)
 expect(body.v.y< -10.,"backpedal")
 reset()
 play(.6)
 body.jump()
 play(.76)
 var tap=duration
 var low=high
 expect(low>.925 and low<1.17 and tap>.31 and tap<.43,"short jump impulse")
 reset()
 play(.6)
 body.jump()
 play(.84,Vector2.UP,.0,true)
 print("Hops at %d Hz   tap %.3f s / %.2f m   hold %.3f s / %.2f m"%[rate,tap,low,duration,high])
 expect(duration>tap+.08 and duration<.59 and high>low+.52 and high<2.03,"hold jump")
 reset()
 play(.65)
 body.jump()
 play(.33)
 body.jump()
 play(.23)
 expect(body.jumps==2 and events.has("rebound") and !body.ground,"landing buffer")
 reset()
 place.voids=[Rect2(-13.,-25.,26.,13.)]
 play(.77)
 expect(!body.ground,"departure")
 body.jump()
 play(.85,Vector2.UP,.0,true)
 expect(body.jumps==1 and body.ground,"late leap from edge")
 reset()
 place.insert(Vector2(0,-13),Vector2(11,.54),-.1,1.15,0.,"vault")
 play(.68)
 body.jump()
 play(.66)
 expect(body.vaults==1 and body.p.y< -21. and body.ground,"vault rail")
 reset()
 place.insert(Vector2(0,-21),Vector2(9,.565),-.1,1.09,0.,"vault")
 play(.54)
 body.jump()
 play(.86)
 expect(body.ground and body.p.y< -25. and body.impacts==0,"early jump plants a vault")
 reset()
 place.insert(Vector2(0,-21),Vector2(9,.565),-.1,1.09,0.,"vault")
 play(1.16)
 expect(body.impacts==1 and body.p.y> -21.,"rail needs a jump")
 body.jump()
 play(.35)
 expect(body.p.y< -25. and body.vaults==1,"late jump recovers momentum")
 reset()
 place.insert(Vector2(0,-13),Vector2(7,1.8),.84,2.,0.,"lintel")
 play(.65)
 play(.27,Vector2.UP,.0,false,true)
 play(.44)
 expect(events.has("thread") and body.v.y< -20.,"slide under beam")
 reset()
 place.insert(Vector2(0,-13),Vector2(7,1.8),.84,2.,0.,"lintel")
 play(1.)
 expect(body.p.y> -12. and events.has("block"),"head clearance")
 reset()
 place.insert(Vector2(-1.44,-20.),Vector2(2.,36.),-.2,5.,0.,"wall")
 play(.24)
 body.jump()
 play(.4,Vector2(-.2,-1.),.0,true)
 expect(body.wall!=null and body.wall_side<0. and body.v.y< -18.,"left wall running")
 play(.08)
 expect(body.wall==null and body.v.x>7. and body.vy>2.,"push off")
 reset()
 body.dash_request()
 play(.164,Vector2.RIGHT)
 expect(body.p.x>5. and body.cooldown>.7,"directional dodge")
 reset()
 var ramp=place.insert(Vector2(0,-10.),Vector2(11,12),-.4,1.5,.0,"ramp",Vector2(0,-.25))
 place.insert(Vector2(0,-21.),Vector2(12,10),-.2,3.,.0,"house")
 play(1.12)
 expect(absf(body.y-3.)<.005 and body.air_time<.03,"ramp to rooftop")
 for i in 9:
  events.clear()
  body=Motor.new(place,Vector3(.31,.0,1.+float(i)*.19))
  play(.513)
  body.jump()
  play(.671,Vector2.UP,.0,i%2==1)
  expect(absf(body.p.x-.31)<.003 and body.y>2.94,"land on a rising ramp")
 expect(place.ray(Vector3(0,1,0),Vector3(0,1,-20))<.49,"slope blocks cast")
 expect(place.ray(Vector3(0,4,0),Vector3(0,4,-100))==INF,"clear over ramp")
 var ob=place.insert(Vector2(16,3),Vector2(4,9),.9,2.5,.7,"lintel")
 expect(place.ray(Vector3(3,.5,3),Vector3(24,.5,3))==INF,"under raised span")
 expect(place.ray(Vector3(3,1.,3),Vector3(24,1.,3))<1.,"oriented contact")
 ob.enabled=false
 expect(place.ray(Vector3(3,1.,3),Vector3(24,1.,3))==INF,"opened span")
 reset()
 play(.8)
 body.jump()
 play(.3,Vector2.UP,0.,true)
 play(.22,Vector2.UP,0.,false,true)
 expect(body.ground and body.sliding and events.has("roll"),"landing roll")
func _initialize():
 for fps in [24,30,60,90,120,144,165,240]:
  rate=fps
  check()
 print("FOOTING %d passed  %d failed"%[passed,failed])
 quit(1 if failed else 0)
