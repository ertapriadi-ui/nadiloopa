#!/usr/bin/env python3
"""
NADILOOPA v4.1.0 Studio Multi-Genre Music & Tactile Foley SFX Generator
======================================================================
Renders 8 full-length multi-instrument soundtracks (50s-70s seamless A-B-C loops)
and 21 distinct multi-layered stereo SFX via FluidR3_GM.sf2 + FluidSynth +
Physical-Modeling Foley Synthesis + FFmpeg studio mastering.
"""
import math
import os
import random
import shutil
import struct
import subprocess
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
SF2_PATH = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
SR = 44100
TPB = 480  # MIDI ticks per quarter-note beat

for d in (MUSIC_DIR, SFX_DIR):
    os.makedirs(d, exist_ok=True)


# ---------------------------------------------------------------------------
# Pure-Python Multi-Track Standard MIDI File (SMF Type 1) Writer
# ---------------------------------------------------------------------------
def _vlq(val: int) -> bytes:
    val = max(0, int(val))
    out = [val & 0x7F]
    val >>= 7
    while val > 0:
        out.append((val & 0x7F) | 0x80)
        val >>= 7
    out.reverse()
    return bytes(out)


class MidiComposer:
    def __init__(self, bpm: float):
        self.bpm = bpm
        self.events_by_track: dict[int, list[tuple[int, int, bytes]]] = {}

    def _add_raw(self, track: int, tick: int, order: int, data: bytes):
        self.events_by_track.setdefault(track, []).append((max(0, int(round(tick))), order, data))

    def set_instrument(self, track: int, ch: int, program: int, pan: int = 64, vol: int = 105, reverb: int = 52, chorus: int = 18):
        self._add_raw(track, 0, 0, bytes([0xC0 | (ch & 0x0F), program & 0x7F]))
        self._add_raw(track, 0, 1, bytes([0xB0 | (ch & 0x0F), 7, max(0, min(127, vol))]))
        self._add_raw(track, 0, 1, bytes([0xB0 | (ch & 0x0F), 10, max(0, min(127, pan))]))
        self._add_raw(track, 0, 1, bytes([0xB0 | (ch & 0x0F), 91, max(0, min(127, reverb))]))
        self._add_raw(track, 0, 1, bytes([0xB0 | (ch & 0x0F), 93, max(0, min(127, chorus))]))

    def note(self, track: int, ch: int, beat_start: float, dur_beats: float, pitch: int, vel: int = 90):
        p = max(12, min(115, int(pitch)))
        v = max(1, min(127, int(vel)))
        t0 = int(round(beat_start * TPB))
        t1 = max(t0 + 12, int(round((beat_start + max(0.04, dur_beats)) * TPB)))
        self._add_raw(track, t0, 3, bytes([0x90 | (ch & 0x0F), p, v]))
        self._add_raw(track, t1, 2, bytes([0x80 | (ch & 0x0F), p, 0]))

    def chord(self, track: int, ch: int, beat_start: float, dur_beats: float, pitches: list[int], vel: int = 78, strum_beats: float = 0.0):
        for i, p in enumerate(pitches):
            self.note(track, ch, beat_start + i * strum_beats, dur_beats - i * strum_beats * 0.5, p, max(20, vel - i * 2))

    def drum(self, beat_start: float, drum_note: int, vel: int = 86, dur_beats: float = 0.2):
        self.note(9, 9, beat_start, dur_beats, drum_note, vel)

    def to_bytes(self) -> bytes:
        # Tempo meta track 0
        us_per_beat = int(round(60_000_000.0 / self.bpm))
        t0_data = bytearray()
        t0_data += _vlq(0) + b"\xFF\x51\x03" + us_per_beat.to_bytes(3, "big")
        t0_data += _vlq(0) + b"\xFF\x2F\x00"
        tracks_bin = [b"MTrk" + len(t0_data).to_bytes(4, "big") + bytes(t0_data)]

        for trk_id in sorted(self.events_by_track.keys()):
            evs = sorted(self.events_by_track[trk_id], key=lambda x: (x[0], x[1]))
            buf = bytearray()
            last_t = 0
            for tick, _ord, raw in evs:
                dt = max(0, tick - last_t)
                buf += _vlq(dt) + raw
                last_t = tick
            buf += _vlq(TPB) + b"\xFF\x2F\x00"
            tracks_bin.append(b"MTrk" + len(buf).to_bytes(4, "big") + bytes(buf))

        hdr = b"MThd" + (6).to_bytes(4, "big") + struct.pack(">HHH", 1, len(tracks_bin), TPB)
        return hdr + b"".join(tracks_bin)


def _read_wav_stereo_floats(wav_path: str) -> tuple[list[float], list[float]]:
    with wave.open(wav_path, "rb") as wf:
        n_ch = wf.getnchannels()
        n_frames = wf.getnframes()
        raw = wf.readframes(n_frames)
    left = [0.0] * n_frames
    right = [0.0] * n_frames
    if n_ch == 2:
        vals = struct.unpack(f"<{n_frames * 2}h", raw)
        for i in range(n_frames):
            left[i] = vals[i * 2] / 32768.0
            right[i] = vals[i * 2 + 1] / 32768.0
    else:
        vals = struct.unpack(f"<{n_frames}h", raw)
        for i in range(n_frames):
            v = vals[i] / 32768.0
            left[i] = v
            right[i] = v
    return left, right


def _write_wav_stereo_floats(wav_path: str, left: list[float], right: list[float], peak_target: float = 0.88):
    n = min(len(left), len(right))
    mx = 1e-6
    for i in range(n):
        v = max(abs(left[i]), abs(right[i]))
        if v > mx:
            mx = v
    gain = (peak_target / mx) if mx > 0.001 else 1.0
    raw = bytearray(n * 4)
    for i in range(n):
        ls = math.tanh(left[i] * gain * 1.06) / math.tanh(1.06)
        rs = math.tanh(right[i] * gain * 1.06) / math.tanh(1.06)
        li = max(-32767, min(32767, int(round(ls * 32767.0))))
        ri = max(-32767, min(32767, int(round(rs * 32767.0))))
        struct.pack_into("<hh", raw, i * 4, li, ri)
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(raw))


