"""Original 48 kHz sword sounds for the standalone listening room.

No audio input, sample library, network request or changes to the game.
The seed identifies one physical gesture, not a particular mixdown.
"""
import io
import json
from pathlib import Path
from functools import lru_cache

import numpy as np
import soundfile as sf
from scipy import signal
import pyloudnorm as pyln

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "制作记录" / "R12_听剑"
RATE = 48000
SWORDS = ("青萍", "玄岳", "残红")
MIXES = ("破风", "沉劲", "近锋")
HOLD = 1.43
MARKS = [.655, 1.215]
RELEASE = [.095, .095 + 10/60, .095 + 38/60]
TOUCH = [RELEASE[0]+22/60, RELEASE[1]+24/60, RELEASE[2]+22/60]
# Allow a last trailing edge and an unhurried natural decay.
LENGTH = 3.78
LEAD = [.095, .083, .208]
T = 2*np.pi


def ticks(s):
    return int(round(RATE*s))


def clock(s):
    return np.arange(ticks(s), dtype=float) / RATE


def gain(db):
    return 10**(db/20)


def smooth(t, begin, end):
    x = np.clip((t-begin)/(end-begin), 0, 1)
    return x*x*(3-2*x)


def fade(t, begin, rise, end, fall):
    return smooth(t, begin, begin+rise) * (1-smooth(t, end-fall, end))


def crest(t, when, up, down, power=1.4):
    u = np.abs(t - when) / np.where(t < when, up, down)
    return np.exp(-(u**power))


def knock(t, start, attack, tail):
    return smooth(t, start, start+attack)*np.exp(-np.maximum(0, t-start)/tail)


def osc(freq, offset=0):
    return np.sin(T/RATE * np.cumsum(freq) + offset)


def fit(x, target=1., win=.012):
    # Short-time level, insensitive to the length of a trailing silence.
    n = min(len(x), ticks(win))
    s = np.cumsum(x*x)
    peak = np.max(s[n:]-s[:-n])/n
    return x * (target/np.sqrt(peak+1.e-14))


@lru_cache(maxsize=600)
def band(lo, hi):
    return signal.butter(2, [max(18, lo), min(20500, hi)], fs=RATE, btype='band', output='sos')


def filtered(x, lo, hi):
    return signal.sosfilt(band(round(lo, 1), round(hi, 1)), x)


def puff(rng, t, lo, hi):
    x = filtered(rng.normal(size=len(t)), lo, hi)
    return x / max(.000001, np.std(x))


def drift(rng, t, speed):
    k = np.arange(0, t[-1]+2/speed, 1/speed)
    return np.interp(t, k, rng.normal(size=len(k)))


def formant(rng, t, freq, width=.41, speed=45):
    # Interpolate neighbouring bands in log frequency. Breath and metal
    # travel continuously, without pitching up a single recorded sample.
    pos = np.log2(np.maximum(35, freq)) + .038*drift(rng,t,speed)
    step = max(.16, width*.86)
    grid = np.arange(pos.min()-2*width, pos.max()+2*width, step)
    out = np.zeros(len(t))
    raw = rng.normal(size=len(t))
    for k in grid:
        center = 2**k
        if center < 31 or center > 16000:
            continue
        comp = filtered(raw,center*2**(-step*.47),center*2**(step*.47))
        out += comp/np.std(comp) * np.exp(-.5*((pos-k)/width)**2)
    return out/np.std(out)


def modes(rng, t, roots, decay, seed=.001, tilt=.55, start=0., amount=.06):
    # Excite several separate, imperfectly coupled bending modes.
    out = np.zeros(len(t))
    for i, f in enumerate(roots):
        decay_i = decay * rng.uniform(.76,1.18) / (1+i*tilt)
        freq = f*rng.uniform(1-seed,1+seed)
        env = knock(t,start,.00048+min(.005,.19/freq),decay_i)
        fm = 1 + amount*np.exp(-np.maximum(0,t-start)/.013)
        out += osc(freq*fm,rng.uniform(-1.,1.))*env*rng.uniform(.73,1.21)/(1+i*tilt)
    return fit(out)


def stereo(x, pan=0, wide=0, extra=None):
    p = np.clip(np.asarray(pan), -.93, .93)
    a = np.sqrt(1-p)*x
    b = np.sqrt(1+p)*x
    if wide:
        side = extra if extra is not None else filtered(np.roll(x,23)-np.roll(x,59),380,12500)*.55
        a += wide*side
        b -= wide*side
    return np.column_stack((a,b))


