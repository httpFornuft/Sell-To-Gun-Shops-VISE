-- Sell To Gun Shops - VISE | Release 1.0
-- Based on the tested v11 transaction implementation.
-- Focus a gun clerk with LT (or RMB), then hold X for one second.
-- Press A on the desired gun to sell directly; remove its exact carried GUID before paying pocket cash.
-- Story-mode build 1.0.2.1. Make a manual save before testing transactions.

local List = require("list_menu_helpers")
local drawOK, Draw = pcall(require, "ui_kit_draw")

local TAG = "SellToGunShops: "
local LOCATION_TYPE = 0x3BCF3E4C
local CATEGORY_ATTRIBUTE = 0x0F22D5C9
local SEARCH_RADIUS = 40.0
local SHOP_CATEGORIES = {
    [0x5869864A] = true, -- confirmed at both tested gun stores
    [0x0C04126D] = true, [0x51029D88] = true,
    [0xAE8A0040] = true, [0xFF992F08] = true, -- reference candidates; not tested yet
}
-- Stock gun item IDs for game build 1.0.2.1.
-- Reference: https://kerosene.gg/research/database/weapons/
-- Only playable gun types, not tools, unarmed, throwables, or story/NPC-only
-- records. This list is shared by every recognized gun shop.
local GUN_GROUPS = {
    { "Pistol", {
        0x63701876, 0x29EB8AE0, 0x362C337E, 0xB46F4EFE,
        0x5875B5DC, 0x58A6DAA2, 0x9FCAD864, 0xA0F6D6A7
    } },
    { "Revolver", {
        0x63900E61, 0xB0942FB7, 0x796A1F2A, 0xA96D4140, 0x40C2BFB8
    } },
    { "SMG", {
        0x78F78BAD, 0x5EA6E528, 0x3B209582, 0x42A2194A,
        0x9B877501, 0xEDDA1BF8, 0x241C85A2, 0x817F229B
    } },
    { "Rifle", {
        0xD20C3144, 0x298D4E30, 0x1CDD313E, 0x01B42DD9,
        0x5DD5E66D, 0xB371B958, 0xE685E32F, 0xACBF3E81,
        0xCF339C0D, 0x77080F3E, 0x5694B416
    } },
    { "Shotgun", {
        0x73C0E6BD, 0xF238661C, 0x2E40179C, 0xA4C51AAE,
        0x218CBD7D, 0x8A47693C, 0x62315124, 0x6EE185AC,
        0xDD26FA33, 0x3A7F4DE1, 0xF6A49C8C
    } },
    { "Sniper rifle", {
        0xF6F083A9, 0x2F824957, 0x13A8DC79, 0x3DB03763, 0xC4E9D4ED
    } },
    { "Machine gun", { 0xD1882243, 0xF2FB85F4 } },
    { "Launcher", { 0x7115D13A, 0x1FEF3CBD, 0x9A605B86 } },
    { "Special gun", { 0x9C7767FE, 0xCECD88AB, 0xF591E1D5 } },
}
-- Fixed full-price reference for stock weapons. No game-engine price lookups:
-- avoid introducing the inventory/catalog hitch again. Offers ignore discounts,
-- attachment value, variant value and the amount a particular player paid.
-- Names/keys: https://kerosene.gg/research/database/weapons/
-- Full shop prices: https://gtaplaybook.com/gta6/guides/buying-weapons-and-ammo/
-- Additional catalog entries: https://www.leonidapedia.wiki/catalog/other-items
-- W-22: https://www.leonidapedia.wiki/weapons/wortham-w-22
-- Whole-dollar, rounded down so offers never exceed the configured rate.
-- Release 1.0 uses a fixed 25% stock-price offer.
-- No external configuration, storage, or companion files required.
local RESALE_PERCENT = 25
local DEBUG_LOGGING = false
local GUN_DATA = {
    [0x63701876] = { "Duke 1922", 1050 },
    [0x29EB8AE0] = { "Fairview Kalinga .50", 3100 },
    [0x362C337E] = { "Girardi ES9", 700 },
    [0xB46F4EFE] = { "Girardi ES18", 1550 },
    [0x5875B5DC] = { "Klose K17", 975 },
    [0x58A6DAA2] = { "Klose K17 MCD", 1700 },
    [0x9FCAD864] = { "Schlamm DRX", 2100 },
    [0xA0F6D6A7] = { "Scorpio Nipper .38", 550 },
    [0x63900E61] = { "Duke Mustang .357", 1800 },
    [0xB0942FB7] = { "Hawk & Little .38", 1075 },
    [0x796A1F2A] = { "Hawk & Little Morgan", 3300 },
    [0xA96D4140] = { "Scorpio Akulus", 3000 },
    [0x40C2BFB8] = { "Wortham WCR1", 600 },
    [0x78F78BAD] = { "AdB PD-90", 3350 },
    [0x5EA6E528] = { "BZI Vatra", 1200 },
    [0x3B209582] = { "Deever Tech DSG", 1350 },
    [0x42A2194A] = { "Schlamm DW-9", 1750 },
    [0x9B877501] = { "Vom Feuer VF5", 2325 },
    [0xEDDA1BF8] = { "Vom Feuer VF5C", 2600 },
    [0x241C85A2] = { "Wortham W-10", 825 },
    [0x817F229B] = { "Zhang Wu Type 9", 1100 },
    [0xD20C3144] = { "AdB FRA", 2900 },
    [0x298D4E30] = { "Duke 556", 1450 },
    [0x1CDD313E] = { "Hillinger Heathen", 2450 },
    [0x01B42DD9] = { "Kozlov Hind", 1700 },
    [0x5DD5E66D] = { "Kozlov KZ-59", 1250 },
    [0xB371B958] = { "Vom Feuer VF-G1", 3700 },
    [0xE685E32F] = { "Hawk & Little Mediator", 900 },
    [0xACBF3E81] = { "Hillinger M306", 2375 },
    [0xCF339C0D] = { "Hillinger M306 TMR", 2550 },
    [0x77080F3E] = { "Wortham W-14", 1400 },
    [0x5694B416] = { "Wortham W-22", 1100 },
    [0x73C0E6BD] = { "Fortune & Son Gorse 425", 850 },
    [0xF238661C] = { "Fortune & Son Moreland 850", 700 },
    [0x2E40179C] = { "Girardi AZ1200", 2300 },
    [0xA4C51AAE] = { "Girardi Super400", 2825 },
    [0x218CBD7D] = { "Girardi Verro", 2700 },
    [0x8A47693C] = { "Goodwin Comshot 12", 3825 },
    [0x62315124] = { "Kozlov KVGA-12", 3650 },
    [0x6EE185AC] = { "Mason & Keen Longshot", 1425 },
    [0xDD26FA33] = { "Mason & Keen Shortstraw", 1625 },
    [0x3A7F4DE1] = { "Shrewsbury Drifter", 1150 },
    [0xF6A49C8C] = { "Shrewsbury Hobo", 1325 },
    [0xF6F083A9] = { "Fairview FF-50", 3975 },
    [0x2F824957] = { "Fairview FF-SR", 2950 },
    [0x13A8DC79] = { "Fortune & Son Laird 350", 950 },
    [0x3DB03763] = { "Shrewsbury SM-69", 1850 },
    [0xC4E9D4ED] = { "Shrewsbury SMS-01", 2150 },
    [0xD1882243] = { "AdB M350", 10000 },
    [0xF2FB85F4] = { "Goodwin LMG 6", 15250 },
    [0x7115D13A] = { "Deever Tech GLR40", 15500 },
    [0x1FEF3CBD] = { "Hauners H-AT", 16000 },
    [0x9A605B86] = { "Hillinger Boomer", 12000 },
    [0x9C7767FE] = { "Arras Bullhead", 150 },
    [0xCECD88AB] = { "Arras Flasher", 375 },
    [0xF591E1D5] = { "Coil Shocker", 25 },
}
-- Stock icon keys from the item-spec names; each is hash-matched to its item.
-- The card uses local game textures, never creates a weapon entity.
local SPEC_NAMES = {
    [0xD20C3144] = "weaponspec_autorifle_battle_default",
    [0xD1882243] = "weaponspec_heavy_combatmg_default",
    [0x5EA6E528] = "weaponspec_smg_heavy_default",
    [0x3B209582] = "weaponspec_smg_tactical_default",
    [0x63701876] = "weaponspec_pistol_service_default",
    [0x298D4E30] = "weaponspec_autorifle_carbine_default",
    [0x63900E61] = "weaponspec_revolver_magnum_default",
    [0x29EB8AE0] = "weaponspec_pistol_fiftycal_default",
    [0x73C0E6BD] = "weaponspec_shotgun_pumpaction_short",
    [0x13A8DC79] = "weaponspec_sniper_country_default",
    [0xF238661C] = "weaponspec_shotgun_pumpaction_default",
    [0x2E40179C] = "weaponspec_shotgun_semiauto_default",
    [0x362C337E] = "weaponspec_pistol_military_default",
    [0xA4C51AAE] = "weaponspec_shotgun_combat_default",
    [0x218CBD7D] = "weaponspec_shotgun_semiauto_short",
    [0xF2FB85F4] = "weaponspec_heavy_gpmg_default",
    [0xB0942FB7] = "weaponspec_revolver_civilian_default",
    [0xE685E32F] = "weaponspec_tacrifle_carbine_default",
    [0x5875B5DC] = "weaponspec_pistol_polymer_default",
    [0x01B42DD9] = "weaponspec_autorifle_assault_short",
    [0x5DD5E66D] = "weaponspec_autorifle_assault_default",
    [0x6EE185AC] = "weaponspec_shotgun_double_default",
    [0xDD26FA33] = "weaponspec_shotgun_double_short",
    [0x9FCAD864] = "weaponspec_pistol_tactical_default",
    [0x42A2194A] = "weaponspec_smg_combatpdw_default",
    [0xA0F6D6A7] = "weaponspec_pistol_civilian_default",
    [0x3A7F4DE1] = "weaponspec_shotgun_sbs_default",
    [0xF6A49C8C] = "weaponspec_shotgun_sbs_short",
    [0x3DB03763] = "weaponspec_sniper_hunter_default",
    [0xB371B958] = "weaponspec_autorifle_special_default",
    [0x9B877501] = "weaponspec_smg_compact_default",
    [0xEDDA1BF8] = "weaponspec_smg_compact_short",
    [0x241C85A2] = "weaponspec_smg_micro_default",
    [0x77080F3E] = "weaponspec_tacrifle_hunting_default",
    [0x5694B416] = "weaponspec_tacrifle_sporting_default",
    [0x40C2BFB8] = "weaponspec_revolver_compact_default",
    [0x817F229B] = "weaponspec_smg_machine_default",
    [0xB46F4EFE] = "weaponspec_pistol_military_burst",
    [0x58A6DAA2] = "weaponspec_pistol_polymer_auto",
    [0xA96D4140] = "weaponspec_revolver_heavy_default",
    [0x78F78BAD] = "weaponspec_smg_assault_default",
    [0x1CDD313E] = "weaponspec_autorifle_bullpup_default",
    [0xACBF3E81] = "weaponspec_tacrifle_marksman_default",
    [0x62315124] = "weaponspec_shotgun_auto_default",
    [0x8A47693C] = "weaponspec_shotgun_assault_default",
    [0x2F824957] = "weaponspec_sniper_service_default",
    [0xF6F083A9] = "weaponspec_sniper_heavy_default",
    [0xCECD88AB] = "weaponspec_special_flaregun_default",
    [0xF591E1D5] = "weaponspec_special_stungun_default",
}
local GUNS = {}
for _, group in ipairs(GUN_GROUPS) do
    for _, hash in ipairs(group[2]) do
        local info = GUN_DATA[hash]
        GUNS[#GUNS+1] = {
            hash = hash,
            label = group[1],
            name = info and info[1] or group[1],
            basePrice = info and info[2] or nil,
            offer = info and math.floor(info[2] * RESALE_PERCENT / 100) or nil,
            spec = SPEC_NAMES[hash],
        }
    end
