----------------------------------------------------------------------
-- VoidProf Profit: "Craft for profit", the endgame use of your professions (2026-12-10). Once your skills are
-- done, the question is which of the recipes you KNOW make money today. One list, best profit a craft first:
--   profit = what the craft sells for - what its materials cost
--   * materials: priced like the money marks in the profession window (WindowMarks.MatPrice): a vendor good at
--     its vendor's price (VoidGPS), else VoidAH's price (your Auction House scan, else a merchant you visited)
--   * sells for: VoidAH's Auction House price for what it makes, never above the middle price it was SEEN SELLING
--     at in the last 14 days (Planner.Resale's sales), after the AH cut (VoidAH learns it from your sales, 5%
--     until then); when the vendor pays more, or nobody lists it, the vendor's price
--   * a material or a product with no price seen: "no price seen", never a guess; those rows go last
--   * how fast it sells: only VoidAH's measured sales (AH:SellPace, units seen sold per hour its scans watched)
--   * how old the prices are: the oldest Auction House price the row used (AH:GetPriceAge)
-- Recipes: only the ones this character knows (VoidProf's recipe cache, read from the profession window) in
-- professions it still has. Consumables (flasks, elixirs, potions, oils, buff food...) are a filter on the game's
-- own recipe category, captured with the recipe (Core.lua), else Blizzard's Forever recipe data (ForeverRecipes.lua).
-- Worked out when the tab opens or on Refresh, never on item data events.
----------------------------------------------------------------------
local _, ns = ...
ns = ns or {}
VoidProf = VoidProf or {}
local F = {}
VoidProf.Profit = F

-- Blizzard's skill line ids (ForeverRecipes.lua rows start with one)
local LINE = { Alchemy = 171, Blacksmithing = 164, Cooking = 185, Enchanting = 333, Engineering = 202,
    ["First Aid"] = 129, Leatherworking = 165, Tailoring = 197, Mining = 186 }
-- professions without a recipe list
local GATHER = { Herbalism = true, Skinning = true, Fishing = true, Archaeology = true }
-- a class's own recipe window (rogues' Poisons): not in the game's profession list, still yours
local CLASS_SKILL = { Poisons = true }
-- the game's category names that are consumables (lowercase pieces): Forever's "Flasks", "Elixirs", "Potions",
-- "Recovery Potions", "Draughts", "Weapon Oils", "Wizard Oils", "Weapon Stones", "Agility Food" ... "Explosives",
-- "Bandages"; retail's "Phials", "Cauldrons"
local CONSUMABLE = { "flask", "elixir", "potion", "draught", "oil", "food", "drink", "weapon stone", "explosive",
    "bandage", "phial", "cauldron" }
F.CONSUMABLE = CONSUMABLE

local AH_CUT = 0.05   -- the Auction House's cut until VoidAH has learned it from your sales

----------------------------------------------------------------------
-- Small helpers
----------------------------------------------------------------------
function F.AHLoaded()
    return (VoidAH_Price ~= nil) and true or false
end

-- the cut, and whether VoidAH measured it from your own sales (else the 5% faction-house cut)
local function CutRate()
    local M = rawget(_G, "VoidAH_Money")
    if M and M.CutRate then
        local ok, r, learned = pcall(M.CutRate)
        if ok and type(r) == "number" and r >= 0 and r < 1 then return r, learned and true or false end
    end
    return AH_CUT, false
end
F.CutRate = CutRate

local function CutText()
    local r, learned = CutRate()
    return ("the %d%% AH cut%s"):format(math.floor(r * 100 + 0.5), learned and "" or " (not measured from your sales yet)")
end
F.CutText = CutText

local function AHdb() return VoidUI and VoidUI.AH end

-- seconds since VoidAH last saw this item's Auction House price (nil = never)
local function PriceAge(id)
    local AH = AHdb()
    if not (AH and AH.GetPriceAge) then return nil end
    local ok, a = pcall(AH.GetPriceAge, AH, id)
    return ok and type(a) == "number" and a or nil
end

local function ItemName(id)
    if not id then return "?" end
    local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if n then return n end
    local items = VoidProf.ProfessionData and VoidProf.ProfessionData.items
    return items and items[id] and items[id][1] or ("item " .. id)
end
F.ItemName = ItemName

