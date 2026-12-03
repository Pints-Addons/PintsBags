-- Pint's Bags: what a currency buys. Left-click a currency at the bottom of the bags (right-click picks a different one
-- for that spot): a list of everything it can be spent on, cheapest group first - the price, where it's sold, and
-- whether you have enough (green) or not (grey). Hover a row for the item; Shift-click links it, Ctrl-click tries it on.
-- From Wowhead's WoW Forever currency pages (December 2026).
local PB = PintsBags
if type(issecretvalue) ~= "function" then return end      -- (WoW Forever only: Classic Era has no currencies)

-- [currency name] = { vendor = "who, where", groups = { { "filter button", "Group", { itemID, cost, "name", ... } }, ... } }
local SHOPS = {
	["Tarnished Undermine Real"] = {
		vendor = "Pix Xizzix - Stranglethorn Vale",
		groups = {
			{ "Trinkets", "Trinkets", { 272440, 125, "Defender's Grip Stabilizer", 272439, 125, "Serenity Field", 272438, 125, "Weakness Analyzer",
				272437, 125, "Adaptive Combat Assistant" } },
			{ "Belts", "Belts (epic)", { 272410, 100, "Windseeker's Belt", 272405, 100, "Redeemer's Waistcord", 272404, 100, "Vindicator's Belt",
				272403, 100, "Valiant's Waistguard", 272402, 100, "Prophet's Waistcord", 272401, 100, "Elunite Cord",
				272399, 100, "Stormseeker's Girdle", 272398, 100, "Caretaker's Cord", 272397, 100, "Ranger's Belt",
				272396, 100, "Shifter's Belt", 272395, 100, "Assassin's Waistguard", 272394, 100, "Penitent's Cinch",
				272393, 100, "Magician's Cord" } },
			{ "Rings", "Rings", { 272409, 75, "Ring of Awareness", 272408, 75, "Cutthroat's Signet", 272407, 75, "Blessed Band of Light",
				272406, 75, "Channeler's Ring" } },
			{ "Cloaks", "Cloaks", { 272415, 75, "Stalwart Cloak", 272414, 75, "Howler's Furs", 272413, 75, "Drape of Recovery",
				272411, 75, "Arcanoweave Cloak" } },
			{ "Relics", "Librams, totems and idols", { 272436, 50, "Libram of Economy", 272435, 50, "Libram of Law", 272434, 50, "Sentinel's Libram",
				272433, 50, "Burning Totem", 272432, 50, "Totem of the Maelstrom", 272431, 50, "Tidal Totem",
				272430, 50, "Swarming Idol", 272429, 50, "Idol of Synthesis", 272428, 50, "Enraged Idol", 272427, 50, "Howling Idol",
				228176, 15, "Totem of Thunder", 228175, 15, "Libram of Holy Alacrity" } },
			{ "Recipes", "Recipes", { 13522, 50, "Recipe: Flask of Chromatic Resistance", 13521, 50, "Recipe: Flask of Supreme Power",
				13520, 50, "Recipe: Flask of Distilled Wisdom", 13519, 50, "Recipe: Flask of the Titans",
				13518, 50, "Recipe: Flask of Petrification" } },
			{ "Mats", "Materials", { 17011, 15, "Lava Core", 17010, 15, "Fiery Core", 17012, 10, "Core Leather",
				232457, 5, "Emblem of the Worldcore", 232456, 5, "Emblem of the Violet Eye", 232455, 5, "Emblem of Dishonor",
				232454, 5, "Emblem of the Wild Gods" } },
			{ "Other", "Other", { 228189, 25, "Gift of Gob", 236414, 10, "Damaged Undermine Supply Crate", 272151, 5, "Damaged Undermine Supply Crate",
				226405, 5, "Damaged Undermine Supply Crate" } },
		},
	},
}
function PB.HasShop(name) return name and SHOPS[name] ~= nil end

local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local ROW_H, W, H = 22, 360, 470
local TOP = 104          -- (the list starts under the title and the filters)
local win, rows = nil, {}

local function Have(name)
	local CUR = C_CurrencyInfo
	if not (CUR and CUR.GetCurrencyListSize) then return 0 end
	for i = 1, CUR.GetCurrencyListSize() do
		local info = CUR.GetCurrencyListInfo(i)
		if info and info.name == name then return info.quantity or 0 end
	end
	return 0
