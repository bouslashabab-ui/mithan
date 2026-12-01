# Generates chime.mp3 (default notification sound). Self-synthesized, no
# third-party audio. Run once; output is committed.
import wave, struct, math, subprocess, os
SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def synth(name, notes, dur, partials, decay, gain=0.5):
    n = int(SR * dur); buf = [0.0] * n
    for (t0, f) in notes:
        for k, (mult, amp) in enumerate(partials):
            fr = f * mult; d = decay / (1 + 0.6 * k)
            for i in range(int(t0 * SR), n):
                t = (i / SR) - t0
                env = math.exp(-t / d) * (1 - math.exp(-t * 400))
                if env < 1e-4 and t > 0.1: break
                buf[i] += amp * env * math.sin(2 * math.pi * fr * t)
    m = max(abs(x) for x in buf) or 1
    fade = int(SR * 0.15)
    for i in range(fade): buf[n - 1 - i] *= i / fade
    wp = f'/tmp/{name}.wav'
    with wave.open(wp, 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(gain * 32767 * x / m)) for x in buf))
    for d in (f'{ROOT}/assets/audio', f'{ROOT}/android/app/src/main/res/raw'):
        os.makedirs(d, exist_ok=True)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', wp, '-b:a', '64k', f'{d}/{name}.mp3'], check=True)
bell = [(1, 1), (2.0, 0.5), (3.01, 0.25), (4.2, 0.12)]
synth('chime', [(0, 987.77), (0.45, 1318.51)], 2.4, bell, 0.7)
print('chime ok')
