"""Turns raw clips into the addon's .ogg files and writes the Lua sound list.

WoW can't list files in a folder, so every clip the addon may play has to be
named in a Lua file. Two sets exist:

  public  raw/public/<pool>/*  ->  sounds/<level>/<pool>/*.ogg        + Sounds.lua
  local   raw/local/<pool>/*   ->  sounds/local/<level>/<pool>/*.ogg  + SoundsLocal.lua

Pools are crit, hurt, small, dodge (the clip when the player dodges), kill (a killing blow) and streak (a song that loops through a crit streak, OIIA pack only, not cut to 2.5 s). The public set ships on CurseForge; the local
set (git-ignored, never packaged) holds clips that may not be redistributed.

A set holds one list per sound pack (PACKS); the player picks the pack in the
options. The uwu pack lives right in the folders above; every other pack has
its own folder in both places:

  raw/<set>/<pack>/<pool>/*  ->  sounds/[local/]<pack>/<level>/<pool>/*.ogg

A pack without raw clips in a set is left out of that set's Lua file.
If a set has no raw/<set>/small folder, the small uwus are derived from its
crit clips: shortened and about 12 dB quieter.

Every clip is trimmed to start right where its voice starts, made mono and loudness-
normalized, so no clip is much louder than the others, and cut to 2.5 s. PlaySoundFile has no
volume argument, so each clip is rendered once per volume level (LEVELS, in
percent) and the addon's volume slider picks the level.

The emote clips (hawk tuah on /spit, rawr on /roar …) belong to no pack and are
rendered in stereo, once per spot from far left to far right (PANS), so the
addon can play them from the side of the player who used the emote:

  raw/<set>/emote/<emote>/*  ->  sounds/[local/]emote/<emote>/<level>/<pan>/*.ogg

Usage:  python tools/build_sounds.py [public|local ...]   (default: both)
Needs ffmpeg on PATH.
"""

import array
import math
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
POOLS = ("crit", "hurt", "small", "dodge", "kill", "streak")
# The first pack is the default one and keeps the folders without a pack name.
PACKS = ("uwu", "hitmarker", "mlg", "gachi", "oiia", "chiikawa")
RAW_EXT = {".wav", ".mp3", ".ogg", ".m4a", ".flac", ".webm", ".opus", ".aac"}
SETS = {
    "public": (ROOT / "raw" / "public", ROOT / "sounds", ROOT / "Sounds.lua"),
    "local": (ROOT / "raw" / "local", ROOT / "sounds" / "local", ROOT / "SoundsLocal.lua"),
}

# The sound must start with the floating text, so a clip starts where its voice
# does: the first sample within START_DB of its peak. Many clips have breath or
# noise up to 30 dB under the voice before or after it; reverb tails within 24 dB
# still count as a pause and are cut. PRE_ROLL before that point
# is kept and faded in, so soft consonants don't start with a click. The end is
# the last sample within END_DB of the peak, plus POST_ROLL faded out.
RATE = 44100
START_DB = -20
END_DB = -24
PRE_ROLL = 0.02
POST_ROLL = 0.03
# Clips with noise as loud as the voice in front of it, which no level threshold
# can tell apart, and long clips whose best 2.5 s come later: raw clip name ->
# second to search for the voice from.
VOICE_START = {
    "nya-cat-girl": 2.5,
    "kaguya-o-kawaii-koto": 1.6,
    "paimon-kawaii-koto": 1.57,
    "suisei-kawaii": 2.5,
    "nya-nya-nya-nya": 5.0,
    "nya-arigato": 5.0,
    "cute-roar": 2.16,
    "chu-kawaii": 10.0,
    "koyori-coyote": 3.93,
    "fauna-hug": 2.5,
    "scream": 10.2,
}
# The uwu pack's ara ara hurt clips also go into its crit (and small) pool, as
# a group that is off by default (Groups.lua: SaysAra, the same rule).
ARA = re.compile(r"(^|-)ara(-|$)")
# So do its scornful ones, baka and hmph (Groups.lua: IsTsundere, the same rule).
TSUNDERE = re.compile(r"(^|-)(baka|hmpf)(-|$)|^angry-anime-girl-")
NORMALIZE = "loudnorm=I=-16:TP=-1.5:LRA=11"
# A crit uwu must not ring on through the next fight: at most 2.5 s, faded out.
CAP = "atrim=0:2.5,afade=t=out:st=2.1:d=0.4"
# Streak songs loop while a crit streak lasts (Streak.lua), so they keep their
# length. A song can be cut to the piece that loops: raw clip name -> (start,
# length) in seconds.
LOOP = {}
# Small uwu: first 0.7 s, faded out, about 12 dB under a full one.
SMALL = "atrim=0:0.7,afade=t=out:st=0.5:d=0.2,volume=-12dB"
# Keep in sync with VOLUME_LEVELS in ForeverUwU.lua.
LEVELS = (20, 40, 60, 80, 100)
# Emote clip spots, left to right: folder name -> pan (-1 far left, 1 far right).
# Not all the way out: a clip in one ear only sounds broken. Keep the names in
# sync with EMOTE_PANS in ForeverUwU.lua.
PANS = {"l2": -0.8, "l1": -0.4, "c": 0.0, "r1": 0.4, "r2": 0.8}


