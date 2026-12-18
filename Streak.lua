-- OIIA crit streaks: 3 crits within 5 s make the spinning cat stay on screen at
-- the crit spot, grow with every further crit and spin faster, while a song of
-- the pack's streak pool loops. 4 s without a crit (or dying, or anything that
-- switches it off) ends it: the song stops and the cat shrinks away. The longer
-- it lasts, the more small cats of different sizes join around the big one.
-- ForeverUwU.lua feeds the crits and supplies the gates (ns.StreakAllowed) and
-- the songs (ns.NextStreakSong).

local _, ns = ...;

local START_CRITS = 3;
local START_WINDOW = 5;
local END_AFTER = 4;
local CHECK_EVERY = 0.25;
-- The cat grows by GROW per crit after the start, up to MAX_SCALE, and spins
-- FPS_STEP frames a second faster per crit; BASE_FPS is the source's speed.
local GROW = 0.1;
local MAX_SCALE = 2.5;
local BASE_FPS = 30;
local FPS_STEP = 3;
local MAX_FPS = 60;
local CAT_SIZE = 128;
local POP_IN = 0.25;
local SHRINK = 0.3;
-- Each crit kicks the cat a little bigger for a moment.
local KICK = 0.15;
local KICK_DECAY = 6;
local FADE_OUT_MS = 300;
-- Like in the meme, the cat stops now and then and stands still facing the
-- camera (textures/oiia-stand.tga): SPIN_TIME s spinning, STAND_TIME s standing.
local SPIN_TIME = 2.5;
local STAND_TIME = 0.5;
-- Disco: DISCO_AFTER s into a streak a colored glow (the cat drawn again,
-- added on top) runs through the rainbow, DISCO_SPEED turns a second. Smooth,
-- no strobe: flashing light can trouble photosensitive players.
local DISCO_AFTER = 7;
local DISCO_SPEED = 0.8;
local DISCO_ALPHA = 0.65;
local DISCO_FADE_IN = 0.5;
-- Small cats that join a long streak: after = seconds into it, x / y = offset
-- from the big cat's spot, size = its share of CAT_SIZE. They keep clear of the
-- big cat at its largest (MAX_SCALE) and of each other.
local KITTENS = {
	{ after = 5, x = -210, y = -20, size = 0.6 },
	{ after = 8, x = 215, y = 30, size = 0.5 },
	{ after = 11, x = 180, y = -165, size = 0.8 },
	{ after = 14, x = -170, y = -170, size = 0.45 },
	{ after = 18, x = -300, y = 90, size = 0.35 },
	{ after = 22, x = 310, y = -60, size = 0.65 },
	{ after = 26, x = -330, y = -110, size = 0.75 },
	{ after = 30, x = 300, y = 140, size = 0.4 },
};
local CHANNEL = "Master";

local recent = {};
local active, testing = false, false;
local extra, lastCrit, startTime = 0, 0, 0;
local handle, ticker;
-- /uwu streak <seconds>: a crit a second, made up, for that long.
local testTicker;
local cat;

local function Flipbook()
	local style = ns.BubbleStyle("oiia", "crit");
	return style and style.flipbook;
end

local function TargetScale()
	return math.min(MAX_SCALE, 1 + GROW * extra);
end

-- Hue 0..1 to a full-brightness color.
local function Rainbow(hue)
	local h = (hue % 1) * 6;
	local x = 1 - math.abs(h % 2 - 1);
	if h < 1 then
		return 1, x, 0;
	elseif h < 2 then
		return x, 1, 0;
	elseif h < 3 then
		return 0, 1, x;
	elseif h < 4 then
		return 0, x, 1;
	elseif h < 5 then
		return x, 0, 1;
	end
	return 1, 0, x;
end

-- The small cats' frames, made when the first streak gets long enough.
local kittens = {};

local function CreateKitten(i)
	local def = KITTENS[i];
	local f = CreateFrame("Frame", nil, UIParent);
	f:SetFrameStrata("HIGH");
	f:SetSize(CAT_SIZE * def.size, CAT_SIZE * def.size);
	f:Hide();
	f.icon = f:CreateTexture(nil, "ARTWORK");
	f.icon:SetAllPoints();
	f.icon:SetTexture(ns.BUBBLE_MEDIA .. "textures\\oiia");
	f.stand = f:CreateTexture(nil, "ARTWORK");
	f.stand:SetAllPoints();
	f.stand:SetTexture(ns.BUBBLE_MEDIA .. "textures\\oiia-stand");
	f.stand:Hide();
	kittens[i] = f;
	return f;
end

