"""Generate seamless mono kart exhaust and tire scrub loops."""
from pathlib import Path
import wave
import numpy as np

rate = 32000
t = np.arange(rate*2)/rate
rng = np.random.default_rng(128)
tau = 2*np.pi


def noise(center, width):
    spectrum = np.fft.rfft(rng.normal(size=len(t)))
    f = np.fft.rfftfreq(len(t), 1/rate)
    x = np.fft.irfft(spectrum*np.exp(-.5*((f-center)/width)**2))
    return x / x.std()


def save(name, signal):
    path = Path(__file__).resolve().parents[1]/'GodotRacers'/f'{name}.wav'
    with wave.open(str(path), 'wb') as out:
        out.setparams((1, 2, rate, 0, 'NONE', ''))
        out.writeframes((np.tanh(signal)*28500).astype('<i2').tobytes())


# Uneven combustion pulses feeding the exhaust and intake resonances.
phase = tau*65*t + .29*np.sin(tau*4*t) + .018*noise(13, 6)
pulse = (.5+.5*np.cos(phase))**8
exhaust = .46*np.sin(phase)+.36*np.sin(2*phase)+.21*np.sin(3*phase+.3)
rasp = .22*noise(720, 390)+.08*noise(2100, 800)
save('motor', exhaust + pulse*(rasp+.32*np.sin(8*phase)) + .05*noise(220, 100))
scrub = .19*noise(430, 180)+.25*noise(1120, 95)+.11*noise(2500, 880)
save('tire', scrub*(.84+.12*noise(8, 4))+.15*np.sin(tau*935*t+6*noise(9, 6)))

# Springy takeoff and a short rubber suspension thump.
u = t[:int(.145*rate)]
save('hop', np.sin(tau*(420*u+2300*u**2))*np.sin(np.pi*u/.145)**1.4)
u = t[:int(.18*rate)]
save('land', (np.sin(tau*(88*u+.85*(1-np.exp(-65*u)))) +
              .35*noise(280, 150)[:len(u)]) * np.exp(-28*u)*(1-np.exp(-900*u)))
