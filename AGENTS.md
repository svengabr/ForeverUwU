# AGENTS.md

Notes for AI agents (Claude Code, Codex, Cursor …) working on ForeverUwU.

## What the addon does

WoW addon that plays a random anime "uwu" when the player lands a critical hit (crit heals only with the opt-in
`critHeal`, default off), and an angry uwu /
"ara ara" when the player takes a critical hit or a single hit of at least `hurtPercent` (default 25 %) of their
maximum health. Everything lives in `ForeverUwU.lua`.
`CreatorTooltip.lua` adds a line to the tooltips of the creator's characters, listed there by GUID.

**Clients:** one ZIP for WoW: Forever (16001) and retail (120107), both in `## Interface` (retail added 2026-12-31).
Registering an event the client doesn't know is a Lua error, so an event only one of them has needs
`C_EventUtils.IsEventValid`. Retail has no `PLAYER_SWING`: there `PLAYER_ENTER_COMBAT` / `PLAYER_LEAVE_COMBAT` (auto
attack on / off) vouch for crits on the target, only outside groups; in a group a melee crit needs a cast window.
`UNIT_SPELLCAST_EMPOWER_STOP` opens a cast window too (Evokers). `Emotes.lua` holds the emote texts of both clients.

**No combat log:** on WoW: Forever, registering `COMBAT_LOG_EVENT_UNFILTERED` is a forbidden action for addons
(`ADDON_ACTION_FORBIDDEN`). The addon uses `UNIT_COMBAT` for `player` and `target` instead (flags `CRITICAL` /
`CRUSHING`, events `WOUND` / `HEAL`). Other mobs (Swipe, Cleave …) are only visible through `nameplateN` units, so
`UNIT_COMBAT` is registered for all units and filtered; nameplate units count only `WOUND` crits on attackable units,
and the target's duplicate from its own nameplate (same frame, same values) is merged. `UnitIsUnit` /
`UnitThreatSituation` can return secrets in combat, so they're not used. The event carries no source (the damage meter
API is secret in combat), so a crit counts as the player's own only when it lines up with a player action:
`PLAYER_SWING` fires at swing start and the hit follows ~0.5 s later, so a crit on the target counts up to 1 s
after a swing; any crit counts up to 1.5 s after `UNIT_SPELLCAST_SUCCEEDED` / a ranged swing or during a channel.
Whether a nameplate crit is on the target is known from the target unit's copy in the same frame, so crits wait
until the end of the frame. Hits on mobs tagged outside the group (`UnitIsTapDenied`, not secret) are ignored.
Other players' crits on the player's own mobs inside such a window still count; DoT/HoT ticks and pet hits are missed.
Crit heals on the player count from `UNIT_COMBAT` only (`COMBAT_TEXT_UPDATE` serves just the hurt sound), and while
the player targets themselves the `target` copy of each hit is skipped (`TargetIsPlayer`, `UnitIsUnit` guarded with
`issecretvalue`), so nothing counts twice.

- **Pools:** `crit` (full uwu), `small` (short quiet uwu), `hurt` (angry uwu / ara ara), `dodge` (teasing clip), `kill`
  (killing blow). Each pool is a shuffle
  bag: every clip plays once before one repeats.
