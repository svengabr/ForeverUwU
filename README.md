# Forever UwU

<img src="https://raw.githubusercontent.com/svengabr/ForeverUwU/main/media/logo.png" alt="Forever UwU logo" width="128">

A silly little addon for **World of Warcraft: Forever** and **retail World of Warcraft**: every crit deserves an uwu.

When you crit, a random anime uwu plays and a little "uwu~" pops up over your character. Only you see it. When you get crit or take a big hit, you get an angry uwu, an ara ara or a startled kyaa. Dodge or parry an attack and you get teased: "tehe~", "nice try~", "PARRY IT!" or, in the MLG pack, "Sike!" and "Too slow!" (test it with `/uwu dodge` and `/uwu parry`); each of those clips can be set to play on a dodge, a parry or both. Hatsune Miku drops by too. If the crits come fast, the addon plays small, quiet uwus in between so it doesn't turn into a wall of noise.

Not in the mood for uwus? Pick the **Hitmarker** sound pack. Your crits then tick like a hit marker in an old shooter, and a big hit on you cracks like a sniper rifle. Or go full montage parody with the **MLG** pack: air horns, "Damn son!", "Oh baby a triple!", "Headshot!" and "Godlike!" on your crits and "Emotional damage!" when you get hit. For the gachimuchi crowd there is the **Gachi** pack: "Woo!", "That's power, son!", "Boy next door" and Billy's screams when you get hit. It has crude and sexual lines, so it only plays when you pick it. And then there's the **OIIA** pack: every crit gets a short "oiia" and the spinning cat. Crit three times in five seconds and the cat goes wild, growing and spinning faster with every crit while its song plays, until you stop critting (try `/uwu streak`). Keep it up and more cats join in. Eight songs to choose from: `/uwu song` switches to the next. Want it cute instead? The **Chiikawa** pack has Usagi, Hachiware, Chiikawa and Momonga: "wula!", "una!" and "yahaaa!" on your crits, an indignant "haaa?!" when you get hit and "haiyaha!" when you dodge. Can't decide? **Mix** throws all packs but Gachi together.

![Every crit deserves an uwu](https://raw.githubusercontent.com/svengabr/ForeverUwU/main/media/gallery/01-overview.jpg)

![Crit you? Ara ara~](https://raw.githubusercontent.com/svengabr/ForeverUwU/main/media/gallery/02-hurt.jpg)

## Options

Type `/uwu`, or open **Esc > Options > AddOns > Forever UwU**. You can set the volume, pick the sound pack, switch each kind of uwu and the floating text off, and drag the texts for crits, hits taken, tanking and kills to spots of their own (`/uwu move`). `/uwu sounds` lets you listen to every clip and switch off the ones you don't like. Out of the box the uwu pack plays only real uwus and owos; ara aras, nyas, anime lines, Hololive, yandere and tsundere lines, Hatsune Miku and short music bits wait there as groups you can switch on (want mommies only? Tick **Ara ara** and untick **UwU & OwO**). Getting hurt plays ara ara out of the box; kyaa, baka and the other hurt sounds wait there as a group too. Clips that a later update adds start switched off and are marked "new" there, so you don't have to go through the list again (you can turn that off on the same page).

The addon also counts your crits: the options show this session's crits and your character's total, and you can switch on the count under the floating text ("#128") or a small crit counter on screen that you drag wherever you like. Your 100th, 1,000th, 10,000th … crit gets a cheer of its own, a killing blow on your target gets a "PERFECT!" or "victory!!" ("Boom headshot" in MLG, test it with `/uwu kill`), and dying gets a sound too. All three can be switched off.

Emotes get a sound too, when you or someone near you uses them: "hawk tuah" on `/spit`, "rawr~" on `/roar`, giggles on `/laugh` and `/giggle`, "yatta!" on `/cheer` and `/congrats`, "ara ara~" on `/flirt`, "chu~" on `/kiss`, crying on `/cry` and "baka!" on `/no`. The sound comes from the side the player stands on if the addon can tell: by their nameplate when friendly nameplates are on, else for group members by where they stand next to you. Test it with `/uwu roar`, `/uwu roar left` and `/uwu roar right`. Other players' emotes only work out in the world: in dungeons, raids, boss fights and PvP matches the game hides them from addons. Don't like one of them? `/uwu emotes` opens the **Emotes** tab: switch off all emote sounds, single emotes like `/cheer` or `/spit`, or single clips of an emote, and listen to each clip there.

![Options](https://raw.githubusercontent.com/svengabr/ForeverUwU/main/media/gallery/03-options.jpg)

## Good to know

Neither WoW: Forever nor retail lets addons read the combat log, so the addon has to guess crits from the hit events it does get:

- Crits on mobs other than your target only count with enemy nameplates on (default key V).
- Crits from damage over time and from your pet stay silent, unless they land right after one of your spells.
- Retail doesn't tell addons when you swing your weapon. Alone, every crit on your target counts while auto attack is on; in a group, auto attack crits only count right after one of your spells.
- A killing blow counts when your target dies right after your hit, so now and then a groupmate's kill counts too.
- Now and then another player's crit slips through. If that bothers you in groups, tick **Off in a party** or **Off in a raid** under `/uwu`.

## Credits

Where the clips come from is listed in [CREDITS.md](https://github.com/svengabr/ForeverUwU/blob/main/CREDITS.md). The floating text uses Mochiy Pop One (SIL Open Font License).

## About me

I'm Sven. I've been a software developer for over 20 years, and I write and maintain my World of Warcraft addons in my free time. They are free and open source, and they will stay that way.

Found a bug or have an idea? Open an [issue](https://github.com/svengabr/ForeverUwU/issues) or send me a DM on [CurseForge](https://www.curseforge.com/members/conoar).

## Support

The addon is free and always will be. If it made your game a bit cuter, you can [buy me a coffee](https://buymeacoffee.com/conoar) or send something via [PayPal](https://paypal.me/svengabr).
