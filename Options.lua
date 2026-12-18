-- The options window ("/uwu"): a movable window of its own with three tabs,
-- "General" (switches, volume, cooldowns, floating text), "Sounds" (every
-- clip of the chosen pack with a checkbox to switch it off and a button to
-- hear it) and "Emotes" (the same per emote, plus a switch per emote). The game's own Options > AddOns page only holds a button that
-- opens it. Everything else comes from ForeverUwU.lua through ns.

local _, ns = ...;

-- Wide enough for the mascot to the right of the General tab's controls.
local WIDTH, HEIGHT = 680, 814;
local ROW = 24;
local GOLD = { 1, 0.82, 0 };

local window;

-- widgets ------------------------------------------------------------------

local function Text(parent, template, text)
	local label = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlightSmall");
	label:SetJustifyH("LEFT");
	if text then
		label:SetText(text);
	end
	return label;
end

local function Tooltip(frame, title, text)
	if not text then
		return;
	end
	frame:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
		GameTooltip:SetText(title, 1, 1, 1);
		GameTooltip:AddLine(text, nil, nil, nil, true);
		GameTooltip:Show();
	end);
	frame:HookScript("OnLeave", GameTooltip_Hide);
end

local function Button(parent, text, width, onClick)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate");
	button:SetSize(width, 22);
	button:SetText(text);
	button:SetScript("OnClick", onClick);
	return button;
end

-- A gold heading with a thin rule under it.
local function Heading(parent, text, y)
	local label = Text(parent, "GameFontNormal", text);
	label:SetPoint("TOPLEFT", 4, y);
	local rule = parent:CreateTexture(nil, "ARTWORK");
	rule:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.25);
	rule:SetHeight(1);
	rule:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -3);
	if parent.ruleEnd then
		-- Stops short of the mascot.
		rule:SetPoint("RIGHT", parent, "LEFT", parent.ruleEnd, 0);
	else
		rule:SetPoint("RIGHT", parent, "RIGHT", -4, 0);
	end
	return y - 26;
end

-- A checkbox bound to db[key]; onChange runs after the value changed.
local function Check(parent, key, label, tip, y, onChange)
	local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate");
	check:SetSize(24, 24);
	check:SetPoint("TOPLEFT", 8, y);
	check.Label = Text(parent, "GameFontHighlight", label);
	check.Label:SetPoint("LEFT", check, "RIGHT", 2, 0);
	-- The label is part of the checkbox: clicking and hovering it count too.
	check:SetHitRectInsets(0, -(check.Label:GetStringWidth() + 4), 0, 0);
	check:SetScript("OnClick", function(self)
		ns.db[key] = self:GetChecked() and true or false;
		if onChange then
			onChange();
		end
		if parent.preview then
			parent.preview:Refresh();
		end
	end);
	Tooltip(check, label, tip);
	-- Hovering pops the option's part in the General tab's preview.
	check:HookScript("OnEnter", function()
		if parent.preview then
			parent.preview:Highlight(key);
		end
	end);
	check:HookScript("OnLeave", function()
		if parent.preview then
			parent.preview:Highlight(nil);
		end
	end);
	function check:Refresh()
		self:SetChecked(ns.db[key]);
	end
	return check, y - ROW - 2;
end

