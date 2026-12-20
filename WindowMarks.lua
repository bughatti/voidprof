-- VoidProf WindowMarks (WoW Forever): a money mark on every recipe in the GAME's own profession window, for players
-- who never open our tabs (the user, 2026-11-29). The game's recipe color keeps saying "skill point or not"; our mark
-- says only money; hovering it shows the numbers.
--   leveling (the recipe can give a point): gold per skill point = (mats - what the product brings back) / expected
--     points per craft, against the same number for VoidProf's own pick at your skill (the plan can be off: a recipe
--     that beats it is a clear-cut better way, and a sign our data is wrong there)
--       green  = makes money, or costs no more per point than our pick
--       orange = gives a point but costs more per point than our pick
--   no point to get (grey, or at your cap / 300): profit per craft: green = makes money, red = loses money
--   grey "?" = a material or the product has no price yet (run a VoidAH scan)
-- Prices are VoidAH's (a vendor good at its vendor); what the product brings back is what really SOLD in VoidAH's
-- scans after the 5% cut, else its vendor price (Planner.Resale). Mats you already own count at their price: using
-- them is not free, you could sell them.
-- On by default with VoidAH; without VoidAH there's nothing honest to show, so it's off and its check is cleared.
-- The recipe box gets the toggle and "Add mats to VoidAH list" (VoidAH's shopping list, with amounts).
local _, ns = ...
VoidProf = VoidProf or {}
local M = {}
VoidProf.WindowMarks = M

local GREEN, ORANGE, RED, GREY = { 0.25, 0.9, 0.3 }, { 1, 0.55, 0.1 }, { 0.95, 0.2, 0.2 }, { 0.55, 0.55, 0.6 }
local TRIVIAL = Enum and Enum.TradeskillRelativeDifficulty and Enum.TradeskillRelativeDifficulty.Trivial or 3
local OPTIMAL = Enum and Enum.TradeskillRelativeDifficulty and Enum.TradeskillRelativeDifficulty.Optimal or 0
local BASIC = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic

local function Money(c)
    local P = VoidProf.Planner
    local neg = c < 0
    local s = P and P.Money and P.Money(math.abs(c)) or ("%dc"):format(math.floor(math.abs(c) + 0.5))
    return neg and ("-" .. s) or s
end

local function AHLoaded()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("VoidAH")
    return (loaded and VoidAH_Price ~= nil) and true or false
end
function M.Enabled()
    if not (VoidProf.ProfessionData and VoidProf.ProfessionData.forever) then return false end
    if not AHLoaded() then return false end
    return not (VoidProfCharDB and VoidProfCharDB.windowMarks == false)
end

----------------------------------------------------------------------
-- The numbers for one recipe (remembered until the skill, the profession or the window changes)
----------------------------------------------------------------------
local cache, cacheKey = {}, nil
local plan, planKey, planSkill, planAt = nil, nil, nil, nil
local dataByID = {}

local function Current()
    local T = C_TradeSkillUI
    if not (T and T.GetBaseProfessionInfo) then return nil end
    if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild())
        or (T.IsNPCCrafting and T.IsNPCCrafting()) then return nil end   -- someone else's book
    local p = T.GetBaseProfessionInfo()
    if not (p and p.professionName) then return nil end
    return p.professionName, p.skillLevel or 0, p.maxSkillLevel or 0
end

-- our data's recipe (yellow / grey for the odds), by spell ID
local function DataRecipe(profName, id)
    local m = dataByID[profName]
    if not m then
        m = {}
        local P = VoidProf.Planner
        local e = P and P.Find and P:Find(profName)
        for _, r in ipairs(e and e.data and e.data.recipes or {}) do m[r[1]] = r end
        dataByID[profName] = m
    end
    return m[id]
end

-- the chance of a skill point at skill s (nil = not known: no yellow/grey for it)
local function Chance(r, s, info)
    if r and r.yellow and r.grey then
        if s >= r.grey then return 0 end
        if s < r.yellow or r.grey <= r.yellow then return 1 end
        return (r.grey - s) / (r.grey - r.yellow)
    end
    if info and info.relativeDifficulty == OPTIMAL then return 1 end
    return nil
end