def ffmpeg(src, dst, filters, channels=1):
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        # No tags from the source (titles, artists, comments) and no encoder tag either.
        ["ffmpeg", "-v", "error", "-y", "-i", str(src), "-vn", "-ac", str(channels), "-ar", "44100",
         "-map_metadata", "-1", "-map_metadata:s:a", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-metadata:s:a", "encoder=",
         "-af", filters, "-c:a", "libvorbis", "-q:a", "4", str(dst)],
        check=True,
    )


def trim(src):
    """Returns the ffmpeg filters that cut src to its audible part."""
    pcm = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(src), "-vn", "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
        capture_output=True, check=True,
    ).stdout
    samples = array.array("f", pcm)
    skip = int(VOICE_START.get(src.stem, 0) * RATE)
    peak = max(abs(x) for x in samples)
    loud = peak * 10 ** (START_DB / 20)
    audible = peak * 10 ** (END_DB / 20)
    first = next(i for i in range(skip, len(samples)) if abs(samples[i]) >= loud)
    last = next(i for i in range(len(samples) - 1, -1, -1) if abs(samples[i]) >= audible)
    start = max(skip / RATE, first / RATE - PRE_ROLL)
    end = min(len(samples) / RATE, last / RATE + POST_ROLL)
    fade_in = first / RATE - start
    return (
        f"atrim=start={start:.4f}:end={end:.4f},asetpts=PTS-STARTPTS,"
        f"afade=t=in:d={fade_in:.4f},afade=t=out:st={end - start - POST_ROLL:.4f}:d={POST_ROLL}"
    )


def master(src, pool):
    """The ffmpeg filters for a clip's full-volume master."""
    if pool == "streak":
        cut = LOOP.get(src.stem)
        if cut:
            return f"atrim=start={cut[0]}:duration={cut[1]},asetpts=PTS-STARTPTS,{NORMALIZE}"
        return f"{trim(src)},{NORMALIZE}"
    return f"{trim(src)},{CAP},{NORMALIZE}"


def build_pack(raw_dir, out_dir, hurt_crits=False):
    """Renders one pack of one set; returns the clip names per pool."""
    work = out_dir / "_full"
    for level in LEVELS:
        shutil.rmtree(out_dir / str(level), ignore_errors=True)
    shutil.rmtree(work, ignore_errors=True)

    # Full-volume masters first, then one copy per level.
    names = {}
    for pool in POOLS:
        sources = sorted(p for p in (raw_dir / pool).glob("*") if p.suffix.lower() in RAW_EXT)
        if pool == "crit" and hurt_crits:
            sources += sorted(p for p in (raw_dir / "hurt").glob("*")
                              if p.suffix.lower() in RAW_EXT and (ARA.search(p.stem) or TSUNDERE.search(p.stem)))
        for src in sources:
            ffmpeg(src, work / pool / (src.stem + ".ogg"), master(src, pool))
        names[pool] = [src.stem + ".ogg" for src in sources]
    if not names["small"]:
        for clip in names["crit"]:
            ffmpeg(work / "crit" / clip, work / "small" / clip, SMALL)
        names["small"] = list(names["crit"])

    for level in LEVELS:
        for pool in POOLS:
            for clip in names[pool]:
                ffmpeg(work / pool / clip, out_dir / str(level) / pool / clip, f"volume={level / 100:.2f}")
    shutil.rmtree(work, ignore_errors=True)
    return names