-- copper, short: 12g 34s / 34s 56c / 56c (the list's narrow columns)
function F.Short(c)
    if not c then return "" end
    c = math.floor(math.abs(c) + 0.5) * (c < 0 and -1 or 1)
    local neg = c < 0   -- after rounding: a loss under half a copper is "0c", not "-0c" (live 12-10)
    c = math.abs(c)
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local t
    if g >= 100 then t = g .. "g"
    elseif g > 0 then t = ("%dg %02ds"):format(g, s)
    elseif s > 0 then t = ("%ds %02dc"):format(s, k)
    else t = k .. "c" end
    return neg and ("-" .. t) or t
end

local function Money(c)
    local P = VoidProf.Planner
    local neg = c < 0
    local s = P and P.Money and P.Money(math.abs(c)) or F.Short(math.abs(c))
    return neg and ("-" .. s) or s
end

function F.AgeText(sec)
    if not sec then return "" end
    if sec < 3600 then return "<1h" end
    if sec < 2 * 86400 then return math.floor(sec / 3600) .. "h" end
    return math.floor(sec / 86400) .. "d"
end

----------------------------------------------------------------------
-- Which recipes: the ones you know, in professions you still have
----------------------------------------------------------------------
-- your professions' names now (nil = the game didn't say: then every cached one counts)
function F.Held()
    if not (GetProfessions and GetProfessionInfo) then return nil end
    local raw = { GetProfessions() }
    local held = {}
    for i = 1, 8 do
        local idx = raw[i]
        if idx then
            local name = GetProfessionInfo(idx)
            if name then held[name] = true end
        end
    end
    return held   -- (empty: no professions, so none of the cached ones count)
end

local foreverCat
-- the recipe's category: the game's own name captured with it, else Blizzard's Forever recipe data
function F.Category(prof, r)
    if r.cat then return r.cat end
    if not foreverCat then
        foreverCat = {}
        for _, x in ipairs(ns.ForeverRecipes or {}) do
            if x[2] and x[6] then foreverCat[x[1] .. "|" .. x[2]:lower()] = x[6] end
        end
    end
    local line = LINE[prof]
    return line and r.name and foreverCat[line .. "|" .. r.name:lower()] or nil
end

function F.IsConsumable(cat)
    if not cat then return false end
    cat = cat:lower()
    for _, k in ipairs(CONSUMABLE) do
        if cat:find(k, 1, true) then return true end
    end
    return false
end

-- a reagent the craft needs (optional / finishing slots cost nothing unless you add them; VoidAH's Crafting
-- deals use the same rule)
local function Needed(g)
    if g.required == true then return true end
    if g.required == false then return false end
    return g.reagentType == nil or g.reagentType == 1
end

----------------------------------------------------------------------
-- The numbers for one recipe
----------------------------------------------------------------------
-- What one of `id` sells for: copper each, how ("ah" / "vendor"), and what it's from
-- { listing, sold = { units, median } (14 days), vend }. nil = no price seen.
function F.Sells(id)
    local P = VoidProf.Planner
    local vend, sold = 0, nil
    if P and P.Resale then
        local v, _, _, s = P.Resale(id)
        vend, sold = v or 0, s
    end
    local listing
    if VoidAH_Price then
        local p, src = VoidAH_Price(id)
        if src == "ah" and type(p) == "number" and p > 0 then listing = p end
    end
    local info = { listing = listing, sold = sold, vend = vend }
    local ah
    if listing then
        -- never above what it was seen selling for: a listing is what someone hopes to get
        local med = sold and sold.median
        ah = (med and med < listing and med or listing) * (1 - CutRate())
    end
    if ah and ah >= vend then return ah, "ah", info end
    if vend > 0 then return vend, "vendor", info end
    return nil, nil, info
end