-- Runs from the big cat's OnUpdate, so they come and go with it. fade: 1, down
-- to 0 while the cat shrinks away.
local function UpdateKittens(big, fade)
	local since = GetTime() - startTime;
	local pos = ns.db.bubblePos.crit;
	for i, def in ipairs(KITTENS) do
		local f = kittens[i];
		-- A streak that is over brings no new ones; those there shrink away.
		local shown;
		if big.leaving then
			shown = f and f:IsShown();
		else
			shown = since >= def.after;
		end
		if shown then
			f = f or CreateKitten(i);
			-- Each one turns a bit apart from the others, so they don't all
			-- stop and stare at once.
			local standing = (big.cycle + i * 0.7) % (SPIN_TIME + STAND_TIME) >= SPIN_TIME;
			f.icon:SetShown(not standing);
			f.stand:SetShown(standing);
			ns.SetFlipFrame(f.icon, big.flipbook, math.floor(big.phase) + i * 5);
			local scale = math.max(0.01, math.min(1, (since - def.after) / POP_IN) * fade);
			f:SetAlpha(fade);
			f:SetScale(scale);
			f:ClearAllPoints();
			f:SetPoint("CENTER", UIParent, "CENTER", (pos.x + def.x) / scale, (pos.y + def.y) / scale);
			f:Show();
		elseif f then
			f:Hide();
		end
	end
end

local function HideKittens()
	for _, f in pairs(kittens) do
		f:Hide();
	end
end

local function OnUpdate(self, elapsed)
	self.age = self.age + elapsed;
	self.kick = self.kick * math.max(0, 1 - KICK_DECAY * elapsed);
	self.cycle = self.cycle + elapsed;
	local standing = self.cycle % (SPIN_TIME + STAND_TIME) >= SPIN_TIME;
	self.icon:SetShown(not standing);
	self.stand:SetShown(standing);
	if not standing then
		local fps = math.min(MAX_FPS, BASE_FPS + FPS_STEP * extra);
		self.phase = self.phase + elapsed * fps;
		ns.SetFlipFrame(self.icon, self.flipbook, math.floor(self.phase));
		ns.SetFlipFrame(self.discoSpin, self.flipbook, math.floor(self.phase));
	end
	local disco = active and GetTime() - startTime - DISCO_AFTER;
	if disco and disco >= 0 then
		local r, g, b = Rainbow(disco * DISCO_SPEED);
		local glow = (standing and self.discoStand or self.discoSpin);
		glow:SetVertexColor(r, g, b, DISCO_ALPHA * math.min(1, disco / DISCO_FADE_IN));
		self.discoSpin:SetShown(not standing);
		self.discoStand:SetShown(standing);
	else
		self.discoSpin:Hide();
		self.discoStand:Hide();
	end
	-- Floating text switched off mid-streak: the cat goes, the song stays.
	if not self.leaving and not ns.db.bubbles then
		self:Hide();
		return;
	end
	local scale;
	if self.leaving then
		local t = self.age / SHRINK;
		if t >= 1 then
			self:Hide();
			return;
		end
		scale = self.from * (1 - t);
		self:SetAlpha(1 - t);
		UpdateKittens(self, 1 - t);
	else
		local t = math.min(1, self.age / POP_IN);
		scale = math.min(MAX_SCALE, TargetScale() * t + self.kick);
		self:SetAlpha(math.min(1, t * 2));
		UpdateKittens(self, 1);
	end
	scale = math.max(0.01, scale);
	self.scale = scale;
	local pos = ns.db.bubblePos.crit;
	self:SetScale(scale);
	-- Offsets are in the frame's own scale, so undo it to keep the spot fixed.
	self:ClearAllPoints();
	self:SetPoint("CENTER", UIParent, "CENTER", pos.x / scale, pos.y / scale);
end

local function CreateCat()
	local f = CreateFrame("Frame", nil, UIParent);
	f:SetFrameStrata("HIGH");
	f:SetSize(CAT_SIZE, CAT_SIZE);
	f:Hide();
	f.icon = f:CreateTexture(nil, "ARTWORK");
	f.icon:SetAllPoints();
	f.icon:SetTexture(ns.BUBBLE_MEDIA .. "textures\\oiia");
	f.stand = f:CreateTexture(nil, "ARTWORK");
	f.stand:SetAllPoints();
	f.stand:SetTexture(ns.BUBBLE_MEDIA .. "textures\\oiia-stand");
	f.stand:Hide();
	-- The disco glow: the same pictures again, their color added on top.
	f.discoSpin = f:CreateTexture(nil, "OVERLAY");
	f.discoSpin:SetAllPoints();
	f.discoSpin:SetTexture(ns.BUBBLE_MEDIA .. "textures\\oiia");
	f.discoSpin:SetBlendMode("ADD");
	f.discoSpin:Hide();
	f.discoStand = f:CreateTexture(nil, "OVERLAY");
	f.discoStand:SetAllPoints();
	f.discoStand:SetTexture(ns.BUBBLE_MEDIA .. "textures\\oiia-stand");
	f.discoStand:SetBlendMode("ADD");
	f.discoStand:Hide();
	f:SetScript("OnUpdate", OnUpdate);
	f:SetScript("OnHide", HideKittens);
	return f;
