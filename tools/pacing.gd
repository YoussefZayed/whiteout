extends SceneTree
const Pacer=preload("res://src/frame_pacing.gd")
var checks=0
var failed=0
func expect(value:bool,reason:String):
 checks+=1
 if !value:
  push_error(reason)
  failed+=1
func clock_run(p,rate,seconds,playing=true):
 for i in roundi(rate*seconds):p.measure(1./rate,playing)
func _initialize():
 var p=Pacer.new()
 p.choose(Pacer.AUTO)
 for i in 5:
  clock_run(p,60,1.1)
  p.measure(.19,true)
 expect(p.level==3,"Isolated stalls should not lower quality")
 expect(p.resolution(Vector2i(1920,1080),false)==1.,"1080p default")
 expect(p.resolution(Vector2i(3840,2160),false)<.72,"HiDPI budget")
 clock_run(p,27,2.7)
 expect(p.level<3,"A sustained slowdown should be detected")
 clock_run(p,18,3.6)
 expect(p.level==0,"Repeated severe drops should reach the lightest tier")
 clock_run(p,60,24.,false)
 expect(p.level==0,"A menu should never cause an upgrade")
 clock_run(p,60,40.)
 expect(p.level==1 and p.retries==1,"Only one recovery probe")
 for mode in [Pacer.PERFORMANCE,Pacer.BALANCED,Pacer.ULTRA,Pacer.LOW]:
  p.choose(mode)
  clock_run(p,16,4.)
  clock_run(p,144,17.)
  expect(p.level==[1,2,3,3,0][mode],"Fixed preset changed")
  for size in [Vector2i(800,600),Vector2i(1920,1080),Vector2i(3840,2160),Vector2i(6016,3384)]:
   var value=p.resolution(size,false)
   expect(value>=.25 and value<=1.,"Invalid render resolution")
   if mode==Pacer.ULTRA:expect(value==1.,"Manual Ultra must use the full canvas")
   if mode==Pacer.LOW:expect(value<.56,"Low must reduce shading load")
 p.choose(Pacer.AUTO)
 clock_run(p,43,2.1)
 expect(p.level==2,"Two slow windows should drop one tier")
 print("PACING ",checks-failed," passed  ",failed," failed")
 quit(int(failed>0))