end

-- filters: one group (or all), only what your class would wear, only what you can afford now
local function F()
	local db = PB.db or {}
	db.shopFilter = db.shopFilter or { group = "All", mine = false, afford = false }
	return db.shopFilter
end
-- what your class wears and which relic it uses (cloth, leather, mail, plate = armour subclass 1-4; libram 7, idol 8,
-- totem 9). Trinkets, rings and cloaks: anyone.
local ARMOR = { MAGE = 1, PRIEST = 1, WARLOCK = 1, ROGUE = 2, DRUID = 2, HUNTER = 3, SHAMAN = 3, WARRIOR = 4, PALADIN = 4 }
local RELIC = { PALADIN = 7, DRUID = 8, SHAMAN = 9 }
local function ForMe(id)
	local _, _, _, _, _, _, _, _, equip, _, _, classID, subID = GII(id)
	if not classID then return true end                   -- (not loaded yet: shown until it is)
	if classID ~= 4 then return true end                  -- (not armour: recipes, materials...)
	local _, cls = UnitClass("player")
	if equip == "INVTYPE_RELIC" or subID == 7 or subID == 8 or subID == 9 then return RELIC[cls] == subID end
	if subID >= 1 and subID <= 4 and equip ~= "INVTYPE_CLOAK" then return ARMOR[cls] == subID end
	return true
end

local function Row(i)
	if rows[i] then return rows[i] end
	local r = CreateFrame("Button", nil, win.content); r:SetSize(W - 44, ROW_H); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
	r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 4, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
	r.name:SetPoint("RIGHT", -60, 0); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
	r.cost = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.cost:SetPoint("RIGHT", -4, 0)
	local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.82, 0, 0.12)
	r:SetScript("OnEnter", function(self)
		if not self.item then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetItemByID(self.item); GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self)
		if not self.item then return end
		local _, link = GII(self.item)
		if link then HandleModifiedItemClick(link) end
	end)
	rows[i] = r
	return r
end