def pan(position):
    """Constant-power pan of a mono clip to a stereo spot."""
    angle = (position + 1) * math.pi / 4
    return f"pan=stereo|c0={math.cos(angle):.4f}*c0|c1={math.sin(angle):.4f}*c0"


def build_emote(raw_dir, out_dir):
    """Renders one emote's clips per level and pan spot; returns their names."""
    work = out_dir / "_full"
    shutil.rmtree(out_dir, ignore_errors=True)
    sources = sorted(p for p in raw_dir.glob("*") if p.suffix.lower() in RAW_EXT)
    for src in sources:
        ffmpeg(src, work / (src.stem + ".ogg"), f"{trim(src)},{CAP},{NORMALIZE}")
    names = [src.stem + ".ogg" for src in sources]
    for level in LEVELS:
        for spot, position in PANS.items():
            for clip in names:
                ffmpeg(work / clip, out_dir / str(level) / spot / clip,
                       f"{pan(position)},volume={level / 100:.2f}", channels=2)
    shutil.rmtree(work, ignore_errors=True)
    if not names:
        shutil.rmtree(out_dir, ignore_errors=True)
    return names


def build(name):
    set_raw, set_out, manifest = SETS[name]
    lines = [
        "-- Generated by tools/build_sounds.py, don't edit by hand.",
        "-- %d is the volume level in percent.",
        "local _, ns = ...;",
        "ns.soundLists = ns.soundLists or {};",
    ]
    for pack in PACKS:
        default = pack == PACKS[0]
        raw_dir = set_raw if default else set_raw / pack
        out_dir = set_out if default else set_out / pack
        names = build_pack(raw_dir, out_dir, hurt_crits=default and name == "public")
        if not default and not any(names.values()):
            shutil.rmtree(out_dir, ignore_errors=True)
            continue

        # Lua strings need doubled backslashes: Interface\AddOns\...
        parts = ["Interface", "AddOns", "ForeverUwU", *out_dir.relative_to(ROOT).parts, "%d"]
        base = "\\\\".join(parts)
        lines += [
            "ns.soundLists[#ns.soundLists + 1] = {",
            f'\tset = "{name}",',
            f'\tpack = "{pack}",',
        ]
        for pool in POOLS:
            lines.append(f"\t{pool} = {{")
            for clip in sorted(names[pool]):
                lines.append(f'\t\t"{base}\\\\{pool}\\\\{clip}",')
            lines.append("\t},")
        lines.append("};")
        print(f"{name}/{pack}: " + ", ".join(f"{len(names[p])} {p}" for p in POOLS) + f" x {len(LEVELS)} levels")

    # Clips of an older layout (one spit folder) would linger in the addon.
    shutil.rmtree(set_out / "spit", ignore_errors=True)
    emote_out = set_out / "emote"
    shutil.rmtree(emote_out, ignore_errors=True)
    emotes = sorted(d for d in (set_raw / "emote").glob("*") if d.is_dir())
    if emotes:
        lines.append("ns.emoteSounds = ns.emoteSounds or {};")
    for emote_dir in emotes:
        out_dir = emote_out / emote_dir.name
        clips = build_emote(emote_dir, out_dir)
        if not clips:
            continue
        # %d is the level, %s the pan spot.
        base = "\\\\".join(["Interface", "AddOns", "ForeverUwU", *out_dir.relative_to(ROOT).parts, "%d", "%s"])
        lines.append(f"ns.emoteSounds.{emote_dir.name} = ns.emoteSounds.{emote_dir.name} or {{}};")
        for clip in clips:
            lines.append(f'table.insert(ns.emoteSounds.{emote_dir.name}, "{base}\\\\{clip}");')
        print(f"{name}/emote/{emote_dir.name}: {len(clips)} clips x {len(PANS)} spots x {len(LEVELS)} levels")

    manifest.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    for name in sys.argv[1:] or SETS:
        build(name)
