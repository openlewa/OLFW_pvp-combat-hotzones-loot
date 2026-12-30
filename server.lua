local opened = {}
local sessionWeapons = {}

local function crateCount(enemyCount)
    enemyCount = math.max(0, tonumber(enemyCount) or 0)
    return math.max(2, math.floor((enemyCount + 3) / 4))
end

local function enemyCount()
    if GetResourceState('pvp-combat-hotzones-Enemies') == 'started' then
        local ok, count = pcall(function()
            return exports['pvp-combat-hotzones-Enemies']:GetEnemyCount()
        end)
        if ok and tonumber(count) then
            return tonumber(count)
        end
    end
    return 15
end

local function playerInHotzone(src, zoneId)
    if GetResourceState('pvp-zones') ~= 'started' then
        return false
    end
    local zone = exports['pvp-zones']:GetPlayerZone(src)
    return zone and zone.type == 'hot' and (not zoneId or zone.id == zoneId)
end

AddEventHandler('pvp_zones:server:zoneChanged', function(src, oldZone, newZone)
    if newZone and newZone.type == 'hot' and newZone.id then
        TriggerClientEvent('pvp_hotzone_loot:client:arm', src, newZone.id, enemyCount())
    elseif oldZone and oldZone.type == 'hot' then
        TriggerClientEvent('pvp_hotzone_loot:client:stop', src)
        opened[src] = nil
    end
end)

RegisterNetEvent('pvp_hotzone_loot:server:open', function(crateId, crateIndex, weaponCrate)
    local src = source
    if type(crateId) ~= 'string' then
        return
    end

    local zoneId = crateId:match('^(.-):%d+$')
    if not playerInHotzone(src, zoneId) then
        return
    end

    opened[src] = opened[src] or {}
    if opened[src][crateId] then
        return
    end
    opened[src][crateId] = true

    local player = exports['nd-pvp-bridge']:GetPlayer(src)
    if player and player.addMoney then
        player.addMoney('cash', Config.CashPerCrate or 50, 'hotzone-crate')
    end

    exports.ox_inventory:AddItem(src, Config.SnackItem or 'burger', Config.SnackCount or 2)
    exports.ox_inventory:AddItem(src, Config.AmmoItem or 'ammo-rifle', Config.AmmoCount or 60)

    local common = Config.CommonWeapons or {}
    if #common > 0 then
        local commonWeapon = common[((tonumber(crateIndex) or 1) - 1) % #common + 1]
        exports.ox_inventory:AddItem(src, commonWeapon, 1)
    end

    if weaponCrate then
        local weapons = Config.SessionWeapons or {}
        local index = math.max(1, math.min(#weapons, tonumber(crateIndex) or 1))
        local weapon = weapons[index]
        if weapon then
            exports.ox_inventory:AddItem(src, weapon, 1, { sessionLoot = true })
            sessionWeapons[src] = sessionWeapons[src] or {}
            sessionWeapons[src][#sessionWeapons[src] + 1] = weapon
        end
    end

    exports['nd-pvp-bridge']:Notify(src, ('Vorratskiste: +$%d, Waffe, Munition und Snack.'):format(Config.CashPerCrate or 50), 'success')
end)

AddEventHandler('playerDropped', function()
    local src = source
    opened[src] = nil
    local weapons = sessionWeapons[src]
    sessionWeapons[src] = nil
    if not weapons then
        return
    end
    for i = 1, #weapons do
        exports.ox_inventory:RemoveItem(src, weapons[i], 1, { sessionLoot = true })
    end
end)

exports('GetCrateCount', crateCount)
