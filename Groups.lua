-- Clip groups of the uwu pack's public clips. Crit (and small) clips: only the
-- real uwus and owos play by default; the other groups are switched on in the
-- Sounds tab (db.groupOff, keyed by group id). A clip belongs to the first
-- group whose rule matches its file name; whatever matches none counts as an
-- anime line. The ara ara and the tsundere (baka, hmph) hurt clips are rendered
-- as crit clips too, each in a group of their own (off). Hurt clips are either ara ara (on) or other hurt
-- sounds (off).
-- The dodge pool, the other packs and local clips have no groups.

local _, ns = ...;

-- Order of the Sounds tab. on: switched on by default.
ns.CLIP_GROUPS = {
	{ id = "uwu", label = "UwU & OwO", on = true,
		tip = "The real thing: every clip that says uwu, owo or hewwo." },
	{ id = "critAra", label = "Ara ara",
		tip = "The ara ara clips from Ouch, on your crits. Untick the other groups to hear nothing but ara ara." },
	{ id = "nya", label = "Nya & rawr",
		tip = "Cat girl nyas, nyans, rawrs and purrs." },
	{ id = "anime", label = "Anime lines",
		tip = "Kawaii, sugoi, senpai, onii-chan, moe moe kyun, giggles and other short anime lines." },
	{ id = "hololive", label = "Hololive",
		tip = "Short lines of Hololive VTubers: Pekora's konpeko, Gura's shaaark, Ayame's yo dayo …" },
	{ id = "yandere", label = "Yandere",
		tip = "Sweet, possessive lines: \"you're mine\", \"look only at me\", \"I'll find you\", a giggle and a laugh." },
	{ id = "tsundere", label = "Tsundere",
		tip = "Your crits earn you nothing but scorn: every \"baka!\" and \"hmph!\" from Ouch." },
	{ id = "miku", label = "Hatsune Miku",
		tip = "Short spoken Miku clips." },
	{ id = "music", label = "Music bits",
		tip = "Short rhythmic bits with music: nya ichi ni san, Moe Shop, Leat'eq's \"Tokyo\", Kasane Teto …" },
	-- Groups of the hurt pool.
	{ id = "ara", label = "Ara ara", on = true,
		tip = "Every clip that says ara ara (or just ara)." },
	{ id = "hurtOther", label = "Other hurt sounds",
		tip = "Kyaa, itai, baka, screams, gasps and other angry or scared lines." },
};

local MUSIC = {
	["arigato-tokyo"] = true,
	["moe-shop-look-so-good"] = true,
	["nyan-beat"] = true,
	["nya-ichi-ni-san"] = true,
	["nya-cat-girl"] = true,
	["nya-nya-nya-nya"] = true,
	["nya-arigato"] = true,
	["yay-teto"] = true,
	["melody-hsaroaBqvkU_07"] = true,
};

local HOLOLIVE = {
	"aqua", "ayame", "biboo", "fauna", "fubuki", "fuwamoco", "gura", "haato", "kanata", "kiara", "korone", "koyori",
	"kronii", "lamy", "marine", "matsuri", "mumei", "okayu", "pekora", "polka", "raora", "suisei", "zeta",
};

-- "ara" as a word of the file name: ara-ara, akeno-ara-ara, biboo-ara, not kiara.
-- tools/build_sounds.py picks the hurt clips for the crit pool by the same rule.
local function SaysAra(name)
	return ("-" .. name .. "-"):find("%-ara%-") ~= nil;
end

-- The scornful hurt clips: "baka" or "hmpf" as a word of the file name, and one
-- hmph whose name doesn't say so. The same rule as TSUNDERE in build_sounds.py.
local function IsTsundere(name)
	local words = "-" .. name .. "-";
	return words:find("%-baka%-") ~= nil or words:find("%-hmpf%-") ~= nil
		or name:find("^angry%-anime%-girl%-") ~= nil;
end

local function GroupOf(name)
	if SaysAra(name) then
		return "critAra";
	end
	if IsTsundere(name) then
		return "tsundere";
	end
	if name:find("^yandere%-") then
		return "yandere";
	end
	if name:find("uwu") or name:find("owo") or name:find("hewwo") then
		return "uwu";
	end
	if MUSIC[name] then
		return "music";
	end
	if name:find("^miku%-") then
		return "miku";
	end
	local prefix = name:match("^(%a+)%-");
	for _, talent in ipairs(HOLOLIVE) do
		if prefix == talent then
			return "hololive";
		end
	end
	if name:find("nya") or name:find("rawr") or name:find("purr") or name:find("roar") or name:find("kitten") then
		return "nya";
	end
	return "anime";
end

local function HurtGroupOf(name)
	return SaysAra(name) and "ara" or "hurtOther";
end

-- The group of a clip in a sound list, or nil for clips without groups.
function ns.ClipGroup(list, kind, path)
	if (list.pack or "uwu") ~= "uwu" or list.set == "local" then
		return nil;
	end
	local name = path:match("([^\\]+)%.ogg$") or path;
	if kind == "hurt" then
		return HurtGroupOf(name);
	elseif kind == "crit" or kind == "small" then
		return GroupOf(name);
	end
	return nil;
end