-- copper for one, its source ("vendor" / "ah" / ...), and the vendor ({ name, zone, ... }) when a vendor sells it
local function MatPrice(id)
    local P = VoidProf.Planner
    local v = P and P.Vendor and P.Vendor(id)
    if v and v.price then return v.price, "vendor", v end
    if VoidAH_Price then
        local p, src = VoidAH_Price(id)
        if type(p) == "number" and p > 0 then return p, src end
    end
    return nil
end
M.MatPrice = MatPrice   -- the Profit tab prices materials the same way (Profit.lua)

-- VoidProf's own pick at your skill, from its plan. Built once and kept while your skill stays inside its first
-- step (the pick is the same recipe there; Build is heavy, and every skill point would redo it, Sol)
local function Suggestion(profName, skill)
    local st0 = plan and plan.steps and plan.steps[1]
    local inside = planKey == profName and st0 and (st0.startSkill or 0) <= skill and skill < (st0.endSkill or 0)
    -- a plan with no step here (nothing priced) is kept for this skill too: no rebuild per recipe
    if planKey == profName and planSkill == skill then inside = true end
    -- prices move with each scan: rebuilt after 10 minutes, an empty one after 1 (Sol)
    if inside and GetTime() - (planAt or 0) > (st0 and 600 or 60) then inside = false end
    if not inside then
        planKey, plan, planSkill, planAt = profName, nil, skill, GetTime()
        local P = VoidProf.Planner
        local e = P and P.Find and P:Find(profName)
        if e then
            local ok, p = pcall(P.Build, P, e, skill)
            if ok and type(p) == "table" then plan = p end
        end
    end
    local st = plan and plan.steps and plan.steps[1]
    if st and st.spellID and (st.startSkill or 0) <= skill then return st.spellID, st.recipe end
    return nil
end

