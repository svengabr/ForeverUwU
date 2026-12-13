-- Placing the floating texts: shows one placeholder per spot (crit, hurt,
-- tanking, kill) in the look of the chosen pack, to drag where the player
-- wants that text. A bar at the top holds Done; Done or Escape ends it and
-- brings the options window back when placing hid it. The spots are offsets
-- from the screen center, like the floating text itself (Bubble.lua).

local _, ns = ...;

-- The kind whose look a spot's placeholder shows, and a text for kinds whose
-- style brings none of its own.
local SPOT_KIND = { crit = "crit", hurt = "hurt", tank = "dodge", kill = "kill" };
local SAMPLE = { crit = "uwu~", hurt = "ara ara~", dodge = "dodged~", kill = "K.O.~" };
local PAD = 8;

local bar;
local holders = {};
local reopen = false;

local function SpotPack()
	local pack = ns.db.pack;
	if pack == ns.MIX then
		return ns.PACKS[1].id;
	end
	return pack;
end

local function Place(f)
	local pos = ns.db.bubblePos[f.spot];
	f:ClearAllPoints();
	f:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y);
end

local function CreateHolder(spot)
	local f = CreateFrame("Frame", nil, UIParent);
	f.spot = spot;
	f:SetFrameStrata("FULLSCREEN_DIALOG");
	f:SetClampedToScreen(true);
	f:SetMovable(true);
	f:EnableMouse(true);
	f:RegisterForDrag("LeftButton");

	f.bg = f:CreateTexture(nil, "BACKGROUND");
	f.bg:SetAllPoints();
	f.bg:SetColorTexture(0, 0, 0, 0.35);

	f.text = f:CreateFontString(nil, "OVERLAY");
	f.text:SetShadowColor(0.23, 0.03, 0.13, 1);
	f.text:SetShadowOffset(0, -2);
	f.text:SetPoint("CENTER");

	f.icon = f:CreateTexture(nil, "OVERLAY");
	f.icon:SetPoint("CENTER");

	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
	f.label:SetPoint("TOP", f, "BOTTOM", 0, -2);
	f.label:SetText(ns.SPOT_LABELS[spot]);

	f:SetScript("OnDragStart", f.StartMoving);
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing();
		-- Scale 1, so UIParent's coordinates fit.
		local x, y = self:GetCenter();
		local cx, cy = UIParent:GetCenter();
		ns.db.bubblePos[self.spot] = { x = math.floor(x - cx + 0.5), y = math.floor(y - cy + 0.5) };
		Place(self);
	end);
	return f;
end

-- Fills a placeholder with its kind's look in the chosen pack.
local function Dress(f)
	local kind = SPOT_KIND[f.spot];
	local style = ns.BubbleStyle(SpotPack(), kind) or ns.BubbleStyle(ns.PACKS[1].id, kind);
	local color = style.text;
	local icon = style.icon;
	f.text:SetShown(not icon);
	f.icon:SetShown(icon and true or false);
	local w, h;
	if icon then
		local size = (style.iconSize or 64) * style.scale;
		f.icon:SetTexture(ns.BUBBLE_MEDIA .. "textures\\" .. icon);
		f.icon:SetVertexColor(color[1], color[2], color[3]);
		f.icon:SetSize(size, size);
		if style.flipbook and ns.SetFlipFrame then
			ns.SetFlipFrame(f.icon, style.flipbook, 0);
		else
			f.icon:SetTexCoord(0, 1, 0, 1);
		end
		w, h = size, size;
	else
		f.text:SetFont(ns.BUBBLE_FONT, math.floor(ns.BUBBLE_FONT_SIZE * style.scale + 0.5), "THICKOUTLINE");
		f.text:SetText(style.texts and style.texts[1] or SAMPLE[kind]);
		f.text:SetTextColor(color[1], color[2], color[3]);
		w, h = f.text:GetStringWidth(), f.text:GetStringHeight();
	end
	f:SetSize(w + 2 * PAD, h + 2 * PAD);
end

local function CreateBar()
	local f = CreateFrame("Frame", "ForeverUwUPlacer", UIParent);
	f:SetFrameStrata("FULLSCREEN_DIALOG");
	f:SetSize(420, 40);
	f:SetPoint("TOP", 0, -80);
	f:EnableMouse(true);
	f:Hide();

	local bg = f:CreateTexture(nil, "BACKGROUND");
	bg:SetAllPoints();
	bg:SetColorTexture(0, 0, 0, 0.7);

	local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight");
	hint:SetPoint("LEFT", 14, 0);
	hint:SetText("Drag the texts where you want them.");

	local done = CreateFrame("Button", nil, f, "UIPanelButtonTemplate");
	done:SetSize(80, 22);
	done:SetPoint("RIGHT", -10, 0);
	done:SetText(DONE or "Done");
	done:SetScript("OnClick", function()
		f:Hide();
	end);

	-- Escape hides it, and hiding it in any way ends placing.
	tinsert(UISpecialFrames, "ForeverUwUPlacer");
	f:SetScript("OnHide", function()
		for _, holder in pairs(holders) do
			holder:Hide();
		end
		if reopen then
			reopen = false;
			-- Next frame: Escape hides every special frame in one pass, so the
			-- window shown now would be hidden again by the same key press.
			C_Timer.After(0, function()
				ns.ShowOptions("general");
			end);
		end
	end);
	return f;
end

function ns.IsPlacing()
	return bar ~= nil and bar:IsShown();
end

function ns.StartPlacing()
	if ns.IsPlacing() then
		return;
	end
	bar = bar or CreateBar();
	-- The window sits right where the texts go.
	reopen = ns.HideOptions and ns.HideOptions() or false;
	for _, spot in ipairs(ns.SPOTS) do
		holders[spot] = holders[spot] or CreateHolder(spot);
		Dress(holders[spot]);
		Place(holders[spot]);
		holders[spot]:Show();
	end
	bar:Show();
end

-- Puts the placeholders back where the spots are now (after a reset).
function ns.RefreshPlacing()
	if ns.IsPlacing() then
		for _, holder in pairs(holders) do
			Place(holder);
		end
	end
end

function ns.StopPlacing()
	if bar then
		bar:Hide();
	end
end
