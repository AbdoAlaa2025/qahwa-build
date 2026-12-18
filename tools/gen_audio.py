#!/usr/bin/env python3
"""مولّد الأصوات الأصلي لقهوة المصريين — كل الأصوات بتتولّد رياضيًا، مفيش أي ملف خارجي.
Original procedural audio generator: every sound is synthesized here, no sampled assets.
Run: python3 tools/gen_audio.py
"""
import os, wave, math
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX = os.path.join(ROOT, "assets", "audio", "sfx")
MUS = os.path.join(ROOT, "assets", "audio", "music")
os.makedirs(SFX, exist_ok=True)
os.makedirs(MUS, exist_ok=True)
SR = 22050
rng = np.random.default_rng(20261217)

def write(path, data, sr=SR):
    data = np.asarray(data, dtype=np.float64)
    peak = np.max(np.abs(data)) or 1.0
    data = data / peak * 0.89
    pcm = (data * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if pcm.ndim == 2 else 1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())
    print("  %-34s %5.2fs %6.1f KB" % (os.path.basename(path), len(pcm)/sr, os.path.getsize(path)/1024))

def env(n, attack=0.005, decay=6.0):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-decay * t)

def pluck(freq, dur, bright=0.55, decay=5.0):
    n = int(dur * SR); t = np.arange(n) / SR
    out = np.zeros(n)
    for k, amp in enumerate([1.0, 0.5*bright, 0.28*bright, 0.14*bright, 0.07*bright], start=1):
        out += amp * np.sin(2*np.pi*freq*k*t + rng.uniform(0, 0.4))
    return out * env(n, 0.004, decay)

def bell(freq, dur, decay=3.0):
    n = int(dur * SR); t = np.arange(n) / SR
    out = np.sin(2*np.pi*freq*t) + 0.4*np.sin(2*np.pi*freq*2.01*t) + 0.2*np.sin(2*np.pi*freq*3.02*t)
    return out * env(n, 0.002, decay)

def bandpass(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1/SR)
    mask = ((f >= lo) & (f <= hi)).astype(float)
    mask = np.convolve(mask, np.ones(9)/9, mode="same")
    return np.fft.irfft(X * mask, n=len(x))

def noise(dur):
    return rng.normal(0, 1, int(dur*SR))

def coffee_machine():
    dur = 1.9; n = int(dur*SR); t = np.arange(n)/SR
    hiss = bandpass(noise(dur), 900, 5200) * 0.55
    rumble = 0.35*np.sin(2*np.pi*58*t) * (0.6+0.4*np.sin(2*np.pi*2.4*t))
    gurgle = np.zeros(n)
    for k in range(6):
        st = int((0.18 + k*0.27)*SR); ln = int(0.12*SR)
        if st+ln < n:
            tt = np.arange(ln)/SR
            freq = 320 + 70*np.sin(2*np.pi*9*tt)
            gurgle[st:st+ln] += 0.5*np.sin(2*np.pi*freq*tt)*env(ln, 0.01, 22)
    shape = np.clip(t/0.12, 0, 1) * np.clip((dur-t)/0.3, 0, 1)
    return (hiss*0.5 + rumble + gurgle) * shape

def pour():
    dur = 0.95; n = int(dur*SR); t = np.arange(n)/SR
    nz = bandpass(noise(dur), 500, 4200)
    body = 0.5*np.sin(2*np.pi*(700 - 300*t/dur)*t)
    shape = np.clip(t/0.05, 0, 1) * np.clip((dur-t)/0.25, 0, 1)
    return (nz*0.7 + body*0.4) * shape

def fry():
    dur = 1.3; n = int(dur*SR); t = np.arange(n)/SR
    base = bandpass(noise(dur), 1800, 7000) * 0.35
    crackle = np.zeros(n)
    for st in rng.integers(0, n-400, 90):
        ln = int(rng.integers(60, 320))
        crackle[st:st+ln] += rng.normal(0, 1, ln) * np.exp(-np.arange(ln)/40) * 0.9
    shape = np.clip(t/0.05, 0, 1) * np.clip((dur-t)/0.2, 0, 1)
    return (base + crackle) * shape

def oven_ding():
    d1 = bell(1046.5, 0.85, 3.2); d2 = np.zeros(int(0.85*SR))
    st = int(0.12*SR); b = bell(1568.0, 0.7, 3.6)
    d2[st:st+len(b)] += b[:len(d2)-st]
    return d1*0.8 + d2*0.6

