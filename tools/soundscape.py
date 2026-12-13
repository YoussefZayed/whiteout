"""Whiteout • granular foley, orchestral stems and suspended-air harmonics.
All the sounds here are generated from oscillators, filtered air and impulses.
"""
import numpy as np
import subprocess
from scipy.signal import butter,sosfilt,oaconvolve
rng=np.random.default_rng(66236)
rate=44100
pi=np.pi
sin=np.sin
exp=np.exp
def length(s):return round(rate*s)
def time(s):return np.arange(length(s))/rate
def hz(note):return 440.*2.**((note-69.)/12.)
def wind(t,low,high):
    y=sosfilt(butter(3,[low,high],fs=rate,btype='bandpass',output='sos'),rng.normal(size=len(t)))
    return y/(np.std(y)+1e-8)
def impulse(t,a,d,s=0.):
    p=(t-s).clip(0.)
    return (1-exp(-p/a))*exp(-p/d)
def waveform(t,f):return sin(2*pi*f*t)
def tone(t,start,end,k):
    return sin(2*pi*(end*t+(start-end)/k*(1-exp(-k*t))))
def place(song,y,sec,gain=1.):
    a=length(sec)%len(song)
    b=min(len(y),len(song)-a)
    song[a:a+b]+=y[:b]*gain
    if b<len(y):song[:len(y)-b]+=y[b:]*gain
def room(y,tail,amount,wrap):
    r=time(tail)
    out=[]
    for i in range(2):
        air=wind(r,123,5000)
        shape=impulse(r,.016,tail*.153)
        wet=shape*(air*.37+wind(r,205,1823)*.81)
        wet/=np.linalg.norm(wet)
        echo=oaconvolve(y,wet)
        if wrap:echo[:len(r)-1]+=echo[len(y):]
        out.append(np.pad(y,(0,len(r)-1))+amount*echo)
    return np.stack(out,axis=-1)[:len(y) if wrap else None]
def save(name,y,reflection=0.,tail=1.3,loop=False):
    if reflection>0.:y=room(y,tail,reflection,loop)
    if loop:
        for j in range(115):
            y[j]*=.25+.75*j/115
            y[-1-j]*=.25+.75*j/115
    y-=y.mean(axis=0)
    x=y/max(1e-5,np.percentile(np.abs(y),99.995))
    y=np.tanh(x*1.428)*.86
    subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-f','f32le','-ar',str(rate),'-ac',str(1 if y.ndim==1 else y.shape[-1]),'-i','pipe:0','-c:a','libvorbis','-q:a','6','sound/'+name+'.ogg'],input=y.astype('f').tobytes(),check=True)
    print(name,round(len(y)/rate,2),round(20*np.log10(np.sqrt((y*y).mean())),2),flush=True)
def scatter(s,lo,hi,count,peak,decay,drip=.002):
    result=np.zeros(length(s))
    for i in range(count):
        a=rng.uniform(lo,hi)
        b=rng.uniform(.15,.96)
        t=time(min(s,rng.uniform(.008,decay)*5))
        start=peak+rng.exponential(drip)
        if start>s-.03:continue
        particle=waveform(t,a+rng.uniform(-160,160)*t)*impulse(t,.00077,decay*.34*b)
        place(result,particle,start,b)
    return result/(1e-5+np.std(result))