def render_midi_to_floats(mc: MidiComposer, total_sec: float) -> tuple[list[float], list[float]]:
    with tempfile.TemporaryDirectory() as td:
        mid_p = os.path.join(td, "piece.mid")
        wav_p = os.path.join(td, "piece.wav")
        with open(mid_p, "wb") as f:
            f.write(mc.to_bytes())
        subprocess.run(
            [
                "fluidsynth", "-ni", "-q",
                "-g", "0.72",
                "-R", "1", "-C", "1",
                "-r", str(SR),
                "-F", wav_p,
                SF2_PATH, mid_p,
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        l, r = _read_wav_stereo_floats(wav_p)
    need = int(round(total_sec * SR))
    if len(l) < need:
        l.extend([0.0] * (need - len(l)))
        r.extend([0.0] * (need - len(r)))
    return l, r


def export_looping_ogg(out_ogg_path: str, mc: MidiComposer, loop_bars: int, beats_per_bar: int = 4, peak_target: float = 0.84):
    beat_sec = 60.0 / mc.bpm
    loop_sec = loop_bars * beats_per_bar * beat_sec
    tail_sec = 2.5
    l, r = render_midi_to_floats(mc, loop_sec + tail_sec)
    loop_n = int(round(loop_sec * SR))
    tail_n = min(len(l) - loop_n, int(round(2.0 * SR)))

    # Wrap reverb & release tail past loop_n seamlessly into the opening!
    for i in range(max(0, tail_n)):
        fade = 1.0 - (i / max(1, tail_n))
        l[i] += l[loop_n + i] * fade
        r[i] += r[loop_n + i] * fade
    l = l[:loop_n]
    r = r[:loop_n]

    # Micro 6ms cross-boundary de-click smoothing
    xf = min(260, loop_n // 16)
    for i in range(xf):
        a = i / xf
        l[i] = l[i] * a + l[loop_n - xf + i] * (1.0 - a) * 0.15
        r[i] = r[i] * a + r[loop_n - xf + i] * (1.0 - a) * 0.15

    with tempfile.TemporaryDirectory() as td:
        wav_p = os.path.join(td, "master.wav")
        _write_wav_stereo_floats(wav_p, l, r, peak_target=peak_target)
        subprocess.run(
            [
                "ffmpeg", "-y", "-loglevel", "error",
                "-i", wav_p,
                "-af", "highpass=f=32,acompressor=threshold=-15dB:ratio=2.2:attack=14:release=190:makeup=1.5dB,alimiter=limit=0.91",
                "-c:a", "libvorbis", "-q:a", "5",
                out_ogg_path,
            ],
            check=True,
        )
    kb = os.path.getsize(out_ogg_path) / 1024.0
    print(f"[BGM] {os.path.basename(out_ogg_path)}: {loop_sec:.1f}s ({loop_bars} bars @ {mc.bpm:.0f} BPM) -> {kb:.0f} KB")


def export_oneshot_ogg(out_ogg_path: str, mc: MidiComposer, dur_sec: float, peak_target: float = 0.88):
    l, r = render_midi_to_floats(mc, dur_sec)
    n = int(round(dur_sec * SR))
    l = l[:n]
    r = r[:n]
    fade_n = min(int(0.85 * SR), n // 4)
    for i in range(fade_n):
        k = n - fade_n + i
        w = 1.0 - (i / fade_n)
        l[k] *= w
        r[k] *= w
    with tempfile.TemporaryDirectory() as td:
        wav_p = os.path.join(td, "fanfare.wav")
        _write_wav_stereo_floats(wav_p, l, r, peak_target=peak_target)
        subprocess.run(
            [
                "ffmpeg", "-y", "-loglevel", "error",
                "-i", wav_p,
                "-af", "acompressor=threshold=-14dB:ratio=2.2:attack=10:release=160:makeup=1.5dB,alimiter=limit=0.93",
                "-c:a", "libvorbis", "-q:a", "5",
                out_ogg_path,
            ],
            check=True,
        )
    kb = os.path.getsize(out_ogg_path) / 1024.0
    print(f"[BGM] {os.path.basename(out_ogg_path)}: {dur_sec:.1f}s one-shot -> {kb:.0f} KB")


# ---------------------------------------------------------------------------
# 8 Multi-Genre Real-Instrument Studio Soundtracks
# ---------------------------------------------------------------------------
def build_bgm_menu_tropika():
    """1. Tropical Acoustic Cafe & Bossa Nova (24 bars @ 112 BPM = 51.4s)"""
    mc = MidiComposer(112.0)
    mc.set_instrument(1, 0, 24, pan=44, vol=104, reverb=48)   # Nylon Acoustic Guitar
    mc.set_instrument(2, 1, 0, pan=82, vol=94, reverb=50)     # Grand Piano
    mc.set_instrument(3, 2, 32, pan=64, vol=106, reverb=22)   # Acoustic Upright Bass
    mc.set_instrument(4, 3, 11, pan=74, vol=88, reverb=58)    # Vibraphone
    mc.set_instrument(5, 4, 73, pan=54, vol=86, reverb=62)    # Concert Flute (Section B/C)
    mc.set_instrument(6, 5, 48, pan=64, vol=64, reverb=70)    # Warm Strings Pad

    # 8-bar Jazz-Bossa progression in D Major: Dmaj9 | Bm9 | Em9 | A13 | F#m7 | Bm7 | Em9 | Asus4->A9
    prog = [
        (38, [54, 57, 61, 64]),  # Dmaj9
        (35, [54, 57, 61, 62]),  # Bm9
        (40, [55, 59, 62, 66]),  # Em9
        (33, [55, 57, 61, 66]),  # A13
        (42, [54, 57, 61, 64]),  # F#m7
        (35, [54, 57, 62, 66]),  # Bm7
        (40, [55, 59, 62, 66]),  # Em9
        (33, [55, 57, 62, 64]),  # A9sus4
    ]
    mel_a = [
        [(0.0, 74, 0.75), (1.0, 78, 0.75), (2.0, 76, 0.5), (2.5, 74, 0.5), (3.0, 73, 0.9)],
        [(0.0, 71, 1.0), (1.5, 74, 0.5), (2.0, 78, 1.2), (3.5, 76, 0.5)],
        [(0.0, 74, 0.75), (0.75, 71, 0.75), (1.5, 67, 1.0), (3.0, 71, 0.8)],
        [(0.0, 73, 1.2), (1.5, 74, 0.5), (2.0, 76, 1.4)],
        [(0.0, 81, 0.75), (1.0, 78, 0.75), (2.0, 76, 0.75), (3.0, 73, 0.8)],
        [(0.0, 74, 1.2), (1.5, 78, 0.5), (2.0, 81, 1.3)],
        [(0.0, 79, 0.75), (1.0, 78, 0.75), (2.0, 76, 0.75), (3.0, 74, 0.8)],
        [(0.0, 76, 1.0), (1.5, 74, 0.5), (2.0, 73, 1.5)],
    ]
    mel_b = [
        [(0.5, 78, 0.5), (1.0, 81, 1.0), (2.5, 78, 0.5), (3.0, 76, 0.9)],
        [(0.0, 74, 1.2), (1.5, 73, 0.5), (2.0, 71, 1.4)],
        [(0.5, 71, 0.5), (1.0, 74, 0.75), (2.0, 79, 1.0), (3.25, 78, 0.6)],
        [(0.0, 76, 1.5), (2.0, 74, 0.75), (3.0, 73, 0.8)],
        [(0.0, 81, 1.0), (1.25, 83, 0.75), (2.0, 85, 1.0), (3.25, 81, 0.6)],
        [(0.0, 78, 1.2), (1.5, 76, 0.5), (2.0, 74, 1.4)],
        [(0.0, 79, 0.75), (0.75, 78, 0.75), (1.5, 76, 0.9), (3.0, 74, 0.8)],
        [(0.0, 74, 0.8), (1.0, 76, 0.8), (2.0, 73, 1.6)],
    ]

    bars = 24
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch_notes = prog[bar % 8]
        section = bar // 8  # 0=A, 1=B (Flute+Vibes), 2=C (Full Cafe Jam)

        # Bossa upright bass (1, 2.5, 3, 4.5 feel)
        fifth = root_m + 7 if root_m < 40 else root_m - 5
        mc.note(3, 2, b0 + 0.0, 1.35, root_m, 96)
        mc.note(3, 2, b0 + 1.5, 0.45, fifth, 78)
        mc.note(3, 2, b0 + 2.0, 1.35, fifth, 90)
        mc.note(3, 2, b0 + 3.5, 0.45, root_m + 2, 76)

        # Syncopated Bossa Nylon Guitar comping pattern
        for off, dur, v in [(0.0, 0.85, 82), (1.0, 0.45, 72), (1.5, 0.85, 80), (2.5, 0.55, 74), (3.25, 0.60, 76)]:
            mc.chord(1, 0, b0 + off, dur, ch_notes, vel=v, strum_beats=0.025)

        # Jazz Piano comping sparkles
        if bar % 2 == 1 or section == 2:
            mc.chord(2, 1, b0 + 0.5, 0.9, [n + 12 for n in ch_notes[:3]], vel=68)
            mc.chord(2, 1, b0 + 2.5, 1.1, [n + 12 for n in ch_notes[1:]], vel=70)

        # Warm strings pad on B & C sections
        if section >= 1:
            mc.chord(6, 5, b0, 3.85, ch_notes, vel=54 if section == 1 else 62)

        # Lead Melody: Vibes + Piano in A, Flute + Vibes in B, Full Harmony in C
        mel_phrase = mel_b[bar % 8] if section == 1 else mel_a[bar % 8]
        for off, pitch, dur in mel_phrase:
            if section in (0, 2):
                mc.note(4, 3, b0 + off, dur * 1.1, pitch, 86)
                mc.note(2, 1, b0 + off, dur * 0.9, pitch, 82)
            if section in (1, 2):
                mc.note(5, 4, b0 + off, dur * 0.95, pitch + (12 if section == 2 and off == 0 else 0), 82)

        # Bossa Nova Percussion (Kick, Cross-stick clave, Cabasa/Hat)
        mc.drum(b0 + 0.0, 36, 78)
        mc.drum(b0 + 1.5, 36, 66)
        mc.drum(b0 + 2.0, 36, 76)
        mc.drum(b0 + 3.5, 36, 64)
        # Bossa rimshot clave (37)
        clave_offs = [0.0, 1.5, 3.0] if (bar % 2 == 0) else [1.0, 2.5]
        for co in clave_offs:
            mc.drum(b0 + co, 37, 74)
        for s in range(8):
            mc.drum(b0 + s * 0.5, 42 if s % 2 == 0 else 69, 52 if s % 2 == 0 else 44)
        if bar % 8 == 0 and bar > 0:
            mc.drum(b0, 49, 60, 1.5)

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_menu_tropika.ogg"), mc, bars)


def build_bgm_gameplay_nadi():
    """2. Sunny Sanctuary Pop & Kalimba Groove (32 bars @ 110 BPM = 69.8s)"""
    mc = MidiComposer(110.0)
    mc.set_instrument(1, 0, 108, pan=50, vol=106, reverb=52)  # Kalimba
    mc.set_instrument(2, 1, 4, pan=78, vol=94, reverb=46)     # Rhodes EP
    mc.set_instrument(3, 2, 25, pan=38, vol=88, reverb=44)    # Steel Acoustic Guitar
    mc.set_instrument(4, 3, 33, pan=64, vol=104, reverb=18)   # Fingered Electric Bass
    mc.set_instrument(5, 4, 73, pan=70, vol=84, reverb=60)    # Flute (Bridge)
    mc.set_instrument(6, 5, 11, pan=58, vol=86, reverb=55)    # Vibraphone

    # Uplifting F Major / D minor Pop-Sanctuary progression (8-bar cycle)
    prog = [
        (41, [53, 57, 60, 64]),  # Fmaj7
        (36, [55, 59, 62, 64]),  # Cmaj9/G
        (38, [53, 57, 60, 65]),  # Dm7
        (46, [53, 58, 62, 65]),  # Bbmaj7
        (41, [53, 57, 60, 65]),  # F
        (33, [55, 57, 61, 64]),  # A7sus/A7 gentle lift
        (38, [53, 57, 60, 64]),  # Dm9
        (36, [55, 58, 60, 64]),  # C9sus4
    ]
    verse_mel = [
        [(0.0, 69, 0.5), (0.5, 72, 0.5), (1.0, 76, 1.0), (2.5, 74, 0.5), (3.0, 72, 0.8)],
        [(0.0, 74, 0.75), (0.75, 72, 0.75), (1.5, 67, 1.2), (3.0, 69, 0.8)],
        [(0.0, 69, 0.5), (0.5, 72, 0.5), (1.0, 77, 1.0), (2.5, 76, 0.5), (3.0, 72, 0.8)],
        [(0.0, 74, 1.5), (2.0, 72, 0.75), (3.0, 69, 0.9)],
        [(0.0, 72, 0.5), (0.5, 76, 0.5), (1.0, 79, 1.0), (2.5, 77, 0.5), (3.0, 76, 0.8)],
        [(0.0, 76, 0.75), (0.75, 73, 0.75), (1.5, 69, 1.2), (3.0, 73, 0.8)],
        [(0.0, 74, 0.75), (1.0, 77, 0.75), (2.0, 76, 0.75), (3.0, 72, 0.8)],
        [(0.0, 74, 1.0), (1.5, 72, 0.5), (2.0, 67, 1.5)],
    ]
    chorus_mel = [
        [(0.0, 77, 0.75), (0.75, 79, 0.75), (1.5, 81, 1.2), (3.0, 77, 0.8)],
        [(0.0, 79, 0.75), (0.75, 76, 0.75), (1.5, 72, 1.2), (3.0, 76, 0.8)],
        [(0.0, 77, 0.5), (0.5, 79, 0.5), (1.0, 81, 0.75), (2.0, 84, 1.0), (3.25, 81, 0.6)],
        [(0.0, 79, 1.4), (2.0, 77, 0.75), (3.0, 74, 0.8)],
        [(0.0, 81, 0.75), (1.0, 79, 0.75), (2.0, 77, 0.75), (3.0, 76, 0.8)],
        [(0.0, 76, 1.0), (1.5, 79, 0.5), (2.0, 81, 1.4)],
        [(0.0, 77, 0.75), (0.75, 76, 0.75), (1.5, 74, 1.0), (3.0, 72, 0.8)],
        [(0.0, 74, 0.75), (1.0, 76, 0.75), (2.0, 72, 1.6)],
    ]

    bars = 32
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch = prog[bar % 8]
        sec = bar // 8  # 0=Verse, 1=Chorus, 2=Flute Bridge, 3=Grand Chorus

        # Rhodes warm chords
        mc.chord(2, 1, b0 + 0.0, 1.8, ch, vel=74, strum_beats=0.02)
        mc.chord(2, 1, b0 + 2.0, 1.8, ch, vel=70, strum_beats=0.02)

        # Groovy melodic electric bass
        mc.note(4, 3, b0 + 0.0, 0.9, root_m, 96)
        mc.note(4, 3, b0 + 1.0, 0.45, root_m + 12, 76)
        mc.note(4, 3, b0 + 1.5, 0.9, root_m + 7, 86)
        mc.note(4, 3, b0 + 2.5, 0.7, root_m, 88)
        mc.note(4, 3, b0 + 3.5, 0.45, root_m + 5, 78)

        # Sparkling acoustic steel guitar arpeggio
        arp_steps = [0, 1, 2, 3, 2, 1, 3, 2]
        for s_i, ci in enumerate(arp_steps):
            if sec != 2 or s_i % 2 == 0:
                mc.note(3, 2, b0 + s_i * 0.5, 0.42, ch[ci] + 12, 66 if s_i % 2 == 1 else 74)

        # Melodies across sections
        mel = chorus_mel[bar % 8] if sec in (1, 3) else verse_mel[bar % 8]
        for off, p, dur in mel:
            if sec == 0:
                mc.note(1, 0, b0 + off, dur, p, 94)
            elif sec == 1:
                mc.note(1, 0, b0 + off, dur, p, 94)
                mc.note(6, 5, b0 + off, dur * 1.1, p, 82)
            elif sec == 2:
                mc.note(5, 4, b0 + off, dur * 1.05, p + 12 if p < 74 else p, 84)
            else:
                mc.note(1, 0, b0 + off, dur, p, 96)
                mc.note(6, 5, b0 + off, dur * 1.1, p, 84)
                mc.note(5, 4, b0 + off, dur * 0.9, p, 74)

        # Crisp Organic Pop Groove Drums
        mc.drum(b0 + 0.0, 36, 84)
        mc.drum(b0 + 1.0, 38 if sec in (1, 3) else 37, 74)
        mc.drum(b0 + 2.0, 36, 80)
        mc.drum(b0 + 2.5, 36, 68)
        mc.drum(b0 + 3.0, 38 if sec in (1, 3) else 37, 76)
        for s in range(8):
            mc.drum(b0 + s * 0.5, 42, 54 if s % 2 == 0 else 42)
        if sec in (1, 3):
            mc.drum(b0 + 1.5, 54, 46)  # Tambourine lift
            mc.drum(b0 + 3.5, 54, 48)
        if bar % 8 == 0 and bar > 0:
            mc.drum(b0, 49, 62, 1.5)

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_gameplay_nadi.ogg"), mc, bars)


def build_bgm_lofi_piano():
    """3. Cozy Lo-Fi Chill Jazz Piano (24 bars @ 86 BPM = 67.0s)"""
    mc = MidiComposer(86.0)
    mc.set_instrument(1, 0, 0, pan=56, vol=102, reverb=62)    # Mellow Grand Piano
    mc.set_instrument(2, 1, 4, pan=76, vol=92, reverb=58)     # Warm Rhodes EP
    mc.set_instrument(3, 2, 26, pan=38, vol=86, reverb=56)    # Jazz Hollowbody Guitar
    mc.set_instrument(4, 3, 35, pan=64, vol=100, reverb=20)   # Warm Fretless Bass
    mc.set_instrument(5, 4, 8, pan=80, vol=74, reverb=68)     # Celesta Music-Box Sparkle
    mc.set_instrument(6, 5, 89, pan=64, vol=54, reverb=74)    # Soft Warm Pad

    # Neo-Soul / Ghibli Lush 9th Chords: Fmaj9 | E7(b13) | Am9 | Gm9 -> C13
    prog = [
        (41, [53, 57, 60, 64, 67]),  # Fmaj9
        (40, [52, 56, 59, 62, 64]),  # E7
        (45, [55, 57, 60, 64, 67]),  # Am9
        (43, [53, 58, 62, 65]),      # Gm9
        (41, [53, 57, 60, 64, 67]),  # Fmaj9
        (40, [56, 59, 62, 65]),      # E7b9
        (45, [57, 60, 64, 67, 71]),  # Am9 high
        (36, [52, 55, 58, 62, 65]),  # C9sus4/C13
    ]
    piano_mel = [
        [(0.5, 72, 0.75), (1.5, 76, 1.0), (2.75, 74, 0.5), (3.25, 72, 0.7)],
        [(0.0, 71, 1.4), (2.0, 68, 0.75), (3.0, 71, 0.9)],
        [(0.5, 72, 0.6), (1.25, 76, 0.75), (2.0, 79, 1.2), (3.5, 76, 0.5)],
        [(0.0, 77, 1.1), (1.5, 74, 0.75), (2.5, 72, 1.3)],
        [(0.0, 81, 0.9), (1.0, 79, 0.6), (1.75, 76, 1.1), (3.25, 74, 0.7)],
        [(0.0, 76, 1.2), (1.5, 74, 0.6), (2.25, 71, 1.5)],
        [(0.5, 72, 0.75), (1.5, 74, 0.75), (2.5, 76, 0.8), (3.5, 79, 0.5)],
        [(0.0, 76, 1.4), (2.0, 74, 0.8), (3.0, 72, 0.9)],
    ]

    rng = random.Random(4103)
    bars = 24
    swing = 0.08  # Warm laid-back Lo-Fi 16th/8th swing!
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch = prog[bar % 8]
        sec = bar // 8

        # Rolled lush Rhodes & Piano chords
        mc.chord(2, 1, b0 + 0.0, 3.6, ch, vel=68, strum_beats=0.045)
        if bar % 2 == 1:
            mc.chord(1, 0, b0 + 2.0 + swing, 1.7, [n + 12 for n in ch[:3]], vel=60, strum_beats=0.04)
        mc.chord(6, 5, b0, 3.9, ch[:4], vel=46)

        # Warm sub-fretless bass
        mc.note(4, 3, b0 + 0.0, 1.8, root_m, 88)
        mc.note(4, 3, b0 + 2.0 + swing, 1.2, root_m + 7 if root_m < 42 else root_m - 5, 78)
        mc.note(4, 3, b0 + 3.5 + swing * 0.5, 0.45, root_m + 2, 70)

        # Expressive Grand Piano & Jazz Guitar lead conversation
        for off, p, dur in piano_mel[bar % 8]:
            sw_off = off + (swing if abs((off * 2) % 2 - 1.0) < 0.1 else 0.0)
            vel = rng.randint(74, 86)
            if sec in (0, 2):
                mc.note(1, 0, b0 + sw_off, dur * 1.15, p, vel)
            if sec in (1, 2):
                mc.note(3, 2, b0 + sw_off, dur * 1.05, p - (12 if sec == 1 else 0), vel - 4)
            if sec == 2 and off == 0.0:
                mc.note(5, 4, b0 + sw_off, dur * 1.3, p + 12, 66)

        # Laid-back Swung Boom-Bap Lo-Fi Beat (soft kick, rimshot, swung hats)
        mc.drum(b0 + 0.0, 36, 74)
        mc.drum(b0 + 1.0, 37, 68)  # Crisp warm rimshot snare
        mc.drum(b0 + 2.5 + swing, 36, 68)
        mc.drum(b0 + 3.0, 37, 70)
        for s in range(8):
            hoff = s * 0.5 + (swing if s % 2 == 1 else 0.0)
            mc.drum(b0 + hoff, 42, 46 if s % 2 == 0 else 36)

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_lofi_piano.ogg"), mc, bars, peak_target=0.80)


def build_bgm_arcade_funky():
    """4. Upbeat Funky Arcade Groove (32 bars @ 122 BPM = 63.0s)"""
    mc = MidiComposer(122.0)
    mc.set_instrument(1, 0, 7, pan=44, vol=98, reverb=34)     # Funky Clavinet
    mc.set_instrument(2, 1, 36, pan=64, vol=108, reverb=18)   # Slap Funk Bass
    mc.set_instrument(3, 2, 61, pan=78, vol=94, reverb=46)    # Brass Section Stabs
    mc.set_instrument(4, 3, 80, pan=58, vol=88, reverb=44)    # Arcade Square/Synth Lead
    mc.set_instrument(5, 4, 27, pan=84, vol=86, reverb=36)    # Clean Funk Guitar Skanks
    mc.set_instrument(6, 5, 5, pan=50, vol=86, reverb=46)     # Bright DX Electric Piano

    # Energetic Dorian Funk Progression in G minor / C9 / Eb9 / F9 (8-bar loop)
    prog = [
        (43, [55, 58, 62, 65]),  # Gm7
        (36, [55, 58, 62, 64]),  # C9
        (43, [55, 58, 62, 65]),  # Gm7
        (36, [55, 58, 62, 64]),  # C9
        (39, [55, 58, 63, 65]),  # Ebmaj9
        (41, [57, 60, 63, 67]),  # F9
        (43, [55, 58, 62, 65]),  # Gm7
        (41, [55, 57, 60, 65]),  # F11 -> turnaround
    ]
    funk_hook_a = [
        [(0.0, 79, 0.4), (0.5, 82, 0.4), (1.0, 86, 0.75), (2.0, 84, 0.5), (2.5, 82, 0.5), (3.0, 79, 0.75)],
        [(0.0, 76, 0.5), (0.75, 79, 0.6), (1.5, 84, 1.0), (3.0, 82, 0.75)],
        [(0.0, 79, 0.4), (0.5, 82, 0.4), (1.0, 86, 0.75), (2.0, 89, 0.75), (3.0, 86, 0.75)],
        [(0.0, 88, 1.0), (1.5, 86, 0.5), (2.0, 84, 1.2)],
        [(0.0, 82, 0.75), (1.0, 79, 0.75), (2.0, 77, 0.75), (3.0, 79, 0.75)],
        [(0.0, 81, 0.75), (1.0, 84, 0.75), (2.0, 86, 1.2)],
        [(0.0, 79, 0.5), (0.5, 82, 0.5), (1.0, 86, 0.75), (2.0, 82, 0.5), (2.5, 79, 0.9)],
        [(0.0, 81, 0.75), (0.75, 84, 0.75), (1.5, 86, 1.5)],
    ]

    bars = 32
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch = prog[bar % 8]
        sec = bar // 8  # 0=Clav+Synth, 1=Brass Chorus, 2=Bass+Guitar Breakdown, 3=Full Party

        # Syncopated octaves Slap Funk Bassline!
        bass_pat = [
            (0.0, root_m, 0.42, 106), (0.5, root_m, 0.35, 88),
            (1.0, root_m + 12, 0.38, 98), (1.75, root_m + 10, 0.35, 92),
            (2.25, root_m, 0.55, 102), (3.0, root_m + 7, 0.42, 94), (3.5, root_m + 10, 0.40, 92),
        ]
        for off, bp, bd, bv in bass_pat:
            mc.note(2, 1, b0 + off, bd, bp, bv)

        # Clavinet & Funk Guitar 16th-note skanks
        for off in (0.5, 1.5, 2.75, 3.5):
            mc.chord(1, 0, b0 + off, 0.30, ch, vel=80)
            mc.chord(5, 4, b0 + off + 0.25, 0.22, [n + 12 for n in ch[:3]], vel=74)

        mc.chord(6, 5, b0, 1.8, ch, vel=72)
        mc.chord(6, 5, b0 + 2.0, 1.8, ch, vel=70)

        # Punchy Brass Stabs on Chorus / Full Party
        if sec in (1, 3) and (bar % 2 == 0):
            mc.chord(3, 2, b0 + 0.0, 0.45, [n + 12 for n in ch], vel=94)
            mc.chord(3, 2, b0 + 1.5, 0.65, [n + 12 for n in ch], vel=92)
            mc.chord(3, 2, b0 + 3.25, 0.55, [n + 12 for n in ch], vel=90)

        # Catchy Arcade Synth Lead + Brass unison
        if sec != 2 or bar % 2 == 1:
            for off, p, dur in funk_hook_a[bar % 8]:
                mc.note(4, 3, b0 + off, dur * 0.9, p, 86)
                if sec == 3:
                    mc.note(3, 2, b0 + off, dur * 0.85, p - 12, 82)

        # Tight 4-on-the-floor Disco-Funk Drum Groove
        for beat_i in range(4):
            mc.drum(b0 + beat_i, 36, 94)
        mc.drum(b0 + 1.0, 38, 90)
        mc.drum(b0 + 3.0, 38, 92)
        mc.drum(b0 + 1.75, 38, 52)  # Ghost snare!
        mc.drum(b0 + 3.75, 36, 74)
        for s in range(8):
            mc.drum(b0 + s * 0.5, 46 if s == 7 else 42, 64 if s % 2 == 1 else 52)
        if bar % 8 == 0:
            mc.drum(b0, 49, 72, 1.5)

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_arcade_funky.ogg"), mc, bars, peak_target=0.86)


def build_bgm_zen_ambient():
    """5. Crystal Lagoon & Bamboo Zen Sanctuary (24 bars @ 92 BPM = 62.6s)"""
    mc = MidiComposer(92.0)
    mc.set_instrument(1, 0, 46, pan=46, vol=100, reverb=72)   # Concert Harp
    mc.set_instrument(2, 1, 77, pan=68, vol=92, reverb=74)    # Shakuhachi Bamboo Flute
    mc.set_instrument(3, 2, 8, pan=80, vol=86, reverb=70)     # Celesta
    mc.set_instrument(4, 3, 48, pan=64, vol=68, reverb=78)    # Lush String Halo
    mc.set_instrument(5, 4, 32, pan=64, vol=88, reverb=32)    # Deep Warm Acoustic Bass

    # Meditative Lydian/Pentatonic Progression: Cmaj9 | G6/B | Am11 | Fmaj7(#11)
    prog = [
        (36, [48, 55, 59, 62, 64]),
        (35, [47, 55, 59, 62, 67]),
        (45, [52, 57, 60, 62, 67]),
        (41, [53, 57, 60, 64, 67]),
    ]
    flute_mel = [
        [(0.0, 76, 1.5), (1.5, 79, 1.0), (2.5, 81, 1.4)],
        [(0.0, 79, 1.8), (2.0, 76, 1.0), (3.0, 74, 0.9)],
        [(0.0, 72, 1.5), (1.5, 74, 0.75), (2.25, 76, 1.6)],
        [(0.0, 74, 2.0), (2.5, 72, 1.4)],
        [(0.0, 84, 1.5), (1.5, 81, 1.0), (2.5, 79, 1.4)],
        [(0.0, 76, 1.8), (2.0, 79, 1.0), (3.0, 81, 0.9)],
        [(0.0, 79, 1.5), (1.5, 76, 1.0), (2.5, 74, 1.4)],
        [(0.0, 72, 2.6)],
    ]

    bars = 24
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch = prog[bar % 4]
        sec = bar // 8

        # Sustained String Sanctuary Halo + Deep Root
        mc.chord(4, 3, b0, 3.95, ch[1:], vel=56 if sec != 2 else 64)
        mc.note(5, 4, b0, 3.6, root_m, 80)

        # Flowing 8th-note Concert Harp water arpeggios
        arp_order = [0, 1, 2, 3, 4, 3, 2, 1]
        for s_i, ci in enumerate(arp_order):
            mc.note(1, 0, b0 + s_i * 0.5, 0.95, ch[ci] + 12, 74 if s_i % 2 == 0 else 64)

        # Shakuhachi Bamboo Flute & Celesta Crystalline Echoes
        for off, p, dur in flute_mel[bar % 8]:
            if sec in (0, 2):
                mc.note(2, 1, b0 + off, dur, p, 84)
            if sec in (1, 2):
                mc.note(3, 2, b0 + off + (0.5 if sec == 2 else 0.0), dur * 0.9, p + 12 if p < 79 else p, 74)

        # Gentle Temple Woodblock / Soft Heartbeat Kick & Triangle Shimmer
        mc.drum(b0 + 0.0, 36, 56)
        if bar % 2 == 1:
            mc.drum(b0 + 2.5, 77, 46)  # Low woodblock
        if bar % 4 == 0:
            mc.drum(b0 + 0.0, 81, 48, 2.0)  # Open triangle chime

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_zen_ambient.ogg"), mc, bars, peak_target=0.78)


def build_bgm_tropical_orchestra():
    """6. Grand Archipelago Adventure Orchestra (28 bars @ 116 BPM = 57.9s)"""
    mc = MidiComposer(116.0)
    mc.set_instrument(1, 0, 48, pan=56, vol=96, reverb=64)    # Full String Orchestra
    mc.set_instrument(2, 1, 45, pan=40, vol=94, reverb=50)    # Pizzicato Strings
    mc.set_instrument(3, 2, 60, pan=76, vol=92, reverb=62)    # French Horns
    mc.set_instrument(4, 3, 12, pan=72, vol=98, reverb=48)    # Concert Marimba
    mc.set_instrument(5, 4, 68, pan=52, vol=88, reverb=58)    # Oboe / Woodwind Lead
    mc.set_instrument(6, 5, 32, pan=64, vol=102, reverb=26)   # Orchestral Contrabass

    # Uplifting G Major Adventure Progression
    prog = [
        (43, [55, 59, 62, 67]),  # G
        (42, [54, 57, 62, 66]),  # D/F#
        (40, [55, 59, 64, 67]),  # Em7
        (36, [55, 60, 64, 67]),  # Cadd9
        (43, [55, 59, 62, 67]),  # G
        (45, [55, 60, 64, 69]),  # Am7
        (36, [55, 60, 64, 67]),  # C
        (38, [55, 57, 62, 66]),  # D9sus4 -> D
    ]
    adv_mel = [
        [(0.0, 79, 1.0), (1.0, 83, 0.5), (1.5, 81, 0.5), (2.0, 79, 1.0), (3.0, 74, 0.9)],
        [(0.0, 78, 1.2), (1.5, 79, 0.5), (2.0, 81, 1.4)],
        [(0.0, 79, 0.75), (0.75, 76, 0.75), (1.5, 71, 1.2), (3.0, 76, 0.8)],
        [(0.0, 76, 1.0), (1.0, 79, 1.0), (2.0, 81, 1.5)],
        [(0.0, 83, 1.0), (1.0, 86, 1.0), (2.0, 84, 0.75), (3.0, 83, 0.8)],
        [(0.0, 81, 1.0), (1.0, 79, 0.75), (2.0, 76, 1.4)],
        [(0.0, 79, 0.75), (1.0, 81, 0.75), (2.0, 83, 1.0), (3.0, 79, 0.8)],
        [(0.0, 81, 1.5), (2.0, 78, 1.6)],
    ]

    bars = 28
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch = prog[bar % 8]
        sec = bar // 8

        # Contrabass & French Horn noble warmth
        mc.note(6, 5, b0 + 0.0, 1.8, root_m, 94)
        mc.note(6, 5, b0 + 2.0, 1.8, root_m + 7 if root_m < 41 else root_m, 88)
        if sec >= 1:
            mc.chord(3, 2, b0, 3.6, ch[:3], vel=76)
            mc.chord(1, 0, b0, 3.8, ch, vel=72)

        # Playful Pizzicato Strings + Concert Marimba interlocking pulse
        for s in range(8):
            n_p = ch[s % 4] + (12 if s % 2 == 1 else 0)
            mc.note(2, 1, b0 + s * 0.5, 0.32, n_p, 78 if s % 2 == 0 else 66)
            if s in (0, 3, 4, 6):
                mc.note(4, 3, b0 + s * 0.5, 0.38, n_p, 82)

        # Soaring Adventure Melody (Oboe -> Strings + Horns)
        for off, p, dur in adv_mel[bar % 8]:
            if sec == 0:
                mc.note(5, 4, b0 + off, dur, p, 88)
            else:
                mc.note(1, 0, b0 + off, dur * 1.05, p, 92)
                mc.note(5, 4, b0 + off, dur, p, 84)

        # Light Orchestral Percussion (Kick/Timpani, Tambourine, Conga/Snare)
        mc.drum(b0 + 0.0, 36, 82)
        mc.drum(b0 + 1.5, 63, 68)  # Open Hi Conga
        mc.drum(b0 + 2.0, 36, 78)
        mc.drum(b0 + 3.0, 38 if sec >= 1 else 62, 74)
        mc.drum(b0 + 1.0, 54, 52)
        mc.drum(b0 + 3.0, 54, 54)
        if bar % 8 == 0 and bar > 0:
            mc.drum(b0, 49, 68, 1.5)

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_tropical_orchestra.ogg"), mc, bars, peak_target=0.85)


def build_bgm_boss_harmoni():
    """7. Epic Boss Showdown Symphony (28 bars @ 132 BPM = 50.9s)"""
    mc = MidiComposer(132.0)
    mc.set_instrument(1, 0, 48, pan=50, vol=102, reverb=54)   # Dramatic Staccato/Marcato Strings
    mc.set_instrument(2, 1, 61, pan=78, vol=100, reverb=52)   # Heroic Brass Section
    mc.set_instrument(3, 2, 38, pan=64, vol=106, reverb=16)   # Driving Synth/Electric Bass
    mc.set_instrument(4, 3, 56, pan=68, vol=94, reverb=56)    # Lead Trumpet / Brass Hero
    mc.set_instrument(5, 4, 46, pan=38, vol=90, reverb=52)    # Rapid Harp/Piano Arpeggio
    mc.set_instrument(6, 5, 0, pan=74, vol=96, reverb=46)     # Dramatic Concert Grand Piano

    # Heroic D Harmonic Minor / Phrygian Dominant Boss Progression: Dm | Bb | Gm | Asus4 -> A7
    prog = [
        (38, [50, 53, 57, 62]),  # Dm
        (46, [53, 58, 62, 65]),  # Bb
        (43, [55, 58, 62, 67]),  # Gm
        (33, [52, 57, 61, 64]),  # A7
        (38, [50, 53, 57, 62]),  # Dm
        (36, [52, 55, 60, 64]),  # C
        (46, [53, 58, 62, 65]),  # Bb
        (33, [55, 57, 61, 67]),  # A7#9
    ]
    boss_mel = [
        [(0.0, 74, 0.75), (0.75, 77, 0.75), (1.5, 81, 1.0), (2.5, 79, 0.5), (3.0, 77, 0.8)],
        [(0.0, 77, 0.75), (0.75, 74, 0.75), (1.5, 70, 1.2), (3.0, 74, 0.8)],
        [(0.0, 79, 0.75), (0.75, 82, 0.75), (1.5, 81, 1.0), (2.5, 79, 0.5), (3.0, 77, 0.8)],
        [(0.0, 76, 1.5), (2.0, 73, 1.6)],
        [(0.0, 86, 1.0), (1.0, 84, 0.5), (1.5, 81, 1.0), (2.5, 77, 0.5), (3.0, 74, 0.8)],
        [(0.0, 84, 1.0), (1.0, 82, 0.5), (1.5, 79, 1.0), (2.5, 76, 1.2)],
        [(0.0, 82, 0.75), (0.75, 81, 0.75), (1.5, 79, 0.75), (2.25, 77, 0.75), (3.0, 74, 0.8)],
        [(0.0, 76, 0.75), (0.75, 79, 0.75), (1.5, 81, 2.0)],
    ]

    bars = 28
    for bar in range(bars):
        b0 = bar * 4.0
        root_m, ch = prog[bar % 8]
        sec = bar // 8

        # Galloping 8th-note Boss Bass Ostinato
        for s in range(8):
            bp = root_m + (12 if s in (3, 7) else 0)
            mc.note(3, 2, b0 + s * 0.5, 0.38, bp, 102 if s % 2 == 0 else 86)

        # Urgent Staccato String Spiccato + Piano Power Chords
        for off in (0.0, 0.5, 1.5, 2.0, 3.0, 3.5):
            mc.chord(1, 0, b0 + off, 0.35, ch, vel=88)
        mc.chord(6, 5, b0 + 0.0, 1.4, [root_m, root_m + 12] + ch[:2], vel=90)
        mc.chord(6, 5, b0 + 2.0, 1.4, [root_m, root_m + 12] + ch[:2], vel=86)

        # Rapid Harp/Piano tension arpeggios
        for s in range(8):
            mc.note(5, 4, b0 + s * 0.5, 0.4, ch[s % 4] + 12, 74)

        # Heroic Brass & Trumpet Boss Theme
        for off, p, dur in boss_mel[bar % 8]:
            mc.note(4, 3, b0 + off, dur * 0.95, p, 96)
            if sec >= 1:
                mc.note(2, 1, b0 + off, dur * 0.95, p - 12, 92)

        # Driving Cinematic Battle Drums
        mc.drum(b0 + 0.0, 36, 100)
        mc.drum(b0 + 0.75, 36, 84)
        mc.drum(b0 + 1.0, 38, 96)
        mc.drum(b0 + 2.0, 36, 98)
        mc.drum(b0 + 2.5, 36, 88)
        mc.drum(b0 + 3.0, 38, 98)
        for s in range(8):
            mc.drum(b0 + s * 0.5, 51 if sec >= 1 else 42, 68)
        if bar % 4 == 0:
            mc.drum(b0, 49, 82, 1.5)

    export_looping_ogg(os.path.join(MUSIC_DIR, "bgm_boss_harmoni.ogg"), mc, bars, peak_target=0.88)


def build_bgm_victory_cerah():
    """8. Royal Victory Fanfare (~7.2s celebratory Brass, Piano, Harp & Glockenspiel)"""
    mc = MidiComposer(128.0)
    mc.set_instrument(1, 0, 61, pan=58, vol=104, reverb=62)   # Royal Brass
    mc.set_instrument(2, 1, 0, pan=48, vol=100, reverb=56)    # Grand Piano
    mc.set_instrument(3, 2, 46, pan=76, vol=98, reverb=68)    # Concert Harp
    mc.set_instrument(4, 3, 9, pan=70, vol=94, reverb=64)     # Glockenspiel
    mc.set_instrument(5, 4, 48, pan=64, vol=92, reverb=68)    # Full Strings
    mc.set_instrument(6, 5, 33, pan=64, vol=102, reverb=24)   # Bass

    # Triumphant C -> Abmaj7 -> Bb -> Cmaj9 royal cadence!
    fanfare_notes = [
        (0.0, 72, 0.35), (0.35, 76, 0.35), (0.70, 79, 0.35), (1.05, 84, 1.1),
        (2.25, 80, 0.5), (2.75, 84, 0.5), (3.25, 86, 0.5), (3.75, 89, 0.5), (4.25, 88, 3.2),
    ]
    for b0, p, d in fanfare_notes:
        mc.note(1, 0, b0, d, p, 102)
        mc.note(4, 3, b0, d * 1.1, p + 12 if p < 84 else p, 90)
        mc.note(2, 1, b0, d, p - 12, 92)

    mc.chord(5, 4, 1.0, 1.25, [60, 64, 67, 72], vel=86)
    mc.chord(5, 4, 2.25, 1.0, [56, 60, 63, 68], vel=88)   # Abmaj7 epic lift!
    mc.chord(5, 4, 3.25, 1.0, [58, 62, 65, 70], vel=92)   # Bb major lift!
    mc.chord(5, 4, 4.25, 4.2, [60, 64, 67, 71, 74], vel=96)  # Cmaj9 glorious resolution!
    mc.chord(2, 1, 4.25, 4.0, [48, 55, 60, 64, 67, 74], vel=96, strum_beats=0.04)
    mc.note(6, 5, 1.0, 1.2, 36, 98)
    mc.note(6, 5, 2.25, 1.0, 44, 98)
    mc.note(6, 5, 3.25, 1.0, 46, 100)
    mc.note(6, 5, 4.25, 4.0, 36, 104)

    # Sparkling Harp Glissando on resolution
    gliss = [60, 62, 64, 67, 69, 71, 72, 74, 76, 79, 81, 83, 84, 86, 88, 91, 96]
    for i, gp in enumerate(gliss):
        mc.note(3, 2, 4.25 + i * 0.14, 1.8, gp, 86)

    for dt, dn, dv in [(0.0, 36, 96), (1.05, 38, 94), (1.05, 49, 84), (2.25, 36, 92), (3.25, 38, 96), (4.25, 36, 104), (4.25, 49, 92)]:
        mc.drum(dt, dn, dv, 1.6)

    export_oneshot_ogg(os.path.join(MUSIC_DIR, "bgm_victory_cerah.ogg"), mc, 7.2)


# ---------------------------------------------------------------------------
# Physical-Modeling Foley + Real Sampled Instrument Hybrid SFX Builders
# ---------------------------------------------------------------------------
def _mix_in(dst_l, dst_r, src_l, src_r, gain=1.0, offset_sec=0.0):
    i0 = int(round(offset_sec * SR))
    for i in range(min(len(src_l), len(dst_l) - i0)):
        if i0 + i >= 0:
            dst_l[i0 + i] += src_l[i] * gain
            dst_r[i0 + i] += src_r[i] * gain


def _foley_bubble_drop(dur_sec: float, f_start: float, f_end: float, amp: float = 0.7, pan: float = 0.0) -> tuple[list[float], list[float]]:
    """Crisp organic water-droplet / juicy bubble pop chirp."""
    n = int(round(dur_sec * SR))
    l, r = [0.0] * n, [0.0] * n
    lg = amp * math.cos((pan + 1.0) * math.pi * 0.25)
    rg = amp * math.sin((pan + 1.0) * math.pi * 0.25)
    ph = 0.0
    for i in range(n):
        t = i / SR
        u = i / max(1, n - 1)
        f = f_start + (f_end - f_start) * (u ** 1.7)
        ph += 2.0 * math.pi * f / SR
        env = min(1.0, t / 0.0025) * math.exp(-u * 4.4) * (1.0 - u * 0.6)
        s = (math.sin(ph) * 0.82 + math.sin(ph * 2.04) * 0.18 * math.exp(-u * 8.0)) * env
        l[i] = s * lg
        r[i] = s * rg
    return l, r


def _foley_crystal_clink(dur_sec: float, base_hz: float, amp: float = 0.55, pan: float = 0.0) -> tuple[list[float], list[float]]:
    """Inharmonic high-Q crystal/glass gem chime."""
    n = int(round(dur_sec * SR))
    l, r = [0.0] * n, [0.0] * n
    lg = amp * math.cos((pan + 1.0) * math.pi * 0.25)
    rg = amp * math.sin((pan + 1.0) * math.pi * 0.25)
    modes = [(1.0, 0.55, 9.0), (2.32, 0.30, 14.0), (3.86, 0.15, 22.0)]
    for i in range(n):
        t = i / SR
        att = min(1.0, t / 0.0015)
        s = 0.0
        for mult, m_amp, dec in modes:
            s += math.sin(2.0 * math.pi * base_hz * mult * t) * m_amp * math.exp(-t * dec)
        s *= att
        l[i] = s * lg
        r[i] = s * rg
    return l, r


def _foley_air_whoosh(dur_sec: float, bright: float = 0.5, amp: float = 0.4) -> tuple[list[float], list[float]]:
    """Filtered stereo air/card/swipe swoosh."""
    n = int(round(dur_sec * SR))
    l, r = [0.0] * n, [0.0] * n
    rng = random.Random(int(dur_sec * 10000))
    lp_l, lp_r = 0.0, 0.0
    for i in range(n):
        u = i / max(1, n - 1)
        env = math.sin(math.pi * u) ** 1.4
        alpha = 0.08 + bright * 0.45 * math.sin(math.pi * u)
        nl = rng.uniform(-1.0, 1.0)
        nr = rng.uniform(-1.0, 1.0)
        lp_l += alpha * (nl - lp_l)
        lp_r += alpha * (nr - lp_r)
        pan_u = -0.5 + u
        lg = math.cos((pan_u + 1.0) * math.pi * 0.25)
        rg = math.sin((pan_u + 1.0) * math.pi * 0.25)
        l[i] = lp_l * env * amp * lg
        r[i] = lp_r * env * amp * rg
    return l, r


def _save_hybrid_sfx(filename: str, dur_sec: float, mc: MidiComposer | None, foley_layers: list[tuple[tuple[list[float], list[float]], float, float]], peak: float = 0.84):
    n = int(round(dur_sec * SR))
    if mc is not None:
        l, r = render_midi_to_floats(mc, dur_sec)
        l, r = l[:n], r[:n]
    else:
        l, r = [0.0] * n, [0.0] * n
    for (fl, fr), gain, off in foley_layers:
        _mix_in(l, r, fl, fr, gain, off)
    fade_n = min(int(0.035 * SR), n // 5)
    for i in range(fade_n):
        k = n - fade_n + i
        w = 1.0 - (i / fade_n)
        l[k] *= w
        r[k] *= w
    out_p = os.path.join(SFX_DIR, filename)
    _write_wav_stereo_floats(out_p, l, r, peak_target=peak)
    print(f"[SFX] {filename}: {dur_sec:.2f}s ({os.path.getsize(out_p) / 1024:.0f} KB)")


def generate_all_studio_sfx():
    # 1. sfx_menu_button: Crisp modern UI tactile click + warm Kalimba/Rhodes harmonic bloom
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 108, pan=64, vol=104, reverb=25)
    mc.note(1, 0, 0.0, 0.14, 76, 98)
    mc.note(1, 0, 0.04, 0.14, 83, 88)
    _save_hybrid_sfx("sfx_menu_button.wav", 0.17, mc, [(_foley_crystal_clink(0.06, 1680.0, 0.35), 0.5, 0.0)])

    # 2. sfx_tile_select: Juicy organic water-droplet pluck + soft harp harmonic
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 46, pan=64, vol=98, reverb=30)
    mc.note(1, 0, 0.0, 0.15, 72, 92)
    _save_hybrid_sfx("sfx_tile_select.wav", 0.15, mc, [(_foley_bubble_drop(0.085, 340.0, 980.0, 0.72), 0.85, 0.0)])

    # 3. sfx_chain_extend: Crystalline Concert Harp + Vibraphone note (plays musical arpeggios when pitch-scaled!)
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 46, pan=56, vol=102, reverb=32)
    mc.set_instrument(2, 1, 11, pan=72, vol=92, reverb=32)
    mc.note(1, 0, 0.0, 0.16, 76, 96)
    mc.note(2, 1, 0.0, 0.16, 76, 84)
    _save_hybrid_sfx("sfx_chain_extend.wav", 0.16, mc, [(_foley_bubble_drop(0.06, 480.0, 1180.0, 0.45), 0.55, 0.0)])

    # 4. sfx_valid_release: Satisfying Rhodes + Celesta fifth resolution
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 4, pan=54, vol=98, reverb=40)
    mc.set_instrument(2, 1, 8, pan=74, vol=94, reverb=45)
    mc.note(1, 0, 0.0, 0.24, 72, 92)
    mc.note(2, 1, 0.07, 0.26, 79, 96)
    _save_hybrid_sfx("sfx_valid_release.wav", 0.28, mc, [])

    # 5. sfx_invalid_path: Gentle warm muted bass double-thud (non-irritating!)
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 32, pan=64, vol=104, reverb=18)
    mc.note(1, 0, 0.0, 0.12, 48, 96)
    mc.note(1, 0, 0.12, 0.16, 43, 92)
    mc.drum(0.0, 61, 70)
    _save_hybrid_sfx("sfx_invalid_path.wav", 0.24, mc, [])

    # 6. sfx_match_small: Bubbly 3-note Pizzicato + Celesta + Gem Sparkle!
    mc = MidiComposer(130)
    mc.set_instrument(1, 0, 45, pan=48, vol=100, reverb=44)
    mc.set_instrument(2, 1, 8, pan=78, vol=96, reverb=48)
    for idx, p in enumerate([72, 76, 79]):
        mc.note(1, 0, idx * 0.09, 0.24, p, 94)
        mc.note(2, 1, idx * 0.09, 0.28, p + 12, 86)
    _save_hybrid_sfx("sfx_match_small.wav", 0.36, mc, [
        (_foley_bubble_drop(0.08, 380.0, 1240.0, 0.65, -0.3), 0.7, 0.0),
        (_foley_crystal_clink(0.18, 1568.0, 0.45, 0.3), 0.65, 0.07),
    ])

    # 7. sfx_match_large: Grand Piano + Concert Harp + Glockenspiel Major-9th Cascade + Punch!
    mc = MidiComposer(132)
    mc.set_instrument(1, 0, 0, pan=52, vol=102, reverb=54)
    mc.set_instrument(2, 1, 46, pan=78, vol=100, reverb=58)
    mc.set_instrument(3, 2, 9, pan=64, vol=92, reverb=56)
    for idx, p in enumerate([72, 76, 79, 83, 86, 91]):
        mc.note(2, 1, idx * 0.075, 0.45, p, 96)
        if idx % 2 == 0:
            mc.note(3, 2, idx * 0.075, 0.45, p + 12 if p < 84 else p, 86)
    mc.chord(1, 0, 0.0, 0.55, [60, 64, 67, 74], vel=90, strum_beats=0.03)
    mc.drum(0.0, 36, 84)
    _save_hybrid_sfx("sfx_match_large.wav", 0.58, mc, [
        (_foley_air_whoosh(0.28, 0.7, 0.35), 0.7, 0.0),
        (_foley_crystal_clink(0.26, 2093.0, 0.45, 0.25), 0.7, 0.12),
    ])

    # 8. sfx_endpoint_pulse: Energetic resonant swoosh + Vibraphone harmonic chord
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 11, pan=64, vol=100, reverb=52)
    mc.chord(1, 0, 0.05, 0.32, [72, 79, 84], vel=92, strum_beats=0.04)
    _save_hybrid_sfx("sfx_endpoint_pulse.wav", 0.34, mc, [
        (_foley_air_whoosh(0.24, 0.85, 0.55), 0.9, 0.0),
        (_foley_bubble_drop(0.12, 240.0, 880.0, 0.55), 0.7, 0.02),
    ])

    # 9. sfx_shield_activate: Ethereal Warm Pad + Ascending Harp & Celesta Aura
    mc = MidiComposer(125)
    mc.set_instrument(1, 0, 46, pan=46, vol=100, reverb=64)
    mc.set_instrument(2, 1, 89, pan=64, vol=88, reverb=70)
    mc.set_instrument(3, 2, 8, pan=80, vol=92, reverb=64)
    mc.chord(2, 1, 0.0, 0.55, [64, 68, 71, 76], vel=82)
    for idx, p in enumerate([76, 80, 83, 88]):
        mc.note(1, 0, idx * 0.08, 0.45, p, 94)
        mc.note(3, 2, idx * 0.08 + 0.03, 0.42, p + 12, 82)
    _save_hybrid_sfx("sfx_shield_activate.wav", 0.54, mc, [])

    # 10. sfx_shield_block: Crisp crystalline shield deflection clang + warm brass fifth
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 60, pan=64, vol=96, reverb=45)
    mc.chord(1, 0, 0.03, 0.35, [67, 74], vel=92)
    mc.drum(0.0, 37, 92)
    _save_hybrid_sfx("sfx_shield_block.wav", 0.42, mc, [
        (_foley_crystal_clink(0.32, 1396.9, 0.72, -0.2), 0.9, 0.0),
        (_foley_crystal_clink(0.28, 2093.0, 0.55, 0.25), 0.8, 0.03),
    ])

    # 11. sfx_hazard_warning: Tense pizzicato + low woodwind double-pulse
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 45, pan=64, vol=100, reverb=32)
    mc.note(1, 0, 0.0, 0.12, 63, 94)
    mc.note(1, 0, 0.15, 0.14, 62, 98)
    _save_hybrid_sfx("sfx_hazard_warning.wav", 0.26, mc, [])

    # 12. sfx_hazard_trigger: Punchy low timpani/tom crunch + dramatic minor brass sting
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 61, pan=64, vol=100, reverb=42)
    mc.chord(1, 0, 0.0, 0.32, [50, 53, 56], vel=96)
    mc.drum(0.0, 36, 106)
    mc.drum(0.02, 41, 96)
    _save_hybrid_sfx("sfx_hazard_trigger.wav", 0.38, mc, [(_foley_air_whoosh(0.18, 0.35, 0.45), 0.75, 0.0)])

    # 13. sfx_tile_refill: Cascading stereo ASMR soft raindrops / domino taps
    mc = MidiComposer(130)
    mc.set_instrument(1, 0, 108, pan=52, vol=86, reverb=28)
    mc.note(1, 0, 0.0, 0.10, 67, 78)
    mc.note(1, 0, 0.08, 0.10, 72, 80)
    mc.note(1, 0, 0.16, 0.11, 74, 82)
    _save_hybrid_sfx("sfx_tile_refill.wav", 0.22, mc, [
        (_foley_bubble_drop(0.045, 220.0, 520.0, 0.40, -0.35), 0.7, 0.0),
        (_foley_bubble_drop(0.045, 250.0, 580.0, 0.40, 0.35), 0.7, 0.05),
        (_foley_bubble_drop(0.045, 280.0, 640.0, 0.40, 0.0), 0.7, 0.10),
    ])

    # 14. sfx_score_popup: Bright Glockenspiel + Celesta double sparkle
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 9, pan=54, vol=98, reverb=46)
    mc.set_instrument(2, 1, 8, pan=76, vol=94, reverb=46)
    mc.note(1, 0, 0.0, 0.16, 84, 92)
    mc.note(2, 1, 0.07, 0.20, 91, 96)
    _save_hybrid_sfx("sfx_score_popup.wav", 0.24, mc, [])

    # 15. sfx_victory: Rich Brass + Grand Piano + Harp Triumphant Sting
    mc = MidiComposer(135)
    mc.set_instrument(1, 0, 61, pan=58, vol=102, reverb=58)
    mc.set_instrument(2, 1, 0, pan=50, vol=98, reverb=52)
    mc.set_instrument(3, 2, 46, pan=78, vol=96, reverb=60)
    for idx, p in enumerate([72, 76, 79, 84, 88]):
        mc.note(3, 2, idx * 0.10, 0.55, p, 96)
        if idx >= 2:
            mc.note(1, 0, idx * 0.10, 0.55, p - 12, 94)
    mc.chord(2, 1, 0.40, 0.75, [60, 64, 67, 72, 76], vel=96, strum_beats=0.03)
    mc.drum(0.40, 49, 78, 0.8)
    _save_hybrid_sfx("sfx_victory.wav", 0.88, mc, [])

    # 16. sfx_defeat: Sympathetic warm Grand Piano + Cello gentle cadence
    mc = MidiComposer(105)
    mc.set_instrument(1, 0, 0, pan=56, vol=96, reverb=58)
    mc.set_instrument(2, 1, 48, pan=70, vol=82, reverb=64)
    for idx, p in enumerate([67, 65, 64, 60]):
        mc.note(1, 0, idx * 0.18, 0.45, p, 84 - idx * 3)
    mc.chord(2, 1, 0.36, 0.85, [48, 55, 60], vel=72)
    _save_hybrid_sfx("sfx_defeat.wav", 0.92, mc, [])

    # 17. sfx_level_transition: Airy Concert Harp glissando + wind swoosh
    mc = MidiComposer(130)
    mc.set_instrument(1, 0, 46, pan=64, vol=96, reverb=62)
    for idx, p in enumerate([65, 69, 72, 76, 81, 84]):
        mc.note(1, 0, idx * 0.05, 0.35, p, 86)
    _save_hybrid_sfx("sfx_level_transition.wav", 0.36, mc, [(_foley_air_whoosh(0.32, 0.65, 0.42), 0.85, 0.0)])

    # 18. sfx_loop_form: Magical Golden Nadi Loop Harp + Vibraphone + Glockenspiel Circuit Flourish!
    mc = MidiComposer(135)
    mc.set_instrument(1, 0, 46, pan=44, vol=102, reverb=62)
    mc.set_instrument(2, 1, 11, pan=78, vol=96, reverb=60)
    mc.set_instrument(3, 2, 9, pan=64, vol=90, reverb=62)
    for idx, p in enumerate([72, 76, 79, 83, 86, 88, 91, 96]):
        mc.note(1, 0, idx * 0.055, 0.50, p, 94)
        if idx % 2 == 1:
            mc.note(2, 1, idx * 0.055, 0.50, p - 12, 90)
    mc.note(3, 2, 0.38, 0.55, 96, 94)
    _save_hybrid_sfx("sfx_loop_form.wav", 0.66, mc, [(_foley_crystal_clink(0.30, 2093.0, 0.45), 0.7, 0.20)])

    # 19. sfx_ability_cast: Heroic Power-Up Rhodes + Brass + Harp Burst
    mc = MidiComposer(130)
    mc.set_instrument(1, 0, 61, pan=58, vol=96, reverb=52)
    mc.set_instrument(2, 1, 46, pan=74, vol=98, reverb=56)
    for idx, p in enumerate([72, 77, 81, 84, 89]):
        mc.note(2, 1, idx * 0.06, 0.38, p, 94)
    mc.chord(1, 0, 0.16, 0.42, [65, 69, 72, 77], vel=92)
    _save_hybrid_sfx("sfx_ability_cast.wav", 0.46, mc, [(_foley_air_whoosh(0.26, 0.9, 0.48), 0.85, 0.0)])

    # 20. sfx_combo_banner: Joyful Arcade Vibraphone + Brass Combo Celebration!
    mc = MidiComposer(135)
    mc.set_instrument(1, 0, 11, pan=50, vol=100, reverb=54)
    mc.set_instrument(2, 1, 61, pan=74, vol=90, reverb=52)
    for idx, p in enumerate([76, 79, 83, 88, 91]):
        mc.note(1, 0, idx * 0.07, 0.36, p, 96)
    mc.chord(2, 1, 0.24, 0.38, [64, 67, 71, 76], vel=88)
    _save_hybrid_sfx("sfx_combo_banner.wav", 0.54, mc, [])

    # 21. sfx_star_pop: Satisfying Champagne Cork-Bubble Pop + High Celesta Bell!
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 8, pan=64, vol=102, reverb=54)
    mc.set_instrument(2, 1, 9, pan=72, vol=94, reverb=54)
    mc.note(1, 0, 0.02, 0.24, 88, 98)
    mc.note(2, 1, 0.06, 0.24, 96, 94)
    _save_hybrid_sfx("sfx_star_pop.wav", 0.26, mc, [(_foley_bubble_drop(0.065, 320.0, 1420.0, 0.78), 0.9, 0.0)])

    # --- 10 Game-Specific Studio Tactile Foley SFX (v4.1.0) ---
    # 22. sfx_card_flip (Nadi Memori crisp cardstock flip swoosh-snap)
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 24, pan=64, vol=82, reverb=22)
    mc.note(1, 0, 0.03, 0.08, 79, 76)
    _save_hybrid_sfx("sfx_card_flip.wav", 0.14, mc, [
        (_foley_air_whoosh(0.11, 0.95, 0.65), 1.0, 0.0),
        (_foley_crystal_clink(0.035, 1180.0, 0.28), 0.55, 0.03),
    ])

    # 23. sfx_card_match (Nadi Memori synapse chime + laser strike)
    mc = MidiComposer(130)
    mc.set_instrument(1, 0, 8, pan=48, vol=100, reverb=56)
    mc.set_instrument(2, 1, 46, pan=78, vol=98, reverb=58)
    for idx, p in enumerate([76, 83, 88]):
        mc.note(1, 0, idx * 0.06, 0.30, p, 96)
        mc.note(2, 1, idx * 0.06, 0.34, p - 12, 90)
    _save_hybrid_sfx("sfx_card_match.wav", 0.38, mc, [(_foley_bubble_drop(0.11, 520.0, 1760.0, 0.48), 0.65, 0.04)])

    # 24. sfx_glass_pour (Nadi Sort liquid bubbling pour + crystal test-tube clink)
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 10, pan=64, vol=88, reverb=42)
    mc.note(1, 0, 0.04, 0.16, 86, 82)
    _save_hybrid_sfx("sfx_glass_pour.wav", 0.22, mc, [
        (_foley_crystal_clink(0.14, 1980.0, 0.58, -0.25), 0.85, 0.0),
        (_foley_bubble_drop(0.055, 340.0, 890.0, 0.58, -0.15), 0.8, 0.03),
        (_foley_bubble_drop(0.055, 420.0, 1120.0, 0.62, 0.2), 0.85, 0.085),
        (_foley_crystal_clink(0.12, 2640.0, 0.42, 0.25), 0.7, 0.11),
    ])

    # 25. sfx_tube_purify (Nadi Sort cork pop + radiant crystal bottle chord)
    mc = MidiComposer(135)
    mc.set_instrument(1, 0, 9, pan=52, vol=98, reverb=62)
    mc.set_instrument(2, 1, 46, pan=76, vol=100, reverb=62)
    for idx, p in enumerate([79, 83, 86, 91, 95]):
        mc.note(2, 1, 0.04 + idx * 0.05, 0.44, p, 94)
        if idx >= 2:
            mc.note(1, 0, 0.04 + idx * 0.05, 0.44, p, 88)
    _save_hybrid_sfx("sfx_tube_purify.wav", 0.52, mc, [
        (_foley_bubble_drop(0.06, 260.0, 1340.0, 0.82), 0.95, 0.0),
        (_foley_crystal_clink(0.32, 2349.3, 0.52), 0.8, 0.05),
    ])

    # 26. sfx_bubble_shoot (Nadi Shooter pneumatic cannon thwop!)
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 12, pan=64, vol=92, reverb=22)
    mc.note(1, 0, 0.0, 0.10, 60, 90)
    mc.drum(0.0, 60, 78)
    _save_hybrid_sfx("sfx_bubble_shoot.wav", 0.15, mc, [
        (_foley_bubble_drop(0.09, 175.0, 720.0, 0.85), 1.0, 0.0),
        (_foley_air_whoosh(0.09, 0.6, 0.35), 0.6, 0.01),
    ])

    # 27. sfx_bubble_pop (Nadi Shooter wet multi-bubble blub-pop burst!)
    mc = MidiComposer(130)
    mc.set_instrument(1, 0, 8, pan=64, vol=92, reverb=42)
    mc.note(1, 0, 0.03, 0.18, 84, 88)
    mc.note(1, 0, 0.09, 0.18, 91, 86)
    _save_hybrid_sfx("sfx_bubble_pop.wav", 0.24, mc, [
        (_foley_bubble_drop(0.065, 290.0, 1280.0, 0.85, -0.3), 1.0, 0.0),
        (_foley_bubble_drop(0.060, 360.0, 1520.0, 0.80, 0.3), 0.95, 0.045),
        (_foley_bubble_drop(0.055, 440.0, 1780.0, 0.72, 0.0), 0.85, 0.09),
    ])

    # 28. sfx_gem_swap (Nadi Swap & Fit silky velvet tile glide)
    _save_hybrid_sfx("sfx_gem_swap.wav", 0.13, None, [
        (_foley_air_whoosh(0.11, 0.78, 0.58), 1.0, 0.0),
        (_foley_crystal_clink(0.06, 1480.0, 0.34, 0.15), 0.65, 0.035),
    ])

    # 29. sfx_gem_shatter (Nadi Swap & Fit crunchy stereo crystal gem shatter!)
    mc = MidiComposer(135)
    mc.set_instrument(1, 0, 9, pan=56, vol=94, reverb=48)
    mc.set_instrument(2, 1, 45, pan=74, vol=92, reverb=44)
    for idx, p in enumerate([79, 84, 88]):
        mc.note(1, 0, idx * 0.045, 0.24, p, 90)
        mc.note(2, 1, idx * 0.045, 0.20, p - 12, 86)
    _save_hybrid_sfx("sfx_gem_shatter.wav", 0.30, mc, [
        (_foley_crystal_clink(0.16, 1760.0, 0.62, -0.35), 0.9, 0.0),
        (_foley_crystal_clink(0.15, 2489.0, 0.56, 0.35), 0.85, 0.03),
        (_foley_crystal_clink(0.14, 3136.0, 0.48, -0.1), 0.75, 0.065),
    ])

    # 30. sfx_jelly_bounce (Nadi Merge & Block elastic soft bounce thud)
    mc = MidiComposer(120)
    mc.set_instrument(1, 0, 108, pan=64, vol=86, reverb=22)
    mc.note(1, 0, 0.0, 0.11, 62, 84)
    mc.drum(0.0, 61, 76)  # Low bongo warm skin thud
    _save_hybrid_sfx("sfx_jelly_bounce.wav", 0.15, mc, [
        (_foley_bubble_drop(0.095, 115.0, 295.0, 0.72), 0.9, 0.0),
    ])

    # 31. sfx_merge_evolve (Nadi Merge joyful harmonic evolution bloom!)
    mc = MidiComposer(132)
    mc.set_instrument(1, 0, 108, pan=48, vol=102, reverb=48)
    mc.set_instrument(2, 1, 11, pan=76, vol=96, reverb=52)
    for idx, p in enumerate([67, 72, 76, 79]):
        mc.note(1, 0, idx * 0.05, 0.28, p, 94)
        mc.note(2, 1, idx * 0.05, 0.30, p + 12, 84)
    _save_hybrid_sfx("sfx_merge_evolve.wav", 0.36, mc, [
        (_foley_bubble_drop(0.08, 300.0, 1160.0, 0.65), 0.8, 0.0),
    ])


def main():
    if not os.path.exists(SF2_PATH):
        raise RuntimeError(f"Missing SoundFont: {SF2_PATH}")
    if not shutil.which("fluidsynth") or not shutil.which("ffmpeg"):
        raise RuntimeError("fluidsynth and ffmpeg are required")

    print("=== Generating 8 Studio Multi-Genre BGM Soundtracks ===")
    build_bgm_menu_tropika()
    build_bgm_gameplay_nadi()
    build_bgm_lofi_piano()
    build_bgm_arcade_funky()
    build_bgm_zen_ambient()
    build_bgm_tropical_orchestra()
    build_bgm_boss_harmoni()
    build_bgm_victory_cerah()

    print("=== Generating 21 Hybrid Studio Instrument + Foley SFX ===")
    generate_all_studio_sfx()
    print("=== ALL STUDIO AUDIO ASSETS GENERATED SUCCESSFULLY ===")


if __name__ == "__main__":
    main()
