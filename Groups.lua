-- Clip groups of the uwu pack's crit (and small) clips. Only the real uwus and
-- owos play by default; the other groups are switched on in the Sounds tab
-- (db.groupOff, keyed by group id). A clip belongs to the first group whose
-- rule matches its file name; whatever matches none counts as an anime line.
-- The hurt pool, the other packs and local clips have no groups.

local _, ns = ...;

-- Order of the Sounds tab. on: switched on by default.
ns.CLIP_GROUPS = {
	{ id = "uwu", label = "UwU & OwO", on = true,
		tip = "The real thing: every clip that says uwu, owo or hewwo." },
	{ id = "nya", label = "Nya & rawr",
		tip = "Cat girl nyas, nyans and rawrs." },
	{ id = "anime", label = "Anime lines",
		tip = "Kawaii, sugoi, senpai, onii-chan, moe moe kyun, giggles and other short anime lines." },
	{ id = "hololive", label = "Hololive",
		tip = "Short lines of Hololive VTubers: Pekora's konpeko, Gura's shaaark, Ayame's yo dayo …" },
	{ id = "miku", label = "Hatsune Miku",
		tip = "Short spoken Miku clips." },
	{ id = "music", label = "Music bits",
		tip = "Short rhythmic bits with music: nya ichi ni san, Moe Shop, Leat'eq's \"Tokyo\", Kasane Teto …" },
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
	"aqua", "ayame", "biboo", "fauna", "fubuki", "gura", "haato", "kanata", "kiara", "korone", "koyori",
	"kronii", "lamy", "marine", "matsuri", "mumei", "okayu", "pekora", "polka", "raora", "suisei", "zeta",
};

local function GroupOf(name)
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
	if name:find("nya") or name:find("rawr") or name:find("roar") or name:find("kitten") then
		return "nya";
	end
	return "anime";
end

-- The group of a clip in a sound list, or nil for clips without groups.
function ns.ClipGroup(list, kind, path)
	if (list.pack or "uwu") ~= "uwu" or list.set == "local" or (kind ~= "crit" and kind ~= "small") then
		return nil;
	end
	return GroupOf(path:match("([^\\]+)%.ogg$") or path);
end