def foley():
    # Contact, powder compression, and a second softer pad landing.
    for i in range(6):
        t=time(.354)
        low=rng.uniform(54.,84.)
        body=tone(t,151.,low,54.)*impulse(t,.003,.047)*1.43
        pad=wind(t,71.,236.)*impulse(t,.0028,.061)*.79
        crystal=scatter(.354,1670.,9580.,132,.005,.012,.022)
        tail=wind(t,760.,4600.)*impulse(t,.005,.038)
        drag=wind(t,290.,1240.)*impulse(t,.013,.044,.026)
        paw=body+pad+.077*crystal+.35*tail+.29*drag
        out=paw+np.roll(paw,length(rng.uniform(.029,.052)))*.37
        volume=10.**((i%2*2.-1.)*np.array([.96,-.96])/20.)
        save('step'+str(i),out[:,None]*volume)
    t=time(1.116)
    tail=wind(t,92,365)*impulse(t,.025,.084,.08)
    y=2.3*tone(t,112.,41.,26.)*impulse(t,.004,.161)+wind(t,36,184)*impulse(t,.006,.147)+.44*wind(t,432,3870)*impulse(t,.007,.086)
    save('land',y+.47*tail+.044*scatter(1.116,940,8100,480,.023,.027,.105),.21)
    t=time(1.46)
    gust=.68*wind(t,104,687)+.17*wind(t,700,1650)+.12*wind(t,1897,5600)
    lung=impulse(t,.063,.186)*np.clip(1+.28*waveform(t,12.),0.,1.1)
    save('breath',lung*gust+np.roll(lung,length(.61))*wind(t,227,1093)*.41,.09,1.14)
    t=time(.92)
    y=(wind(t,136,670)+.29*wind(t,1280,4730))*exp(-((t-.115)/.085)**2)
    y+=.4*tone(t,318.,85.,6.)*impulse(t,.018,.084)
    for j in range(2):
        out=np.stack([y,np.roll(y,length(.0015))*.22],axis=-1)
        save('pass'+str(j),out[:,::1-j*2])
    t=time(.685)
    y=.66*tone(t,1763.,256.,36.)*impulse(t,.003,.048)+1.6*tone(t,133.,73.,44.)*impulse(t,.003,.094)
    y+=.65*wind(t,170,790)*impulse(t,.007,.076)+.33*wind(t,1100,7600)*impulse(t,.008,.07)
    save('shot',y+.32*wind(t,430,940)*impulse(t,.006,.082,.032),.19,.97)
    t=time(1.73)
    f=np.interp(t,[0,.124,.196,.264,.388,.544,.69,1.73],[438.,533.,505.,484.,428.,385.,308.,273.])
    jitter=wind(t,1.,37.)*18.
    ph=2.*pi*np.cumsum(f+jitter)/rate
    rasp=wind(t,471,3218)*.17+sin(ph)+.64*sin(ph*2.)+.4*sin(ph*3.)+.32*sin(ph*4.04)
    env=np.interp(t,[0,.09,.19,.36,.52,.67,1.73],[0,.53,.73,.58,.71,.0,0.])*(.68+.31*waveform(t,31.)+.1*wind(t,5.,45.))
    save('cry',env*rasp,.61,1.86)
    t=time(2.62)
    y=tone(t,157.,40.,2.23)*impulse(t,.051,.68)+.56*wind(t,48,350)*impulse(t,.11,.61)
    y+=sum(.29*waveform(t,hz(note))*impulse(t,.129,.846) for note in [50,57,62,69,76])
    save('suspend',y,.87,2.1)
    t=time(1.83)
    y=.34*wind(t,75,648)*impulse(t,.029,.29)+tone(t,69.,38.,3.2)*impulse(t,.027,.33)
    y+=.17*wind(t,710.,2673.)*impulse(t,.082,.12)
    save('boost',y,.17,1.6)
    t=time(12.8)
    air=np.stack([wind(t,26.,72.)*(.35+.26*waveform(t,5./12.8))+.23*wind(t,77.,238.)+.061*wind(t,469.,1583.) for i in range(2)],axis=1)
    save('pressure',air,loop=True)
    t=time(23.7)
    notes=[38,45,57,62,64,69,77,81]
    y=np.zeros(len(t))
    for j,n in enumerate(notes):
        k=rng.integers(7,21)
        f=round(hz(n)*23.7)
        y+=waveform(t,f/23.7)*sin(pi*t*k/23.7)**4*.42
        y+=waveform(t,(f+1.4)/23.7)*sin(pi*t*(k+1.)/23.7)**2*.29
    y+=.23*wind(t,641.,2369.)*(.5+.46*waveform(t,.211))
    save('aether',y,.89,2.7,True)
def string(n,duration,attack=.049,decay=.38,trem=0.):
    t=time(duration)
    n0=hz(n)
    base=2.*pi*n0*t
    swell=impulse(t,attack,decay)*np.clip((duration-t)*11.,0.,1.)
    weight=.75+.22*sin(29.*t+n)+.04*sin(13.*t) if trem else 1.
    y=np.zeros(len(t))
    for j,d in enumerate([-.0019,0.,.0029]):
        ph=base*(1.+d)+.194*sin((27.+j*.87)*t+j*1.68+n*.3)
        y+=sum(sin(ph*(k+1)+k*.43)*(.59 if k==0 else 1.3)/(k+1)**1.23 for k in range(9))
    return .27*swell*weight*(y+.13*wind(t,min(710,n0*1.4),3100.))
