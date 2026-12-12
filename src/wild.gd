extends RefCounted
# A continuous downhill circuit. Both ends share 182 metres of ice cave,
# the same tangent, and the same fall line.
# The origin shifts in the middle, out of sight of the open world.
const LENGTH=4500
# These pullouts are safe to use from a standing start. The second one
# drops you directly into the eight crossings, without a long lead-in.
const ENTRIES=[
 [38,"The Hollow","Follow the pack. A missed jump costs speed. Keep running."],
 [3824,"Sky Steps","Land on all eight ice floes. Tap for short gaps. Hold to glide across the long one."],
 [540,"Sunbreak","Leap from the sunlit ridge. Press Shift to dive into the valley."],
 [2010,"Moon Pass","Take the high path or slide under the fallen tree."],
 [2428,"Afterglow","Run beneath the aurora. Catch the wind and dive into the herd."]]
const STEPS=[
 [3900,"gap",13],[3948,"gap",15],[3999,"gap",17],[4053,"gap",19],
 [4121,"gap",64],[4231,"gap",17],[4290,"gap",22],[4354,"gap",27]]
const TURNS=[
 [-52,91,-58],[108,205,42],[227,332,-48],[354,468,52],[485,596,-4],
 [790,901,61],[923,1043,-52],[1086,1206,51],[1225,1313,-21],
 [1366,1487,-59],[1492,1610,56],[1630,1739,-41],[1750,1860,49],
 [1893,2000,-31],[2037,2147,48],[2168,2297,-51],[2342,2444,4],
 [2655,2772,-52],[2780,2903,55],[2938,3042,-43],[3072,3180,53],
 [3220,3350,-55],[3361,3479,51],[3491,3602,-52],[3640,3749,0],
 [3774,3870,29],[3892,3986,-19],[4008,4116,28],[4140,4248,-36],
 [4279,4362,0],[4448,4591,-58]
]
const RIDGES=[[315,1],[1041,-1],[1556,1],[2097,-1],[2391,1],[2906,-1],[3434,1],[3680,-1]]
const WALLS=[
 [142,250,-1],[421,526,1],[841,945,-1],[1121,1231,1],[1286,1398,-1],
 [1613,1721,1],[1750,1874,-1],[1911,2009,1],[2172,2297,-1],
 [2691,2824,1],[2990,3090,-1],[3156,3293,1],[3301,3379,-1],[3517,3623,1],
 [4089,4203,1]
]
const ROUTE=[
 [103,"log"],[203,"rock",0],[315,"arch"],[412,"log"],[498,"arch"],[622,"drop",39],
 [827,"log"],[900,"gate",-4],[1041,"arch"],[1166,"gap",52],[1282,"arch"],
 [1371,"rift"],[1478,"log"],[1556,"arch"],[1655,"gate",4],[1797,"gap",66],[1963,"arch"],
 [2097,"arch"],[2183,"log"],[2262,"rift"],[2391,"arch"],[2498,"drop",52],
 [2697,"log"],[2790,"gate",4],[2906,"arch"],[3012,"rock",0],[3121,"rift"],
 [3210,"gap",67],[3340,"log"],[3434,"arch"],[3534,"gate",4],[3595,"log"],[3680,"arch"],[3793,"rift"]
]+STEPS
const DRIFTS=[[386,-4.9],[813,5.1],[1439,-4.95],[1941,-5.1],[2154,5.1],[2670,-4.9],[3565,5.14]]
const TREES=[
 [125,4.3],[255,3.52],[454,-2.85],[553,3.86],[960,-2.34],[978,3.85],
 [1112,-2.81],[1309,1.79],[1342,-3.2],[1621,3.4],[1890,-1.96],
 [2003,-4.19],[2238,2.41],[2320,-4.25],[2717,-2.45],[2831,3.42],
 [2977,-3.4],[3061,3.72],[3161,-1.67],[3322,2.84],[3380,-4.33],[3734,2.91]
]
const CAVES=[[-91,91],[1218,1374],[3119,3177],[4409,4591]]
const NAMES=["The Hollow","Pine Run","Sunbreak","River of Glass","The Spines","Moon Pass","Afterglow","North Face","Sky Steps","The Hollow"]
const SECTIONS=[0,94,605,1210,1628,2070,2472,2966,3824,4409]
static func icefield(s:float)->float:
 return smoothstep(3791.,3870.,s)*(1.-smoothstep(4365.,4412.,s))
static func height(s:float)->float:
 # A windward rise, ascending floes, then a series of stepped descents.
 var rise=8.63*smoothstep(3790.,3886.,s)
 var steps=[1.63,2.14,1.55,1.08,-4.63,-2.94,-2.88,-4.58]
 for j in STEPS.size():
  var at=STEPS[j][0]
  if s<at:break
  rise+=steps[j]*smoothstep(at,at+STEPS[j][2],s)
 return rise*(1.-smoothstep(4383.,4401.,s))
static func solar_phase(s:float)->float:
 return (s-600.*smoothstep(2900.,4340.,s))/3900.
static func region(s):
 for j in range(SECTIONS.size()-1,-1,-1):
  if s>=SECTIONS[j]:return NAMES[j]
 return NAMES[0]
static func cover(s):
 var i=fposmod(s,LENGTH)
 return (.28+.73*(.5+.5*sin(i*.013))) * (1.-smoothstep(1090.,1208.,i)*.78*(1.-smoothstep(1584.,1690.,i)))