end
local BATCH_LIMIT = 14
local FRAME_BUDGET = 0.002
-- Stop rather than repeatedly freezing the game if this native is unexpectedly
-- slow in the user's build. The normal HUD prompt never reads the inventory.
local scanDisabled = false
local scan = nil
local menu = nil
local sale = nil
local salesLocked = false
local preview = nil
local viewDisabled = not drawOK
local WALLET_PATHSET = 0x96F2DE61
local CASH_CAP = 20000
local REMOVE_REASON = 0x8F86DE4F
local prompt = nil
local promptNpc = nil
local labelLent = false
local promptFailed = false
local waitRelease = false
local nextCheck = 0
local HOLD_MS = 1000
local PROMPT_LABEL = vise.joaat("INTERACT_SELL")
local X_ACTION = vise.joaat("INPUT_CONTEXT_X")

local function log(s) vise.log(TAG .. tostring(s)) end
local function debug_log(s)
    if DEBUG_LOGGING then log(s) end
end

local function read(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end

local function tip(text)
    log(text)
    if vise.gameui.available() then
        pcall(vise.gameui.notice, "tip", "", text, nil, 3)
    end
end

local function hex(n)
    if type(n) == "number" then return string.format("%08X", n) end
    return "unknown"
end

local function money(amount)
    if type(amount) ~= "number" then return "Price unavailable" end
    local digits = tostring(math.floor(amount))
    while true do
        local nextDigits, changes = string.gsub(digits, "^(-?%d+)(%d%d%d)", "%1,%2")
        digits = nextDigits
        if changes == 0 then break end
    end
    return "$" .. digits
end

local function release_preview()
    local old = preview
    preview = nil
    if old and old.requested and old.key then
        pcall(vise.gameui.texture_set_release, old.key)
    end
end

-- Stock weapon icons are SINGLE UI pictures, not texture dictionaries.
-- VISE docs/ui/pictures.md: use their 64-bit MM3 key as BOTH picture and group.
-- Draw.image uses the dictionary sprite native and a JOAAT32 texture name,
-- which silently draws nothing for these assets even when texture_set is ready.
local SINGLE_SPRITE = "GRAPHICS::_DRAW_SPRITE_WITH_UV"
local SINGLE_SPRITE_SIG = "u64,u64,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"

local function draw_single_weapon(p, centerX, centerY, width, height)
    if p.nativeFailed then return false end
    local screenW, screenH = Draw.width(), Draw.height()
    local ok, why = pcall(vise.native.call, SINGLE_SPRITE, SINGLE_SPRITE_SIG,
        p.key, p.key, centerX/screenW, centerY/screenH,
        width/screenW, height/screenH, 0.0,
        255, 255, 255, 255, 0.0, 0.0, 1.0, 1.0)
    if not ok then
        p.nativeFailed = true
        log("single-picture draw failed: " .. tostring(why))
        return false
    end
    if not p.drawLogged then
        p.drawLogged = true
        debug_log("single-picture sprite submitted: " .. p.item.spec .. " " .. p.key)
    end
    return true
end

local function draw_preview(item, dt)
    if viewDisabled then return end
    if not item then release_preview(); return end
    if not preview or preview.item ~= item then
        release_preview()
        preview = { item = item, began = vise.time.clock(), nextRequest = 0,
            key = item.spec and vise.mm3_64(item.spec) or nil }
    end
    local p = preview
    local now = vise.time.clock()
    -- Defer streaming until the highlight settles. One texture, never a
    -- catalog-wide prefetch, and stop requesting after two seconds.
    if p.key and not p.ready and not p.failed and now - p.began >= 0.18 and now >= p.nextRequest then
        if now - p.began > 2 then
            p.failed = true
        else
            p.nextRequest = now + 0.16
            p.requested = true
            local ok, ready, why = pcall(vise.gameui.texture_set, p.key)
            if ok and ready == true then
                p.ready = true
                debug_log("weapon preview texture ready: " .. item.spec)
            elseif not ok or ready == nil then
                p.failed = true
                log("weapon preview texture unavailable: " .. tostring(why or ready))
            end
        end
    end
    local ok, why = pcall(function()
        Draw.begin_frame(dt)
        local w, h = 302, 228
        local x, y = Draw.width() - w - 62, Draw.height() * 0.31
        Draw.rect(x, y, w, h, { 16, 18, 20, 0.86 })
        Draw.frame(x, y, w, h, 1, { 170, 175, 175, 0.55 })
        Draw.text(item.name, x+14, y+12, { size = 24, face = "condensed", max_width = w-28 })
        Draw.text(item.label, x+14, y+42, { size = 16, color = { 192, 198, 200, 1 } })
        Draw.rect(x+14, y+67, w-28, 105, { 0, 0, 0, 0.32 })
        Draw.text("CASH OFFER", x+14, y+183, { size = 15, face = "bold", color = { 170, 182, 175, 1 } })
        Draw.text(money(item.offer), x+w-14, y+178, { size = 30, align = "right", face = "condensed", color = { 139, 225, 152, 1 } })
        -- Submit the single sprite after the panel and its image backdrop.
        local drawn = p.ready and Draw.backend() == "game"
            and draw_single_weapon(p, x+w/2, y+119.5, w-104, 96)
        if not drawn then
            local message = (p.key and not p.ready and not p.failed) and "Loading preview..." or "Preview unavailable"
            Draw.text(message, x+w/2, y+106, { align = "center", size = 17, color = { 180, 185, 185, 1 } })
        end
        Draw.end_frame()
    end)
    if not ok then
        viewDisabled = true
        release_preview()
        log("weapon preview disabled: " .. tostring(why))
    end
end

local function get_player()
    local ped = read("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) then return nil end
    local x, y, z = read("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then return nil end
    local interior = read("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
    if type(interior) ~= "number" or read("INTERIOR::IS_VALID_INTERIOR", "i32->b", interior) ~= true then
        return nil
    end
    return { ped = ped, x = x, y = y, z = z, interior = interior }
end

local function get_shop()
    local player = get_player()
    if not player then return nil end
    local index = read("PLAYER::GET_PLAYER_INDEX", "->i32")
    if type(index) ~= "number" or index < 0 then return nil end
    local out = buffer.create(16)
    if read("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,b,b->b", index, out, false, false) ~= true then
        return nil
    end
    local npc = buffer.readstring(out, 0, 16)
    if not vise.native.handle_valid(npc) or npc == player.ped then return nil end
    if read("ENTITY::IS_ENTITY_A_PED", "h->b", npc) ~= true then return nil end
    if read("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", npc) ~= player.interior then return nil end
    local nx, ny, nz = read("ENTITY::GET_ENTITY_COORDS", "h,b->v3", npc, true)
    if type(nx) ~= "number" or type(ny) ~= "number" or type(nz) ~= "number" then return nil end
    if (nx-player.x)^2 + (ny-player.y)^2 + (nz-player.z)^2 > 4.5^2 then return nil end
    local kind = buffer.create(16)
    local name = read("PLAYER::GET_DISCOVERABLE_NAME_HASH_AND_TYPE_FOR_ENTITY", "h,buf->u32", npc, kind)
    if type(name) ~= "number" or buffer.readu32(kind, 0) ~= 4 then return nil end
    local location = read("MISC::_FIND_CLOSEST_LOCATION_OF_TYPE", "v3,f32,u32->u32",
        player.x, player.y, player.z, SEARCH_RADIUS, LOCATION_TYPE)
    if type(location) ~= "number" or location == 0 then return nil end
    local category = read("MISC::_GET_DISCOVERABLE_LOCATION_ATTRIBUTE_HASH", "u32,u32->u32",
        location, CATEGORY_ATTRIBUTE)
    if not SHOP_CATEGORIES[category] then return nil end
    player.location = location
    player.category = category
    player.npc = npc
    return player
end

-- Use the game's registered hold interaction. Do not intercept or disable
-- the normal merchant actions, and do not keep a prompt outside this context.
local function remove_prompt()
    if prompt ~= nil then
        local old = prompt
        prompt = nil
        promptNpc = nil
        local ok, why = pcall(vise.native.call, "HUD::_UI_PROMPT_DELETE", "i32->", old)
        if not ok then log("prompt cleanup failed: " .. tostring(why)) end
    end
    if labelLent then
        labelLent = false
        local ok, why = pcall(vise.native.call, "VISE::_CLEAR_TEXT_LABEL", "u32->b", PROMPT_LABEL)
        if not ok then log("text cleanup failed: " .. tostring(why)) end
    end
end

local function checked(name, sig, ...)
    debug_log("register: " .. name)
    return vise.native.call(name, sig, ...)
end

local function create_prompt(shop)
    if promptFailed then return end
    debug_log("focused gun dealer; location=" .. hex(shop.location) .. " category=" .. hex(shop.category))
    local ok, why = pcall(function()
        local title = "Sell Guns (Hold)"
        local words = buffer.create(#title + 1)
        buffer.writestring(words, 0, title)
        assert(checked("VISE::_SET_TEXT_LABEL", "u32,buf->b", PROMPT_LABEL, words) == true, "text label unavailable")
        labelLent = true
        local id = checked("HUD::_UI_PROMPT_REGISTER_BEGIN", "->i32")
        assert(type(id) == "number" and id >= 0, "prompt allocation failed")
        prompt = id
        promptNpc = shop.npc
        checked("HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, PROMPT_LABEL)
        local slot = checked("HUD::_UI_PROMPT_SET_CONTROL_ACTION", "i32,u32->i32", id, X_ACTION)
        assert(type(slot) == "number" and slot >= 0 and slot < 4, "X action could not be assigned")
        checked("HUD::_UI_PROMPT_SET_TYPE", "i32,i32->", id, 17)
        checked("HUD::_UI_PROMPT_CONTEXT_SET_ENTITY", "i32,h->", id, shop.npc)
        checked("HUD::_UI_PROMPT_CONTEXT_SET_RADIUS", "i32,f32->", id, 4.5)
        checked("HUD::UI_PROMPT_SET_HOLD_MODE", "i32,i32->", id, HOLD_MS)
        checked("HUD::_UI_PROMPT_END_REGISTRATION", "i32->", id)
        assert(checked("HUD::_UI_PROMPT_IS_VALID", "i32->b", id) == true, "registered prompt is invalid")
    end)
    if not ok then
        log("prompt disabled for this session: " .. tostring(why))
        remove_prompt()
        promptFailed = true
        return
    end
    debug_log("native Hold X prompt registered")
end

local function close_menu()
    if menu then
        pcall(List.close)
        menu = nil
    end
    release_preview()
end

local function still_near(shop)
    local p = get_player()
    if not p or p.ped ~= shop.ped or p.interior ~= shop.interior then return false end
    if (p.x-shop.x)^2 + (p.y-shop.y)^2 + (p.z-shop.z)^2 > 3.0^2 then return false end
    if not vise.native.handle_valid(shop.npc) then return false end
    if read("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", shop.npc) ~= p.interior then return false end
    local x, y, z = read("ENTITY::GET_ENTITY_COORDS", "h,b->v3", shop.npc, true)
    return type(x) == "number" and type(y) == "number" and type(z) == "number"
        and (p.x-x)^2 + (p.y-y)^2 + (p.z-z)^2 <= 4.5^2
end

local function cash(amount)
    local ok, result = pcall(vise.native.call, "VISE::_ADD_CASH", "u32,i64->i64", WALLET_PATHSET, amount)
    if ok and type(result) == "number" and result >= 0 and result == math.floor(result) then return result end
    log("cash native failed: amount=" .. tostring(amount) .. " ok=" .. tostring(ok) .. " result=" .. tostring(result))
    return nil
end

local function inventory_id(ped)
    local ok, id = pcall(vise.native.call, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
    -- VISE's own vise_helpers documents inventory IDs such as 0xC0000002.
    -- In the i32 return these are negative but VALID. Only 0 and -1 are invalid.
    if ok and type(id) == "number" and id ~= 0 and id ~= -1 and id ~= 0xFFFFFFFF then
        return id
    end
    log("inventory native failed: ok=" .. tostring(ok) .. " id=" .. tostring(id))
    return nil
end

local function item_record(inv, guid)
    local rec = buffer.create(128)
    local found = read("INVENTORY::INVENTORY_GET_INVENTORY_ITEM", "i32,buf,buf,b->b", inv, guid, rec, false)
    if found == true then return true, rec end
    return found, nil
end

local ZERO_GUID = string.rep("\0", 16)
local function guid_bytes(guid) return buffer.readstring(guid, 0, 16) end
local function carried(ped, hash)
    return read("WEAPON::IS_PED_CARRYING_WEAPON", "h,u32->b", ped, hash)
end

-- Model-level carrying is not proof that a particular inventory copy is on the
-- wheel. This inventory flag is logged for diagnostics only: in the v10 test
-- it reported true for an owned record which the ped's removal native ignored,
-- and false for the corresponding carried-slot candidate. The reference mod's
-- call sites use a signed inventory ID and a pointer to the 16-byte GUID, and
-- return a byte-sized boolean (native 0xDF7F8024FCA558F1, build 1.0.2.1).
-- Only call this on a validated live record, never a missing or guessed GUID.
local function equipped_weapon_item(inv, guid)
    local name = "INVENTORY::_INVENTORY_IS_WEAPON_ITEM_EQUIPPED"
    if not vise.native.resolve(name) then return nil end
    local equipped = read(name, "i32,buf->b", inv, guid)
    if type(equipped) == "boolean" then return equipped end
    return nil
end

local function current_weapon_guid(ped)
    local name = "WEAPON::_GET_CURRENT_PED_WEAPON_GUID"
    if not vise.native.resolve(name) then return nil end
    local guid = buffer.create(32)
    if read(name, "h,buf->b", ped, guid) == true and guid_bytes(guid) ~= ZERO_GUID then
        return guid_bytes(guid)
    end
    return nil
end

local function attached_guid(ped, slot, alternate)
    local guid = buffer.create(32)
    local found = read("WEAPON::GET_PED_WEAPON_GUID_AT_ATTACH_POINT", "h,buf,i32,b->b", ped, guid, slot, alternate)
    return found, guid
end

-- Long guns can be in the active ped's carried set without occupying a
-- physical attachment point. Follow a real attached item (including Unarmed)
-- to that character's weapon locker; never search the other character's locker.
-- Inventory record layout and weapon slots: Kerosene weapon parts research.
local LOCKER_ITEM = 0x7A2BBA25
local CHARACTER_ITEM = 0x4F31C2D3
local LOCKER_SLOT = 0x5FF915FB
local GUN_SLOTS = { [0x7A78C04D] = true, [0xB0D77466] = true, [0x1D2757A5] = true }
local OWNED_WEAPONS_SLOT = 0x7A78C04D -- SLOTID_OWNED_WEAPONS_0
local OBSERVED_CARRY_SLOT = 0x1D2757A5 -- successful Duke 556 / Girardi AZ1200 locker sales
local MAX_LOCKER_CHILDREN = 128

local function choose_locker_match(matches, currentGuid)
    -- The actual current weapon GUID is stronger than any inventory flag or
    -- slot inference. Unlike model hash alone, this names one physical copy.
    if currentGuid then
        for _, match in ipairs(matches) do
            if guid_bytes(match.guid) == currentGuid then return match, "current-guid" end
        end
    end
    if #matches == 1 then return matches[1], "unique-record" end
    -- Known pattern from the user's logs: the same model exists in the owned
    -- locker slot and in the slot that successful long-gun sales use. v10's
    -- equipped flag pointed at the owned record and its removal was a no-op.
    -- Prefer precisely ONE matching record in the observed carry slot, and
    -- only when every other candidate is in the known owned slot. Unknown
    -- combinations (including B0D77466) or two candidates in the carry slot
    -- are intentionally not guessed. This is an empirical slot rule, not a
    -- general mapping of every wheel position or every inventory record.
    local selected
    for _, match in ipairs(matches) do
        if match.inventorySlot == OBSERVED_CARRY_SLOT then
            if selected then return nil end
            selected = match
        elseif match.inventorySlot ~= OWNED_WEAPONS_SLOT then
            return nil
        end
    end
    if selected then return selected, "observed-carry-slot" end
    return nil
end

local function record_guid(record, offset)
    local guid = buffer.create(32)
    buffer.copy(guid, 0, record, offset, 16)
    return guid
end

local function record_parent_is(record, guid)
    return buffer.readstring(record, 0x14, 16) == guid_bytes(guid)
end

local function locker_from_anchor(s, anchor)
    local ped = s.shop.ped
    local attached, live = attached_guid(ped, anchor.slot, anchor.alternate)
    if attached ~= true or guid_bytes(live) ~= guid_bytes(anchor.guid) then return nil end
    local found, record = item_record(s.inv, anchor.guid)
    if found ~= true or guid_bytes(record) ~= guid_bytes(anchor.guid) then return nil end
    -- The exact record's parent chain is the ownership proof. Stop at the
    -- locker or the character node; never walk down from a shared root.
    local seen = {}
    for _ = 1, 5 do
        local parent = record_guid(record, 0x14)
        local bytes = guid_bytes(parent)
        if bytes == ZERO_GUID or seen[bytes] then return nil end
        seen[bytes] = true
        local ok, node = item_record(s.inv, parent)
        if ok ~= true or guid_bytes(node) ~= bytes then return nil end
        local hash = buffer.readu32(node, 0x10)
        debug_log("locker ancestor " .. hex(hash))
        if hash == LOCKER_ITEM then
            -- Verify this is a character-owned locker, not a generic item.
            local owner = record_guid(node, 0x14)
            if guid_bytes(owner) == ZERO_GUID then return nil end
            local ownerOK, ownerRecord = item_record(s.inv, owner)
            if ownerOK == true and guid_bytes(ownerRecord) == guid_bytes(owner)
                and buffer.readu32(ownerRecord, 0x10) == CHARACTER_ITEM then
                return parent, node
            end
            return nil
        end
        if hash == CHARACTER_ITEM then
            -- Unarmed may be attached directly under the character instead.
            -- The character has exactly one weapon-locker slot.
            if not vise.native.resolve("INVENTORY::INVENTORY_GET_GUID_FROM_ITEMID") then return nil end
            local locker = buffer.create(32)
            local got = read("INVENTORY::INVENTORY_GET_GUID_FROM_ITEMID", "i32,buf,u32,u32,buf->b",
                s.inv, parent, LOCKER_ITEM, LOCKER_SLOT, locker)
            if got ~= true or guid_bytes(locker) == ZERO_GUID then return nil end
            local liveOK, lockerRecord = item_record(s.inv, locker)
            if liveOK == true and guid_bytes(lockerRecord) == guid_bytes(locker)
                and buffer.readu32(lockerRecord, 0x10) == LOCKER_ITEM
                and record_parent_is(lockerRecord, parent) then
                return locker, lockerRecord
            end
            return nil
        end
        record = node
    end
    return nil
end

local function locker_candidates_unchanged(s)
    local locker, liveLocker = locker_from_anchor(s, s.lockerAnchor)
    if not locker or guid_bytes(locker) ~= guid_bytes(s.locker)
        or buffer.readu32(liveLocker, 0x38) ~= s.lockerCount then return false end
    for _, candidate in ipairs(s.lockerCandidates or s.matches) do
        local candidateOK, liveCandidate = item_record(s.inv, candidate.guid)
        if candidateOK ~= true or guid_bytes(liveCandidate) ~= guid_bytes(candidate.guid)
            or buffer.readu32(liveCandidate, 0x10) ~= s.item.hash
            or buffer.readu32(liveCandidate, 0x30) ~= 1
            or buffer.readu32(liveCandidate, 0x24) ~= candidate.inventorySlot
            or not record_parent_is(liveCandidate, locker) then return false end
    end
    return true
end

local function blocked_sale(message, uncertain)
    if uncertain then salesLocked = true end
    sale = nil
    release_preview()
    tip(message)
end

local function begin_sale(shop, item)
    if salesLocked or sale then tip("Sales disabled or another sale is pending."); return end
    if not item or not item.offer or item.offer <= 0 or not still_near(shop) then
        tip("Sale cancelled: return to the gun counter."); return
    end
    -- Resolve before doing anything irreversible.
    for _, native in ipairs({
        "VISE::_ADD_CASH", "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED",
        "INVENTORY::INVENTORY_GET_INVENTORY_ITEM",
        "WEAPON::GET_PED_WEAPON_GUID_AT_ATTACH_POINT",
        "WEAPON::_REMOVE_WEAPON_FROM_PED_BY_GUID"
    }) do
        if not vise.native.resolve(native) then tip("Sale unavailable: " .. native); return end
    end
    local inv = inventory_id(shop.ped)
    local balance = cash(0)
    log("sale wallet/inventory: id=" .. tostring(inv) .. " cash=" .. tostring(balance))
    if not inv then tip("Sale cancelled: player inventory unavailable."); return end
    if balance == nil then tip("Sale cancelled: cash wallet unavailable."); return end
    if balance + item.offer > CASH_CAP then tip("Not enough room in your cash wallet."); return end
    if carried(shop.ped, item.hash) ~= true then tip("You no longer carry that gun."); return end
    -- The shared inventory count can be 0 for a currently carried gun (K17
    -- was observed in a live attach slot with a real item record). It is not
    -- authoritative for a single physical gun. Resolve the selected GUID instead.
    -- The lookup is read-only and spread over frames. Do not guess a GUID,
    -- remove a category, or sell weapons stored on the other character.
    sale = { phase = "locate", shop = shop, item = item, inv = inv,
        slot = 0, alternate = false, matches = {}, seen = {}, anchors = {}, started = vise.time.clock() }
    log("sale preflight: " .. item.name .. " offer=" .. money(item.offer) .. " cash=" .. money(balance))
end

local function sale_tick()
    local s = sale
    if not s then return end
    local elapsed = vise.time.clock() - s.started
    local ped = s.shop.ped
    local item = s.item
    if s.phase == "locker_anchor" then
        if not still_near(s.shop) or elapsed > 5 then
            blocked_sale("Sale cancelled before removal.", false); return
        end
        local anchor = s.anchors[s.anchorIndex]
        if not anchor then
            blocked_sale("Could not find your character's weapon locker. Nothing sold.", false); return
        end
        s.anchorIndex += 1
        local locker, record = locker_from_anchor(s, anchor)
        if locker then
            local count = buffer.readu32(record, 0x38)
            debug_log("active weapon locker found: " .. count .. " children")
            if count == 0 or count > MAX_LOCKER_CHILDREN or not vise.native.resolve("INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD") then
                blocked_sale("Weapon locker could not be read safely. Nothing sold.", false); return
            end
            s.locker = locker
            s.lockerAnchor = anchor
            s.lockerCount = count
            s.childIndex = 0
            s.lockerSeen = {}
            s.phase = "locker_scan"
        end
        return
    end
    if s.phase == "locker_scan" then
        if not still_near(s.shop) or elapsed > 5 then
            blocked_sale("Sale cancelled before removal.", false); return
        end
        -- Read only this locker, at most four children and two milliseconds
        -- per tick. Never enumerate the shared inventory or guess another item.
        local began = vise.time.clock()
        for _ = 1, 4 do
            if s.childIndex >= s.lockerCount then break end
            local child = buffer.create(128)
            local index = s.childIndex
            local ok = read("INVENTORY::_INVENTORY_GET_INVENTORY_ITEM_CHILD", "i32,buf,i32,buf->b",
                s.inv, s.locker, index, child)
            s.childIndex += 1
            if ok ~= true or not record_parent_is(child, s.locker) then
                log("invalid weapon locker child at " .. index)
                blocked_sale("Weapon locker changed during lookup. Nothing sold.", false); return
            end
            local hash = buffer.readu32(child, 0x10)
            local slot = buffer.readu32(child, 0x24)
            local qty = buffer.readu32(child, 0x30)
            debug_log("locker child " .. index .. ": item=" .. hex(hash) .. " slot=" .. hex(slot) .. " qty=" .. qty)
            if hash == item.hash then
                local guid = record_guid(child, 0)
                local bytes = guid_bytes(guid)
                if not GUN_SLOTS[slot] or qty ~= 1 or bytes == ZERO_GUID or s.lockerSeen[bytes] then
                    blocked_sale("Selected locker gun is ambiguous. Nothing sold.", false); return
                end
                s.lockerSeen[bytes] = true
                local equipped = equipped_weapon_item(s.inv, guid)
                debug_log("locker candidate: item=" .. hex(hash) .. " slot=" .. hex(slot)
                    .. " flag=" .. tostring(buffer.readu32(child, 0x28)) .. " equipped=" .. tostring(equipped))
                s.matches[#s.matches+1] = { guid = guid, source = "locker", inventorySlot = slot, equipped = equipped }
            end
            if vise.time.clock()-began >= FRAME_BUDGET then break end
        end
        if s.childIndex >= s.lockerCount then
            if #s.matches == 0 then
                blocked_sale("Could not locate this gun in your weapon locker. Nothing sold.", false); return
            end
            local selected, proof = choose_locker_match(s.matches, current_weapon_guid(ped))
            if not selected then
                log("carried-slot lookup unresolved for " .. #s.matches .. " matching locker items")
                blocked_sale("Could not identify the carried copy. Nothing sold.", false); return
            end
            s.lockerCandidates = s.matches
            s.matches = { selected }
            selected.proof = proof
            log("locker selected slot=" .. hex(selected.inventorySlot)
                .. " proof=" .. proof .. " candidates=" .. #s.lockerCandidates
                .. " inventoryEquipped=" .. tostring(selected.equipped))
            s.phase = "locker_ready"
        end
        return
    end
    if s.phase == "locate" or s.phase == "locker_ready" then
        if not still_near(s.shop) or elapsed > 5 then
            blocked_sale("Sale cancelled before removal.", false); return
        end
        -- Query both documented boolean modes for the six on-body positions.
        -- Some holstered or alternate carry points are absent in one mode.
        if s.phase == "locate" and s.slot <= 5 then
            local slot, alternate = s.slot, s.alternate
            local ok, guid = attached_guid(ped, slot, alternate)
            debug_log("sale attach " .. slot .. " alt=" .. tostring(alternate) .. ": " .. tostring(ok))
            if alternate then s.slot += 1 end
            s.alternate = not alternate
            local bytes = guid_bytes(guid)
            if ok == true and bytes ~= ZERO_GUID and not s.seen[bytes] then
                local found, record = item_record(s.inv, guid)
                if found == true then
                    s.seen[bytes] = true
                    local hash = buffer.readu32(record, 0x10)
                    local qty = buffer.readu32(record, 0x30)
                    debug_log("attached item " .. hex(hash) .. " record quantity=" .. qty .. " GUID match=" .. tostring(guid_bytes(record) == bytes))
                    if guid_bytes(record) == bytes then
                        local anchor = { guid = guid, slot = slot, alternate = alternate }
                        -- Prefer a known equipped stock gun over the unarmed
                        -- record, whose parent may be a non-weapon container.
                        if GUN_DATA[hash] then
                            table.insert(s.anchors, 1, anchor)
                        else
                            s.anchors[#s.anchors+1] = anchor
                        end
                        if hash == item.hash and qty == 1 then
                            s.matches[#s.matches+1] = { guid = guid, slot = slot, alternate = alternate, source = "attachment" }
                        end
                    end
                end
            end
            return
        end
        if s.phase == "locate" and #s.matches == 0 then
            debug_log("no physical gun attachment; looking in active character's weapon locker")
            s.anchorIndex = 1
            s.phase = "locker_anchor"
            s.started = vise.time.clock()
            return
        end
        if #s.matches ~= 1 then
            blocked_sale("Could not identify one exact carried gun. Nothing sold.", false); return
        end
        local match = s.matches[1]
        local guid = match.guid
        local found, record = item_record(s.inv, guid)
        if found ~= true or guid_bytes(record) ~= guid_bytes(guid) or buffer.readu32(record, 0x10) ~= item.hash
            or buffer.readu32(record, 0x30) ~= 1 or inventory_id(ped) ~= s.inv
            or carried(ped, item.hash) ~= true then
            blocked_sale("Gun inventory changed. Nothing sold.", false); return
        end
        if match.source == "locker" then
            -- Reconfirm the active character owning the locker, the selected
            -- gun's exact parent, slot, and unchanged complete child count.
            if not locker_candidates_unchanged(s) then
                blocked_sale("Weapon locker changed. Nothing sold.", false); return
            end
            if match.proof == "current-guid" and current_weapon_guid(ped) ~= guid_bytes(guid) then
                blocked_sale("Selected weapon changed. Nothing sold.", false); return
            end
        else
            local stillAttached, liveGuid = attached_guid(ped, match.slot, match.alternate)
            if stillAttached ~= true or guid_bytes(liveGuid) ~= guid_bytes(guid) then
                blocked_sale("Gun inventory changed. Nothing sold.", false); return
            end
        end
        -- Dropping a gun onto the ground and selling/removing its exact
        -- inventory record are different actions. The drop predicate rejected
        -- a confirmed Girardi in shop context; do not require it for a sale.
        -- No category removal, no forced drop, and no guessed variant mapping.
        local before = cash(0)
        if before == nil or before + item.offer > CASH_CAP then
            blocked_sale("Cash wallet unavailable or full. Nothing sold.", false); return
        end
        -- Exact GUID removal uses the game's own removal reason. No fallback
        -- that drops a pickup or removes another gun of the same category.
        s.guid = guid
        s.source = match.source
        s.proof = match.proof or "attachment"
        s.cashBefore = before
        s.sawMutation = false
        s.attachSlot = match.slot
        s.attachAlternate = match.alternate
        s.phase = "verify"
        s.started = vise.time.clock()
        s.missing = 0
        log("requesting single GUID removal: " .. item.name .. " source=" .. tostring(match.source)
            .. " slot=" .. tostring(match.slot) .. " alt=" .. tostring(match.alternate)
            .. " inventorySlot=" .. (match.inventorySlot and hex(match.inventorySlot) or "n/a")
            .. " proof=" .. s.proof)
        local ok, why = pcall(vise.native.call, "WEAPON::_REMOVE_WEAPON_FROM_PED_BY_GUID", "h,buf,u32->", ped, guid, REMOVE_REASON)
        if not ok then
            log("removal call failed: " .. tostring(why))
            blocked_sale("Sale uncertain. Check inventory and reload your manual save if needed.", true)
        end
        return
    end
    if s.phase == "verify" then
        -- Once removal was requested, complete verification even if the
        -- player releases LT or leaves the counter. Never run removal twice.
        local current = read("PLAYER::PLAYER_PED_ID", "->h")
        if current ~= ped or inventory_id(ped) ~= s.inv then
            blocked_sale("Sale interrupted. Check inventory and reload your manual save if needed.", true); return
        end
        local found, liveRecord = item_record(s.inv, s.guid)
        local slotFound, attachmentGone, sameAttachment
        if s.source == "locker" then
            -- Only a live current-weapon GUID is independent proof that the
            -- exact copy was carried. For an empirical slot match or a unique
            -- inventory record, also require the model to leave the wheel.
            slotFound = carried(ped, item.hash)
            attachmentGone = s.proof == "current-guid" or slotFound == false
        else
            local liveGuid
            slotFound, liveGuid = attached_guid(ped, s.attachSlot, s.attachAlternate)
            sameAttachment = slotFound == true and guid_bytes(liveGuid) == guid_bytes(s.guid)
            attachmentGone = slotFound == false
                or (slotFound == true and guid_bytes(liveGuid) ~= ZERO_GUID and guid_bytes(liveGuid) ~= guid_bytes(s.guid))
        end
        local sameRecord = found == true and guid_bytes(liveRecord) == guid_bytes(s.guid)
            and buffer.readu32(liveRecord, 0x10) == item.hash and buffer.readu32(liveRecord, 0x30) == 1
        -- If any poll saw an unexpected/missing record or a change in carried
        -- state, we cannot later classify this transaction as a harmless no-op.
        if not sameRecord or slotFound ~= true or (s.source == "attachment" and not sameAttachment) then
            s.sawMutation = true
        end
        -- Verify the exact record and its carried state or last attachment.
        if found == false and attachmentGone then
            s.missing += 1
        else
            s.missing = 0
        end
        if s.missing >= 3 then
            local before = cash(0)
            if before == nil or before + item.offer > CASH_CAP then
                blocked_sale("Gun removed but cash unavailable. Reload your manual save.", true); return
            end
            s.phase = "credit"
            s.started = vise.time.clock()
            s.expectedCash = before + item.offer
            log("confirmed removal; credit cash once: " .. money(item.offer) .. " before=" .. money(before))
            local credited = cash(item.offer)
            log("cash credit native result=" .. tostring(credited) .. " expected=" .. tostring(s.expectedCash))
            return
        end
        if elapsed >= 5 then
            log("removal verification timeout: found=" .. tostring(found) .. " attach=" .. tostring(slotFound) .. " gone=" .. tostring(attachmentGone))
            -- A confirmed refusal is not an uncertain transaction. Release the
            -- sale lock only when all observed states remained unchanged, the
            -- original candidates and their locker are intact, and the cash
            -- balance is exactly as it was before the removal request. Never
            -- retry automatically, and never credit cash without removal.
            if not s.sawMutation and sameRecord and slotFound == true
                and ((s.source == "locker" and locker_candidates_unchanged(s))
                    or (s.source == "attachment" and sameAttachment))
                and cash(0) == s.cashBefore then
                log("confirmed no-op removal; inventory and cash unchanged; sales remain available")
                blocked_sale("Gun was not removed. No cash paid. You may sell another gun.", false); return
            end
            blocked_sale("Removal could not be verified. Check inventory; reload your save if needed.", true)
        end
        return
    end
    if s.phase == "credit" then
        -- Never issue a second payout. Poll the actual wallet for its new
        -- balance instead of risking a duplicate if the first update is delayed.
        local after = cash(0)
        if after == s.expectedCash then
            log("cash payout verified: " .. money(after))
            sale = nil
            tip("Sold " .. item.name .. " for " .. money(item.offer) .. " cash.")
            waitRelease = true
        elseif elapsed >= 2 then
            log("cash verification timeout: expected=" .. tostring(s.expectedCash) .. " actual=" .. tostring(after))
            blocked_sale("Cash payout uncertain. Do not retry; check wallet or reload your manual save.", true)
        end
    end
end

local function start(shop)
    if not shop then return end
    if salesLocked then
        tip("Sales locked after an uncertain result. Reload your manual save if needed."); return
    end
    if scanDisabled then
        tip("Inventory lookup disabled for this session. See VISE log."); return
    end
    scan = { shop = shop, rows = {}, index = 1, failed = 0, slow = 0,
        started = vise.time.clock(), worstCallMs = 0, worstBatchMs = 0 }
    debug_log(string.format("checking %d stock guns via carried-weapon lookup", #GUNS))
end

local function finish_scan()
    local task = scan
    scan = nil
    local now = get_player()
    if not now or now.ped ~= task.shop.ped or now.interior ~= task.shop.interior or (now.x-task.shop.x)^2 + (now.y-task.shop.y)^2 + (now.z-task.shop.z)^2 > 3.0^2 then
        tip("You moved away from the counter."); return
    end
    table.sort(task.rows, function(a, b) return a.name < b.name end)
    debug_log(string.format("carried inventory: guns=%d failed=%d elapsed=%.2fs worst native=%.2fms worst batch=%.2fms",
        #task.rows, task.failed, vise.time.clock()-task.started, task.worstCallMs, task.worstBatchMs))
    if task.failed > 0 then tip("Inventory lookup incomplete; no sales enabled."); return end
    if #task.rows == 0 then tip("No carried weapons found."); return end
    local rows = { { text = "Sell Guns", enabled = false } }
    local displayed = {}
    for i = 1, math.min(#task.rows, List.MAX_ROWS - 1) do
        local item = task.rows[i]
        rows[#rows+1] = { text = item.name .. " - " .. money(item.offer), enabled = item.offer ~= nil }
        displayed[#displayed+1] = item
        debug_log(string.format("offer %s: base=%s rate=%d%% offer=%s", item.name, money(item.basePrice), RESALE_PERCENT, money(item.offer)))
    end
    local started = vise.time.clock()
    local ok, opened, why = pcall(List.open, rows, { highlight = 2, stay_open = false })
    if not ok or not opened then
        tip("Sell menu unavailable: " .. tostring(why or opened)); return
    end
    menu = { kind = "list", rows = displayed, shop = task.shop, elapsed = 0 }
    debug_log(string.format("sell menu opened in %.2fms", (vise.time.clock()-started)*1000))
end

local function scan_batch()
    local task = scan
    if not task then return end
    local batchStarted = vise.time.clock()
    for _ = 1, BATCH_LIMIT do
        local entry = GUNS[task.index]
        if not entry then break end
        task.index += 1
        local hash = entry.hash
        local started = vise.time.clock()
        -- Confirmed cell layout: 16-byte ped reference plus a u32 weapon ID.
        -- Unlike HAS_PED_GOT_WEAPON, this checks the on-body carried set.
        local ok, carried = pcall(vise.native.call, "WEAPON::IS_PED_CARRYING_WEAPON", "h,u32->b", task.shop.ped, hash)
        local callMs = (vise.time.clock()-started)*1000
        task.worstCallMs = math.max(task.worstCallMs, callMs)
        if not ok or type(carried) ~= "boolean" then
            log("carried lookup unavailable: " .. tostring(carried))
            scan = nil
            scanDisabled = true
            tip("Carried-weapon lookup unavailable. See VISE log.")
            return
        end
        if carried then
            task.rows[#task.rows+1] = entry
                debug_log("carried " .. hex(hash) .. " " .. entry.name)
        end
        if callMs > 50 then
            task.slow += 1
            log(string.format("slow carried lookup %s: %.2fms", hex(hash), callMs))
            if callMs > 250 or task.slow >= 2 then
                scan = nil
                scanDisabled = true
                tip("Inventory lookup too slow; disabled for this session.")
                return
            end
        end
        if vise.time.clock()-batchStarted >= FRAME_BUDGET then break end
    end
    task.worstBatchMs = math.max(task.worstBatchMs, (vise.time.clock()-batchStarted)*1000)
    if task.index > #GUNS then finish_scan() end
end

local function tick(dt)
    if not vise.native.available() then return end
    if sale then
        sale_tick()
        return
    end
    if scan then
        if vise.input.pad_is_down("B") or vise.input.is_down("ESCAPE") then
            scan = nil
            return
        end
        scan_batch()
        return
    end
    if not menu then
        local xDown = vise.input.pad_is_down("X") or vise.input.is_down("X")
        local focusing = vise.input.pad_is_down("LT") or vise.input.is_down("RMB")
        if waitRelease then
            if xDown then return end
            waitRelease = false
        end
        if not focusing then
            remove_prompt()
            nextCheck = 0
            return
        end
        if promptFailed then return end

        -- Recheck the actual targeted NPC, not merely nearby store geometry.
        local now = vise.time.clock()
        if now >= nextCheck then
            nextCheck = now + 0.2
            local shop = get_shop()
            if not shop then
                remove_prompt()
                return
            end
            if prompt ~= nil and promptNpc ~= shop.npc then remove_prompt() end
            if prompt == nil then create_prompt(shop) end
        end
        if prompt ~= nil and read("HUD::_UI_PROMPT_HAS_HOLD_MODE_COMPLETED", "i32->b", prompt) == true then
            local shop = get_shop()
            local sameClerk = shop ~= nil and shop.npc == promptNpc
            remove_prompt()
            waitRelease = true
            if sameClerk then
                debug_log("Hold X completed; opening sell menu")
                start(shop)
            end
        end
        return
    end

    menu.elapsed += dt
    if menu.elapsed >= 0.75 then
        menu.elapsed = 0
        if not still_near(menu.shop) then
            close_menu(); return
        end
    end
    local ok, event, row = pcall(List.update)
    if not ok then log("menu update failed"); close_menu(); return end
    if event == "picked" then
        local previous = menu
        menu = nil
        local selected = previous.rows[(row or 1) - 1]
        release_preview()
        -- List.update closes the native list and consumes the edge press.
        -- A single A press now starts one validated transaction, no second menu.
        if selected then begin_sale(previous.shop, selected) end
    elseif event == "back" then
        menu = nil
        release_preview()
        debug_log("sell menu closed")
    elseif menu then
        draw_preview(menu.rows[List.highlighted() - 1], dt)
    end
end

local tickFailed = false
vise.on_tick(function(dt)
    if tickFailed then return end
    local ok, why = pcall(tick, dt)
    if not ok then
        log("disabled for this session after script error: " .. tostring(why))
        tickFailed = true
        scan = nil
        if sale then log("transaction interrupted by script error; inspect inventory/wallet before retrying"); salesLocked = true end
        sale = nil
        remove_prompt()
        close_menu()
    end
end)

vise.on_unload(function(reason)
    scan = nil
    if sale then log("unloaded during a pending sale; check inventory and wallet before retrying") end
    sale = nil
    if reason ~= "shutdown" then
        remove_prompt()
        close_menu()
    end
end)

log(string.format("loaded release 1.0: %d%% cash offer; debug_logging=%s", RESALE_PERCENT, tostring(DEBUG_LOGGING)))