def layer(dst, offset, src, level=1.):
    start=ticks(offset)
    a,b = max(start,0), min(len(dst),start+len(src))
    if b>a:
        dst[a:b] += src[a-start:b-start] * level


def trim(a, release=.018):
    a = a.copy()
    n = max(2,min(len(a)//2,ticks(release)))
    env = np.sin(np.linspace(0,np.pi/2,n))**2
    a[-n:] *= env[::-1,None]
    a[:14] *= np.linspace(0,1,14)[:,None]
    return a


@lru_cache(maxsize=24)
def space(index, channel):
    # A few nearby flagstones followed by a diffuse, strongly damped
    # open-air tail. Each side has its own set of reflections.
    rng = np.random.default_rng(6321 + channel + index*137)
    length = [.51,.62,.265][index]
    t=clock(length)
    impulse=np.zeros(len(t))
    for delay,amp in ((.012,.39),(.026,.32),(.038,-.26),(.061,.25),(.078,.19),(.111,-.13),(.155,.093)):
        impulse[ticks(delay*rng.uniform(.87,1.13))] = amp
    b = puff(rng,t,270,5200)
    noise = (b*.6 + puff(rng,t,129,1841)*.86)*np.exp(-t*6.6/length)*smooth(t,.017,.044)
    return filtered(impulse,145,6230)+noise/np.linalg.norm(noise)*.49


def finish(y, index, wet=.16, decay=.36, grit=.34):
    # Soft saturation only on the dry transient, before the outdoor tail.
    y=trim(y)
    y=signal.sosfilt(signal.butter(2,32,fs=RATE,btype='highpass',output='sos'),y,axis=0)
    y=np.tanh(y*grit)/grit
    dst=np.pad(y,[(0,ticks(decay)),(0,0)])
    for c in (0,1):
        echo=signal.fftconvolve(y[:,c],space(index,c))
        dst[:min(len(dst),len(echo)),c] += wet*echo[:len(dst)]
    return trim(dst,.045)


def friction(rng, t, pitch, speed, damp=1.):
    """Granular nicks excite a set of short, non-harmonic blade resonances."""
    rate=np.clip(speed*(1+.23*drift(rng,t,39)),10,7500)
    spikes=(rng.random(len(t))<rate/RATE)*rng.normal(size=len(t))
    x=clock(.077)
    ir=np.zeros_like(x)
    for i,f in enumerate([417,831,1130,1721,2516,3011,3327,4280,5735,7636]):
        ir += np.cos(T*x*f*pitch*rng.uniform(.96,1.05))*np.exp(-x*(92+9*i)*damp)/(1.+i*.117)
    ir*=1.-smooth(x,.061,.077)
    tail=signal.fftconvolve(spikes,ir)[:len(t)]
    return filtered(tail/max(np.std(tail),.0001),270,10240)


def singing_air(rng,t,pitch,bend):
    # Narrow eddies driven by pressure. Slow drift and breath split
    # each ridge into an airy pair, without a tonal attack.
    base=pitch*(1+.009*drift(rng,t,11)+.004*drift(rng,t,39))*bend
    y=np.zeros(len(t))
    for i,scale in enumerate([1.,1.019,1.517,2.37,2.765,3.173]):
        z=osc(base*scale*(1+.007*drift(rng,t,16)),rng.uniform(0,T))
        y+=z*(1+drift(rng,t,17)*.46)*[.53,.31,.32,.17,.14,.07][i]
    return y


class Voice:
    def __init__(self, sword, mix):
        self.s=sword
        self.m=mix
        self.pitch=[1.,.683,1.28][sword]
        self.heft=[1.,1.31,.76][sword]
        self.air=[1.,.77,.68][mix]
        self.edge=[.79,.67,1.36][mix]
        self.weight=[.86,1.34,.94][mix]
        self.wet=[.25,.214,.086][mix]

    def rng(self, event):
        return np.random.default_rng(907133+513*self.s+97*event)

    def charge(self):
        rng=self.rng(0)
        t=clock(2.19)
        s,m=self.s,self.m
        r=self.pitch
        d=drift(rng,t,16)
        # An inward breath from the sleeve to the guard. Leaks of air at
        # the folds make a nonperiodic texture even when fully drawn.
        draw=smooth(t,.055,1.20)
        swell=sum(crest(t,k-.052,.154-.013*i,.071,1.8)*(.83+.09*i) for i,k in enumerate(MARKS))
        stress=.46*draw+.63*swell
        gust=1.+.133*d+.051*drift(rng,t,83)
        sleeve=(.47*puff(rng,t,610,2960)+.30*puff(rng,t,2070,7980)+.81*puff(rng,t,170,650))
        sleeve *= (crest(t,.094,.034,.052)+.61*crest(t,.161,.026,.049))*(1+.34*drift(rng,t,72))
        breath=formant(rng,t,(183+284*draw+191*swell+18*d)*r,.52)
        warm=puff(rng,t,54*r,255*r)
        gusts=breath*.57+warm*.73+puff(rng,t,360,4300)*.121
        air=gusts*stress*gust*self.air
        # Short pressure changes, never three sustained struck notes.
        body=np.zeros_like(t)
        thread=np.zeros_like(t)
        ribbon=puff(rng,t,1130*r,5880*r)
        for i,k in enumerate(MARKS):
            up=.044+.008*i
            a=(.7+.16*i)*self.heft
            x=np.maximum(0,t-k)
            bow=osc((165-37*i+92*np.exp(-x/.021))*r)
            catch=puff(rng,t,81*r,391*r)*.66+bow*.49
            body+=a*catch*knock(t,k-.009,.012,.042+.018*i)
            # Broad, noisy exhalation through a narrow aperture.
            focus=420+176*i
            breath1=puff(rng,t,focus*r,(1550+i*136)*r)
            thread+=(.32+.042*i)*(breath1+.49*ribbon)*crest(t,k-.002,up,.038)
            thread+=puff(rng,t,550,3490)*.22*crest(t,k+.024,.008,.027)
        steel=formant(rng,t,(670+208*draw+146*swell)*r,.18)
        coil=filtered(puff(rng,t,70,590)*(1+.23*d),72,286)
        core=coil*draw*.25*(1+drift(rng,t,9)*.11)
        core+=.088*steel*(.43*draw+.88*swell)
        if s==1:
            core+=puff(rng,t,76,116)*.42*draw
            sleeve+=puff(rng,t,82,240)*.58*crest(t,.157,.04,.10)
        if s==2:
            thread+=ribbon*.13*swell
        # The three mixes differ in timing and source, not just equalisation.
        rise=smooth(t,.114,1.215)
        throat=singing_air(rng,t,[357,191,499][s],.76+.25*rise)
        hush=(.24+rise*.51)*smooth(t,.06,.67)
        touch=friction(rng,t,r,270+swell*1300)
        wrist=sum(crest(t,k-.02,.035,.024)*(1+.1*i) for i,k in enumerate(MARKS))
        drawcloth=.21*sleeve+.14*touch*crest(t,.145,.039,.079)
        if m==0:
            airflow=formant(rng,t,(277+326*rise+114*swell)*r,.24)
            pressure=.24*warm+.29*airflow+.125*ribbon
            whispers=pressure*(hush+.14*swell)
            mono=air*.43+core*.67+.31*body+.25*thread+drawcloth+whispers
            mono+=.242*throat*(rise+.23*swell)+touch*.103*wrist
            mono+=puff(rng,t,4380,10610)*.126*crest(t,1.217,.24,.096)
        elif m==1:
            rumble=puff(rng,t,46,144)
            strain=osc((80+36*draw)*[1.,.75,1.12][s]+2.7*d)
            undertone=np.tanh((strain+.37*warm)*1.93)
            mono=.25*air+core+.49*body+.11*thread+.18*sleeve
            mono+=.43*rumble*(.17*draw+.71*rise)+undertone*.32*(hush+.31*swell)
            mono+=touch*.068*wrist+.23*throat*hush
            for i,k in enumerate(MARKS):
                crest0=modes(rng,t,np.array([103,158,206])*[1.,.85,.72][i],.084,.05,.56,k-.004,.54)
                mono+=.49*crest0*(.6+.26*i)
            mono+=.49*rumble*knock(t,1.144,.195,.13)
        else:
            rub=friction(rng,t,r*.79,2100-1100*draw,1.9)
            parts=crest(t,.287,.108,.033)+.69*crest(t,.745,.165,.069)+.84*crest(t,1.15,.104,.051)
            husk=(puff(rng,t,408,3260)*.15+rub*.19)*parts*(1+.31*d)
            mono=.21*air+.29*body+.31*thread+.31*sleeve+.24*core+husk
            mono+=touch*.136*wrist
            mono+=.21*throat*hush+.28*warm*hush
            for i,k in enumerate(MARKS):
                mono+=puff(rng,t,340,1236)*knock(t,k,.0018,.021)*(.3+.068*i)
                mono+=puff(rng,t,143,357)*knock(t,k+.012,.004,.029)*.39
        side=stress*puff(rng,t,480,4360)*(.19 if m!=2 else .073)
        y=stereo(mono,.12*np.sin(t*9.7),.52,side)
        y*=fade(t,0,.028,2.19,.022)[:,None]
        y=finish(y*[.171,.239,.201][m],m,self.wet,.0)
        # Crossfade the sustain back onto itself. When the player holds,
        # loop between 1.51 and 2.19, without repeating any charge accents.
        j=ticks(1.51)
        n=ticks(.115)
        e=np.linspace(0,np.pi/2,n)[:,None]
        y[-n:]=y[-n:]*np.cos(e)+y[j-n:j]*np.sin(e)
        return y

    def cut(self,j):
        rng=self.rng(11+j)
        t=clock([.457,.426,.825][j])
        s,m=self.s,self.m
        pivot=LEAD[j]
        q=t-pivot
        vel=[.91,1.23,.77][j]*[1.,.861,1.19][s]
        wide=[.056,.043,.089][j]/vel
        u=q/wide
        # The edge passes the ear before the larger displaced mass.
        doppler=1.-.61*np.tanh(1.24*u)
        rush=np.power(1.+u*u,-1.16)
        pressure=np.power(1.+(u-.41)**2,-.9)
        focus=[744.,976.,493.][j]*self.pitch
        flutter=drift(rng,t,67)
        ribbon=formant(rng,t,focus*doppler,.376)
        ragged=(1+.175*flutter+.052*drift(rng,t,251))
        air=(ribbon+.33*puff(rng,t,380,3080))*rush*ragged
        silk=formant(rng,t,focus*(2.56+.74*np.tanh(-u)),.24)
        air+=.27*silk*rush**1.67
        body=formant(rng,t,198*vel**.72*(1.-.42*np.tanh(u-.18)),.574)
        body=body*.94*pressure*ragged
        # Fine shearing whistle underneath the main cut, disrupted by
        # turbulent air at the tip. It dies before the cloth finishes.
        slip=formant(rng,t,focus*.84*doppler+.081*focus,.145)
        spit=puff(rng,t,2510,8290)
        edge=slip*.48*rush**1.45+spit*.35*crest(t,pivot-.008,.021,.039)
        edge+=puff(rng,t,810,6400)*.38*crest(t,pivot,.005,.016)
        edge+=(puff(rng,t,462,2430)+.37*spit)*.27*crest(t,pivot+.038,.012,.035)
        # Sub pressure travels through the scabbard; no fixed musical pitch.
        thud=puff(rng,t,47,151)*.67*crest(t,pivot+.017,.031,.069)
        trail=.2*puff(rng,t,179,1643)*knock(t,pivot+.018,.074,.127)
        if j==2:
            # Shoulder opens in the gap, followed by the heel and downward arc.
            trail+=puff(rng,t,306,2193)*.22*crest(t,.053,.027,.043)
            trail+=puff(rng,t,90,488)*.31*crest(t,pivot-.118,.032,.026)
            swell=puff(rng,t,58,419)*knock(t,pivot+.013,.018,.181)
            body+=swell*.66
            thud+=osc(65+67*np.exp(-np.maximum(0,q)/.033))*knock(t,pivot-.004,.008,.105)*.61
            trail+=formant(rng,t,938-425*np.tanh(u),.48)*.47*knock(t,pivot,.036,.22)
        if s==0:
            air+=.41*formant(rng,t,1507*doppler,.16)*rush**1.32
            trail+=.29*puff(rng,t,625,2683)*knock(t,pivot,.048,.123)
        elif s==1:
            thud*=1.51
            body+=puff(rng,t,126,262)*.52*pressure
            edge+=.44*puff(rng,t,574,1081)*crest(t,pivot-.018,.023,.061)
        else:
            # A torn second edge behind the first, never a second contact.
            edge+=.68*puff(rng,t,1620,6093)*crest(t,pivot+.054,.016,.027)
            trail+=.21*spit*crest(t,pivot-.036,.011,.012)
        razor=friction(rng,t,self.pitch,3720,1.61)
        if m==0:
            # The pressure wave turns slowly round the faster thin edge.
            gliss=singing_air(rng,t,[552,698,356][j]*self.pitch,1.-.41*np.tanh(.84*u))
            gust=.91*air+.69*edge+(.32 if s==2 else .48)*gliss*crest(t,pivot+.009,.029,.076)
            gust+=.16*razor*rush
            low=(body+.46*thud)*self.weight
            tail0=.24*formant(rng,t,580*doppler*self.pitch,.18)
            trail+=tail0*knock(t,pivot+.031,.052,.14)
        elif m==1:
            gust=.53*air+.61*edge
            low=(body+1.09*thud)*self.heft*1.09
            low+=.45*modes(rng,t,[143,216,352],.081,.09,.88,pivot,.74)
            low+=.49*puff(rng,t,51,205)*knock(t,pivot+.022,.008,.186)
            trail+=.18*razor*crest(t,pivot-.022,.037,.026)
        else:
            snap=crest(t,pivot-.004,.016,.029,1.48)
            gust=air*.44*rush+edge*1.12*snap+razor*.58*snap
            # Cloth rush and catch, then a thin chipped edge in the wake.
            low=body*.68*pressure+thud*.54
            trail=trail*.46+spit*.131*crest(t,pivot+.059,.012,.069)
            trail+=.13*singing_air(rng,t,976*self.pitch,1.-.12*np.tanh(u))*knock(t,pivot,.003,.089)
            trail+=puff(rng,t,302,1777)*.37*crest(t,pivot+.044,.017,.023)
        y=stereo(gust+trail,-1.*np.tanh(u*.81)*[.49,-.61,.55][j],.41)
        y+=stereo(low,.028,.035)
        y*=fade(t,0,min(pivot*.46,.038),t[-1],.064)[:,None]
        power=[.368,.352,.49][j]*[.97,.95,1.14][m]
        return finish(y*power,m,self.wet,[.26,.25,.55][j],.72)

    def back(self,j):
        rng=self.rng(22+j)
        t=clock(.675)
        # Soft line drawn back past the listener and into the right shoulder.
        center=[.382,.414,.462][j]
        u=(t-center)/(.067*self.heft)
        q=1.-.56*np.tanh(u)
        base=[710,937,602][j]*self.pitch
        cross=.67*formant(rng,t,base*q,.26)+.26*formant(rng,t,base*q*1.93,.237)
        sleeve=puff(rng,t,220,1539)*.56+puff(rng,t,2680,5818)*.087
        curl=crest(t,center,.154,.061,1.73)
        wind=(cross+.81*sleeve)*curl*(1+.14*drift(rng,t,67))
        wind+=.41*sleeve*crest(t,center+.062,.013,.042)
        if self.s==2:
            wind+=.22*puff(rng,t,2064,5861)*crest(t,.16,.01,.031)
        if j==2:
            wind+=.52*puff(rng,t,84,265)*crest(t,center+.058,.038,.061)
        if self.m==0:
            wind*=.77
            wind+=.58*singing_air(rng,t,base*.83,1.-.39*np.tanh(u))*curl
        elif self.m==1:
            wind=wind*.88+puff(rng,t,136,438)*.36*curl
        else:
            wind=wind*.49+friction(rng,t,self.pitch,1720,1.89)*.31*curl**1.53
        pan=[.29,-.42,.27][j]*np.tanh(1.7*u)
        return finish(stereo(wind,pan,.46)*[.157,.13,.208][j]*self.air,self.m,.24,.29)

    def contact(self, what, j):
        rng=self.rng(36+4*what+j)
        t=clock(.445 if what!=2 else .668)
        s,m=self.s,self.m
        strike=[.83,.74,1.18][j]
        hard=self.weight*self.heft
        jitter=rng.uniform(.94,1.07)*[1.,1.119,.89][j]
        def grit(low,high,at,life,power=1.,rise=.00056):
            return puff(rng,t,low,high)*knock(t,at,rise,life)*power
        # Separate the tiny sharp crack from the flexing object behind it.
        snap=grit(1290*jitter,7604,.001,.008,.93)
        mass=grit(58,202,.006,.045,.71,.004)
        mass+=.64*modes(rng,t,np.array([86,174,236])*jitter,.057,.06,1.47,.005,.33)
        ret=np.zeros_like(t)
        if what==0: # wood, with a short dry split and settling splinters
            trunk=modes(rng,t,np.array([190,417,911,1698,2067,3274])*jitter,.046,.084,.38,.002,.028)
            body=trunk*.59+grit(322,1804,.004,.018,.81)+mass*.59
            snap+=grit(1120,2561,.003,.021,.53)+grit(545,4439,.014,.009,.32)
            for k in range(6 if j==2 else 3):
                when=rng.uniform(.017,.114)
                snap+=grit(1217,6951,when,rng.uniform(.0017,.005),.19)
            # Only a muted scuff on the returning edge, not six equal blows.
            ret=grit(424,1453,.10,.015,.21,.003)+grit(1314,3972,.108,.007,.091)
        elif what==1: # dense cloth and torso
            body=mass*.94+grit(129,420,.003,.043,1.01,.002)
            snap*=.67
            snap+=grit(352,3190,.0,.013,.84)+grit(1490,5800,.016,.012,.38)
            body+=grit(96,365,.026,.042,.48,.013)
            snap+=grit(421,1916,.046,.013,.39,.006)
            ret=grit(228,762,.102,.022,.201,.006)
        else: # real blade-on-blade contact is the only ringing sound
            partials=np.array([876,1434,2271,3110,3820,5558,7013])
            clang=modes(rng,t,partials*self.pitch*jitter,.144,.053,.216,.001,.012)
            brass=modes(rng,t,partials[1:]*jitter*1.12,.072,.113,.39,.003,.017)
            body=mass*.35+grit(273,820,.002,.031,.49)
            snap+=grit(731,4842,.0,.025,.72)
            snap+=.42*clang+.29*brass
            ret=grit(870,3004,.1,.021,.123,.003)
        if j==2:
            body+=.53*mass+grit(63,153,.023,.066,.36,.012)
            snap+=grit(675,2757,.023,.037,.31,.005)
        if s==1: body+=grit(78,135,.01,.076,.37,.007)
        if s==2: snap+=grit(2850,6530,.022,.012,.25)
        if m==0:
            snap*=.75
            body*=.78
        elif m==1:
            body+=grit(98,316,.017,.057,.38,.013)
            snap*=.69
        else:
            snap+=grit(485,1960,.003,.014,.37)
            body*=.66
        y=stereo(body*hard,.03)+stereo(snap*(.83+.26*self.edge)+ret,.051,.28)
        return finish(y*.43*strike,m,self.wet*.82,.27,.79)

    def falling(self):
        # Swarms converge, the swordsman crosses, a breath is held
        # before the huge blade reaches the flagstones at 728 ms.
        rng=self.rng(77+13*self.m)
        t=clock(2.575)
        s,m=self.s,self.m
        air=puff(rng,t,113,1360)*.43
        rise=(.55*formant(rng,t,(314+t*1350)*self.pitch,.47)+air)
        rise*=crest(t,.249,.126,.064,2)
        screen=stereo(rise*self.air,0,.52)
        for i in range(9):
            k=.065+i*.032
            w=puff(rng,t,522,3490)*.41+puff(rng,t,1698,6813)*.11
            sweep=w*crest(t,k,.034,.01)
            screen+=stereo(sweep,.59*np.sin(13*i+t*17))
        u=(t-.334)/.057
        screen+=stereo((puff(rng,t,94,520)+air)*.84/(1+u*u),np.tanh(u)*.74,.22)
        # A hiss starts above the blade, then the pitch and the mass fall.
        u=(t-.692)/.064
        crack=formant(rng,t,(949-794*np.tanh(u))*self.pitch,.38)
        screen+=stereo((crack*.66+air)*crest(t,.685,.058,.064)*self.air,.13,.4)
        hit=.728
        bass=modes(rng,t,np.array([58,102,139,232])*[1.,.86,1.13][s],.18,.05,.87,hit,.93)
        rumble=puff(rng,t,39,177)
        bass+=rumble*knock(t,hit+.008,.009,.43)*.71
        screen+=stereo(bass*.88*self.weight,-.035)
        edge=puff(rng,t,1316,6790)*.87+puff(rng,t,320,1341)*1.15
        screen+=stereo(edge*knock(t,hit,.0011,.044),0,.42)
        for k in range([18,47,24][s]):
            delay=rng.exponential(.18)
            if delay>.88:continue
            scatter=(puff(rng,t,692,3218)*.49+air)*knock(t,hit+.009+delay,.0004,rng.uniform(.004,.024))
            screen+=stereo(scatter*rng.uniform(.15,.82)*np.exp(-delay*2),rng.uniform(-.89,.89))
        for k in range([2,2,5][s]):
            o=hit+.026+k*[.114,.077,.057][s]
            trace=crest(t,o,.033,[.072,.058,.022][s])*np.exp(-.22*k)
            screen+=stereo(puff(rng,t,[240,65,1011][s],[1924,321,5482][s])*trace*.62,.56*(-1)**k,.24)
        bed=formant(rng,t,345*np.exp(-.76*np.maximum(0,t-hit)),.93)
        wind=(.72*bed+.38*air)*knock(t,hit,.057,[.432,.327,.257][m])
        screen+=stereo(wind,0,.57)
        return finish(screen*.54,m,self.wet*1.47,.32,.84)


def blade_note(s, j, color):
    """Pressure at the wrist and a later steel response form one gesture.

    The two touches excite different parts of the same blade. The second
    leans on the edge and the high partials. Neither is a transposed take.
    """
    t=clock(.624)
    rng=np.random.default_rng(9559+31*s+47*j+3*color)
    mass=[1.,1.19,.86][s]
    z=[1.,.895,1.03][s]
    bright=[1.,.72,1.18][color]
    # Heel of the hand, low body and a little vented air. Drive a
    # second and third harmonic so the pressure survives small speakers.
    period=(46.7+39*np.exp(-t/.017)+7*np.exp(-t/.084))/mass**.44
    phase=2*np.pi*np.cumsum(period)/RATE
    low=(np.sin(phase)+.36*np.sin(2*phase+.28)+.155*np.sin(3*phase-.12))
    low*=knock(t,.0005,.004,.073+.014*j)
    impact=(.7*puff(rng,t,91,313)+.49*puff(rng,t,266,624))*knock(t,0.,.002,.038)
    impact+=.33*puff(rng,t,613,2134)*knock(t,.003,.002,.031)
    impact+=.25*modes(rng,t,np.array([151,274,392,462,714])*z,.038,.061,.34,.002,.32)
    boom=(1.39*low+.947*impact)*mass*[1.,1.31,.78][color]
    # The high edge is excited *after* the weight, not on top of its first sample.
    lag=[.041,.03][j]*[1.,1.14,.68][color]
    freq=np.array([1213,1926,2142,2647,3328,3392,4124,4674,4927,5563,6710,7534,8172])*z
    weights=([.16,.27,.14,.16,1.,.69,.23,.211,.65,.18,.13,.21,.28],
             [.18,.12,.23,.66,.69,.22,.93,.117,1.,.54,.18,.22,.27])[j]
    edge=np.zeros_like(t)
    for i,(f,amp) in enumerate(zip(freq,weights)):
        slow=i in (1,5,7,8,11)
        delay=lag+(.013 if slow else .0)+rng.uniform(0.,.009)
        decay=(.212 if slow else .082)*[1.,.89,.69][color]
        if i==8:decay=.245 if j==0 else .174
        rise=.018 if slow else .003
        skew=1.+.006*np.exp(-np.maximum(t-delay,0)/.024)-.004*(t-delay)
        harmonics=osc(f*skew+.87*drift(rng,t,12),rng.uniform(-np.pi,np.pi))
        harmonics+=.34*osc(f*skew+8+5*np.sin(i),1.26)*smooth(t,delay+.012,delay+.039)
        edge+=amp*harmonics*knock(t,delay,rise,decay)
    # A broad scraping onset under the short resonances; a different
    # grain, contact width and damper on the second stroke.
    burr=friction(rng,t,z*(1.05 if not j else .94),3240,1.52)*knock(t,lag-.006,.004,.063+.017*j)
    spit=puff(rng,t,2690,9671)*knock(t,lag-.014,.006,.036)
    ring=fit(edge,[.384,.452][j])+.308*burr+.456*spit
    if color==1:
        ring+=.249*modes(rng,t,np.array([827,1642,2119,3374,4680])*z,.123,.012,.21,lag,.015)
        boom+=.39*filtered(impact,75,711)
    if color==2:
        ring+=.19*puff(rng,t,1710,6200)*knock(t,lag,.0003,.038)
        boom+=.39*puff(rng,t,321,1689)*knock(t,.0,.002,.027)
    if j==1:
        bloom=knock(t,.032,.024,.102)
        boom+=.48*puff(rng,t,70,297)*bloom
        ring+=.19*puff(rng,t,1852,4086)*bloom
    air=puff(rng,t,184,1257)*knock(t,.019,.019,.10)
    y=stereo(boom+.24*air)+stereo(ring*bright,[-.064,.068][j],.32)
    return finish(y*.47,color,[.272,.22,.118][color],.12,1.11)


def events(v):
    result={'charge':v.charge(),'finish':v.falling()}
    for j in range(3):
        result[f'cut{j}']=v.cut(j)
        result[f'back{j}']=v.back(j)
        if j<2:result[f'note{j}']=blade_note(v.s,j,v.m)
        for k,name in enumerate(['wood','body','guard']):
            result[name+str(j)]=v.contact(k,j)
    return result


def mixdown(samples, target='wood', layers=('charge','note','cut','hit','back'), n=3):
    out=np.zeros((ticks(LENGTH),2))
    if 'charge' in layers:
        c=samples['charge'][:ticks(HOLD)]
        out[:len(c)]+=c*(1-smooth(clock(HOLD),HOLD-.105,HOLD-.002))[:,None]
    for i in range(n):
        if 'note' in layers and i<2:layer(out,MARKS[i],samples['note'+str(i)])
        if 'cut' in layers: layer(out,HOLD+RELEASE[i]-LEAD[i],samples['cut'+str(i)])
        if 'hit' in layers and target!='air':layer(out,HOLD+TOUCH[i],samples[target+str(i)])
        if 'back' in layers: layer(out,HOLD+TOUCH[i]+.082,samples['back'+str(i)])
    return trim(out,.051)


def main():
    import sys
    meter=pyln.Meter(RATE,block_size=.25)
    samples_dir=WORK/"两响分声"
    front=WORK/"两响试听"
    samples_dir.mkdir(parents=True,exist_ok=True)
    front.mkdir(parents=True,exist_ok=True)
    report=[]
    for s,name in enumerate(SWORDS):
        if len(sys.argv)>1 and str(s) not in sys.argv[1:]: continue
        for m,flavor in enumerate(MIXES):
            v=Voice(s,m)
            kit=events(v)
            for j in range(2):
                kit[f'note{j}'] *= [1.,1.1,.96][m]*[1.,1.18,.94][s]
            all_targets=[mixdown(kit,impact) for impact in ['wood','body','guard','air']]
            main_peak=max(np.max(np.abs(x)) for x in all_targets)
            factor=min(gain(-18.0-meter.integrated_loudness(all_targets[0])),.803/main_peak)
            ult=kit['finish']
            fin_level=min(gain(-16.8-meter.integrated_loudness(ult)),.842/np.max(np.abs(ult)))
            for key,val in kit.items():
                kit[key]=val*(fin_level if key=='finish' else factor)
                assert np.all(np.isfinite(kit[key])) and np.max(np.abs(kit[key]))<1.,key
                sf.write(samples_dir/f'{s}{m}-{key}.flac',kit[key],RATE,subtype='PCM_16')
            y=mixdown(kit)
            if s==0:
                pair=np.zeros((ticks(1.42),2))
                for j in range(2):layer(pair,.093+MARKS[j]-MARKS[0],kit[f'note{j}'])
                sf.write(front/f'两声·{flavor}.wav',trim(pair)*1.22,RATE,'PCM_16')
                sign=trim(mixdown(kit,layers=('charge','note'))[:ticks(1.94)],.09)
                sf.write(front/f'蓄力·{flavor}.wav', sign*1.14,RATE,'PCM_16')
            loud=meter.integrated_loudness(y)
            peak=dbfs(np.max(abs(signal.resample_poly(y,4,1,axis=0))))
            report.append((s,m,round(float(loud),2),peak,dbfs(factor)))
            print(f'{s}{m} integrated={loud:.2f} peak={peak:.2f} gain={dbfs(factor)}',flush=True)
            sf.write(front/f'{name}·{flavor}.wav',y,RATE,'PCM_16')
            if m==1:sf.write(front/f'{name}·一剑开天.wav',kit['finish'],RATE,'PCM_16')
    if len(sys.argv)==1:
        pieces=[]
        for m in range(3):
            y,_=sf.read(front/f'青萍·{MIXES[m]}.wav')
            pieces.append(np.vstack((trim(y[:ticks(HOLD)],.026),np.zeros((ticks(.45),2)))))
        sf.write(front/'青萍·蓄力对比.wav', np.vstack(pieces), RATE, 'PCM_16')
    (WORK/'验收'/'render.json').write_text(json.dumps(report,indent=2),'utf-8')


def dbfs(x):
    return round(float(20*np.log10(np.maximum(1.e-9,x))),2)


if __name__=="__main__":
    main()