- **Clip groups** (`Groups.lua`, decided 2026-12-05: the uwu pack had too many clips that aren't uwu): the uwu
  pack's public crit / small clips belong to a group by file name rule (`ns.ClipGroup`, first match: `uwu` (says uwu,
  owo, hewwo; the only one on by default), `music` (explicit list), `miku` (`miku-*`), `hololive` (talent
  prefix), `yandere` (`yandere-*`, off by default, learned once through `db.yandereClipsKnown`), `nya` (nya, rawr, roar), else `anime`). `db.groupOff[id]` gates the pools on top of `db.muted`; each group
  gets its default once, players from before the groups are told once in chat. The Sounds tab shows a heading with
  a checkbox per group. The uwu pack's public hurt clips have two groups (added 2026-12-08, a CurseForge commenter
  wanted only ara ara): `ara` (on; file name has "ara" as a word, so not kiara) and `hurtOther` (off by default like
  the non-uwu crit groups; existing players get it switched off once and a chat line). The ara clips added then are
  learned once (`db.araClipsKnown`) instead of starting muted as new. Eight old hurt clips named ara-ara that don't
  say it (checked with Whisper large-v3) were renamed after their content, also in `RENAMED`. With `hurtOther` off,
  `DEATH_CLIPS` (all non-ara) fall back to a random ara ara. The same ara clips are also rendered into the crit and
  small pools (added 2026-12-18, two commenters wanted ara ara on crits): group `critAra`, off by default, learned
  once (`db.critAraClipsKnown`). `build_sounds.py` takes them from `raw/public/hurt/` (`ARA`, the same file name rule
  as `SaysAra` in `Groups.lua`), so a new ara clip goes into `hurt` only; as files of their own, their ticks are
  independent of the Ouch ones. The scornful hurt clips (baka, hmph) go the same way (added 2026-12-27, a commenter wanted
  to be insulted on crits): group `tsundere`, off by default, learned once (`db.tsundereClipsKnown`), picked by `TSUNDERE`
  in `build_sounds.py` and `IsTsundere` in `Groups.lua`. The dodge pool, other packs and local clips have no
  groups. Clips named uwu / owo that don't say it were renamed
  after their content (decided 2026-12-05); `RENAMED` in `ForeverUwU.lua` carries `db.muted` / `db.knownClips` over.
- **Throttle:** a full crit uwu plays at most every `critCooldown` s (default 1.5); crits in between play a small
  uwu, at most every 0.2 s (`SMALL_GAP`). Hurt sounds have their own `hurtCooldown` (default 3 s) and also reset
  the crit cooldown so the two don't talk over each other.
