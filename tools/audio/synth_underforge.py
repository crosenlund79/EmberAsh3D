# Synthesises the Underforge ambience and the furnace loop (Operation 003).
import numpy as np, wave, sys
SR = 22050
rng = np.random.default_rng(3003)

def lowpass(x, a):
    y = np.empty_like(x); s = 0.0
    for i in range(len(x)):
        s += a * (x[i] - s); y[i] = s
    return y

def loopify(x, xf):
    # crossfade the tail into the head so the loop has no seam
    n = int(xf * SR)
    head = x[:n].copy(); tail = x[-n:]
    w = np.linspace(0, 1, n)
    x = x[:-n].copy()
    x[:n] = tail * (1 - w) + head * w
    return x

def save(path, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.7
    d = (x * 32767).astype(np.int16)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())

# --- the Underforge: deep stone drone, slow air, distant drips --------------------
L = 32.0
t = np.arange(int(L * SR)) / SR
drone = np.zeros_like(t)
for f, a in [(41.0, 1.0), (41.6, 0.7), (61.5, 0.35), (82.3, 0.18), (123.0, 0.06)]:
    drone += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28))
drone *= 0.55 + 0.45 * np.sin(2 * np.pi * t / 16.0) ** 2
air = lowpass(rng.normal(0, 1, t.size), 0.012)
air *= 0.6 + 0.4 * np.sin(2 * np.pi * t / 8.0 + 1.0)
x = drone * 0.5 + air * 2.2
for k in range(9):
    at = rng.uniform(0.5, L - 3.0)
    i0 = int(at * SR)
    n = int(0.35 * SR)
    tt = np.arange(n) / SR
    f = rng.uniform(700, 1300)
    drip = np.sin(2 * np.pi * (f + 900 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 14) * rng.uniform(0.15, 0.3)
    # a faint echo off the stone
    e = int(0.11 * SR)
    x[i0:i0 + n] += drip
    x[i0 + e:i0 + e + n] += drip * 0.35
save(sys.argv[1] + '/underforge_loop.wav', loopify(x, 2.0))

# --- the enclosed furnace: muffled roar, a slow pulse --------------------------
L = 9.0
t = np.arange(int(L * SR)) / SR
roar = lowpass(rng.normal(0, 1, t.size), 0.05) * 3.0
roar += lowpass(rng.normal(0, 1, t.size), 0.004) * 9.0
pulse = 0.7 + 0.3 * np.sin(2 * np.pi * t / 3.0) ** 2
hum = 0.25 * np.sin(2 * np.pi * 55.0 * t) + 0.12 * np.sin(2 * np.pi * 110.5 * t)
save(sys.argv[1] + '/furnace_loop.wav', loopify(roar * pulse + hum, 1.0))
print("ok")