-- A slider bound to db[key], in the game's own slider art, value on the right.
local function Slider(parent, key, label, tip, low, high, step, format, y)
	local caption = Text(parent, "GameFontHighlight", label);
	caption:SetPoint("TOPLEFT", 14, y - 4);
	local slider = CreateFrame("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil);
	slider:SetSize(200, 17);
	slider:SetPoint("TOPLEFT", 230, y - 2);
	slider:SetOrientation("HORIZONTAL");
	slider:SetMinMaxValues(low, high);
	slider:SetValueStep(step);
	slider:SetObeyStepOnDrag(true);
	slider:EnableMouse(true);
	if slider.SetBackdrop then
		slider:SetBackdrop({
			bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
			edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
			tile = true, tileSize = 8, edgeSize = 8,
			insets = { left = 3, right = 3, top = 6, bottom = 6 },
		});
	end
	slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal");
	local value = Text(parent, "GameFontHighlightSmall");
	value:SetPoint("LEFT", slider, "RIGHT", 10, 0);
	local function Snap(v)
		return math.max(low, math.min(high, math.floor(v / step + 0.5) * step));
	end
	slider:SetScript("OnValueChanged", function(self, v)
		v = Snap(v);
		value:SetText(format:format(v));
		if not self.setting then
			ns.db[key] = v;
		end
	end);
	Tooltip(slider, label, tip);
	function slider:Refresh()
		self.setting = true;
		self:SetValue(ns.db[key]);
		value:SetText(format:format(ns.db[key]));
		self.setting = nil;
	end
	return slider, y - ROW - 6;
end

-- General ------------------------------------------------------------------

-- The mascot in the free space right of the controls (media/girl.svg,
-- rendered by tools/build_girl.py). Standing still: a bobbing translation
-- stutters, it snaps to whole pixels.
local function Mascot(panel)
	local girl = panel:CreateTexture(nil, "ARTWORK");
	girl:SetSize(160, 320);
	girl:SetPoint("BOTTOMRIGHT", -2, -6);
	girl:SetTexture("Interface\\AddOns\\ForeverUwU\\textures\\girl");
end

local PACK_TIPS = {
	uwu = "Anime uwus, owos and ara aras.",
	hitmarker = "The hit marker tick of old shooters, and a sniper shot when you get hit hard.",
	mlg = "Montage parody classics: air horns, \"Damn son!\", \"Oh baby a triple!\", and \"Emotional damage!\" when you get hit hard.",
	gachi = "Gachimuchi wrestling memes: \"Woo!\", \"That's power, son!\", \"Boy next door\" and screams when you get hit hard. Contains crude and sexual lines. Not part of the mix.",
	oiia = "The OIIA OIIA spinning cat: a short \"oiia\" and the cat spinning on every crit. Crit a lot and the cat goes wild while its song plays (OIIA streak music).",
	chiikawa = "Chiikawa, Hachiware, Usagi and Momonga: \"wula!\", \"una!\" and \"yahaaa!\" on your crits, an indignant \"haaa?!\" when you get hit hard, and \"haiyaha!\" when you dodge.",
	mix = "All packs at once: every sound picks from the clips of every pack, each with its own floating text. Gachi only plays when picked on its own.",
};

StaticPopupDialogs.FOREVERUWU_RESET_CRITS = {
	text = "Reset this character's crit count to 0?",
	button1 = YES,
	button2 = NO,
	OnAccept = function()
		ns.ResetCrits();
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
};

local function BuildGeneral(panel)
	Mascot(panel);
	panel.ruleEnd = 484;
	-- The live preview in the free space above the mascot.
	panel.preview = ns.CreatePreview(panel);
	panel.preview:SetPoint("TOPRIGHT", -2, -4);
	panel:HookScript("OnHide", function()
		panel.preview:Highlight(nil);
	end);
	local controls = { panel.preview };
	local function Add(control, y)
		controls[#controls + 1] = control;
		return y;
	end
	local y = -4;
	y = Heading(panel, "Forever UwU", y);
	y = Add(Check(panel, "enabled", "Enable Forever UwU", "Switches all sounds on or off.", y, ns.UpdateEvents));
	-- Party and raid share one row.
	local inParty, nextY = Check(panel, "offInParty", "Off in a party",
		"No uwus while you are in a party. In a group, other players' crits sometimes play an uwu.", y);
	local inRaid = Check(panel, "offInRaid", "Off in a raid", "No uwus while you are in a raid.", y);
	inRaid:ClearAllPoints();
	inRaid:SetPoint("TOPLEFT", 230, y);
	Add(inParty);
	y = Add(inRaid, nextY);
	y = Add(Slider(panel, "volume", "Volume",
		"Volume of the uwus, on top of the game's master volume. The clips are already leveled so none is much louder than the others.",
		ns.VOLUME_STEP, 100, ns.VOLUME_STEP, "%d %%", y));

	-- Only worth a choice when a second pack is installed.
	local installed = {};
	for _, pack in ipairs(ns.PACKS) do
		if ns.HasSounds(pack.id) then
			installed[#installed + 1] = pack;
		end
	end
	if #installed > 1 then
		installed[#installed + 1] = { id = ns.MIX, label = "Mix" };
		local caption = Text(panel, "GameFontHighlight", "Sound pack");
		caption:SetPoint("TOPLEFT", 14, y - 4);
		local buttons = {};
		local group = { Refresh = function()
			for _, button in ipairs(buttons) do
				local on = button.pack == ns.db.pack;
				button:SetEnabled(not on);
				button:GetFontString():SetTextColor(1, on and 1 or GOLD[2], on and 1 or GOLD[3]);
			end
		end };
		-- Narrow enough that all of them fit left of the preview (x 484); four
		-- start further left than the other rows' second column.
		local left = #installed > 5 and 96 or #installed > 3 and 120 or 230;
		-- Five buttons need narrower ones to stay left of the preview, six
		-- narrower still, with a smaller font.
		local width = #installed > 5 and 60 or #installed > 4 and 66 or 80;
		for i, pack in ipairs(installed) do
			local button = Button(panel, pack.label, width, function()
				ns.SetPack(pack.id);
				panel.Refresh();
				panel.preview:Refresh();
			end);
			button.pack = pack.id;
			if width < 66 then
				-- All three, or the button switches back on enable / disable.
				button:SetNormalFontObject("GameFontNormalSmall");
				button:SetHighlightFontObject("GameFontHighlightSmall");
				button:SetDisabledFontObject("GameFontDisableSmall");
			end
			button:SetPoint("TOPLEFT", left + (i - 1) * (width + 4), y - 1);
			Tooltip(button, pack.label, PACK_TIPS[pack.id]);
			buttons[i] = button;
		end
		-- Seven don't fit at one width: each gets its label's, and they share
		-- what is left up to the preview.
		if #buttons > 6 then
			local labels = 0;
			for _, button in ipairs(buttons) do
				labels = labels + button:GetTextWidth();
			end
			local pad = math.floor((484 - left - (#buttons - 1) * 4 - labels) / #buttons);
			for i, button in ipairs(buttons) do
				button:SetWidth(button:GetTextWidth() + pad);
				if i > 1 then
					button:ClearAllPoints();
					button:SetPoint("LEFT", buttons[i - 1], "RIGHT", 4, 0);
				end
			end
		end
		controls[#controls + 1] = group;
		y = y - ROW - 6;
	end
	local test = Button(panel, "Play uwu", 96, function()
		ns.Play("crit");
	end);
	test:SetPoint("TOPLEFT", 230, y - 1);
	Tooltip(test, "Play uwu", "Plays one uwu at the volume above, with the floating text.");
	local hurtTest = Button(panel, "Play ouch", 96, function()
		ns.Play("hurt");
	end);
	hurtTest:SetPoint("LEFT", test, "RIGHT", 4, 0);
	Tooltip(hurtTest, "Play ouch", "Plays one angry uwu, with the floating text.");
	y = y - ROW - 14;

	y = Heading(panel, "When you crit", y);
	-- Each of these rows holds a second switch at x 230.
	local function Pair(left, right, below, y0)
		right:ClearAllPoints();
		right:SetPoint("TOPLEFT", 230, y0);
		Add(left);
		return Add(right, below);
	end
	local crit, afterCrit = Check(panel, "crit", "UwU on my crits", "Plays a random uwu when you land a critical hit.", y);
	-- Only there while the OIIA pack is chosen, in a row's free right side.
	local oiiaStreak = Check(panel, "oiiaStreak", "OIIA streak music",
		"With the OIIA pack, 3 crits in 5 seconds make the cat go wild and play its song until you stop critting. Try /uwu streak.", y,
		function()
			if not ns.db.oiiaStreak then
				ns.EndStreak();
			end
		end);
	-- The song picker right of it, up to the preview (x 484): a click steps
	-- through shuffle and every song, and plays the new one.
	local song = Button(panel, "", 100, function(_, mouse)
		ns.CycleStreakSong(mouse == "RightButton" and -1 or 1);
		ns.RefreshStreakSong();
		-- A running streak plays the new song already.
		ns.PreviewSong(not ns.StreakRunning() and ns.StreakSong() or nil);
	end);
	song:RegisterForClicks("LeftButtonUp", "RightButtonUp");
	song:SetNormalFontObject("GameFontNormalSmall");
	song:SetHighlightFontObject("GameFontHighlightSmall");
	song:SetPoint("TOPRIGHT", panel, "TOPLEFT", 484, y - 1);
	Tooltip(song, "Streak song",
		"The song of a crit streak. Click for the next one, right-click for the one before. Shuffle plays the songs ticked under Sounds > Streak. Also: /uwu song, even mid-streak.");
	function ns.RefreshStreakSong()
		song:SetText(ns.StreakSongLabel());
	end
	local refreshStreak = oiiaStreak.Refresh;
	function oiiaStreak:Refresh()
		refreshStreak(self);
		local shown = ns.db.pack == "oiia";
		self:SetShown(shown);
		self.Label:SetShown(shown);
		song:SetShown(shown);
		ns.RefreshStreakSong();
	end
	y = Pair(crit, oiiaStreak, afterCrit, y);
	local critHeal, afterHeal = Check(panel, "critHeal", "Also on my crit heals",
		"Plays an uwu when one of your heals crits on you or your target. Needs \"UwU on my crits\".", y);
	y = Pair(critHeal, Check(panel, "milestones", "Milestone cheers",
		"Your 100th, 500th, 1,000th … crit gets a cheer and a big popup. Try /uwu milestone.", y),
		afterHeal, y);
	local small, afterSmall = Check(panel, "small", "Small uwus in between",
		"When crits come faster than the cooldown below, plays short quiet uwus instead of nothing.", y);
	y = Pair(small, Check(panel, "killingBlow", "Sound on killing blows",
		"Plays a triumphant clip (\"PERFECT!\", \"victory!!\", \"Boom headshot\" in MLG) when your hit kills your target. Pick the clips under Sounds > Kills. Without the combat log the addon guesses: a groupmate's kill right after your hit counts too. Try /uwu kill.", y),
		afterSmall, y);
	y = Add(Slider(panel, "critCooldown", "Seconds between full uwus",
		"A full uwu plays at most this often; crits in between get a small uwu.", 0, 30, 0.5, "%.1f s", y));
	-- The crit count, kept up to date while the window is open.
	local countCaption = Text(panel, "GameFontHighlight", "Crit count");
	countCaption:SetPoint("TOPLEFT", 14, y - 4);
	local countValue = Text(panel, "GameFontHighlight");
	countValue:SetPoint("TOPLEFT", 230, y - 4);
	local countLine = { Refresh = function()
		local session, total, _, best = ns.CritCounts();
		local text = ("%s this session, %s total"):format(ns.FormatCount(session), ns.FormatCount(total));
		if best then
			text = text .. (", best %s"):format(ns.FormatCount(best));
		end
		countValue:SetText(text);
	end };
	controls[#controls + 1] = countLine;
	ns.RefreshCritCount = function()
		if panel:IsVisible() then
			countLine.Refresh();
			panel.preview:Refresh();
		end
	end;
	y = y - ROW;
	local counter, afterCounter = Check(panel, "counter", "Crit counter on screen",
		"Shows a small box with your crit count. Drag it wherever you like.", y, ns.UpdateCounter);
	Add(counter);
	local reset = Button(panel, "Reset count", 110, function()
		StaticPopup_Show("FOREVERUWU_RESET_CRITS");
	end);
	reset:SetPoint("TOPLEFT", 230, y - 1);
	Tooltip(reset, "Reset count", "Sets this character's crit count back to 0. Only crits the addon takes as yours count, so DoT ticks and pet hits are missing.");
	y = afterCounter - 8;

	y = Heading(panel, "When you get hit hard", y);
	y = Add(Check(panel, "hurt", "Angry uwu when I get hit hard",
		"Plays an angry uwu or an ara ara when you take a critical hit or a big hit.", y));
	y = Add(Check(panel, "death", "Sound when I die",
		"Plays a sad or dramatic clip when your character dies: \"Wasted\", \"Mission failed\" (MLG), \"that hurt, senpai!\" … Try /uwu death.", y));
	y = Add(Slider(panel, "hurtPercent", "Big hit threshold",
		"A single hit that takes at least this share of your maximum health counts as big. In combat the game hides hit amounts, so there only crits count.",
		5, 100, 5, "%d %%", y));
	y = Add(Slider(panel, "hurtCooldown", "Seconds between angry uwus",
		"An angry uwu plays at most this often.", 0, 10, 0.5, "%.1f s", y));
	y = y - 8;

	y = Heading(panel, "Tanking", y);
	local dodge, afterDodge = Check(panel, "dodge", "Sound when I dodge",
		"Plays a teasing clip (\"tehe~\", \"nice try~\", \"too slow\" in MLG) when you dodge an attack. Pick the clips under Sounds > Tanking. Try /uwu dodge.", y);
	local parry = Check(panel, "parry", "Sound when I parry",
		"Plays a clip of the same pool (\"PARRY IT!\", \"PARRY\" in MLG) when you parry an attack. Try /uwu parry.", y);
	parry:ClearAllPoints();
	parry:SetPoint("TOPLEFT", 230, y);
	Add(dodge);
	y = Add(parry, afterDodge);
	y = Add(Slider(panel, "dodgeCooldown", "Seconds between tank sounds",
		"A dodge or parry sound plays at most this often. At 0 every dodge and parry gets one.", 0, 10, 0.5, "%.1f s", y));
	y = y - 8;

	y = Heading(panel, "Floating text", y);
	local bubbles, afterBubbles = Check(panel, "bubbles", "Floating uwu text",
		"Shows a floating uwu over your character with every sound. Only you see it.", y);
	local bubbleCount = Check(panel, "bubbleCount", "Crit count in the text",
		"Shows your crit count, like #128, under the floating text of a crit.", y);
	bubbleCount:ClearAllPoints();
	bubbleCount:SetPoint("TOPLEFT", 230, y);
	Add(bubbles);
	y = Add(bubbleCount, afterBubbles);
	local move = Button(panel, "Move texts", 110, ns.StartPlacing);
	move:SetPoint("TOPLEFT", 14, y - 1);
	Tooltip(move, "Move texts", "Shows the texts for crits, hits taken, tanking and kills on screen to drag where you want them. Also /uwu move.");
	local resetSpots = Button(panel, "Reset positions", 130, function()
		ns.ResetBubblePositions();
		ns.RefreshPlacing();
	end);
	resetSpots:SetPoint("TOPLEFT", 230, y - 1);
	Tooltip(resetSpots, "Reset positions", "Puts all four texts back to their first spot.");

	function panel.Refresh()
		for _, control in ipairs(controls) do
			control:Refresh();
		end
	end
end

-- Sounds -------------------------------------------------------------------

local POOLS = {
	{ kind = "crit", label = "UwU", tip = "The full uwu on a crit." },
	{ kind = "small", label = "Small", tip = "The short quiet uwu when crits come faster than the cooldown." },
	{ kind = "hurt", label = "Ouch", tip = "The angry uwu or ara ara when you get hit hard." },
	{ kind = "dodge", label = "Tanking", tip = "The teasing clip when you dodge or parry an attack (Tanking in the General tab). The button on the right of each clip picks whether it plays on a dodge, a parry or both." },
	{ kind = "kill", label = "Kills", tip = "The clip when your hit kills your target (Sound on killing blows in the General tab)." },
	-- Only packs with streak songs (OIIA) have these; the button shows then.
	{ kind = "streak", label = "Streak", tip = "The song that loops while you keep critting (OIIA streak music in the General tab).", optional = true },
};

-- "sounds\%d\crit\cute-uwu-73482.ogg" -> "cute uwu";
-- "sounds\%d\crit\kawaiii-vvDVZA_Ui24_06.ogg" -> "kawaiii" (YouTube id and cut number);
-- "sounds\%d\crit\onii-chan-2.ogg" -> "onii chan", 2 (the file's own number)
local function ClipName(path)
	local name = path:match("([^\\]+)%.ogg$") or path;
	local plain = true;
	local stripped;
	name, stripped = name:gsub("%-" .. ("[%w_%-]"):rep(11) .. "_%d+$", "");
	plain = plain and stripped == 0;
	name, stripped = name:gsub("%-%d%d%d+$", "");
	plain = plain and stripped == 0;
	local number = tonumber(name:match("%-(%d%d?)$"));
	name = name:gsub("%-%d%d?$", "");
	-- A plain "wow.ogg" next to "wow-2.ogg" is the first one.
	if not number and plain then
		number = 1;
	end
	return (name:gsub("%-", " ")), number;
end

-- Labels the clips and sorts them by label. Clips that share a name get a
-- number so each row can be told apart: a file's own number is kept
-- ("uwu-2" stays "uwu 2"), the others take the free numbers in file order.
local function NameClips(clips)
	local groups, order = {}, {};
	for _, clip in ipairs(clips) do
		local name, number = ClipName(clip.path);
		clip.name, clip.number = name, number;
		if not groups[name] then
			groups[name] = {};
			order[#order + 1] = name;
		end
		tinsert(groups[name], clip);
	end
	for _, name in ipairs(order) do
		local group = groups[name];
		if #group == 1 then
			group[1].label = name;
			group[1].number = 0;
		else
			local taken = {};
			for _, clip in ipairs(group) do
				if clip.number and not taken[clip.number] then
					taken[clip.number] = true;
				else
					clip.number = nil;
				end
			end
			local free = 1;
			for _, clip in ipairs(group) do
				if not clip.number then
					while taken[free] do
						free = free + 1;
					end
					clip.number = free;
					taken[free] = true;
				end
				clip.label = name .. " " .. clip.number;
			end
		end
	end
	table.sort(clips, function(a, b)
		if a.name ~= b.name then
			return a.name < b.name;
		end
		return a.number < b.number;
	end);
	return clips;
end

-- The Tanking clips' "plays on" button: the order a click goes through.
local TANK_NEXT = { both = "dodge", dodge = "parry", parry = "both" };
local TANK_LABELS = { both = "Both", dodge = "Dodge", parry = "Parry" };

local function BuildSounds(panel)
	local kind = "crit";
	local rows, clips = {}, {};

	local tabs = {};
	for i, pool in ipairs(POOLS) do
		local button = Button(panel, pool.label, 96, function()
			kind = pool.kind;
			panel:Refresh();
		end);
		button:SetPoint("TOPLEFT", 4 + (i - 1) * 100, -2);
		button.kind = pool.kind;
		Tooltip(button, pool.label, pool.tip);
		tabs[i] = button;
	end

	local count = Text(panel, "GameFontNormal");
	count:SetPoint("TOPLEFT", 8, -34);

	-- All on / All off also cover the groups in view, or "All on" would leave
	-- the clips of a switched-off group quiet.
	local function SetAll(muted)
		local groups = {};
		for _, clip in ipairs(clips) do
			ns.SetMuted(kind, clip.path, muted);
			if clip.group then
				groups[clip.group] = true;
			end
		end
		for group in pairs(groups) do
			ns.SetGroupOff(group, muted);
		end
		panel:Refresh();
	end
	local allOff = Button(panel, "All off", 80, function()
		SetAll(true);
	end);
	allOff:SetPoint("TOPRIGHT", -4, -30);
	local allOn = Button(panel, "All on", 80, function()
		SetAll(false);
	end);
	allOn:SetPoint("RIGHT", allOff, "LEFT", -4, 0);

	local muteNew = Check(panel, "muteNewClips", "New sounds start off",
		"Clips that an addon update adds start switched off, so you don't have to go through the list again. They are marked new here until you log out.",
		-50);

	local hint = Text(panel, "GameFontDisableSmall",
		"Untick a clip to keep it from playing. Click the arrow to hear it.");
	hint:SetPoint("TOPRIGHT", -8, -56);

	local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate");
	scroll:SetPoint("TOPLEFT", 0, -74);
	scroll:SetPoint("BOTTOMRIGHT", -26, 0);
	local content = CreateFrame("Frame", nil, scroll);
	content:SetSize(WIDTH - 60, 1);
	scroll:SetScrollChild(content);

	local function Row(i)
		local row = CreateFrame("Frame", nil, content);
		row:SetHeight(ROW);
		row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW);
		row:SetPoint("RIGHT", content, "RIGHT");
		if i % 2 == 0 then
			local stripe = row:CreateTexture(nil, "BACKGROUND");
			stripe:SetAllPoints();
			stripe:SetColorTexture(1, 1, 1, 0.04);
		end
		row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate");
		row.check:SetSize(24, 24);
		row.check:SetPoint("LEFT", 4, 0);
		-- A row is a clip (row.path) or a group heading (row.group).
		row.check:SetScript("OnClick", function(self)
			if row.group then
				ns.SetGroupOff(row.group.id, not self:GetChecked());
			else
				ns.SetMuted(kind, row.path, not self:GetChecked());
			end
			panel:Refresh();
		end);
		row.check:SetScript("OnEnter", function(self)
			if row.group then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
				GameTooltip:SetText(row.group.label, 1, 1, 1);
				GameTooltip:AddLine(row.group.tip, nil, nil, nil, true);
				GameTooltip:AddLine("Untick it to keep the whole group quiet; the clips below keep their own ticks.", 0.6, 0.6, 0.6, true);
				GameTooltip:Show();
			end
		end);
		row.check:SetScript("OnLeave", GameTooltip_Hide);
		row.count = Text(row, "GameFontHighlightSmall");
		row.count:SetPoint("RIGHT", row, "RIGHT", -8, 0);
		row.play = CreateFrame("Button", nil, row);
		row.play:SetSize(20, 20);
		row.play:SetPoint("LEFT", row.check, "RIGHT", 4, 0);
		-- The spellbook's page arrow: a play symbol every client has.
		row.play:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up");
		row.play:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down");
		row.play:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD");
		row.play:SetScript("OnClick", function()
			-- Songs are long: one at a time, and a second click stops it.
			if kind == "streak" then
				ns.PreviewSong(row.path);
			else
				ns.PlayPath(kind, row.path);
			end
		end);
		-- Tanking only: whether the clip plays on a dodge, a parry or both.
		row.use = Button(row, "", 64, function()
			ns.SetTankUse(row.path, TANK_NEXT[ns.TankUse(row.path)]);
			panel:Refresh();
		end);
		row.use:SetHeight(18);
		row.use:SetPoint("RIGHT", row, "RIGHT", -6, 0);
		Tooltip(row.use, "Plays on",
			"Click to switch between both, dodge only and parry only. Clips named after a parry start as parry only.");
		row.label = Text(row, "GameFontHighlight");
		row.label:SetPoint("LEFT", row.play, "RIGHT", 6, 0);
		row.label:SetPoint("RIGHT", row, "RIGHT", -6, 0);
		row.label:SetWordWrap(false);
		rows[i] = row;
		return row;
	end

	function panel.Refresh()
		for i, button in ipairs(tabs) do
			if POOLS[i].optional then
				local shown = #ns.Clips(button.kind) > 0;
				button:SetShown(shown);
				if not shown and kind == button.kind then
					kind = "crit";
				end
			end
		end
		for _, button in ipairs(tabs) do
			local on = button.kind == kind;
			button:SetEnabled(not on);
			button:GetFontString():SetTextColor(1, on and 1 or GOLD[2], on and 1 or GOLD[3]);
		end
		muteNew:Refresh();
		clips = ns.Clips(kind);
		-- Clips with a group (Groups.lua) go under a heading per group, in the
		-- groups' order; the others come first, as a plain list.
		local plain, byGroup = {}, {};
		for _, clip in ipairs(clips) do
			if clip.group then
				byGroup[clip.group] = byGroup[clip.group] or {};
				tinsert(byGroup[clip.group], clip);
			else
				plain[#plain + 1] = clip;
			end
		end
		local entries = {};
		for _, clip in ipairs(NameClips(plain)) do
			entries[#entries + 1] = { clip = clip };
		end
		for _, group in ipairs(ns.CLIP_GROUPS or {}) do
			local list = byGroup[group.id];
			if list then
				local heading = { group = group, total = #list, on = 0 };
				entries[#entries + 1] = heading;
				for _, clip in ipairs(NameClips(list)) do
					entries[#entries + 1] = { clip = clip, heading = heading };
					if not ns.db.muted[clip.path] then
						heading.on = heading.on + 1;
					end
				end
			end
		end

		local on = 0;
		for i, entry in ipairs(entries) do
			local row = rows[i] or Row(i);
			row:Show();
			if entry.group then
				local off = ns.db.groupOff[entry.group.id];
				row.group, row.path = entry.group, nil;
				row.check:SetPoint("LEFT", 4, 0);
				row.check:SetChecked(not off);
				row.play:Hide();
				row.use:Hide();
				row.label:SetPoint("LEFT", row.check, "RIGHT", 4, 0);
				row.label:SetFontObject("GameFontNormal");
				row.label:SetText(entry.group.label);
				row.label:SetAlpha(off and 0.45 or 1);
				row.count:SetText(off and "off" or ("%d of %d on"):format(entry.on, entry.total));
				row.count:Show();
			else
				local clip = entry.clip;
				local groupOff = entry.heading and ns.db.groupOff[entry.heading.group.id];
				local muted = ns.db.muted[clip.path];
				if not muted and not groupOff then
					on = on + 1;
				end
				row.group, row.path = nil, clip.path;
				row.check:SetPoint("LEFT", entry.heading and 28 or 4, 0);
				row.check:SetChecked(not muted);
				row.play:Show();
				row.label:SetPoint("LEFT", row.play, "RIGHT", 6, 0);
				row.label:SetFontObject("GameFontHighlight");
				local label = clip.label;
				if clip.set ~= "public" then
					label = label .. " |cff808080(" .. clip.set .. ")|r";
				end
				if ns.IsNewClip(clip.path) then
					label = label .. " |cff40ff40new|r";
				end
				row.label:SetText(label);
				row.label:SetAlpha((muted or groupOff) and 0.45 or 1);
				row.count:Hide();
				if kind == "dodge" then
					row.use:SetText(TANK_LABELS[ns.TankUse(clip.path)]);
					row.use:Show();
					row.label:SetPoint("RIGHT", row.use, "LEFT", -6, 0);
				else
					row.use:Hide();
					row.label:SetPoint("RIGHT", row, "RIGHT", -6, 0);
				end
			end
		end
		for i = #entries + 1, #rows do
			rows[i]:Hide();
		end
		content:SetHeight(math.max(1, #entries * ROW));
		count:SetText(("%d of %d clips on"):format(on, #clips));
		allOn:SetEnabled(on < #clips);
		allOff:SetEnabled(on > 0);
	end
end

-- Emotes -------------------------------------------------------------------

-- The emotes in the order of the list, with the commands that trigger them
-- (tools/build_emotes.py maps the game's emotes to these clip folders).
local EMOTES = {
	{ id = "spit", label = "Spit", commands = "/spit" },
	{ id = "roar", label = "Roar", commands = "/roar, /rawr" },
	{ id = "laugh", label = "Laugh", commands = "/laugh, /lol, /giggle" },
	{ id = "cheer", label = "Cheer", commands = "/cheer, /congrats" },
	{ id = "flirt", label = "Flirt", commands = "/flirt" },
	{ id = "kiss", label = "Kiss", commands = "/kiss" },
	{ id = "cry", label = "Cry", commands = "/cry" },
	{ id = "no", label = "No", commands = "/no" },
};

local EMOTES_TIP = "Plays a clip when you or a player near you uses an emote. It comes from the side they stand on: by their nameplate when friendly nameplates are on, else for group members by where they stand next to you. Other players' emotes only work out in the world: in dungeons, raids and PvP the game hides them from addons. Try /uwu roar, /uwu roar left and /uwu roar right.";

-- The emotes that have clips, in the order above; any other clip folder after them.
local function EmoteList()
	local list, seen = {}, {};
	local sounds = ns.emoteSounds or {};
	for _, emote in ipairs(EMOTES) do
		if sounds[emote.id] and #sounds[emote.id] > 0 then
			list[#list + 1] = emote;
			seen[emote.id] = true;
		end
	end
	local rest = {};
	for id, clips in pairs(sounds) do
		if not seen[id] and #clips > 0 then
			rest[#rest + 1] = { id = id, label = id:sub(1, 1):upper() .. id:sub(2), commands = "/" .. id };
		end
	end
	table.sort(rest, function(a, b)
		return a.id < b.id;
	end);
	for _, emote in ipairs(rest) do
		list[#list + 1] = emote;
	end
	return list;
end

local function BuildEmotes(panel)
	local master = Check(panel, "emotes", "Sounds on emotes", EMOTES_TIP, -4, function()
		panel.Refresh();
	end);

	local hint = Text(panel, "GameFontDisableSmall",
		"Untick an emote to keep it quiet, or a single clip to keep it out. Click the arrow to hear a clip.");
	hint:SetPoint("TOPLEFT", 12, -34);

	local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate");
	scroll:SetPoint("TOPLEFT", 0, -54);
	scroll:SetPoint("BOTTOMRIGHT", -26, 0);
	local content = CreateFrame("Frame", nil, scroll);
	content:SetSize(WIDTH - 60, 1);
	scroll:SetScrollChild(content);

	-- The emotes and their clips don't change while the game runs, so every
	-- row is built once: a heading row per emote, then a row per clip.
	local groups = {};
	local index = 0;
	local function NewRow(indent)
		index = index + 1;
		local row = CreateFrame("Frame", nil, content);
		row:SetHeight(ROW);
		row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW);
		row:SetPoint("RIGHT", content, "RIGHT");
		if index % 2 == 0 then
			local stripe = row:CreateTexture(nil, "BACKGROUND");
			stripe:SetAllPoints();
			stripe:SetColorTexture(1, 1, 1, 0.04);
		end
		row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate");
		row.check:SetSize(24, 24);
		row.check:SetPoint("LEFT", 4 + indent, 0);
		return row;
	end

	for _, emote in ipairs(EmoteList()) do
		local group = { emote = emote, clips = {} };
		local head = NewRow(0);
		head.label = Text(head, "GameFontNormal", emote.label);
		head.label:SetPoint("LEFT", head.check, "RIGHT", 4, 0);
		head.commands = Text(head, "GameFontDisableSmall", emote.commands);
		head.commands:SetPoint("LEFT", head.label, "RIGHT", 8, 0);
		head.count = Text(head, "GameFontHighlightSmall");
		head.count:SetPoint("RIGHT", head, "RIGHT", -8, 0);
		head.check:SetHitRectInsets(0, -(head.label:GetStringWidth() + 8), 0, 0);
		head.check:SetScript("OnClick", function(self)
			ns.SetEmoteOff(emote.id, not self:GetChecked());
			panel.Refresh();
		end);
		Tooltip(head.check, emote.label, ("Plays a clip on %s. Untick it to keep this emote quiet."):format(emote.commands));
		group.head = head;

		local clips = {};
		for _, path in ipairs(ns.emoteSounds[emote.id]) do
			clips[#clips + 1] = { path = path };
		end
		for _, clip in ipairs(NameClips(clips)) do
			local row = NewRow(24);
			row.path = clip.path;
			row.name = clip.label;
			row.check:SetScript("OnClick", function(self)
				ns.SetEmoteClipMuted(emote.id, row.path, not self:GetChecked());
				panel.Refresh();
			end);
			row.play = CreateFrame("Button", nil, row);
			row.play:SetSize(20, 20);
			row.play:SetPoint("LEFT", row.check, "RIGHT", 4, 0);
			row.play:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up");
			row.play:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down");
			row.play:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD");
			row.play:SetScript("OnClick", function()
				ns.PlayEmotePath(row.path);
			end);
			row.label = Text(row, "GameFontHighlight");
			row.label:SetPoint("LEFT", row.play, "RIGHT", 6, 0);
			row.label:SetPoint("RIGHT", row, "RIGHT", -6, 0);
			row.label:SetWordWrap(false);
			group.clips[#group.clips + 1] = row;
		end
		groups[#groups + 1] = group;
	end
	content:SetHeight(math.max(1, index * ROW));

	local empty = Text(panel, "GameFontDisable", "No emote sounds installed.");
	empty:SetPoint("TOPLEFT", 12, -60);
	empty:SetShown(#groups == 0);

	function panel.Refresh()
		master:Refresh();
		-- With the switch above off, the list stays usable but looks off.
		content:SetAlpha(ns.db.emotes and 1 or 0.5);
		for _, group in ipairs(groups) do
			local off = ns.db.emoteOff[group.emote.id];
			group.head.check:SetChecked(not off);
			group.head.label:SetAlpha(off and 0.45 or 1);
			local on = 0;
			for _, row in ipairs(group.clips) do
				local muted = ns.db.muted[row.path];
				if not muted then
					on = on + 1;
				end
				row.check:SetChecked(not muted);
				local label = row.name;
				if ns.IsNewClip(row.path) then
					label = label .. " |cff40ff40new|r";
				end
				row.label:SetText(label);
				row.label:SetAlpha((muted or off) and 0.45 or 1);
			end
			local count = ("%d of %d clips on"):format(on, #group.clips);
			if not off and on == 0 then
				count = "|cffff6060" .. count .. ": silent|r";
			end
			group.head.count:SetText(count);
		end
	end
end

-- window -------------------------------------------------------------------

local function SelectTab(key)
	window.selected = key;
	for _, tab in ipairs(window.tabs) do
		local on = tab.key == key;
		if PanelTemplates_SelectTab and tab.isTopTab then
			if on then
				PanelTemplates_SelectTab(tab);
			else
				PanelTemplates_DeselectTab(tab);
			end
		else
			tab:SetEnabled(not on);
		end
		window.panels[tab.key]:SetShown(on);
	end
	window.panels[key]:Refresh();
end

local function Build()
	window = CreateFrame("Frame", "ForeverUwUOptions", UIParent, "ButtonFrameTemplate");
	window:Hide();
	window:SetSize(WIDTH, HEIGHT);
	window:SetPoint("CENTER");
	window:SetFrameStrata("DIALOG");
	window:SetToplevel(true);
	window:EnableMouse(true);
	window:SetMovable(true);
	window:SetClampedToScreen(true);
	window:RegisterForDrag("LeftButton");
	window:SetScript("OnDragStart", window.StartMoving);
	window:SetScript("OnDragStop", window.StopMovingOrSizing);
	-- Escape closes it.
	tinsert(UISpecialFrames, "ForeverUwUOptions");
	-- The template's X goes through HideUIPanel, which does nothing in combat;
	-- this window isn't a managed panel, so a plain Hide is enough.
	local close = window.CloseButton or _G.ForeverUwUOptionsCloseButton;
	if close then
		close:SetScript("OnClick", function()
			window:Hide();
		end);
	end

	if ButtonFrameTemplate_HidePortrait then
		ButtonFrameTemplate_HidePortrait(window);
	end
	if ButtonFrameTemplate_HideButtonBar then
		ButtonFrameTemplate_HideButtonBar(window);
	end
	if window.Inset then
		window.Inset:Hide();
	end
	if window.SetTitle then
		window:SetTitle("Forever UwU");
	elseif window.TitleText then
		window.TitleText:SetText("Forever UwU");
	end

	local body = CreateFrame("Frame", nil, window);
	body:SetPoint("TOPLEFT", 14, -62);
	body:SetPoint("BOTTOMRIGHT", -12, 12);

	window.panels, window.tabs = {}, {};
	for i, def in ipairs({
		{ key = "general", label = "General", build = BuildGeneral },
		{ key = "sounds", label = "Sounds", build = BuildSounds },
		{ key = "emotes", label = "Emotes", build = BuildEmotes },
	}) do
		local panel = CreateFrame("Frame", nil, body);
		panel:SetAllPoints();
		panel:Hide();
		def.build(panel);
		window.panels[def.key] = panel;

		-- The client's own top tabs, plain buttons where it lacks the template.
		local ok, tab = pcall(CreateFrame, "Button", "ForeverUwUOptionsTab" .. i, window, "PanelTopTabButtonTemplate");
		if ok and tab then
			tab.isTopTab = true;
			tab:SetID(i);
			tab:SetText(def.label);
			if PanelTemplates_TabResize then
				PanelTemplates_TabResize(tab, 15, nil, 70);
			end
		else
			tab = Button(window, def.label, 90);
		end
		tab.key = def.key;
		tab:SetScript("OnClick", function(self)
			SelectTab(self.key);
		end);
		if i == 1 then
			tab:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 12, -54);
		else
			tab:SetPoint("BOTTOMLEFT", window.tabs[i - 1], "BOTTOMRIGHT", 4, 0);
		end
		window.tabs[i] = tab;
	end

	window:SetScript("OnShow", function(self)
		SelectTab(self.selected or "general");
	end);
	window:SetScript("OnHide", function()
		ns.PreviewSong(nil);
	end);
end

-- Opens the window, on a given tab ("general", "sounds", "emotes") or the one shown last;
-- closes it when it is already open on that tab.
function ns.ToggleOptions(key)
	if not window then
		Build();
	end
	if window:IsShown() and (not key or key == window.selected) then
		window:Hide();
		return;
	end
	window.selected = key or window.selected;
	window:Show();
	SelectTab(window.selected or "general");
end

-- Opens the window on a tab, or leaves it as it is when it is open.
function ns.ShowOptions(key)
	if not (window and window:IsShown()) then
		ns.ToggleOptions(key);
	end
end

-- Hides the window; true when it was open (Placer.lua brings it back).
function ns.HideOptions()
	if window and window:IsShown() then
		window:Hide();
		return true;
	end
	return false;
end

-- The game's Options > AddOns > Forever UwU page: a button to the window.
function ns.RegisterOptionsStub()
	local panel = CreateFrame("Frame");
	local title = Text(panel, "GameFontHighlightHuge", "Forever UwU");
	title:SetPoint("TOPLEFT", 7, -22);
	local about = Text(panel, "GameFontHighlight",
		"Forever UwU has a window of its own for its options and sounds. Type /uwu to open it.");
	about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12);
	about:SetPoint("RIGHT", -20, 0);
	-- The window opens on top (DIALOG strata); closing Blizzard's panel from
	-- addon code could taint it.
	local open = Button(panel, "Open Forever UwU", 160, function()
		ns.ToggleOptions("general");
	end);
	open:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -12);
	local category = Settings.RegisterCanvasLayoutCategory(panel, "Forever UwU");
	Settings.RegisterAddOnCategory(category);
	return category;
end