local Eval
-- { state = "green"/"orange"/"red"/"unknown", net = copper a craft, points (bool), chance, ups, perPoint,
--   cost, value, qty, mats = { {id, n, price} }, missing = name, product, sugg = { id, name, perPoint } }
Eval = function(recipeID, depth)
    local prof, skill, maxSkill = Current()
    if not prof then return nil end
    local key = prof .. "@" .. skill .. "/" .. maxSkill
    if cacheKey ~= key then
        cache, cacheKey = {}, key
        local P = VoidProf.Planner
        if P and P.ResetResale then P.ResetResale() end   -- fresh sale prices with a fresh cache (Sol)
    end
    -- the pick priced as the thing to beat counts points a normal look wouldn't (unlearned): its own entry (Sol)
    local ck = depth and (recipeID .. "b") or recipeID
    local hit = cache[ck]
    -- prices move with each VoidAH scan: a result is kept 5 minutes, a "no price yet" 1 minute (Sol)
    if hit and GetTime() - hit.at < (hit.missing and 60 or 300) then return hit end
    local T = C_TradeSkillUI
    local info = T.GetRecipeInfo and T.GetRecipeInfo(recipeID)
    local sch = T.GetRecipeSchematic and T.GetRecipeSchematic(recipeID, false)
    if not (info and sch) then return nil end
    local out = { mats = {}, cost = 0, at = GetTime() }
    for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
        local n = slot.quantityRequired or 0
        if n > 0 and (not BASIC or slot.reagentType == BASIC) then
            local best, bestID, bestVendor
            for _, rg in ipairs(slot.reagents or {}) do
                if rg.itemID then
                    local p, _, v = MatPrice(rg.itemID)
                    if p and (not best or p < best) then best, bestID, bestVendor = p, rg.itemID, v end
                end
            end
            local id = bestID or (slot.reagents and slot.reagents[1] and slot.reagents[1].itemID)
            out.mats[#out.mats + 1] = { id = id, n = n, price = best, vendor = bestVendor }
            if best then out.cost = out.cost + n * best
            elseif not out.missing then out.missing = id and (C_Item.GetItemNameByID(id) or ("item " .. id)) or "a material" end
        end
    end
    -- what the product brings back: the better of its vendor price and what it SOLD for on the AH after the cut
    local product = sch.outputItemID
    local vendEach, ahEach, ahCap = 0, 0, nil
    if product and product > 0 then
        local vend, ah, cap, sold = VoidProf.Planner.Resale(product)
        vendEach, ahEach, ahCap = vend or 0, ah or 0, cap
        out.product, out.each, out.sold = product, math.max(vend or 0, ah or 0), sold
        out.listedNoSale = (ah or 0) == 0 and VoidAH_Price and select(2, VoidAH_Price(product)) == "ah" or nil
        if (out.each or 0) == 0 and not (vend and vend > 0) and not sold then
            -- no vendor price and never seen selling: worth nothing we can count (not "unknown": it's a fact)
            out.each = 0
        end
    else
        out.each = 0   -- an enchant or anything with no item: nothing to sell
    end
    out.qty = ((sch.quantityMin or 1) + (sch.quantityMax or sch.quantityMin or 1)) / 2
    -- only as many as really sold count at the AH price, the rest at the vendor's (a craft making 4 of something that
    -- sold once isn't worth 4 AH sales, Sol)
    if ahEach > vendEach then
        local onAH = ahCap and math.min(out.qty, ahCap) or out.qty
        out.value = onAH * ahEach + (out.qty - onAH) * vendEach
    else
        out.value = vendEach * out.qty
    end
    if out.qty > 0 then out.each = out.value / out.qty end
    -- the AH deposit to list one craft's worth: back when it sells, lost when it expires (20 Jungle Stews, 2 x 18s,
    -- 2026-11-29: they sold, but on a slow seller the deposit can eat the profit). VoidAH learns the rate from your
    -- own listings; the longest duration it knows (48 h, then 24, then 12).
    local VM = rawget(_G, "VoidAH_Money")
    if product and product > 0 and VM and VM.EstimateDeposit then
        for _, dur in ipairs({ 3, 2, 1 }) do
            local ok, dep = pcall(VM.EstimateDeposit, product, dur, out.qty)
            if ok and type(dep) == "number" and dep > 0 then out.dep, out.depDur = dep, dur; break end
        end
        out.vendEach = vendEach
        -- a slow seller: under one sale a day over the 14 days VoidAH keeps, or none seen at all
        out.slow = not (out.sold and (out.sold.units or 0) >= 14)
    end
    out.net = out.value - out.cost
    -- a skill point?
    local r = DataRecipe(prof, recipeID)
    -- (VoidProf's pick may be a recipe still to learn: it's priced the same way, as the thing to beat)
    local canPoint = skill < maxSkill and (
        (info.learned and info.canSkillUp ~= false and info.relativeDifficulty ~= TRIVIAL)
        or (depth and r and r.grey and skill < r.grey))
    out.points = canPoint and true or false
    if out.points then
        out.chance = Chance(r, skill, info)
        out.ups = math.max(1, math.min((r and r.ups) or info.numSkillUps or 1, maxSkill - skill))
        if out.chance and out.chance > 0 then out.perPoint = -out.net / (out.chance * out.ups) end
    end
    if out.missing then
        out.state = "unknown"
    elseif not out.points then
        out.state = out.net >= 0 and "green" or "red"
    elseif out.net >= 0 then
        out.state = "green"
    else
        out.state = "orange"
        local sid, sname = Suggestion(prof, skill)
        if sid and sid ~= recipeID and not depth then
            local s = Eval(sid, true)
            if s and s.perPoint and not s.missing then   -- a pick missing a price would be priced too low (Sol)
                out.sugg = { id = sid, name = sname, perPoint = s.perPoint }
                if out.perPoint and out.perPoint <= s.perPoint + 0.5 then out.state = "green" end
            end
        elseif sid == recipeID then
            out.isSugg = true
            out.state = "green"
        end
    end
    cache[ck] = out
    return out
end
M.Eval = Eval

----------------------------------------------------------------------
-- The hover: the numbers behind the mark
----------------------------------------------------------------------
local function Have(id) return id and (C_Item.GetItemCount(id, true) or 0) or 0 end

local function Tooltip(owner, recipeID)
    local e = Eval(recipeID)
    if not e then return end
    local tip = GameTooltip
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    tip:AddLine("|cff00c7ffVoidProf|r: money")
    if e.missing then
        tip:AddLine(("No price for %s yet: run a full scan in VoidAH."):format(e.missing), 0.8, 0.8, 0.8, true)
        tip:Show()
        return
    end
    for _, m in ipairs(e.mats) do
        -- the game's name, else VoidProf's own (a material the client hasn't loaded yet showed "2 x ?": Shiny Red
        -- Apple for Jungle Stew, 2026-11-29); ask the game to load it for next time
        local name = m.id and C_Item.GetItemNameByID(m.id)
        if not name and m.id then
            local items = VoidProf.ProfessionData and VoidProf.ProfessionData.items
            name = items and items[m.id] and items[m.id][1]
            if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, m.id) end
        end
        name = name or (m.id and ("item " .. m.id)) or "?"
        local have = Have(m.id)
        tip:AddDoubleLine(("%d x %s%s"):format(m.n, name, have > 0 and (" |cff888888(you have %d)|r"):format(have) or ""),
            Money(m.n * (m.price or 0)), 0.85, 0.85, 0.85, 1, 1, 1)
        -- who sells it (the user, 2026-11-29: "it doesnt say what npcs sell the other 2 items")
        if m.vendor and m.vendor.name then
            tip:AddLine(("    vendor: %s%s%s"):format(m.vendor.name, m.vendor.zone and (", " .. m.vendor.zone) or "",
                m.vendor.walks and " (walks around)" or ""), 0.55, 0.75, 1)
        elseif m.price then
            tip:AddLine("    Auction House", 0.6, 0.6, 0.6)
        end
    end
    tip:AddDoubleLine("Materials", Money(e.cost), 1, 0.82, 0, 1, 1, 1)
    if e.product then
        local how = e.sold and ("sold %d in 14 days, after the cut"):format(e.sold.units)
            or (e.listedNoSale and "listed, but none sold in 14 days: vendor")
            or "vendor"
        -- one craft can make 2+ (Jungle Stew: 2 at 3s 99c read as "sells for 4s, how is that a profit", 2026-11-29)
        local qty = e.qty and math.floor(e.qty * 10 + 0.5) / 10 or 1
        tip:AddDoubleLine(qty ~= 1 and ("Brings back: makes %s x %s (%s)"):format(qty, Money(e.each), how)
            or ("Brings back (%s)"):format(how), Money(e.value), 1, 0.82, 0, 1, 1, 1)
    else
        tip:AddDoubleLine("Brings back", "nothing to sell", 1, 0.82, 0, 0.7, 0.7, 0.7)
    end
    -- the deposit to list it: a note for a good seller, a warning for a slow one (the user, 2026-11-29)
    if e.dep then
        local hours = ({ 12, 24, 48 })[e.depDur or 3] or 48
        if not e.slow then
            tip:AddLine(("Listing deposit: %s a craft (%d h), back when it sells"):format(Money(e.dep), hours), 0.6, 0.6, 0.65)
        else
            local why = e.sold and ("only %d sold in 14 days"):format(e.sold.units or 0) or "none seen selling in 14 days"
            local loss = e.cost + e.dep - (e.vendEach or 0) * (e.qty or 1)
            tip:AddLine(("Deposit risk: %s a craft (%d h) is lost if it doesn't sell; %s."):format(Money(e.dep), hours, why),
                1, 0.55, 0.1, true)
            if loss > 0 then
                tip:AddLine(("If it expires and you vendor it, a craft loses %s."):format(Money(loss)), 1, 0.55, 0.1, true)
            end
        end
    end
    local nr, ng = e.net >= 0 and 0.25 or 0.95, e.net >= 0 and 0.9 or 0.3
    tip:AddDoubleLine(e.net >= 0 and "Profit a craft" or "Cost a craft", Money(math.abs(e.net)), 1, 1, 1, nr, ng, 0.3)
    if e.points then
        if e.chance then
            tip:AddDoubleLine(("Skill point chance %d%%"):format(math.floor(e.chance * 100 + 0.5)),
                e.perPoint and (e.perPoint <= 0 and (Money(-e.perPoint) .. " profit a point") or (Money(e.perPoint) .. " a point")) or "",
                0.8, 0.8, 0.8, 1, 1, 1)
        else
            tip:AddLine("Skill point chance not known for this recipe.", 0.7, 0.7, 0.7)
        end
        if e.isSugg then
            tip:AddLine("This is VoidProf's pick at your skill.", 0.25, 0.9, 0.3)
        elseif e.sugg then
            tip:AddLine(("VoidProf's pick at your skill: %s, %s a point."):format(e.sugg.name or "?", Money(e.sugg.perPoint)),
                0.8, 0.8, 0.8, true)
        end
    else
        local _, skill, maxSkill = Current()
        if skill and maxSkill and skill >= maxSkill and maxSkill < 300 then
            tip:AddLine("No skill points at your cap: train the next rank first.", 0.7, 0.7, 0.7, true)
        else
            tip:AddLine("No skill point from this one: money only.", 0.7, 0.7, 0.7)
        end
    end
    tip:Show()
