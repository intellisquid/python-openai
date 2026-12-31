"""Procedural PSG/Famicom-style chiptune generator for the Godot JRPG demo.

Generates two original, loopable background tracks (overworld + battle) and
two short SFX (footstep, door chime), all synthesized from scratch with
square-wave "PSG" voices and an LFSR noise channel -- no samples, no
copyrighted material. Nothing here transcribes or quotes any existing game's
soundtrack; it's an original composition written in that general 8-bit idiom.
"""

import re
import wave

import numpy as np

SR = 44100

NOTE_INDEX = {
    "C": 0,
    "C#": 1,
    "Db": 1,
    "D": 2,
    "D#": 3,
    "Eb": 3,
    "E": 4,
    "F": 5,
    "F#": 6,
    "Gb": 6,
    "G": 7,
    "G#": 8,
    "Ab": 8,
    "A": 9,
    "A#": 10,
    "Bb": 10,
    "B": 11,
}


def note_freq(note: str) -> float:
    m = re.match(r"^([A-G][#b]?)(\d)$", note)
    name, octave = m.group(1), int(m.group(2))
    midi = (octave + 1) * 12 + NOTE_INDEX[name]
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def render_square_note(freq_hz, duration_s, duty=0.5, volume=0.3, attack=0.003, release=0.006):
    n = max(int(duration_s * SR), 0)
    if n == 0:
        return np.zeros(0)
    if freq_hz is None:
        return np.zeros(n)
    t = np.arange(n) / SR
    frac = (t * freq_hz) % 1.0
    tone = np.where(frac < duty, 1.0, -1.0).astype(np.float64)
    env = np.ones(n)
    a = min(int(attack * SR), n // 2)
    r = min(int(release * SR), n // 2)
    if a > 0:
        env[:a] *= np.linspace(0.0, 1.0, a)
    if r > 0:
        env[-r:] *= np.linspace(1.0, 0.0, r)
    return tone * env * volume


def lfsr_bits(n_steps, bits, seed=None):
    size_mask = (1 << bits) - 1
    reg = seed if seed else size_mask
    out = np.empty(n_steps)
    for i in range(n_steps):
        bit = (reg ^ (reg >> 1)) & 1
        out[i] = 1.0 if bit else -1.0
        reg = (reg >> 1) | (bit << (bits - 1))
        reg &= size_mask
    return out


def lfsr_noise(n_samples, bits=15, sample_hold=6):
    steps_needed = n_samples // sample_hold + 2
    bits_seq = lfsr_bits(steps_needed, bits)
    return np.repeat(bits_seq, sample_hold)[:n_samples]


def perc_hit(kind, duration_s, volume):
    n = int(duration_s * SR)
    if n <= 0:
        return np.zeros(0)
    t = np.arange(n) / SR
    if kind == "kick":
        noise = lfsr_noise(n, bits=7, sample_hold=26)
        tau = 0.07
    else:  # "hat"
        noise = lfsr_noise(n, bits=15, sample_hold=3)
        tau = 0.035
    env = np.exp(-t / tau)
    return noise * env * volume


def render_melody(events, spb, duty, volume):
    chunks = []
    for note, beats in events:
        dur = beats * spb
        if note is None:
            chunks.append(np.zeros(int(dur * SR)))
        else:
            chunks.append(render_square_note(note_freq(note), dur, duty=duty, volume=volume))
    return np.concatenate(chunks) if chunks else np.zeros(0)


def render_perc(events, spb, volume, hit_len=0.1):
    chunks = []
    for kind, beats in events:
        dur = beats * spb
        n = int(dur * SR)
        if kind is None:
            chunks.append(np.zeros(n))
        else:
            hit = perc_hit(kind, min(dur, hit_len), volume)
            pad_len = n - len(hit)
            chunks.append(np.concatenate([hit, np.zeros(max(pad_len, 0))]))
    return np.concatenate(chunks) if chunks else np.zeros(0)


def mix_and_write(path, channels, target_peak=0.88):
    maxlen = max(len(c) for c in channels)
    mix = np.zeros(maxlen)
    for c in channels:
        mix[: len(c)] += c
    peak = np.max(np.abs(mix))
    if peak > 0:
        mix = mix / peak * target_peak
    pcm = (mix * 32767.0).astype(np.int16)
    with wave.open(path, "w") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    return len(pcm) / SR


# --- composition helpers -------------------------------------------------


def arpeggio(chord, octave_pattern, n_notes):
    """chord: (root, third, fifth) note NAMES without octave, e.g. ('D','F#','A').
    octave_pattern: list of (degree_index, octave) pairs defining one cycle,
    degree_index 0..3 where 3 means root one octave up.
    """
    cycle = []
    for degree, octave in octave_pattern:
        name = chord[degree % 3]
        bump = 1 if degree == 3 else 0
        cycle.append(f"{name}{octave + bump}")
    out = []
    i = 0
    while len(out) < n_notes:
        out.append(cycle[i % len(cycle)])
        i += 1
    return out[:n_notes]


def beats_for(notes, beat_value):
    return [(n, beat_value) for n in notes]


def alt_bass(root, fifth_octave_down, beats_per_chord, beat_value):
    seq = []
    for i in range(int(beats_per_chord / beat_value)):
        seq.append((root if i % 2 == 0 else fifth_octave_down, beat_value))
    return seq


def perc_pattern_bars(n_bars, eighths_per_bar=8, kick_slots=(0, 4), hat_slots=(1, 3, 5, 7)):
    seq = []
    for _ in range(n_bars):
        for slot in range(eighths_per_bar):
            if slot in kick_slots:
                seq.append(("kick", 0.5))
            elif slot in hat_slots:
                seq.append(("hat", 0.5))
            else:
                seq.append((None, 0.5))
    return seq


import os
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")


def build_overworld():
    bpm = 138
    spb = 60.0 / bpm
    chords = {
        "D": ("D", "F#", "A"),
        "Bm": ("B", "D", "F#"),
        "G": ("G", "B", "D"),
        "A": ("A", "C#", "E"),
    }
    progression = ["D", "Bm", "G", "A", "G", "D", "Bm", "A"]

    lead_events = []
    bass_events = []
    for chord_name in progression:
        chord = chords[chord_name]
        up = arpeggio(chord, [(0, 5), (1, 5), (2, 5), (3, 5)], 8)
        down = arpeggio(chord, [(3, 5), (2, 5), (1, 5), (0, 5)], 8)
        lead_events += beats_for(up, 0.5) + beats_for(down, 0.5)

        root_note = f"{chord[0]}3"
        fifth_note = f"{chord[2]}2"
        bass_events += alt_bass(root_note, fifth_note, 8, 1.0)

    perc_events = perc_pattern_bars(n_bars=16)

    lead = render_melody(lead_events, spb, duty=0.25, volume=0.32)
    bass = render_melody(bass_events, spb, duty=0.5, volume=0.26)
    perc = render_perc(perc_events, spb, volume=0.22)

    dur = mix_and_write(f"{OUT_DIR}/music_overworld.wav", [lead, bass, perc])
    print(f"overworld: {dur:.2f}s")


def build_battle():
    bpm = 172
    spb = 60.0 / bpm
    chords = {
        "Em": ("E", "G", "B"),
        "C": ("C", "E", "G"),
        "G": ("G", "B", "D"),
        "D": ("D", "F#", "A"),
    }
    progression = ["Em", "C", "G", "D", "Em", "C", "D", "G"]

    lead_events = []
    bass_events = []
    for chord_name in progression:
        chord = chords[chord_name]
        pattern = arpeggio(chord, [(0, 5), (2, 5), (1, 5), (2, 5)], 8)
        lead_events += beats_for(pattern, 0.25)

        root_note = f"{chord[0]}3"
        low_root = f"{chord[0]}2"
        bass_events += alt_bass(root_note, low_root, 2.0, 0.5)

    perc_events = perc_pattern_bars(
        n_bars=8, eighths_per_bar=8, kick_slots=(0, 2, 4, 6), hat_slots=(1, 3, 5, 7)
    )

    lead = render_melody(lead_events, spb, duty=0.125, volume=0.34)
    bass = render_melody(bass_events, spb, duty=0.5, volume=0.3)
    perc = render_perc(perc_events, spb, volume=0.26)

    dur = mix_and_write(f"{OUT_DIR}/music_battle.wav", [lead, bass, perc])
    print(f"battle: {dur:.2f}s")


def build_sfx():
    # Footstep: a single soft, low noise tick.
    step = perc_hit("kick", 0.09, 0.5)
    mix_and_write(f"{OUT_DIR}/sfx_footstep.wav", [step])

    # Door chime: a short rising 3-note square arpeggio.
    spb = 60.0 / 200.0
    notes = [("C5", 0.5), ("E5", 0.5), ("G5", 1.0)]
    chime = render_melody(notes, spb, duty=0.25, volume=0.4)
    mix_and_write(f"{OUT_DIR}/sfx_door.wav", [chime])


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    build_overworld()
    build_battle()
    build_sfx()
    print("done")
