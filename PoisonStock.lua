----------------------------------------------------------------------
-- VoidProf PoisonStock — one click at the poison vendor buys exactly the mats that top every poison you carry up to
-- one full stack (WoW Forever, rogues).
--
-- The user, 2026-12-05: "i have to buy stacks at the vendor, i have to figure out what i need, calculate how much of
-- each to buy and i want just 1 stack of each i carry so trying to do the calculations on that is tiring".
--
--   Which poisons: Instant, Deadly, Wound and Crippling from the start (PS.DEFAULT). Right-click the button to tick /
--                  untick one (Mind-numbing, or one you never use).
--   Which rank:    the highest rank you know, from your own Poisons window (VoidProf's recipe cache: open Poisons once).
--   How many:      one stack of it (the game's stack size) minus what's in your bags, in crafts.
--   Mats:          those crafts' reagents from the same recipes, minus the mats already in your bags.
-- At a merchant who sells any of them a button shows the total. A click opens a box with every item and the total;
-- Yes buys at most that (and no more than you still need then), one buy every 0.3 s, the button locked ("Buying...")
-- until the items are in your bags (12-05: the first live buy got more than he expected; cause not measured), then says
-- what arrived and what did not. Each run is logged in VoidProfCharDB.poisonLog (last 10). Gold only, never tokens. Then
-- make them in the Poisons window. Kept per character in VoidProfCharDB.poisonStock = { [family] = true / false }.
----------------------------------------------------------------------
if (select(4, GetBuildInfo()) or 0) >= 100000 then return end   -- WoW Forever only (retail poisons have no mats)

local _, ns = ...   -- ns.Move (VoidMove.lua)
VoidProf = VoidProf or {}
local PS = {}
VoidProf.PoisonStock = PS

local A = { 0, 0.78, 1 }
local FONT = "Fonts\\FRIZQT__.TTF"
local ROMAN = { I = 1, II = 2, III = 3, IV = 4, V = 5, VI = 6, VII = 7, VIII = 8, IX = 9, X = 10 }

local function money(c)
    c = math.floor(c + 0.5)
    local g, s, cp = math.floor(c / 10000), math.floor((c % 10000) / 100), c % 100
    if g > 0 then return ("%dg %ds %dc"):format(g, s, cp) end
    if s > 0 then return ("%ds %dc"):format(s, cp) end
    return cp .. "c"
end

-- "Deadly Poison IV" -> "Deadly Poison", 4; "Deadly Poison" -> "Deadly Poison", 1
function PS.Family(name)
    local fam, r = name:match("^(.-) ([IVX]+)$")
    if fam and ROMAN[r] then return fam, ROMAN[r] end
    return name, 1
end

local function bagCount(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id, false) or 0 end
    return GetItemCount and GetItemCount(id) or 0
end

-- an item the client never loaded (Deadly Poison IV, none ever on him) must not stop the rest: every call guarded
local function maxStack(id)
    local n
    if C_Item and C_Item.GetItemMaxStackSizeByID then
        local ok, v = pcall(C_Item.GetItemMaxStackSizeByID, id)
        if ok and type(v) == "number" and v > 0 then n = v end
    end
    if not n then
        local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        if info then
            local ok, v = pcall(function() return select(8, info(id)) end)
            if ok and type(v) == "number" and v > 0 then n = v end
        end
    end
    if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return n
end

-- the four every rogue keeps on him (the user, 12-05: "i always want 20 ... of each of the 4 main poisons i always use");
-- Mind-numbing and the rest only when ticked
PS.DEFAULT = { ["Instant Poison"] = true, ["Deadly Poison"] = true, ["Wound Poison"] = true, ["Crippling Poison"] = true }

local function stockDB()
    VoidProfCharDB = VoidProfCharDB or {}
    VoidProfCharDB.poisonStock = VoidProfCharDB.poisonStock or {}
    local db = VoidProfCharDB.poisonStock
    -- a main poison missing from the list is added; one you unticked (false) stays off. (The first build on 12-05 made
    -- the list from the bags: his had Instant / Crippling / Wound and no Deadly, and Deadly never came.)
    for fam, on in pairs(PS.DEFAULT) do
        if db[fam] == nil then db[fam] = on end
    end
    return db
end

-- the poison recipes you know, from your own Poisons window: family -> best recipe; output item -> family
function PS.Known()
    local best, byItem = {}, {}
    for _, prof in pairs(VoidProf.ProfCache and VoidProf:ProfCache() or {}) do
        for _, r in pairs(type(prof) == "table" and prof.recipes or {}) do
            if type(r) == "table" and type(r.name) == "string" and r.name:find("Poison", 1, true) and r.output
                and type(r.reagents) == "table" and #r.reagents > 0 then
                local fam, rank = PS.Family(r.name)
                byItem[r.output] = fam
                local b = best[fam]
                if not b or rank > b.rank then best[fam] = { rank = rank, recipe = r, name = r.name } end
            end
        end
    end
    return best, byItem
end

-- what to make and which mats to buy: { make = { {name, item, have, target, crafts} }, need = { [itemID] = n },
-- loading = true when a stack size isn't known yet }
function PS.Plan()
    local best = PS.Known()
    local db = stockDB()
    local out = { make = {}, need = {} }
    local fams = {}
    for fam, on in pairs(db) do if on and best[fam] then fams[#fams + 1] = fam end end
    table.sort(fams)
    local total = {}
    for _, fam in ipairs(fams) do
        local r = best[fam].recipe
        local stack = maxStack(r.output)
        if not stack then
            out.loading = true
        else
            local have = bagCount(r.output)
            local per = math.max(1, r.outMin or 1)
            local crafts = math.max(0, math.ceil((stack - have) / per))
            if crafts > 0 then
                out.make[#out.make + 1] = { name = best[fam].name, item = r.output, have = have, target = stack, crafts = crafts, makes = crafts * per }
                for _, g in ipairs(r.reagents) do
                    if g.itemID and (g.qty or 0) > 0 then total[g.itemID] = (total[g.itemID] or 0) + crafts * g.qty end
                end
            end
        end
    end
    for id, n in pairs(total) do
        local left = n - bagCount(id)
        if left > 0 then out.need[id] = left end
    end
    return out
end

-- what this merchant sells of the plan's mats (gold only): { {index, id, name, items, per, buys, price} }, cost
local function offers(plan)
    local out, cost = {}, 0
    for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        local id = GetMerchantItemID and GetMerchantItemID(i)
        local n = id and plan.need[id] or 0
        if n > 0 then
            local name, price, per, avail, ext
            local ok, info = pcall(C_MerchantFrame and C_MerchantFrame.GetItemInfo, i)
            if ok and type(info) == "table" then
                name, price, per, avail, ext = info.name, info.price, info.stackCount, info.numAvailable, info.hasExtendedCost
            elseif GetMerchantItemInfo then
                local nm, _, p, q, a, _, _, x = GetMerchantItemInfo(i)
                name, price, per, avail, ext = nm, p, q, a, x
            end
            per = math.max(1, per or 1)
            if not ext and (price or 0) > 0 then
                if avail and avail >= 0 then n = math.min(n, avail) end   -- limited stock: read as items (VoidGPS Errands)
                local buys = math.ceil(n / per)
                if buys > 0 then
                    out[#out + 1] = { index = i, id = id, name = name or ("item " .. id), items = buys * per, per = per, buys = buys, price = price }
                    cost = cost + buys * price
                end
            end
        end
    end
    return out, cost
end
PS.Offers = offers

local btn
-- one run at a time: { ordered = { [id] = {name, items, start} }, money, at, queue, waitUntil }
local pending
local holdUntil = 0   -- after a run with items missing: they may still land, so no new order for a moment

local function logRun(run)
    VoidProfCharDB = VoidProfCharDB or {}
    VoidProfCharDB.poisonLog = VoidProfCharDB.poisonLog or {}
    local log = VoidProfCharDB.poisonLog
    table.insert(log, 1, run)
    while #log > 10 do table.remove(log) end
end

local function finish(stopped)
    local run = pending
    pending = nil
    local got, short, unsent = {}, {}, {}
    local entry = { at = run.at, spent = run.money - GetMoney(), stopped = stopped or nil, items = {} }
    for id, o in pairs(run.ordered) do
        local arrived = math.min(bagCount(id) - o.start, o.sent)
        entry.items[id] = { name = o.name, ordered = o.items, sent = o.sent, arrived = arrived }
        if arrived > 0 then got[#got + 1] = arrived .. " " .. o.name end
        if arrived < o.sent then short[#short + 1] = (o.sent - arrived) .. " " .. o.name end
        if stopped and o.sent < o.items then unsent[#unsent + 1] = (o.items - o.sent) .. " " .. o.name end
    end
    logRun(entry)
    table.sort(got)
    VoidProf:Print(("Bought %s (%s)."):format(#got > 0 and table.concat(got, ", ") or "nothing", money(entry.spent)))
    if #short > 0 then
        holdUntil = GetTime() + 10
        table.sort(short)
        VoidProf:Print("Did not arrive: " .. table.concat(short, ", ") ..
            (stopped and " (the vendor window closed)." or ". Click the button again for the rest."))
    end
    if #unsent > 0 then
        table.sort(unsent)
        VoidProf:Print("Stopped, the vendor window closed. Not bought: " .. table.concat(unsent, ", ") .. ".")
    end
    local make = {}
    for _, m in ipairs(run.make) do make[#make + 1] = m.makes .. " " .. m.name end
    if #make > 0 then VoidProf:Print("Now make " .. table.concat(make, ", ") .. " in your Poisons window.") end
    local shared = PS.SharedNote(run.make)
    if shared then VoidProf:Print(shared) end
    PS.Refresh()
end

-- two poisons on the list using the same mat: the Poisons window counts all of it for each, so Create All on one eats
-- the other's (12-05: Deadly showed 23 makeable, Wound's Deathweed included)
function PS.SharedNote(make)
    local users = {}
    for _, m in ipairs(make or {}) do
        local r
        for _, b in pairs(PS.Known()) do if b.recipe.output == m.item then r = b.recipe end end
        for _, g in ipairs(r and r.reagents or {}) do
            local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(g.itemID)) or ("item " .. g.itemID)
            users[name] = users[name] or {}
            table.insert(users[name], m.name)
        end
    end
    local parts = {}
    for mat, list in pairs(users) do
        if #list > 1 and not mat:find("Vial", 1, true) then   -- vials: every poison takes one, no surprise there
            table.sort(list)
            parts[#parts + 1] = mat .. " is shared by " .. table.concat(list, " and ")
        end
    end
    if #parts == 0 then return nil end
    table.sort(parts)
    return "Make exactly those counts, not Create All: " .. table.concat(parts, "; ") .. "."
end

local function arrivedAll()
    for id, o in pairs(pending.ordered) do
        if bagCount(id) - o.start < o.sent then return false end
    end
    return true
end

-- one buy every 0.3 s (all at once, the vendor dropped some: 12-05), then wait up to 5 s for the bags to show them
local function step()
    if not pending then return end
    -- closed flag too: a vendor reopened between two timer ticks must not pick up the old order (Sol 12-06)
    if pending.closed or not (MerchantFrame and MerchantFrame:IsShown()) then finish(true) return end
    local q = table.remove(pending.queue, 1)
    if q then
        -- re-check before each buy: what's in the bags since the start (yours from anywhere) counts against the order
        local o = pending.ordered[q.id]
        local left = o.items - math.max(o.sent, bagCount(q.id) - o.start)
        if GetMerchantItemID(q.index) == q.id and left > 0 then
            if q.qty then
                local n = math.min(q.qty, left)
                BuyMerchantItem(q.index, n)
                o.sent = o.sent + n
            elseif left >= q.per then
                BuyMerchantItem(q.index)
                o.sent = o.sent + q.per
            end
        end
        C_Timer.After(0.3, step)
        return
    end
    pending.waitUntil = pending.waitUntil or (GetTime() + 5)
    if arrivedAll() or GetTime() >= pending.waitUntil then finish() return end
    C_Timer.After(0.25, step)
end

-- the Yes in the box: buy what it showed, capped by what you still need now (never more than either)
function PS.Start(shown)
    if pending or type(shown) ~= "table" then return end
    local cap = {}
    for _, o in ipairs(shown) do cap[o.id] = o.items end
    local plan = PS.Plan()
    local list = offers(plan)
    local run = { ordered = {}, queue = {}, money = GetMoney(), at = time(), make = plan.make }
    local cost = 0
    for _, o in ipairs(list) do
        local items = math.min(o.items, cap[o.id] or 0)
        local buys = math.floor(items / o.per)   -- whole bundles inside what the box showed
        if buys > 0 then
            items = buys * o.per
            cap[o.id] = cap[o.id] - items   -- the same item twice on the vendor shares one cap (Sol)
            local ord = run.ordered[o.id]
            if ord then ord.items = ord.items + items
            else run.ordered[o.id] = { name = o.name, items = items, start = bagCount(o.id), sent = 0 } end
            cost = cost + buys * o.price
            local maxS = (GetMerchantItemMaxStack and GetMerchantItemMaxStack(o.index)) or 1
            if o.per == 1 and maxS > 1 then
                local n = items
                while n > 0 do
                    local qn = math.min(n, maxS)
                    run.queue[#run.queue + 1] = { index = o.index, id = o.id, qty = qn }
                    n = n - qn
                end
            else
                for _ = 1, buys do run.queue[#run.queue + 1] = { index = o.index, id = o.id, per = o.per } end
            end
        end
    end
    if #run.queue == 0 then PS.Refresh() return end
    if cost > GetMoney() then VoidProf:Print("Not enough money for the poison mats (" .. money(cost) .. ").") return end
    pending = run
    PS.Refresh()
    step()
end

-- our own confirm box, not StaticPopup: Blizzard's popup ran its gamepad code tainted by us on Forever (12-05,
-- ADDON_ACTION_FORBIDDEN SetPreferredGamepadInteractTarget, VoidProf blamed)
local confirm
local function flatButton(parent, label, w)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 22)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.12, 0.12, 0.15, 1)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(A[1], A[2], A[3], 0.25)
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(FONT, 11, "OUTLINE")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    return b
end

function PS.Confirm(text, list)
    if not confirm then
        confirm = CreateFrame("Frame", "VoidProfPoisonConfirm", UIParent)
        confirm:SetSize(300, 160)
        confirm:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
        confirm:SetFrameStrata("DIALOG")
        confirm:EnableMouse(true)
        local bg = confirm:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.05, 0.05, 0.07, 0.97)
        local edge = confirm:CreateTexture(nil, "BORDER")
        edge:SetPoint("TOPLEFT"); edge:SetPoint("TOPRIGHT"); edge:SetHeight(2)
        edge:SetColorTexture(A[1], A[2], A[3], 1)
        confirm.text = confirm:CreateFontString(nil, "OVERLAY")
        confirm.text:SetFont(FONT, 12, "")
        confirm.text:SetPoint("TOPLEFT", 12, -12)
        confirm.text:SetPoint("TOPRIGHT", -12, -12)
        confirm.text:SetJustifyH("LEFT")
        confirm.buy = flatButton(confirm, "Buy", 120)
        confirm.buy:SetPoint("BOTTOMLEFT", 12, 10)
        confirm.cancel = flatButton(confirm, "Cancel", 120)
        confirm.cancel:SetPoint("BOTTOMRIGHT", -12, 10)
        confirm.buy:SetScript("OnClick", function()
            local l = confirm.list
            confirm.list = nil
            confirm:Hide()
            PS.Start(l)
        end)
        confirm.cancel:SetScript("OnClick", function() confirm.list = nil; confirm:Hide() end)
        if ns and ns.Move then ns.Move(confirm, { db = function() return VoidProfDB end, key = "poisonConfirm" }) end
        if UISpecialFrames then table.insert(UISpecialFrames, "VoidProfPoisonConfirm") end   -- Esc closes it
    end
    confirm.list = list
    confirm.text:SetText(text)
    confirm:SetHeight((confirm.text:GetStringHeight() or 100) + 56)
    confirm:Show()
end
PS.ConfirmFrame = function() return confirm end

-- the click: show exactly what it will buy and the total; nothing is bought before Yes
function PS.Buy()
    if pending then return end
    if GetTime() < holdUntil then
        VoidProf:Print("Wait a few seconds: some of the last order may still be on its way.")
        return
    end
    local list, cost = offers(PS.Plan())
    if #list == 0 then return end
    if cost > GetMoney() then VoidProf:Print("Not enough money for the poison mats (" .. money(cost) .. ").") return end
    local lines = {}
    for _, o in ipairs(list) do lines[#lines + 1] = o.items .. "  " .. o.name end
    PS.Confirm("Buy poison mats for one stack each?\n\n" .. table.concat(lines, "\n") .. "\n\nTotal: " .. money(cost), list)
end
PS.Busy = function() return pending ~= nil end
local function openMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    local best = PS.Known()
    local fams = {}
    for fam in pairs(best) do fams[#fams + 1] = fam end
    table.sort(fams)
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Keep one stack of:")
        for _, fam in ipairs(fams) do
            root:CreateCheckbox(best[fam].name,
                function() return stockDB()[fam] == true end,
                function() stockDB()[fam] = not (stockDB()[fam] == true); PS.Refresh() end)
        end
    end)
end

local function tooltip(self)
    local plan = PS.Plan()
    local list, cost = offers(plan)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Poisons: one stack of each", A[1], A[2], A[3])
    for _, m in ipairs(plan.make) do
        GameTooltip:AddDoubleLine(m.name, ("%d / %d  make %d"):format(m.have, m.target, m.makes), 1, 1, 1, 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Buys here:", 1, 0.82, 0)
    for _, o in ipairs(list) do GameTooltip:AddDoubleLine(o.name, o.items, 1, 1, 1, 1, 1, 1) end
    GameTooltip:AddDoubleLine("Total", money(cost), 1, 0.82, 0, 1, 1, 1)
    GameTooltip:AddLine("Click: shows the list and asks before buying", 0.6, 0.6, 0.6)
    GameTooltip:AddLine("Right-click: pick which poisons", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

function PS.Refresh()
    if not (MerchantFrame and MerchantFrame:IsShown()) then return end
    if not btn then
        btn = CreateFrame("Button", nil, MerchantFrame)
        btn:SetSize(200, 22)
        btn:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 4, -56)   -- under VoidGPS's errands button (-30)
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.05, 0.05, 0.07, 0.95)
        local edge = btn:CreateTexture(nil, "BORDER")
        edge:SetPoint("TOPLEFT"); edge:SetPoint("BOTTOMLEFT"); edge:SetWidth(2)
        edge:SetColorTexture(A[1], A[2], A[3], 1)
        local hl = btn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(A[1], A[2], A[3], 0.15)
        btn.text = btn:CreateFontString(nil, "OVERLAY")
        btn.text:SetFont(FONT, 11, "OUTLINE")
        btn.text:SetPoint("CENTER", 2, 0)
        btn:SetScript("OnClick", function(self, b)
            if b == "RightButton" then openMenu(self) else PS.Buy() end
        end)
        btn:SetScript("OnEnter", tooltip)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    -- an error here must show in BugSack, not just leave the button missing (12-05: it was missing, nothing said why)
    local ok, err = pcall(PS.Draw)
    if not ok then
        btn:Hide()
        geterrorhandler()(err)
    end
end

function PS.Draw()
    if pending then   -- a run is going: no second order on top of items still on their way
        btn.text:SetText("Buying poison mats...")
        btn:SetWidth(btn.text:GetStringWidth() + 20)
        btn:Show()
        return
    end
    local plan = PS.Plan()
    -- a stack size still loading (asked for at login, so rare): look once more in a second, no event loop (Sol 12-05)
    if plan.loading and not btn.retried then
        btn.retried = true
        C_Timer.After(1, PS.Refresh)
    end
    local list, cost = offers(plan)
    if #list == 0 then btn:Hide() return end
    btn.text:SetText(("Buy poison mats for 1 stack each (%s)"):format(money(cost)))
    btn:SetWidth(btn.text:GetStringWidth() + 20)
    btn:Show()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, e)
    if e == "PLAYER_LOGIN" then
        if select(2, UnitClass("player")) ~= "ROGUE" then return end
        ev:RegisterEvent("MERCHANT_SHOW")
        ev:RegisterEvent("MERCHANT_UPDATE")
        ev:RegisterEvent("MERCHANT_CLOSED")
        -- asks the game for the poisons' stack sizes now, so they're known at the vendor; after the events, so an
        -- error here can't leave the vendor button unhooked
        local ok, err = pcall(PS.Plan)
        if not ok then geterrorhandler()(err) end
    elseif e == "MERCHANT_CLOSED" then
        if btn then btn:Hide(); btn.retried = nil end
        if pending then pending.closed = true end   -- the next step ends the run, even if the vendor reopens first
        if confirm then confirm.list = nil; confirm:Hide() end   -- a Yes after the vendor closed must not buy
    elseif e == "MERCHANT_SHOW" then
        -- the next frame: MERCHANT_SHOW can reach us before Blizzard's own handler shows MerchantFrame (12-05: the
        -- diagnostic saw one call with the frame not shown yet, and no button)
        C_Timer.After(0, PS.Refresh)
    else
        PS.Refresh()
    end
end)