end
M.Tooltip = Tooltip   -- (the test reads the lines)

----------------------------------------------------------------------
-- The mark on each recipe row
----------------------------------------------------------------------
local function Mark(row)
    local m = row.__vpMoney
    if m then return m end
    m = CreateFrame("Button", nil, row)
    m:SetSize(12, 12)
    m:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    m:SetFrameLevel(row:GetFrameLevel() + 5)
    local border = m:CreateTexture(nil, "ARTWORK")
    border:SetPoint("CENTER")
    border:SetSize(9, 9)
    border:SetColorTexture(0, 0, 0, 0.9)
    local dot = m:CreateTexture(nil, "OVERLAY")
    dot:SetPoint("CENTER")
    dot:SetSize(7, 7)
    m.dot = dot
    local q = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    q:SetPoint("CENTER", 0, 0)
    q:SetText("?")
    m.q = q
    m:SetScript("OnEnter", function(self) if self.recipeID then Tooltip(self, self.recipeID) end end)
    m:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.__vpMoney = m
    return m
end

local function Paint(row, node)
    local data = node and node.GetData and node:GetData()
    local info = data and data.recipeInfo
    local m = row.__vpMoney
    if not (info and info.recipeID and info.learned and not info.disabled and M.Enabled()) then
        if m then m:Hide() end
        return
    end
    local e = Eval(info.recipeID)
    if not e then if m then m:Hide() end return end
    m = Mark(row)
    m.recipeID = info.recipeID
    -- a click on the mark still selects the recipe. Blocked in a fight (BugGrabber 12-15 and 12-18: the profession window
    -- opened in combat), so it's set the first time the row is painted out of one.
    if not m.vpClicks and m.SetPropagateMouseClicks and not InCombatLockdown() then
        m:SetPropagateMouseClicks(true)
        m.vpClicks = true
    end
    local c = e.state == "green" and GREEN or e.state == "orange" and ORANGE or e.state == "red" and RED or GREY
    m.dot:SetColorTexture(c[1], c[2], c[3], 1)
    m.dot:SetShown(e.state ~= "unknown")
    m.q:SetShown(e.state == "unknown")
    m:Show()
