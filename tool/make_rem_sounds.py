import wave,struct,math,subprocess,os,random
SR=22050
out=os.path.expanduser('~/projects/mithan/assets/audio'); raw=os.path.expanduser('~/projects/mithan/android/app/src/main/res/raw')
def synth(name,notes,dur,partials,decay,gain=0.5,vib=0):
    n=int(SR*dur); buf=[0.0]*n
    for (t0,f) in notes:
        for k,(mult,amp) in enumerate(partials):
            fr=f*mult
            d=decay/(1+0.6*k)
            for i in range(int(t0*SR),n):
                t=(i/SR)-t0
                env=math.exp(-t/d)*(1-math.exp(-t*400))
                if env<1e-4 and t>0.1: break
                buf[i]+=amp*env*math.sin(2*math.pi*fr*t+ (vib*math.sin(2*math.pi*5*t) if vib else 0))
    m=max(abs(x) for x in buf) or 1
    fade=int(SR*0.15)
    for i in range(fade): buf[n-1-i]*=i/fade
    wp=f'/tmp/{name}.wav'
    with wave.open(wp,'w') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h',int(gain*32767*x/m)) for x in buf))
    for d in (out,raw):
        subprocess.run(['ffmpeg','-loglevel','error','-y','-i',wp,'-b:a','64k',f'{d}/{name}.mp3'],check=True)
bell=[(1,1),(2.0,0.5),(3.01,0.25),(4.2,0.12)]
bowl=[(1,1),(2.71,0.5),(5.4,0.25)]
pure=[(1,1),(2,0.2)]
pluck=[(1,1),(2,0.6),(3,0.4),(4,0.25),(5,0.1)]
wood=[(1,1),(2.5,0.7),(4.1,0.3)]
soft=[(1,1),(0.5,0.4),(1.5,0.2)]
S=[
('rem_bell',[(0,880)],2.6,bell,0.9),
('rem_bell_low',[(0,523.25)],3.2,bell,1.2),
('rem_chime_up',[(0,659.25),(0.35,783.99),(0.7,1046.5)],3.0,bell,0.7),
('rem_chime_down',[(0,1046.5),(0.35,783.99),(0.7,659.25)],3.0,bell,0.7),
('rem_bowl',[(0,293.66)],4.0,bowl,1.8),
('rem_drop',[(0,1318.5)],1.4,pure,0.25),
('rem_harp',[(0,392),(0.25,493.88),(0.5,587.33),(0.75,783.99)],3.2,pluck,0.6),
('rem_marimba',[(0,523.25),(0.3,659.25)],1.8,wood,0.25),
('rem_two_tone',[(0,698.46),(0.5,523.25)],2.4,bell,0.6),
('rem_soft_pad',[(0,261.63),(0,329.63),(0,392)],3.5,soft,1.4),
('rem_crystal',[(0,1567.98),(0.2,2093)],2.2,bell,0.5),
('rem_calm',[(0,440),(0.6,554.37),(1.2,659.25)],3.6,pure,0.9),
]
for s in S: synth(*s)
print('ok',len(S))