-- One known recipe -> a row, or nil and why ("nosell": nothing to sell, an enchant; "unread": its materials
-- aren't in the cache yet).
function F.Eval(prof, r)
    if not (r.reagents and #r.reagents > 0) then return nil, "unread" end
    if not (r.output and r.output > 0) then return nil, "nosell" end
    local WM = VoidProf.WindowMarks
    local MatPrice = WM and WM.MatPrice
    local row = { id = r.id, name = r.name or ItemName(r.output), prof = prof, product = r.output, mats = {}, cost = 0 }
    row.cat = F.Category(prof, r)
    row.cons = F.IsConsumable(row.cat)
    -- how many a craft makes: the game's min and max (the middle when they differ, said so in the hover)
    row.outMin, row.outMax = r.outMin or 1, r.outMax or r.outMin or 1
    row.qty = (row.outMin + row.outMax) / 2
    for _, g in ipairs(r.reagents) do
        if Needed(g) then
            local n = g.qty or 1
            local opts = (g.allOptions and #g.allOptions > 0) and g.allOptions or { g.itemID }
            local best, bestID, bestSrc, bestV
            for _, id in ipairs(opts) do
                local p, src, v
                if MatPrice then p, src, v = MatPrice(id) end
                if p and (not best or p < best) then best, bestID, bestSrc, bestV = p, id, src, v end
            end
            local id = bestID or g.itemID
            local m = { id = id, n = n, price = best, src = bestSrc, vendor = bestV }
            row.mats[#row.mats + 1] = m
            if best then
                row.cost = row.cost + n * best
                -- an AH price has an age; a vendor's (VoidGPS or a merchant you visited) is its fixed price
                if bestSrc == "ah" and not bestV then
                    m.age = PriceAge(id)
                    if m.age and (not row.age or m.age > row.age) then row.age = m.age end
                end
            elseif not row.missing then
                row.missing = id
            end
        end
    end
    local each, how, info = F.Sells(r.output)
    row.sellInfo = info
    if each then
        row.each, row.how = each, how
        row.value = each * row.qty
        if how == "ah" then
            local a = PriceAge(r.output)
            row.sellAge = a
            if a and (not row.age or a > row.age) then row.age = a end
        end
    else
        row.noSell = true   -- no Auction House price seen and no vendor price
    end
    if not row.missing and not row.noSell then row.profit = row.value - row.cost end
    return row
end

-- every known recipe of the professions you have: rows (best profit first, unpriced last) and
-- { profs = { names with recipes }, unread = { held crafting professions with no recipe cache }, nosell = n }
function F.Rows()
    local P = VoidProf.Planner
    if P and P.ResetResale then P.ResetResale() end   -- fresh sales with each look (WindowMarks does the same)
    F.pace = {}
    local caches = VoidProf.ProfCache and VoidProf:ProfCache() or {}
    local held = F.Held()
    local rows, stats = {}, { profs = {}, unread = {}, nosell = 0, gone = {} }
    for prof, cache in pairs(caches) do
        if type(prof) ~= "string" or prof == "" then
            -- a window the game gave no profession name (seen in a Forever cache, 2026-12-10: copies of other
            -- professions' recipes): skipped, its recipes are listed under their own profession
        elseif held and not held[prof] and not CLASS_SKILL[prof] then
            stats.gone[#stats.gone + 1] = prof   -- a profession you dropped: its old recipes don't count
        else
            local any = false
            for _, r in pairs(cache.recipes or {}) do
                if type(r) == "table" then
                    local row, why = F.Eval(prof, r)
                    if row then rows[#rows + 1] = row; any = true
                    elseif why == "nosell" then stats.nosell = stats.nosell + 1 end
                end
            end
            if any then stats.profs[#stats.profs + 1] = prof end
        end
    end
    for prof in pairs(held or {}) do
        if not GATHER[prof] and not caches[prof] then stats.unread[#stats.unread + 1] = prof end
    end
    table.sort(stats.profs)
    table.sort(stats.unread)
    table.sort(stats.gone)
    table.sort(rows, function(a, b)
        if (a.profit ~= nil) ~= (b.profit ~= nil) then return a.profit ~= nil end
        if a.profit and b.profit and a.profit ~= b.profit then return a.profit > b.profit end
        if a.name ~= b.name then return (a.name or "") < (b.name or "") end
        return (a.id or 0) < (b.id or 0)
    end)
    return rows, stats
end

-- show = "cons" (consumables) / "all"; prof = one profession or nil
function F.Filter(rows, show, prof)
    local out = {}
    for _, r in ipairs(rows) do
        if (show ~= "cons" or r.cons) and (not prof or r.prof == prof) then out[#out + 1] = r end
    end
    return out
end

-- How fast it sells here: units an hour and VoidAH's info ({ units, sales, hours, few }), from its measured
-- sales; nil = VoidAH's scans haven't watched this house long enough. Asked per row shown, remembered per look.
function F.Pace(id)
    F.pace = F.pace or {}
    local m = F.pace[id]
    if m ~= nil then
        if m then return m[1], m[2] end
        return nil
    end
    local AH = AHdb()
    local rate, info
    if AH and AH.SellPace then
        local ok, r, i = pcall(AH.SellPace, AH, id)
        if ok and type(r) == "number" and type(i) == "table" then rate, info = r, i end
    end
    F.pace[id] = rate and { rate, info } or false
    return rate, info
end

-- the list's "Sells" cell: "12/day", "<1/day", "none", "" (no data)
function F.PaceText(id)
    local rate, info = F.Pace(id)
    if not rate then return "", nil end
    if (info.units or 0) <= 0 then return "none", "none" end
    local day = rate * 24
    -- 1,000 and up as "10.4k/day": the column is narrow ("10391/d..." was cut off live 12-10)
    local t = day >= 999.5 and (("%.1fk/day"):format(day / 1000)) or day >= 1 and (math.floor(day + 0.5) .. "/day")
        or "<1/day"
    return t, info.few and "few" or "ok"
end

----------------------------------------------------------------------
-- The hover: what the numbers are made of
----------------------------------------------------------------------
function F.Tooltip(owner, row)
    local tip = GameTooltip
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    tip:AddLine(row.name or "?")
    tip:AddLine(row.prof .. (row.cat and (" - " .. row.cat) or ""), 0.6, 0.6, 0.65)
    for _, m in ipairs(row.mats) do
        local left = ("%d x %s"):format(m.n, ItemName(m.id))
        if m.price then
            tip:AddDoubleLine(left, Money(m.n * m.price), 0.85, 0.85, 0.85, 1, 1, 1)
            local where
            if m.vendor and m.vendor.name then
                where = ("    vendor: %s%s"):format(m.vendor.name, m.vendor.zone and (", " .. m.vendor.zone) or "")
            elseif m.src == "vendor" then
                where = "    a merchant you visited"
            else
                where = "    Auction House" .. (m.age and (", seen " .. F.AgeText(m.age) .. " ago") or "")
            end
            tip:AddLine(where, 0.55, 0.6, 0.7)
        else
            tip:AddDoubleLine(left, "no price seen", 0.85, 0.85, 0.85, 1, 0.55, 0.1)
        end
    end
    tip:AddDoubleLine("Materials", row.missing and "?" or Money(row.cost), 1, 0.82, 0, 1, 1, 1)
    local qty = math.floor((row.qty or 1) * 10 + 0.5) / 10
    local info = row.sellInfo or {}
    if row.noSell then
        tip:AddDoubleLine("Sells for", "no price seen", 1, 0.82, 0, 1, 0.55, 0.1)
        tip:AddLine("No Auction House price for what it makes yet, and no vendor buys it: scan in VoidAH.", 0.7, 0.7, 0.7, true)
    else
        local each = row.each or 0
        tip:AddDoubleLine(qty ~= 1 and ("Sells for: makes %s x %s"):format(qty, Money(each)) or "Sells for", Money(row.value or 0),
            1, 0.82, 0, 1, 1, 1)
        if row.outMin and row.outMax and row.outMin ~= row.outMax then
            tip:AddLine(("    a craft makes %d to %d: counted as %s, the middle"):format(row.outMin, row.outMax, qty), 0.55, 0.6, 0.7, true)
        end
        if row.how == "ah" then
            local parts = { ("listed at %s"):format(Money(info.listing or 0)) }
            if info.sold and info.sold.median then
                parts[#parts + 1] = ("seen selling at %s"):format(Money(info.sold.median))
            end
            tip:AddLine(("    Auction House: %s, after %s%s"):format(table.concat(parts, ", "),
                CutText(), row.sellAge and ("; seen " .. F.AgeText(row.sellAge) .. " ago") or ""),
                0.55, 0.6, 0.7, true)
            -- a listing is what a seller hopes for: say so when VoidAH watches sales and saw none
            local P = VoidProf.Planner
            if not info.sold and P and P.SalesTracked and P.SalesTracked() then
                tip:AddLine("    None seen selling in the last 14 days: the listing price may not sell.", 1, 0.55, 0.1, true)
            end
        else
            tip:AddLine(info.listing and "    a vendor pays more than the Auction House" or "    vendor price (no Auction House price seen)",
                0.55, 0.6, 0.7, true)
        end
    end
    if row.profit then
        local r, g = row.profit >= 0 and 0.25 or 0.95, row.profit >= 0 and 0.9 or 0.3
        tip:AddDoubleLine(row.profit >= 0 and "Profit a craft" or "Loss a craft", Money(math.abs(row.profit)), 1, 1, 1, r, g, 0.3)
    else
        tip:AddDoubleLine("Profit a craft", "no price seen", 1, 1, 1, 1, 0.55, 0.1)
        if row.missing then
            tip:AddLine(("No price for %s yet: scan in VoidAH."):format(ItemName(row.missing)), 0.7, 0.7, 0.7, true)
        end
    end
    -- how fast it sells: only what VoidAH's scans saw sell
    local rate, pinfo = F.Pace(row.product)
    if not rate then
        tip:AddLine("Sale speed: not known yet (VoidAH learns it from full scans a little apart).", 0.6, 0.6, 0.65, true)
    elseif (pinfo.units or 0) <= 0 then
        tip:AddLine(("Sale speed: none seen selling in %d hours of VoidAH's scans (7 days)."):format(math.floor(pinfo.hours or 0)),
            1, 0.55, 0.1, true)
    else
        tip:AddLine(("Sale speed: %d seen selling in %d hours of VoidAH's scans (7 days), about %s a day%s."):format(
            pinfo.units, math.floor(pinfo.hours or 0), (rate * 24 >= 1) and tostring(math.floor(rate * 24 + 0.5)) or "under 1",
            pinfo.few and "; only a few sales, so a rough number" or ""), 0.7, 0.85, 0.7, true)
        tip:AddLine("(Counted from listings gone between two scans: a cancelled listing can look like a sale.)", 0.5, 0.5, 0.55, true)
    end
    tip:Show()
end

----------------------------------------------------------------------
-- The tab in VoidProf's window
----------------------------------------------------------------------
local tab
local ROW_H = 18
-- { header, x, width, justify }
local COLS = {
    { "Recipe", 0, 180, "LEFT" }, { "Materials", 184, 64, "RIGHT" }, { "Sells for", 252, 64, "RIGHT" },
    { "Profit", 320, 72, "RIGHT" }, { "Sells", 396, 56, "RIGHT" }, { "Prices", 456, 40, "RIGHT" },
}

local function Settings()
    VoidProfCharDB = VoidProfCharDB or {}
    VoidProfCharDB.profit = VoidProfCharDB.profit or {}
    return VoidProfCharDB.profit
end
F.Settings = Settings

local function Font(fs, size, flags)
    if VoidUI and VoidUI.SetFont then VoidUI:SetFont(fs, size, flags or "") end
end

local function FlatButton(parent, w, h, text, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    b.bg = bg
    local fs = b:CreateFontString(nil, "OVERLAY")
    Font(fs, 10)
    fs:SetPoint("CENTER")
    fs:SetText(text)
    b.text = fs
    b:SetScript("OnClick", onClick)
    function b:SetOn(on)
        self.on = on
        self.bg:SetColorTexture(on and 0.12 or 0.13, on and 0.30 or 0.13, on and 0.36 or 0.15, 1)
        self.text:SetTextColor(on and 1 or 0.75, on and 1 or 0.75, on and 1 or 0.78)
    end
    b:SetScript("OnEnter", function(self) self.bg:SetColorTexture(0.2, 0.24, 0.3, 1) if self.tip then self.tip(self) end end)
    b:SetScript("OnLeave", function(self) self:SetOn(self.on) GameTooltip:Hide() end)
    b:SetOn(false)
    return b
end

local function Paint()
    if not tab then return end
    local view = tab.view or {}
    local maxOff = math.max(0, #view - #tab.rows)
    if tab.offset > maxOff then tab.offset = maxOff end
    for i, line in ipairs(tab.rows) do
        local row = view[tab.offset + i]
        line.row = row
        if row then
            local c = line.c
            local q = math.floor((row.qty or 1) * 10 + 0.5) / 10
            c[1]:SetText((row.cons and "|cffffd200" or "|cffe6e6e6") .. (row.name or "?") .. "|r"
                .. (q ~= 1 and (" |cff888888x" .. q .. "|r") or ""))
            c[2]:SetText(row.missing and "|cffff8c1a?|r" or F.Short(row.cost))
            c[3]:SetText(row.noSell and "|cffff8c1a?|r" or ((row.how == "vendor" and "|cff9a9aa6" or "") .. F.Short(row.value) .. (row.how == "vendor" and " v|r" or "")))
            if row.profit then
                c[4]:SetText((row.profit > -0.5 and "|cff40e650" or "|cffff4040") .. F.Short(row.profit) .. "|r")
            else
                c[4]:SetText("|cff8c8c9eno price seen|r")
            end
            local pt, pk = F.PaceText(row.product)
            c[5]:SetText(pk == "none" and ("|cffff8c1a" .. pt .. "|r") or pk == "few" and ("|cffb0b0b0" .. pt .. "|r") or pt)
            local stale = row.age and row.age > 86400
            c[6]:SetText((stale and "|cffff8c1a" or "|cff9a9aa6") .. F.AgeText(row.age) .. "|r")
            line:Show()
            if GameTooltip:IsOwned(line) then F.Tooltip(line, row) end
        else
            line:Hide()
        end
    end
    tab.count:SetText(#view > 0 and ("%d-%d of %d"):format(tab.offset + 1, math.min(#view, tab.offset + #tab.rows), #view) or "")
end

local function ApplyFilter()
    local s = Settings()
    local show = s.show
    if show == nil then
        -- first look: consumables when you know any (raids opened 2026-12-09), else everything
        show = "all"
        for _, r in ipairs(tab.all or {}) do if r.cons then show = "cons"; break end end
    end
    local prof = s.prof
    if prof then
        local found = false
        for _, p in ipairs(tab.stats and tab.stats.profs or {}) do if p == prof then found = true end end
        if not found then prof = nil end
    end
    tab.view = F.Filter(tab.all or {}, show, prof)
    tab.cons:SetOn(show == "cons")
    tab.everything:SetOn(show == "all")
    tab.prof.text:SetText(prof or "All professions")
    tab.offset = 0
    Paint()
end

function F:BuildTab(parent)
    local W = math.max(512, (parent.GetWidth and parent:GetWidth() or 540) - 28)
    local title = parent:CreateFontString(nil, "OVERLAY")
    Font(title, 14, "OUTLINE")
    title:SetPoint("TOPLEFT", 14, -10)
    local P = VoidUI and VoidUI.palette
    if P and P.accent then title:SetTextColor(P.accent[1], P.accent[2], P.accent[3]) end
    title:SetText("Craft for profit")
    local sub = parent:CreateFontString(nil, "OVERLAY")
    Font(sub, 10)
    sub:SetPoint("TOPLEFT", 14, -28)
    sub:SetWidth(W)
    sub:SetJustifyH("LEFT")
    sub:SetTextColor(0.78, 0.78, 0.82)
    local cons = FlatButton(parent, 96, 20, "Consumables", function() Settings().show = "cons"; ApplyFilter() end)
    cons:SetPoint("TOPLEFT", 14, -58)
    cons.tip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Consumables")
        GameTooltip:AddLine("Recipes in the game's flask, elixir, potion, oil, sharpening stone, food, drink, explosive and bandage categories. Yellow names in the list.", 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end
    local everything = FlatButton(parent, 80, 20, "Everything", function() Settings().show = "all"; ApplyFilter() end)
    everything:SetPoint("LEFT", cons, "RIGHT", 4, 0)
    local prof = FlatButton(parent, 130, 20, "All professions", function()
        -- cycles: all -> each profession -> all
        local s, list = Settings(), tab.stats and tab.stats.profs or {}
        local nextP
        if not s.prof then nextP = list[1]
        else
            for i, p in ipairs(list) do if p == s.prof then nextP = list[i + 1] end end
        end
        s.prof = nextP
        ApplyFilter()
    end)
    prof:SetPoint("LEFT", everything, "RIGHT", 4, 0)
    prof.tip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Click: the next profession (then all again)")
        GameTooltip:Show()
    end
    local again = FlatButton(parent, 70, 20, "Refresh", function() F:RefreshTab() end)
    again:SetPoint("TOPRIGHT", parent, "TOPLEFT", 14 + W, -58)
    again.tip = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Work it out again with VoidAH's newest prices")
        GameTooltip:Show()
    end
    -- the headers
    local head = CreateFrame("Frame", nil, parent)
    head:SetPoint("TOPLEFT", 14, -86)
    head:SetSize(W, 16)
    local hb = head:CreateTexture(nil, "BACKGROUND")
    hb:SetAllPoints()
    hb:SetColorTexture(0.1, 0.1, 0.12, 0.9)
    for _, c in ipairs(COLS) do
        local fs = head:CreateFontString(nil, "OVERLAY")
        Font(fs, 9, "OUTLINE")
        fs:SetPoint("LEFT", c[2] + 2, 0)
        fs:SetWidth(c[3])
        fs:SetJustifyH(c[4])
        fs:SetText("|cffaaaaaa" .. c[1] .. "|r")
    end
    -- the rows
    local list = CreateFrame("Frame", nil, parent)
    list:SetPoint("TOPLEFT", 14, -104)
    list:SetPoint("BOTTOMRIGHT", parent, "BOTTOMLEFT", 14 + W, 34)
    list:EnableMouseWheel(true)
    local h = (parent.GetHeight and parent:GetHeight() or 594)
    if not h or h <= 0 then h = 594 end
    local n = math.max(8, math.floor((h - 104 - 34) / ROW_H))
    local rows = {}
    for i = 1, n do
        local line = CreateFrame("Button", nil, list)
        line:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        line:SetSize(W, ROW_H)
        local hl = line:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.06)
        if i % 2 == 0 then
            local z = line:CreateTexture(nil, "BACKGROUND")
            z:SetAllPoints()
            z:SetColorTexture(1, 1, 1, 0.025)
        end
        line.c = {}
        for k, c in ipairs(COLS) do
            local fs = line:CreateFontString(nil, "OVERLAY")
            Font(fs, 10)
            fs:SetPoint("LEFT", c[2] + 2, 0)
            fs:SetWidth(c[3])
            fs:SetJustifyH(c[4])
            fs:SetWordWrap(false)
            line.c[k] = fs
        end
        line:SetScript("OnEnter", function(self) if self.row then F.Tooltip(self, self.row) end end)
        line:SetScript("OnLeave", function() GameTooltip:Hide() end)
        line:Hide()
        rows[i] = line
    end
    list:SetScript("OnMouseWheel", function(_, d)
        tab.offset = math.max(0, tab.offset - d * 3)
        Paint()
    end)
    local count = parent:CreateFontString(nil, "OVERLAY")
    Font(count, 9)
    count:SetPoint("BOTTOMRIGHT", parent, "BOTTOMLEFT", 14 + W, 18)
    count:SetTextColor(0.6, 0.6, 0.65)
    local hint = parent:CreateFontString(nil, "OVERLAY")
    Font(hint, 9)
    hint:SetPoint("BOTTOMLEFT", 14, 4)
    hint:SetWidth(W)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(0.55, 0.55, 0.6)
    hint:SetText("Hover a row for the numbers. Sells: seen selling a day in VoidAH's scans. Prices: age of the oldest AH price used. \"v\" = a vendor price.")
    tab = { parent = parent, sub = sub, cons = cons, everything = everything, prof = prof, rows = rows, count = count,
        offset = 0, all = {}, view = {} }
    parent._profit = tab
end

function F:RefreshTab()
    if not tab then return end
    if not F.AHLoaded() then
        tab.all, tab.stats = {}, { profs = {}, unread = {}, gone = {}, nosell = 0 }
        tab.sub:SetText("|cffff8c1aNeeds VoidAH (the Auction House addon): its scans are the prices this list uses.|r")
        ApplyFilter()
        return
    end
    local rows, stats = F.Rows()
    tab.all, tab.stats = rows, stats
    local AH = AHdb()
    local last = AH and AH.GetLastFullScan and AH:GetLastFullScan() or 0
    local scan = (last and last > 0) and ("last full scan " .. F.AgeText(time() - last) .. " ago") or "no full scan yet"
    local text
    if #rows == 0 and #stats.unread == 0 then
        text = "Open each of your profession windows once: VoidProf then knows your recipes."
    else
        local priced = 0
        for _, r in ipairs(rows) do if r.profit then priced = priced + 1 end end
        text = ("Recipes you know, best profit a craft first: %d priced, %d with no price seen. Prices: VoidAH (%s); sells for = after %s."):format(
            priced, #rows - priced, scan, CutText())
        if #stats.unread > 0 then
            text = text .. "  |cffff8c1aOpen once: " .. table.concat(stats.unread, ", ") .. ".|r"
        end
    end
    tab.sub:SetText(text)
    ApplyFilter()
end