- **Floating text:** `Bubble.lua` (`ns.ShowBubble`) pops a short text over the screen center (addons can't read the
  character's screen position; the default camera keeps it centered): the clip's own caption from `Captions.lua`
  (`ns.CAPTIONS[pack][file name without .ogg]`, a title rather than a transcript; small uwus share the crit names),
  else a random text of its pool. Each kind of event has its own spot (added 2026-12-13): `db.bubblePos[spot] =
  { x, y }` from the screen center for `crit` (also small uwus and milestones), `hurt` (also death), `tank` (dodge,
  parry) and `kill`; the spot follows the event, not the clip (`PlayPath`'s `spot` argument: a dodge falling back to
  a small uwu shows at `tank`). Players from before got all four at their old `bubbleX` / `bubbleY`. They are placed
  by dragging (`Placer.lua`, **Move texts** in the General tab or `/uwu move`: the options window hides, a
  placeholder per spot in the chosen pack's look, Done or Esc ends it). Font
  `fonts/MochiyPopOne-Regular.ttf` (SIL OFL, `fonts/OFL.txt`), subset to Latin with
  `pyftsubset --unicodes="U+0020-007E,U+00A0-00FF,U+2014,U+2019,U+201C,U+201D,U+2026,U+2661,U+2665,U+FF5E"`.
  `textures/heart.tga` comes from `python tools/build_textures.py`. A font or texture path that doesn't exist is a
  Lua error in the client, not a silent fallback. Values from `UnitHealth` of other units are secret in combat
  and must not be compared.
- **Options:** a window of its own in `Options.lua` (`ns.ToggleOptions`, `/uwu`), tabs **General**,
  **Emotes** (see Sounds on emotes) and **Sounds** (`/uwu sounds`: every clip of the chosen pack and pool with a checkbox to switch it off and a button
  to hear it; `db.muted`, keyed by sound path, muted clips stay out of the shuffle bag; `DEFAULT_MUTED` in `ForeverUwU.lua` ships clips switched off, applied once per
  clip via `db.mutedDefaults` so a player can turn them back on; clips an update adds start muted with
  `muteNewClips`, default on, a checkbox in the Sounds tab: `MarkNewClips` keeps every public clip path seen in
  `db.knownClips`, the first login with it only learns them, later unseen paths get muted, tagged "new" for the
  session and announced once in chat). Esc > Options > AddOns >
  Forever UwU only holds a button that opens the window. SavedVariable `ForeverUwUDB`;
  `/uwu crit|small|hurt|milestone|kill|death|dodge|parry` and `/uwu <emote>` play a test sound, `/uwu move` places the floating texts. `offInParty` / `offInRaid` (default off) silence crit and hurt sounds
  in a group (`IsInGroup` / `IsInRaid`); test sounds still play. The General tab shows a mascot (`textures/girl.tga`, 256×512, from
  `media/girl.svg` via `python tools/build_girl.py`, needs Chrome/Edge + Pillow) right of the controls; headings
  there stop at x 484 so their rules don't cross her. Above her sits a live preview (`Preview.lua`,
  `ns.CreatePreview`, 160 × 300) drawn with `Bubble.lua`'s own styles (`ns.BubbleStyle`): each part is bound to
  an option key, faded with "off" when that option is off, and pops when its checkbox is hovered. Controls in
  the General tab must stay left of x 484. Sounds play on the Master channel.
- **Crit counter:** every crit taken as the player's own counts (`CountCrit` in `OnOwnCrit`, before the sound
  checks, so also while muted, on cooldown or silenced in a group): per session in memory, per character in
  `db.critCounts["Name-Realm"]`. It shows as "#128" under the floating text of a crit (`bubbleCount`, default off),
  as a line with a reset button (StaticPopup) in the General tab, and in an optional draggable box on screen
  (`Counter.lua`, `counter`, default off, spot `counterX` / `counterY` from the screen center). Nothing goes to chat.
  The biggest crit is kept too (session, and `db.bestCrits["Name-Realm"]`), but only when `UNIT_COMBAT` shows the
  amount; in combat it can be a secret value, then the crit counts without an amount.