end

local function List()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    return page and page.RecipeList and page.RecipeList.ScrollBox
end

function M.Refresh()
    local sb = List()
    if not (sb and sb.ForEachFrame) then return end
    sb:ForEachFrame(function(row)
        local node = row.GetElementData and row:GetElementData()
        if node then Paint(row, node) end
    end)
    if M.UpdateBox then M.UpdateBox() end
end

----------------------------------------------------------------------
-- The recipe box: the toggle and "Add mats to VoidAH list"
----------------------------------------------------------------------
local box
local function Form()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    return page and page.SchematicForm
end

-- how many crafts the mats are for: while it's orange or yellow, the expected crafts until it turns green (halfway
-- from yellow to grey) or you hit your cap; else (green, or no points) the number in the game's own count box next
-- to Create. (To grey it was 59 crafts for the last 10 points at falling odds: nobody levels like that, offline test
-- 2026-11-29.)
local function Crafts(recipeID)
    local e = Eval(recipeID)
    local prof, skill, maxSkill = Current()
    if e and e.points and prof then
        local r = DataRecipe(prof, recipeID)
        if r and r.grey and r.yellow then
            local green = r.yellow + math.floor((r.grey - r.yellow) / 2)
            local s, n, stop = skill, 0, math.min(green, maxSkill)
            while s < stop and n < 500 do
                local c = Chance(r, s, nil) or 0
                if c <= 0 then break end
                n = n + 1 / c
                s = s + math.max(1, r.ups or 1)
            end
            if n > 0 then return math.ceil(n), "until it turns green" end
        end
    end
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local ib = page and page.CreateMultipleInputBox
    local v = ib and ib.GetValue and ib:GetValue()
    return math.max(1, tonumber(v) or 1), "the number next to Create"