end

local function ShowCat()
	local flipbook = Flipbook();
	if not ns.db.bubbles or not flipbook then
		return;
	end
	cat = cat or CreateCat();
	cat.flipbook = flipbook;
	cat.age, cat.phase, cat.kick, cat.cycle = 0, 0, 0, 0;
	cat.leaving = false;
	cat:Show();
end

local function PlaySong()
	local path = ns.NextStreakSong and ns.NextStreakSong();
	if not path then
		handle = nil;
		return;
	end
	local willPlay, soundHandle = PlaySoundFile(path:format(ns.db.volume), CHANNEL);
	handle = willPlay and soundHandle or nil;
end

local function End()
	if not active then
		return;
	end
	active, testing = false, false;
	if ticker then
		ticker:Cancel();
		ticker = nil;
	end
	if testTicker then
		testTicker:Cancel();
		testTicker = nil;
	end
	if handle then
		local stopping = handle;
		-- Cleared first, so its SOUNDKIT_FINISHED doesn't start it again.
		handle = nil;
		StopSound(stopping, FADE_OUT_MS);
	end
	if cat and cat:IsShown() and not cat.leaving then
		cat.leaving = true;
		cat.from = cat.scale or TargetScale();
		cat.age = 0;
	end
end

local function Check()
	if GetTime() - lastCrit > END_AFTER or not (testing or ns.StreakAllowed()) then
		End();
	-- SOUNDKIT_FINISHED may not fire for PlaySoundFile, so a song that ran out
	-- starts again from here too.
	elseif handle and not C_Sound.IsPlaying(handle) then
		PlaySong();
	end
end

-- songStarted: the song already plays (TestStreak checks for one first).
local function Start(now, songStarted)
	active = true;
	extra = 0;
	lastCrit = now;
	startTime = now;
	wipe(recent);
	if not songStarted then
		PlaySong();
	end
	ShowCat();
	ticker = C_Timer.NewTicker(CHECK_EVERY, Check);
end

local function Feed(now)
	extra = extra + 1;
	lastCrit = now;
	if cat and cat:IsShown() and not cat.leaving then
		cat.kick = KICK;
	elseif ns.db.bubbles then
		-- Floating text switched back on mid-streak.
		ShowCat();
	end
end

-- A crit taken as the player's own. Returns whether a streak's song plays after
-- it, so the short crit clip can stay quiet; with every song muted the cat
-- still goes wild, but the crits keep their clips.
function ns.StreakCrit(now)
	if not ns.StreakAllowed() then
		End();
		return false;
	end
	if active then
		Feed(now);
	else
		recent[#recent + 1] = now;
		while recent[1] and now - recent[1] > START_WINDOW do
			tremove(recent, 1);
		end
		if #recent >= START_CRITS then
			Start(now);
		end
	end
	return active and handle ~= nil;
end

-- Whether a streak runs, with or without a song.
function ns.StreakRunning()
	return active;
end

-- Whether a streak's song plays, so other small clips stay quiet.
function ns.StreakActive()
	return active and handle ~= nil;
end

ns.EndStreak = End;

-- Another song was picked (ns.CycleStreakSong): a running streak changes to it
-- right away. Returns whether one runs.
function ns.RestartStreakSong()
	if not active then
		return false;
	end
	if handle then
		local stopping = handle;
		handle = nil;
		StopSound(stopping, FADE_OUT_MS);
	end
	PlaySong();
	return true;
end

-- /uwu streak [seconds]: starts a streak whatever the options say, or feeds the
-- one that runs. With seconds, a made-up crit every second keeps it going that
-- long (it ends END_AFTER s later, like a real one). Returns false, and starts
-- nothing, when there is no song to play (a pack without streak songs, or all
-- of them muted).
function ns.TestStreak(seconds)
	local now = GetTime();
	if not active then
		PlaySong();
		if not handle then
			return false;
		end
		Start(now, true);
		testing = true;
	else
		Feed(now);
	end
	if seconds and seconds > 0 then
		if testTicker then
			testTicker:Cancel();
		end
		testTicker = C_Timer.NewTicker(1, function()
			if active then
				Feed(GetTime());
			end
		end, math.floor(seconds));
	end
	return true;
end

-- The song ended on its own: play it (or the next one) again while the streak
-- runs. A stopped song's handle was cleared already.
-- A reload mid-streak drops the handle, and the song would play on to its end.
local events = CreateFrame("Frame");
events:RegisterEvent("SOUNDKIT_FINISHED");
events:RegisterEvent("PLAYER_LOGOUT");
events:SetScript("OnEvent", function(_, event, soundHandle)
	if event == "PLAYER_LOGOUT" then
		if handle then
			StopSound(handle);
			handle = nil;
		end
	elseif active and handle and soundHandle == handle then
		PlaySong();
	end
end);