def menu_open():
    dur = 0.24; n = int(dur*SR); t = np.arange(n)/SR
    sweep = bandpass(noise(dur), 700, 3600)
    tone = np.sin(2*np.pi*(520 + 900*t/dur)*t)*0.35
    return (sweep*0.6 + tone) * np.clip(t/0.01, 0, 1) * np.clip((dur-t)/0.12, 0, 1)

def mission_complete():
    dur = 1.15; n = int(dur*SR); out = np.zeros(n)
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        b = bell(f, 0.75, 3.0) * (0.9 - 0.1*i)
        st = int(i*0.10*SR)
        out[st:st+len(b)] += b[:n-st]
    return out

def customer_arrive():
    dur = 0.7; n = int(dur*SR); out = np.zeros(n)
    for i, f in enumerate([880.0, 1174.7]):
        b = bell(f, 0.5, 6.0)*0.5
        st = int(i*0.09*SR); out[st:st+len(b)] += b[:n-st]
    murmur = bandpass(noise(dur), 200, 900)*0.25*np.hanning(n)
    return out + murmur

def ambience():
    dur = 9.0; n = int(dur*SR); t = np.arange(n)/SR
    murmur = bandpass(noise(dur), 180, 1100) * (0.35 + 0.15*np.sin(2*np.pi*0.13*t) + 0.1*np.sin(2*np.pi*0.31*t))
    clinks = np.zeros(n)
    for st in [int(1.4*SR), int(3.9*SR), int(6.6*SR)]:
        c = bell(2350.0, 0.35, 12.0)*0.18
        clinks[st:st+len(c)] += c[:n-st]
    out = murmur + clinks
    fade = int(0.35*SR)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    return out

def tea_pour():
    dur = 0.8; n = int(dur*SR); t = np.arange(n)/SR
    nz = bandpass(noise(dur), 900, 6000)
    tone = np.sin(2*np.pi*(1100 - 500*t/dur)*t)*0.3
    return (nz*0.55 + tone)*np.clip(t/0.04, 0, 1)*np.clip((dur-t)/0.3, 0, 1)

def music_loop():
    bpm = 88.0
    beat = 60.0/bpm
    bars = 8
    total = bars*4*beat
    n = int(total*SR)
    out = np.zeros(n)
    scale = [293.66, 311.13, 369.99, 392.00, 440.00, 466.16, 523.25, 587.33]
    melody = [0,2,3,4,3,2,0,2, 4,5,4,3,2,3,4,2,
              0,2,3,5,6,5,4,3, 2,3,2,0,2,4,3,2]
    step = beat/2.0
    for i, deg in enumerate(melody):
        f = scale[deg % len(scale)]
        p = pluck(f, 1.5, bright=0.5, decay=3.4)*0.5
        st = int(i*step*SR)
        if st >= n: break
        out[st:st+len(p)] += p[:n-st]
    for b in range(bars):
        f = scale[0]/2 if b % 2 == 0 else scale[3]/2
        p = pluck(f, 1.8, bright=0.15, decay=1.6)*0.55
        st = int(b*4*beat*SR)
        out[st:st+len(p)] += p[:n-st]
    for b in range(int(total/beat)):
        st = int(b*beat*SR)
        ln = int(0.06*SR)
        if st+ln < n:
            click = bandpass(noise(0.06), 2200, 7000)*np.exp(-np.arange(ln)/60)*0.12
            out[st:st+ln] += click[:ln]
        if b % 4 in (0, 2):
            ln = int(0.22*SR); tt = np.arange(ln)/SR
            drum = np.sin(2*np.pi*(78 - 22*tt/0.22)*tt)*np.exp(-tt*18)*0.35
            if st+ln < n: out[st:st+ln] += drum[:ln]
    fade = int(0.6*SR)
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    left = out.copy(); right = np.roll(out, int(0.012*SR))
    return np.stack([left, right], axis=1)

if __name__ == "__main__":
    print("قهوة المصريين — توليد الأصوات الأصلية")
    write(os.path.join(SFX, "coffee_machine.wav"), coffee_machine())
    write(os.path.join(SFX, "tea_pour.wav"), tea_pour())
    write(os.path.join(SFX, "pour.wav"), pour())
    write(os.path.join(SFX, "fry.wav"), fry())
    write(os.path.join(SFX, "oven_ding.wav"), oven_ding())
    write(os.path.join(SFX, "menu_open.wav"), menu_open())
    write(os.path.join(SFX, "mission_complete.wav"), mission_complete())
    write(os.path.join(SFX, "customer_arrive.wav"), customer_arrive())
    write(os.path.join(SFX, "ambience.wav"), ambience())
    write(os.path.join(MUS, "cafe_loop.wav"), music_loop(), SR)
