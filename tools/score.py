"""Whiteout. Original looping score and synthesized effects, no samples required."""
import numpy as np, subprocess
from scipy.signal import butter,sosfilt,oaconvolve
from pathlib import Path
np.random.seed(211)
rate=44100
tau=np.pi*2
sin=np.sin
exp=np.exp
def time(dur):return np.arange(round(dur*rate))/rate
def tone(f,t):return sin(tau*f*t)
def env(t,a,d):return (1-exp(-t/a))*exp(-t/d)*np.clip((t[-1]-t)*60,0,1)
def noise(t,lo,hi):
 y=sosfilt(butter(3,[lo,hi],btype='bandpass',output='sos',fs=rate),np.random.randn(len(t)))
 return y/np.std(y)
def gong(f,t):
 return sum(a*tone(f*k,t)*exp(-t*k*.9) for k,a in [(1,1),(2,.33),(3.01,.25),(4.21,.19),(5.12,.22),(6.81,.08)])*env(t,.004,1.4)
def reverb(y,w,wrap=False):
 t=time(2.94)
 result=[]
 for c in range(2):
  ir=noise(t,79,4400)*env(t,.022,.48)
  ir/=np.linalg.norm(ir)
  echo=oaconvolve(y,ir)
  if wrap:echo[:len(ir)-1]+=echo[len(y):]
  result.append(np.pad(y,(0,len(ir)-1))+echo*w)
 return np.stack(result,axis=1)[:len(y) if wrap else None]
def save(name,y,wet=.0,wrap=False):
 if wet:y=reverb(y,wet,wrap)
 if wrap:
  n=380
  y[:n]*=np.linspace(.15,1,n).reshape((-1,)+(1,)*(y.ndim-1))
  y[-n:]*=np.linspace(1,.15,n).reshape((-1,)+(1,)*(y.ndim-1))
 y=y/(np.abs(y).max()+1e-6)
 subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(rate),'-ac',str(y.shape[1] if y.ndim>1 else 1),'-i','pipe:0','-c:a','libvorbis','-q:a','6','sound/'+name+'.ogg'],input=(np.tanh(y*1.5)*.88).astype('f').tobytes(),check=True)
t=time(.42)
save('paw',env(t,.003,.065)*(.23*noise(t,1800,8000)+.6*noise(t,65,330)+.15*noise(t,340,800))+.58*tone(76,t)*env(t,.005,.053))
save('shot',(sin(880*t+38*(1-exp(-t*57)))+.53*sin(3800*t+84*(1-exp(-t*12)))+.6*noise(t,580,6400))*env(t,.001,.064)+tone(96,t)*env(t,.005,.11),.27)
t=time(1.45)
save('break',(.63*noise(t,100,2300)+.23*noise(t,4100,9200))*env(t,.001,.138)+sum(tone(f,t)*env(t,.003,.103) for f in [790,2360,3318])*.2+sin(t*272+6*(1-exp(-t*57)))*env(t,.004,.34),.41)
save('hit',noise(t,45,530)*env(t,.004,.185)+.27*noise(t,2800,7000)*env(t,.003,.076)+sin(t*240+11*(1-exp(-t*40)))*env(t,.003,.41),.25)
save('leap',(noise(t,180,1200)+.5*noise(t,40,187))*env(t,.061,.157)+sin(860*t+1170*t*t)*env(t,.06,.137)*.23)
save('rush',noise(t,70,620)*env(t,.023,.244)+sin(t*420+179*(1-exp(-t*13)))*env(t,.04,.2)+.23*noise(t,1900,5600)*env(t,.052,.32),.48)
save('light',gong(880,t)+.49*gong(1320,t),.38)
save('tick',gong(660,t)*exp(-t*10),.33)
t=time(3)
save('chime',sum(np.roll(gong(f,t),i*5300) for i,f in enumerate([440,659.26,880,1108.7])),.48)
save('lost',sum(tone(f,t)*env(t,.045,1) for f in [55,82.4,110,130.81])+noise(t,40,310)*env(t,.21,.47),.6)
freq=np.interp(t,[0,.28,.48,1.18,1.71,2.46,3],[313,540,583,549,519,391,272])+2*sin(t*24)+4*sin(t*15)
phase=np.cumsum(freq)*tau/rate
save('howl',(sin(phase)+.25*sin(2*phase)+.09*sin(3*phase)+.06*noise(t,430,1260))*np.interp(t,[0,.26,.54,1.6,2.6,3],[0,.76,.94,.68,.09,0]),.86)
t=time(12)
for name,low,high in [('wind',90,870),('storm',32,113),('ski',960,5800)]:
 save(name,np.stack([noise(t,low,high)*(.75+.2*tone(.25,t)+.12*tone(.58,t))+.18*noise(t,high,high*1.9) for i in range(2)],axis=1),0,True)
def hz(n):return 440*2**((n-69)/12)
def mix(song,y,when,vol=1):
 i=int(when*rate)%len(song)
 n=min(len(song)-i,len(y))
 song[i:i+n]+=vol*y[:n]
 if n<len(y):song[:len(y)-n]+=vol*y[n:]
def string(n,d,slow=False):
 t=time(d)
 f=hz(n)
 out=0
 for delta in [.996,1,1.003]:
  ph=tau*f*delta*t+.12*sin(t*26+.5*n)
  out+=sum(sin(ph*i)/i**1.44 for i in range(1,10))
 return out*(env(t,.58,3.8) if slow else env(t,.017,.14))*.28
chords=[[38,45,53,57,64],[34,41,53,57,62],[41,48,53,57,60],[36,43,52,55,62],[38,45,50,57,65],[34,41,50,57,65],[31,38,50,58,65],[36,43,52,55,64]]
for name,bpm in [('summit',82),('chase',156),('eclipse',174)]:
 beat=60/bpm
 run=name!='summit'
 song=np.zeros(round(rate*beat*8*8*2))
 for bar in range(16):
  notes=chords[bar%8]
  base=bar*beat*8
  for j,n in enumerate(notes):
   mix(song,string(n,beat*8+2,True),base+.038*j,.35 if j else .63)
  for j,m in enumerate([2,3,4,3,2,4,3,1]):
   if not run and j%3!=0:continue
   t=time(2.6)
   mix(song,gong(hz(notes[m]+12),t),base+j*beat,.22 if run else .44)
  if run:
   for j in range(16):
    n=notes[[0,1,2,0,3,2,1,0][j%8]]
    when=base+j*beat/2
    mix(song,string(n,.62),when,1.06 if j%3==0 else .7)
    t=time(.74)
    if j in [0,3,6,8,11,12,14] or (name=='eclipse' and j%2==0):
     mix(song,sin(305*t+10*(1-exp(-54*t)))*env(t,.001,.129)+.22*noise(t,60,370)*env(t,.001,.08),when,2.05)
    if j in [4,12] or (bar in [3,7,11,15] and j>12):
     mix(song,(tone(178,t)+.75*noise(t,1200,6700))*env(t,.002,.095),when,.66)
    mix(song,noise(t,5400,12400)*env(t,.001,.045),when,.125 if j%2 else .064)
    if bar%4==0 and j==0:
     t=time(3)
     mix(song,noise(t,1800,12100)*env(t,.003,.72),when,.21)
  if bar>=8 or not run:
   for j,n in enumerate([[69,72,76],[74,72,69],[65,69,72],[67,64,60],[69,72,77],[76,74,69],[70,69,65],[67,64,62]][bar%8]):
    mix(song,string(n,beat*4,True),base+beat*[0,3,5][j],.65)
 save(name,np.tanh(song*.47),.31 if run else .71,True)