local Fill
function Fill(name, icon)
	local shop = SHOPS[name]
	local have = Have(name)
	win.title:SetText(name)
	win.sub:SetText(("You have %d %s   -   sold by %s"):format(have, icon and ("|T" .. icon .. ":14:14|t") or "", shop.vendor))
	for _, r in ipairs(rows) do r:Hide() end
	local f = F()
	-- the filter buttons: this currency's groups
	win.btns = win.btns or {}
	local labels = { "All" }
	for _, g in ipairs(shop.groups) do labels[#labels + 1] = g[1] end
	local x, y = 12, -50
	for k, lab in ipairs(labels) do
		local b = win.btns[k]
		if not b then
			b = CreateFrame("Button", nil, win, "BackdropTemplate"); b:SetHeight(18)
			b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
			b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.t:SetPoint("CENTER")
			win.btns[k] = b
		end
		b.t:SetText(lab); b:SetWidth(b.t:GetStringWidth() + 14)
		if x + b:GetWidth() > W - 12 then x = 12; y = y - 21 end
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, y); x = x + b:GetWidth() + 4
		local on = (f.group == lab)
		b:SetBackdropColor(on and 0.55 or 0.15, on and 0.4 or 0.12, on and 0.1 or 0.1, 0.95); b:SetBackdropBorderColor(0.8, 0.65, 0.3, on and 1 or 0.5)
		b:SetScript("OnClick", function() f.group = lab; Fill(name, icon) end)
		b:Show()
	end
	for k = #labels + 1, #win.btns do win.btns[k]:Hide() end
	win.mine:SetChecked(f.mine); win.afford:SetChecked(f.afford)
	win.mine:ClearAllPoints(); win.mine:SetPoint("TOPLEFT", 8, y - 21)
	win.afford:ClearAllPoints(); win.afford:SetPoint("LEFT", win.mine.label, "RIGHT", 16, 0)
	win.sf:ClearAllPoints(); win.sf:SetPoint("TOPLEFT", 10, y - 48); win.sf:SetPoint("BOTTOMRIGHT", -30, 10)
	local i, waiting, shown = 0, false, 0
	for _, g in ipairs(shop.groups) do
		if f.group == "All" or f.group == g[1] then
		local head = i + 1
		i = i + 1
		local r = Row(i); r.item = nil
		r.icon:SetTexture(nil); r.name:SetText("|cffffd100" .. g[2] .. "|r"); r.cost:SetText(""); r:EnableMouse(false); r:Show()
		local L = g[3]
		local any = false
		for k = 1, #L, 3 do
			local id, cost, fallback = L[k], L[k + 1], L[k + 2]
			if (not f.mine or ForMe(id)) and (not f.afford or have >= cost) then
			any = true; shown = shown + 1
			i = i + 1
			r = Row(i); r.item = id; r:EnableMouse(true)
			local iname, _, q, _, _, _, _, _, _, tex = GII(id)
			if not iname then
				waiting = true
				if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
			end
			local col = iname and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1] and ITEM_QUALITY_COLORS[q or 1].hex or "|cffffffff"
			r.icon:SetTexture(tex or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or 134400)
			r.name:SetText(col .. (iname or fallback) .. "|r")
			r.cost:SetText((have >= cost and "|cff40ff40" or "|cff9d9d9d") .. cost .. "|r" .. (icon and (" |T" .. icon .. ":12:12|t") or ""))
			r:Show()
			end
		end
		-- (a group the filters emptied: no heading either)
		if not any then rows[head]:Hide(); i = head - 1 end
		end
	end
	if shown == 0 then
		i = i + 1
		local r = Row(i); r.item = nil; r.icon:SetTexture(nil); r.cost:SetText(""); r:EnableMouse(false)
		r.name:SetText("|cff9d9d9dNothing matches these filters.|r"); r:Show()
	end
	win.content:SetHeight(math.max(1, i * ROW_H))
	if win.sf.UpdateScrollChildRect then win.sf:UpdateScrollChildRect() end
	-- (names and qualities the game hadn't loaded yet: once more in a moment)
	if waiting and not win.retry then
		win.retry = true
		C_Timer.After(1, function() win.retry = nil; if win:IsShown() and win.cur == name then Fill(name, icon) end end)
	end
end

local function Build()
	win = CreateFrame("Frame", "PintsBagsCurrencyShop", UIParent, "BackdropTemplate")
	win:SetSize(W, H); win:SetPoint("CENTER"); win:SetFrameStrata("HIGH"); win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	win:SetBackdropColor(0.05, 0.04, 0.03, 0.95); win:SetBackdropBorderColor(0.8, 0.65, 0.3, 1)
	win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
	tinsert(UISpecialFrames, "PintsBagsCurrencyShop")      -- (Escape closes it)
	win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); win.title:SetPoint("TOPLEFT", 12, -10)
	win.sub = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.sub:SetPoint("TOPLEFT", 12, -32)
	win.sub:SetPoint("RIGHT", -12, 0); win.sub:SetJustifyH("LEFT")
	local x = CreateFrame("Button", nil, win, "UIPanelCloseButton"); x:SetPoint("TOPRIGHT", 0, 0)
	local function Box(text, key, tip)
		local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate"); c:SetSize(22, 22)
		c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.label:SetPoint("LEFT", c, "RIGHT", 2, 0); c.label:SetText(text)
		c:SetScript("OnClick", function(self) F()[key] = self:GetChecked() and true or false; if win.cur then Fill(win.cur, win.icon) end end)
		c:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show() end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return c
	end
	win.mine = Box("For my class", "mine", "Only the armour your class wears (cloth, leather, mail or plate) and your class's libram, idol or totem. Trinkets, rings, cloaks and everything else stay.")
	win.afford = Box("Can afford now", "afford", "Only what you have enough of this currency for right now.")
	local sf = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 10, -TOP); sf:SetPoint("BOTTOMRIGHT", -30, 10)
	win.content = CreateFrame("Frame", nil, sf); win.content:SetSize(W - 44, 1)
	sf:SetScrollChild(win.content)
	win.sf = sf
	win:Hide()
end

-- open (or close, if it's already showing that currency)
function PB.ShowCurrencyShop(name, icon)
	if not SHOPS[name] then return false end
	if not win then Build() end
	if win:IsShown() and win.cur == name then win:Hide(); return true end
	win.cur, win.icon = name, icon
	Fill(name, icon)
	win:Show()
	return true
end