- **Sounds on emotes** (`emotes`, default on; was `spit` in 1.8.0, migrated on load): `CHAT_MSG_TEXT_EMOTE` (text,
  sender, GUID as 12th arg) plays a clip of `ns.emoteSounds[emote]`, at most every `EMOTE_GAP` s, for every pack:
  spit (hawk tuah), roar (/roar, /rawr), laugh (/laugh, /lol, /giggle), cheer (/cheer, /congrats), flirt, kiss, cry,
  no. The text is localized and carries no emote token, so it is matched against `ns.EMOTE_PATTERNS[GetLocale()]`
  in `Emotes.lua`: the game's own EmotesTextData texts (every form: alone, at you, at someone, your own) as anchored
  Lua patterns, generated by `python tools/build_emotes.py` from wago.tools (products `wow_classic_beta` = Forever and `wow` = retail;
  `EMOTES` there maps the game's emote names to clip folders). Addons can't play a sound at a world position, so
  `build_sounds.py` renders the emote clips in stereo at five spots (`PANS` / `EMOTE_PANS`: l2 l1 c r1 r2, path holds
  `%d` level and `%s` spot), from `raw/<set>/emote/<emote>/` to `sounds/[local/]emote/<emote>/<level>/<pan>/`. The
  **Emotes** tab (`BuildEmotes` in `Options.lua`, `/uwu emotes`) holds the `emotes` switch, a switch per emote
  (`db.emoteOff[emote]`) and every clip with a checkbox (`db.muted`, same as the pools) and a play button; each emote
  has its own shuffle bag (`NextEmoteClip`), and `/uwu <emote>` respects both switches. New emote clips are tracked
  apart in `db.knownEmoteClips` (first login only learns them) and start muted with `muteNewClips`. The
  side comes from the sender's nameplate screen x (needs friendly nameplates; only while in view), else for party /
  raid members from `UnitPosition` (north first, then west) and `GetPlayerFacing` (character facing, not camera; nil
  in instances), else the middle. In chat messaging lockdown (dungeon / raid maps, encounters, keystones, PvP
  matches; not plain open-world combat) text, sender and GUID of the event are secret
  (`SecretInChatMessagingLockdown` in the generated API docs), so other players' emotes can't be detected there; the
  player's own stay readable (tested in a dungeon, 2026-11-20). A readable text with a secret sender plays centered.
  The nameplate side scans `C_NamePlate.GetNamePlates()` and reads the unit from the plate's `unitToken` (set by
  Blizzard's nameplate code). `/uwu <emote> [left|right]` tests it (`/uwu roar left`). Clips: hawk tuah = myinstants
  `short-hawk-tuah.mp3`, only the two words (decided 2026-11-19: nothing after "hawk tuah", CurseForge content
  rules); the other emotes reuse uwu-pack clips plus myinstants `anime-girl-crying`, `momonga-crying`,
  `yatta-kanade` and `rushia-yatta` (added 2026-11-20). Game voice emotes like RoarForever's were weighed and
  left out (decided 2026-11-20): meme clips fit the addon better.
- **Milestones, death** (both default on): crit count milestones (100, 500, 1,000, 2,500, 5,000, then every 10,000; `milestones`) play a clip from
  `MILESTONE_CLIPS[pack]` with a big "1,000 CRITS!" (`ShowBubble` text / scale). `PLAYER_DEAD` plays a random clip
  of `DEATH_CLIPS[pack]` from the hurt pool (`death`). These tables name clips by file name; a missing or muted
  clip falls back to the normal pool. Crit streaks with announcer calls were tried and dropped (2026-11-16): the
  maintainer didn't like them.
- **Killing blows** (`killingBlow`, default on; added 2026-12-09, a CurseForge commenter asked): the target's health
  is secret in combat, so the last plain `WOUND` on the target waits `KILL_WINDOW` (0.3 s) for `UnitIsDead`, the
  target vanishing or `CHAT_MSG_COMBAT_XP_GAIN` (`OnKillingBlow`); a following hit clears it. A kill counts as the
  player's own through the same `IfMine` windows as crits, so a groupmate's kill right after the player's hit counts
  too. The killing hit never carries the crit flag; when its amount is known, `LooksLikeCrit` (biggest recent hit of
  the school x 1.3) still counts it as a crit (`OnOwnKill`). It plays a clip of the `kill` pool (its own shuffle bag,
  a **Kills** button in the Sounds tab, floating look `kill` in `Bubble.lua`, no groups), else a crit clip (the
  hitmarker pack has no kill clips); a milestone crit keeps its cheer instead. The pool's clips are copies of uwu /
  MLG crit clips in `raw/public/kill/` and `raw/public/mlg/kill/` ("PERFECT!", "victory!!", "Boom headshot",
  "Get noscoped" …; captions are shared per pack); the first login with the pool learns them (`db.killClipsKnown`)
  instead of muting them as new. Hits of unknown (secret) amount still count as killing blows, just never as crits.
  `/uwu kill` tests it.
- **Dodge, parry** (`dodge`, `parry`, both default on): `UNIT_COMBAT` for `player` with event `DODGE` / `PARRY` plays
  a clip of the `dodge` pool, which serves both through two shuffle bags, `dodge` and `parry` (added 2026-12-09, a
  CurseForge commenter wanted "PARRY IT!" on parries only): `TankUse` says per clip "dodge", "parry" or "both", the
  player's pick (`db.tankUse`, keyed by path, a button on each clip row of **Tanking** in the Sounds tab) or, without
  one, "parry" for file names with "parry" and "both" for the rest. Floating look `dodge` in `Bubble.lua`; with no
  clip for the event a small uwu plays
  (the hitmarker pack has no dodge clips). The pool's clips are copies of uwu / MLG clips in `raw/public/dodge/` and
  `raw/public/mlg/dodge/` plus myinstants dodge / parry lines (added 2026-12-05: "nice try", "yare yare nanora",
  "PARRY IT!", Ultrakill parry, Sonic "too slow", "not today" …); the first login with the pool learns its clips (`db.dodgeClipsKnown`) instead of muting
  them as new. At most every `dodgeCooldown` s (default 0: every dodge plays,
  decided 2026-12-05); `DODGE_GAP` (= `SMALL_GAP`, 0.2 s) keeps simultaneous dodges from stacking. Both sit in a
  **Tanking** section of the General tab (window height 814 for it). `/uwu dodge` and `/uwu parry` test it. Block and miss are left out.
- **OIIA pack, crit streaks** (added 2026-12-13, the maintainer wanted the spinning cat): the `oiia` pack's look
  (`PACK_STYLES.oiia` in `Bubble.lua`) is the OIIA OIIA spinning cat instead of text, a flipbook icon
  (`flipbook = { frames, cols, rows, fps }`, `ns.SetFlipFrame`) from `textures/oiia.tga`: 16 frames (three turns at
  the source's 30 fps, loops cleanly) cut from a green-screen YouTube video by `python tools/build_oiia.py <video>`
  (ffmpeg chromakey + Pillow). Hurt tints it red. `Streak.lua`: with OIIA chosen on its own (not in Mix), `oiiaStreak`
  (default on, its checkbox shows in the General tab only then), `crit` on and not silenced (`ns.StreakAllowed`),
  3 crits within 5 s start a streak: the cat stays at the crit spot, grows (+0.1 per crit, max 2.5) and spins faster
  (+3 fps per crit, max 60; every 2.5 s of spinning it stands still for 0.5 s facing the camera, like in the meme,
  `textures/oiia-stand.tga`, frame 70 of the same video, same crop; 7 s into the streak a disco glow, the same
  pictures added on top in a smoothly cycling rainbow color, no strobe for photosensitive players), and a clip of the pack's `streak` pool loops (`PlaySoundFile` handle, restarted on
  `SOUNDKIT_FINISHED` or when `C_Sound.IsPlaying` says it ran out, `StopSound` with a 0.3 s fade at the end). It ends 4 s after the last crit, on death, on a
  pack change or when a gate closes (checked every 0.25 s). Over the song the short crit / small clips and the dodge
  small fallback stay quiet (with every song muted the cat still goes wild and they play). While the song plays no
  other clip plays at all (decided 2026-12-13, the maintainer wants the long song uninterrupted): `PlayPath` and
  `PlayEmotePath` keep quiet and only the floating text shows; dying ends the streak first, so the death clip
  plays. A killing crit feeds the
  streak. Small cats join a long streak (added 2026-12-18, a CurseForge commenter asked): `KITTENS` in
  `Streak.lua` lists up to eight with their second, offset from the crit spot and size; they are drawn from the big
  cat's `OnUpdate`, clear of it at `MAX_SCALE`, without the disco glow, and shrink away with it. `db.streakSong` (a
  path, nil = shuffle through the ticked songs) is the song picked with the button next to `oiiaStreak` or
  `/uwu song` (`ns.CycleStreakSong`); a picked song plays even when it is unticked, and a running streak changes to
  it at once. `bubbles` off hides the cats, the song still plays. `/uwu streak` starts a test streak whatever the
  options say (not without a song to play); `/uwu streak 20` keeps it going 20 s (at most 60) with a made-up crit
  every second. The song is stopped on `PLAYER_LOGOUT` too, since a reload drops its
  handle. On the Sounds page a streak song plays through `ns.PreviewSong`: one at a time, a second click or closing
  the window stops it. Of the eight streak songs only "oiia twisted gallery" of the five kill clips only "oiia oiia" and of the three hurt clips only "oiia psp" are on by default (the death clips, both off, then fall back to it) (`OIIA_MUTED` into `DEFAULT_MUTED`, the maintainer's picks). The `streak` pool is exempt from the 2.5 s cap in `build_sounds.py` and has a **Streak** button in
  the Sounds tab only when the chosen pack has such clips. The pack's clips are learned on the first login that
  sees them (`db.oiiaClipsKnown`), not muted as new.

## Sounds

WoW can't list files, so every clip is named in a generated Lua file:

| Set | Raw clips (git-ignored) | Output | List |
|---|---|---|---|
| public | `raw/public/<pool>/` | `sounds/<pool>/*.ogg` | `Sounds.lua` |
| local | `raw/local/<pool>/` | `sounds/local/<pool>/*.ogg` (git-ignored) | `SoundsLocal.lua` (git-ignored) |

Run `python tools/build_sounds.py` after changing raw clips (needs ffmpeg), and give every new public clip a caption in
`Captions.lua`. It trims silence, makes mono 44.1 kHz, loudness-normalizes and encodes Ogg Vorbis. Without a `small` folder, small uwus are derived from the crit clips.

**Sound packs:** a set holds one list per pack (`pack = "uwu"` / `"hitmarker"` / `"mlg"`, `PACKS` in `build_sounds.py` and
`ForeverUwU.lua`); only the pack chosen in the options (`db.pack`) plays, or every pack with `db.pack = "mix"` (`MIX`, a button after the packs; `clipPacks` maps each clip to its pack so it keeps its own floating look and caption, and milestone / death clips of all packs are tried). The uwu pack keeps the folders above,
any other pack sits in `raw/<set>/<pack>/<pool>/` and `sounds/[local/]<pack>/<level>/<pool>/`. A pack without
clips is left out of the Lua file, and the options show the pack dropdown only when two packs have clips.
`PACK_STYLES` in `Bubble.lua` gives a pack its own floating look (hitmarker: `textures/hitmarker.tga` instead of
text; mlg: its own captions via `texts`).

**Public set = the shipped sounds.** The maintainer decided (2026-10-07) to ship the myinstants meme clips
(cute uwu, owo, ara ara, kyaa, itai, baka …) in the public set, knowing they are not freely licensed and could
draw a DMCA takedown; `CREDITS.md` names the source and offers removal on request. The local set (`raw/local`,
`SoundsLocal.lua`, in a `#@do-not-package@` block and `.pkgmeta` `ignore`) stays for clips that should never be
packaged. The same goes for the hitmarker pack (decided 2026-11-10): the hit marker tick and the Intervention
shot from Call of Duty: Modern Warfare 2 ship in the public set (`raw/public/hitmarker/`), credited in
`CREDITS.md`. The MLG pack (decided 2026-11-16) ships in the public set too (`raw/public/mlg/`): short voice
clips from Bill Sussman's MLG voice pack for the PlanetSide 2 Recursion tracker plus MLG clips and esport / arena
shooter announcer calls (headshot, triple kill, godlike …) from myinstants.
Only clean, short clips: the voice pack's song snippets (10-37 s) and clips with slurs, profanity or sexual lines
stay out. Hatsune Miku (decided 2026-11-16) joins the uwu pack the same way: short spoken clips from myinstants
(`miku-*`), no song excerpts. 38 more myinstants clips joined the uwu pack (decided 2026-12-03, after a
CurseForge comment asked for more voices since uwu 2 and 3 ship switched off): VTuber / anime lines (moe moe kyun,
sugoi, kawaii, baka …) and, as a deliberate exception to "no song excerpts", short rhythmic bits with music
(nya ichi ni san, Moe Shop, Leat'eq "Tokyo" …) in the crit pool; like every clip they are cut to 2.5 s. Long clips
start at their chosen piece through `VOICE_START` in `build_sounds.py`. 49 Hololive clips followed (decided
2026-12-04, a commenter asked for more): short lines only, nothing with "FAQ", swearing, lewd lines or insults. 23 Freesound clips (CC0 / CC BY) were tried and dropped as not good enough (`raw/unused/freesound/`).
Western VTubers (decided 2026-12-12, a commenter asked for them): Shylily's purr and Filian's "poggy woggy" from
myinstants, SmugAlana's "ara ara" cut from a YouTube clip; clips players send from Discord or elsewhere are not
taken, only public sources that can be credited.
12 yandere lines (decided 2026-12-25, a commenter asked for them) come from MaskedIntrovert's Free Yandere Voice Pack on
itch.io, licensed for use in games but not for resale or stand-alone use. The same commenter's OIIA x Kylie Minogue
song was left out: a commercial song is not shipped.
No sexually explicit sounds in the public set (CurseForge content rules), with one exception: the **Gachi** pack
(decided 2026-12-12, a commenter asked for it; the maintainer picked every clip and chose to ship the crude and
sexual lines too, knowing CurseForge may object). Its clips are gachimuchi memes from myinstants
(`raw/public/gachi/`), it is marked `mix = false` in `PACKS` so Mix never plays it, and its tooltip and the README
say it has crude and sexual lines.
The **OIIA** pack (decided 2026-12-13) ships myinstants OIIA OIIA clips the maintainer picked (`raw/public/oiia/`)
and, by the maintainer's choice, frames of the meme cat cut from a green-screen YouTube video instead of a drawing
of our own: like the meme clips not freely licensed, credited in `CREDITS.md` and removed on request.
The **Chiikawa** pack (decided 2026-12-15, a commenter asked for it) ships 39 myinstants clips of the anime
(`raw/public/chiikawa/`); the maintainer listened and sorted each into crit, hurt, kill or dodge. Three crit clips cut
from YouTube videos followed on a commenter's request (2026-12-18). It plays in Mix, and
its clips are learned on the first login that has them (`db.chiikawaClipsKnown`), not muted as new. With it there are
seven pack buttons in the General tab: from seven on, each is as wide as its label needs (`BuildGeneral`).

## Rules

- **English only in the repo**: code comments, commit messages, `AGENTS.md`, `CHANGELOG.md`, `README.md` and
  workflow files.
- Played and tested on WoW: Forever (Interface 16001, Blizzard UI source: Gethe/wow-ui-source, branch `forever`);
  retail (Interface 120107, branch `live`) is tested too (2026-12-31). Raise its number in the TOC with each retail patch.
- Commit messages follow Conventional Commits (`feat:`, `fix:`, `chore:` …).
- The README is also the **CurseForge project description**. CurseForge can't take it over via API; after README
  changes, remind the maintainer to paste it there by hand. Leave out the title, the logo and the gallery images
  there: the CurseForge page already shows them above the description.

## Checks

There are no unit tests. In-game behavior can only be checked in the client; say so honestly.

**luacheck:** `.luacheckrc` lists every global the addon uses; add new globals there.
Locally without a Lua install via Docker (PowerShell):
`docker run --rm -v "${PWD}:/data" -w /data ghcr.io/lunarmodules/luacheck .`

It runs in `.github/workflows/test.yml` on push and pull request; the release workflow only starts after a green
check.

## Release

Publishing is automatic via `.github/workflows/release.yml` (BigWigsMods/packager) to CurseForge (project ID in
the TOC as `X-Curse-Project-ID`) and GitHub Releases. It runs **only on tags** `v*`, never on a plain push.

1. Add the new version to `CHANGELOG.md` and commit.
2. Create an annotated tag `vX.Y.Z` and push it; that starts the upload.

Don't replace `## Version: @project-version@` by hand, the packager sets it from the tag.
New files or folders that don't belong in the addon ZIP go into `.pkgmeta` under `ignore`.
Tags and pushes only after the maintainer approves.