end

local function AddMats(recipeID)
    if not VoidAH_AddToShoppingList then
        print("|cff00c7ffVoidProf|r: VoidAH isn't loaded.")
        return
    end
    local e = Eval(recipeID)
    if not e then return end
    local n, why = Crafts(recipeID)
    local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
    -- a vendor good goes on VoidGPS's errands list (its vendor, a "Buy here" button), never the AH list (the user,
    -- 2026-11-09: "no need to buy in ah"; Refreshing Spring Water landed on the AH list, seen in game 2026-11-29)
    local errands = _G.VoidGPS and _G.VoidGPS.Errands
    local P = VoidProf.Planner
    local added, toVendor, vendorNames = 0, 0, {}
    for _, m in ipairs(e.mats) do
        if m.id then
            local name = C_Item.GetItemNameByID(m.id)
            local need = m.n * n
            local v = P and P.Vendor and P.Vendor(m.id)
            if v and errands and errands.Add then
                local left = math.max(0, need - Have(m.id))
                if left == 0 or errands:Add(m.id, left, info and info.name) then
                    toVendor = toVendor + 1
                    vendorNames[#vendorNames + 1] = (name or "?") .. (v.name and (" (" .. v.name .. ")") or "")
                end
            elseif VoidAH_AddToShoppingList(m.id, name, need) then
                added = added + 1
            end
        end
    end
    local parts = {}
    if added > 0 then parts[#parts + 1] = ("%d on VoidAH's shopping list (Scan tab)"):format(added) end
    if toVendor > 0 then parts[#parts + 1] = "from a vendor, on VoidGPS's errands: " .. table.concat(vendorNames, ", ") end
    print(("|cff00c7ffVoidProf|r: the materials for %d x %s (%s): %s. What's in your bags and bank counts toward it.")
        :format(n, info and info.name or "it", why, #parts > 0 and table.concat(parts, "; ") or "nothing to add"))
end
M.AddMats = AddMats

local function BuildBox(form)
    box = CreateFrame("Frame", nil, form)
    box:SetSize(330, 44)
    box:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 14, 10)
    box:SetFrameLevel(form:GetFrameLevel() + 10)
    local cb = CreateFrame("CheckButton", nil, box, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("BOTTOMLEFT", 0, 0)
    -- the summary sits on the checkbox row's top: a second line grows upward, never over the checkbox
    local line = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    line:SetPoint("BOTTOMLEFT", cb, "TOPLEFT", 2, 2)
    line:SetWidth(330)
    line:SetJustifyH("LEFT")
    box.line = line
    local label = cb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("LEFT", cb, "RIGHT", 0, 1)
    cb.label = label
    cb:SetScript("OnClick", function(self)
        VoidProfCharDB = VoidProfCharDB or {}
        -- nil = the default (on). (Not `checked and nil or false`: that is always false, Sol)
        if self:GetChecked() then VoidProfCharDB.windowMarks = nil else VoidProfCharDB.windowMarks = false end
        M.Refresh()
    end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Money marks (VoidProf)")
        GameTooltip:AddLine("A dot on each recipe: green = makes money, or costs no more per skill point than VoidProf's pick; orange = a skill point that costs more than that pick; red = no skill point and loses money; ? = no price yet. Hover a dot for the numbers.", 0.85, 0.85, 0.85, true)
        if not AHLoaded() then GameTooltip:AddLine("Needs VoidAH: its prices and sales are what the marks use.", 1, 0.4, 0.4, true) end
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    box.cb = cb
    local btn = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
    -- narrow: Track Recipe sits at the box's bottom right (150 wide ran into its checkbox, seen in game 2026-11-29)
    btn:SetSize(112, 20)
    btn:SetPoint("LEFT", label, "RIGHT", 8, -1)
    btn:SetText("Add mats to list")
    btn:SetScript("OnClick", function() if box.recipeID then AddMats(box.recipeID) end end)
    btn:SetScript("OnEnter", function(self)
        if not box.recipeID then return end
        local n, why = Crafts(box.recipeID)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(("Puts the materials for %d crafts on VoidAH's shopping list"):format(n))
        GameTooltip:AddLine(("(%s). Vendor goods go on VoidGPS's errands instead. What's in your bags and bank counts toward it."):format(why),
            0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    box.btn = btn
end

-- fromHook: the form's Init just ran with recipeInfo (nil = the game cleared the form: so do we, Sol); else read
-- the form's current recipe
function M.UpdateBox(recipeInfo, fromHook)
    local form = Form()
    if not form then return end
    if not (VoidProf.ProfessionData and VoidProf.ProfessionData.forever) then return end
    if not box then BuildBox(form) end
    local id
    if fromHook then
        id = recipeInfo and recipeInfo.recipeID
    elseif form.GetRecipeInfo then
        local ri = form:GetRecipeInfo()
        id = ri and ri.recipeID
    end
    box.recipeID = id
    local ah = AHLoaded()
    box.cb:SetEnabled(ah)
    box.cb:SetChecked(M.Enabled())
    box.cb.label:SetText(ah and "Money marks" or "|cff888888Money marks (needs VoidAH)|r")
    box.btn:SetShown(ah and id ~= nil)
    local text = ""
    if M.Enabled() and id then
        local e = Eval(id)
        if e and e.missing then
            text = "|cff8c8c9eNo price for " .. e.missing .. " yet (VoidAH scan).|r"
        elseif e and e.points and e.perPoint then
            local c = e.state == "green" and "|cff40e650" or "|cffff8c1a"
            text = c .. (e.perPoint <= 0 and (Money(-e.perPoint) .. " profit a point") or (Money(e.perPoint) .. " a point")) .. "|r"
            if e.isSugg then text = text .. "  |cff8c8c9e(VoidProf's pick)|r"
            elseif e.sugg then text = text .. ("  |cff8c8c9evs %s %s|r"):format(e.sugg.name or "?", Money(e.sugg.perPoint)) end
        elseif e then
            text = (e.net >= 0 and "|cff40e650profit " or "|cffff4040loss ") .. Money(math.abs(e.net)) .. " a craft|r"
        end
        -- what the line is made of, short: mats vs what the craft brings back (and how many it makes)
        if e and not e.missing then
            local qty = e.qty and math.floor(e.qty * 10 + 0.5) / 10 or 1
            text = text .. ("  |cff8c8c9e(mats %s, back %s%s)|r"):format(Money(e.cost), Money(e.value),
                qty ~= 1 and (", makes " .. qty .. " x " .. Money(e.each)) or "")
        end
    end
    box.line:SetText(text)
    box:SetShown(id ~= nil)
end

----------------------------------------------------------------------
-- Hooks: once the game's profession window has loaded
----------------------------------------------------------------------
local hooked = false
local function Hook()
    if hooked then return end
    local sb, form = List(), Form()
    if not (sb and form and ScrollUtil and ScrollUtil.AddInitializedFrameCallback) then return end
    hooked = true
    -- (not iterateExisting: that calls back with (frame, data), without the owner first; Refresh paints what's shown)
    ScrollUtil.AddInitializedFrameCallback(sb, function(_, row, node) Paint(row, node) end, M, false)
    M.Refresh()
    if form.Init then hooksecurefunc(form, "Init", function(_, recipeInfo) M.UpdateBox(recipeInfo, true) end) end
    -- each opening: fresh prices (the plan's pick is kept, see Suggestion)
    ProfessionsFrame:HookScript("OnShow", function() cache, cacheKey = {}, nil; M.Refresh() end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGIN" then
        -- VoidAH gone: the check goes with it (back to the default, on, when VoidAH returns; the user, 2026-11-29)
        if not AHLoaded() and VoidProfCharDB then VoidProfCharDB.windowMarks = nil end
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_Professions") then Hook() end
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_Professions" then
        Hook()
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        -- a new skill point or a new recipe: the marks and the pick at your skill change (Eval sees the new key)
        if hooked and ProfessionsFrame and ProfessionsFrame:IsShown() then
            local prof, skill, maxSkill = Current()
            local key = prof and (prof .. "@" .. skill .. "/" .. maxSkill)
            if key ~= cacheKey then M.Refresh() end
        end
    end
end)
