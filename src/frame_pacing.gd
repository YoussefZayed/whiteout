extends RefCounted
## The menu can run at a completely different speed from the course.
## Measure wall time, exclude loads and pauses and trim a single outlier
## per window. One shader compile shouldn't decide a player's graphics.
const PERFORMANCE=0
const BALANCED=1
const ULTRA=2
const AUTO=3
const LOW=4
const MODES=["Performance","Balanced","Ultra","Auto","Low"]
const LEVELS=["Low","Performance","Balanced","Ultra"]
var mode=ULTRA
var level=3
var previous=AUTO
var auto_level=3
var auto_retries=0
var stats=false
var notice=""
var notice_age=.0
var last=0
var seconds=.0
var samples=0
var peak=.0
var warmup=.0
var slow=0
var stable=0
var fps=0
var worst=0
var run_peak=0
var long_frames=0
var peak_info=""
var peak_position=Vector2.ZERO
var change_frame=-100
var shifts=0
var scale=1.
var resized=.0
var retries=0
var recovery=false

func choose(preset,shortcut=false):
 # P is a quick comparison. Returning to Auto should keep the measured
 # budget instead of forcing a slow machine through each downgrade again.
 if mode==AUTO:
  auto_level=level
  auto_retries=retries
 mode=preset
 level=[1,2,3,3,0][mode]
 if mode not in [PERFORMANCE,LOW]:previous=mode
 shifts=0
 retries=0
 if shortcut and mode==AUTO:
  level=auto_level
  retries=auto_retries
 recovery=false
 reset_window()

func reset_window(hold=.35):
 last=0
 peak=.0
 warmup=hold
 samples=0
 seconds=.0
 slow=0
 stable=0

func start_attempt():
 run_peak=0
 long_frames=0
 peak_info=""
 peak_position=Vector2.ZERO
 change_frame=-100

func label()->String:
 return "Auto  /  "+LEVELS[level] if mode==AUTO else MODES[mode]

func resolution(size:Vector2i,forward:bool)->float:
 if forward and mode!=AUTO:return [.5,.68,.84,1.][level]
 var factor=[.542,.717,.91,1.][level]
 if mode==ULTRA:return 1.
 # Retain native HUD/text. Avoid unexpected 5K rendering on a HiDPI laptop.
 var budget=[560000.,1070000.,2080000.,3690000.][level]
 var count=maxi(1,size.x*size.y)
 return clampf(minf(factor,sqrt(budget/count)),.25,1.)

func enter_course()->bool:
 # Reallocating the backbuffer and activating new shader variants is
 # expensive. Only try raising quality behind a course loading screen.
 reset_window(.46)
 if mode!=AUTO or !recovery or level>=3 or retries>0:return false
 recovery=false
 retries+=1
 level+=1
 shifts+=1
 return true

func measure(delta:float,playing:bool)->bool:
 if delta<=.0:return false
 if playing:
  run_peak=maxi(run_peak,roundi(delta*1000.))
  if delta>=.05:long_frames+=1
 if warmup>.0:
  warmup-=delta
  return false
 seconds+=delta
 peak=maxf(peak,delta)
 samples+=1
 if seconds<.72 or samples<4:return false
 fps=roundi(samples/seconds)
 worst=roundi(peak*1000.)
 var rate=(samples-1)/maxf(.001,seconds-peak)
 samples=0
 seconds=.0
 peak=.0
 if mode!=AUTO:return false
 slow=slow+1 if rate<50. else 0
 stable=stable+1 if playing and rate>57. else 0
 if slow:recovery=false
 var was=level
 if rate<19.:level=0 if level<=1 else 1
 elif rate<32.:level=maxi(0,level-1)
 elif slow>=2:level=maxi(0,level-1)
 elif level<3 and stable>=20 and retries<1:recovery=true
 if was==level:return false
 shifts+=1
 reset_window(.46)
 return true

func tick(visible:bool,playing:bool)->bool:
 var now=Time.get_ticks_usec()
 var elapsed=(now-last)*.000001 if last!=0 else .0
 last=now
 if elapsed<=.0:return false
 notice_age=maxf(.0,notice_age-elapsed)
 if resized>.0:
  resized-=elapsed
  if resized<=.0:
   reset_window()
   return true
  return false
 if !visible:return false
 var changed=measure(elapsed,playing)
 # Auto resets its sampling window on a change. Keep timing the actual
 # transition for the player's diagnostics, even during that warmup.
 if changed:last=now
 return changed