def score(name,bpm):
    beat=60./bpm
    n=length(beat*128)
    base=np.zeros(n)
    pulse=np.zeros(n)
    # D Aeolian. Each eight-beat change retains at least one common upper voice.
    chords=[[38,45,50,57,64],[34,41,50,57,62],[41,48,53,60,65],[36,43,52,55,62],[38,45,53,57,64],[34,41,53,57,62],[31,38,50,58,65],[36,43,52,55,64]]
    if name=='eclipse':
        chords=[[n-5 for n in c] for c in chords]
        chords=chords[4:]+chords[:4]
    t=time(.889)
    big=1.7*tone(t,107.,52.,35)*impulse(t,.002,.161)+.56*wind(t,63.,240.)*impulse(t,.002,.081)
    small=tone(t,198.,107.,38)*impulse(t,.001,.089)+wind(t,170.,661.)*impulse(t,.009,.091)
    skin=wind(t,235.,1548.)*impulse(t,.003,.122)+.32*wind(t,866.,4427.)*impulse(t,.001,.026)
    cache={}
    def note(n):
        if n not in cache:cache[n]=string(n,.77,.009,.1)
        return cache[n]
    for bar in range(16):
        line=chords[bar%8]
        start=bar*8*beat
        for j,note0 in enumerate(line):
            place(base,string(note0,beat*10.,.57,beat*7.4,1.),start+.051*j,.326 if j else .461)
        for i,m in enumerate([0,1,2,3,0,1,4,2,0,1,3,2,1,2,4,3]):
            at=start+i*beat*.5
            place(base,note(line[m]),at,.41 if i%3 else .62)
            if i in [0,3,6,8,11,12,14]:place(base,big,at,1.1 if i in [0,8] else .73)
            if i in [2,6,9,14]:place(pulse,small,at,.54)
            if i in [4,12]:place(pulse,skin,at,.605)
            if i in [0,5,7,8,12,15]:place(pulse,big,at,.51)
            place(pulse,note(line[[1,3,2,4,0,2,3,4][i%8]]+12),at,.57 if i%2==0 else .31)
            place(pulse,wind(t,2200.,9100.)*impulse(t,.002,.066),at,.154 if i%2 else .073)
        if bar%4==3:
            rise=wind(time(beat*8),218,4210.)*np.linspace(0.,1.,length(beat*8))**2
            place(pulse,rise,start,.119)
        for j,index in enumerate([[2,4,3],[2,3,4],[0,3,2],[4,3,1]][bar%4]):
            pitch=line[index]+(12 if bar>=8 else 0)
            bow=string(pitch,beat*4.,.19,.746,1.)
            place(pulse,bow,start+[0,3.5,5][j]*beat,.84)
        if bar%4==0:
            place(pulse,big,start,1.67)
            place(base,skin,start,.57)
    save(name,np.tanh(.62*base),.44,2.35,True)
    save(name+'_flow',np.tanh(.58*pulse),.37,1.82,True)
def bells():
    # A mallet transient and pairs of lightly detuned partials ring together.
    t=time(2.71)
    y=np.zeros(len(t))
    for ratio,gain,decay in [(1,.87,.748),(1.998,.51,.49),(2.405,.29,.58),
                             (3.01,.267,.32),(4.372,.153,.21),(7.053,.175,.11)]:
        f=220.*ratio
        y+=(waveform(t,f)+.42*waveform(t,f*1.0037))*gain*impulse(t,.003,decay)
    y+=tone(t,809.,144.,66.)*impulse(t,.00048,.061)*.61
    y+=wind(t,1270.,6524.)*impulse(t,.00074,.014)*.201
    y*=np.minimum(1.,(t[-1]-t)/.23)
    save('bronze',y,.42,1.7)

if __name__=='__main__':
    foley()
    score('chase',156)
    score('eclipse',174)
    bells()
