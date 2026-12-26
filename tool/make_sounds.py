"""assets/sounds 의 소리를 만든다. 녹음 없이 전부 계산으로 합성한다.
   python tool/make_sounds.py"""
import math, random, struct, wave

RATE = 22050


def save(name, samples, peak):
    top = max(abs(s) for s in samples)
    with wave.open(f'assets/sounds/{name}.wav', 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b''.join(
            struct.pack('<h', int(s / top * peak * 32767)) for s in samples))


def croak(pitch):
    """개-굴: 빠르게 떨리는 두 음절. 둘째 음절이 길고 살짝 올라간다."""
    out = [0.0] * int(RATE * .46)
    for start, length, bend, loud in ((0, .13, 1.12, .75), (.17, .26, .92, 1)):
        phase = 0
        for i in range(int(length * RATE)):
            k = i / (length * RATE)
            f = pitch * (bend + .22 * k)
            phase += 2 * math.pi * f / RATE
            tone = (math.sin(phase) + .5 * math.sin(2 * phase + .4)
                    + .28 * math.sin(3 * phase))
            throb = .35 + .65 * max(0, math.sin(2 * math.pi * 52 * i / RATE)) ** 1.5
            env = min(1, k / .08) * (1 - k) ** .8
            out[int(start * RATE) + i] += tone * throb * env * loud
    return out


def plop():
    out, phase = [], 0
    for i in range(int(RATE * .22)):
        k = i / (RATE * .22)
        phase += 2 * math.pi * (320 + 620 * k ** .6) / RATE
        out.append(math.sin(phase) * min(1, k / .03) * (1 - k) ** 3)
    return out


def chime():
    out = [0.0] * int(RATE * 1.5)
    for n, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        at = int(n * .11 * RATE)
        for i in range(len(out) - at):
            t = i / RATE
            out[at + i] += (math.sin(2 * math.pi * f * t)
                            + .3 * math.sin(4 * math.pi * f * t)) \
                * min(1, t / .008) * math.exp(-t * 4.2)
    for i in range(800):
        out[-1 - i] *= i / 800
    return out


def crickets(seconds=8):
    """풀벌레. 모든 울음이 8초 안에서 끝나 이어 붙여도 끊기지 않는다."""
    rnd = random.Random(4)
    out = [0.0] * (RATE * seconds)
    for f, every, loud, pulses in ((4150, 1.0, 1, 3), (3720, 1.6, .6, 4),
                                   (4600, .8, .35, 2)):
        for n in range(int(seconds / every)):
            base = n * every + .05 + rnd.random() * .08
            for p in range(pulses):
                s = int((base + p * .055) * RATE)
                m = int(.038 * RATE)
                for i in range(m):
                    if s + i < len(out):
                        out[s + i] += math.sin(2 * math.pi * f * i / RATE) \
                            * math.sin(math.pi * i / m) ** 2 * loud
    return out


def rain(seconds=6):
    """빗소리. 끝과 처음을 겹쳐 섞어 이음매를 없앤다."""
    rnd = random.Random(9)
    n, fade = RATE * seconds, RATE // 2
    raw, low, high = [], 0.0, 0.0
    for _ in range(n + fade):
        white = rnd.uniform(-1, 1)
        low += .32 * (white - low)
        high += .04 * (low - high)
        raw.append(low - high)
    for _ in range(seconds * 26):
        at, f = rnd.randrange(n), rnd.uniform(900, 2600)
        for i in range(260):
            raw[at + i] += .35 * math.sin(2 * math.pi * f * i / RATE) * (1 - i / 260) ** 3
    for i in range(fade):
        k = i / fade
        raw[i] = raw[i] * math.sqrt(k) + raw[n + i] * math.sqrt(1 - k)
    return raw[:n]


save('rain', rain(), .2)
save('croak_high', croak(620), .5)
save('croak_mid', croak(410), .55)
save('croak_low', croak(235), .62)
save('plop', plop(), .4)
save('chime', chime(), .4)
save('crickets', crickets(), .16)
