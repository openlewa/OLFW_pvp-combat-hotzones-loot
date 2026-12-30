local crates = {}

local function crateCount(enemyCount)
    enemyCount = math.max(0, tonumber(enemyCount) or 0)
    return math.max(2, math.floor((enemyCount + 3) / 4))
end

local function zoneOrigin(zoneId)
    if GetResourceState('pvp-zones') == 'started' then
        local zone = exports['pvp-zones']:GetHotzoneById(zoneId)
        if zone and zone.coords then
            return zone.coords
        end
    end
    return GetEntityCoords(PlayerPedId())
end

local function clearCrates()
    for i = 1, #crates do
        if crates[i].entity and DoesEntityExist(crates[i].entity) then
            DeleteEntity(crates[i].entity)
        end
    end
    crates = {}
end

local function spawnCrates(zoneId, origin, enemyCount)
    clearCrates()
    local model = joaat(Config.CrateProp or 'prop_box_ammo03a')
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(0)
    end
    if not HasModelLoaded(model) then
        return
    end

    local count = crateCount(enemyCount)
    for i = 1, count do
        local angle = (i / count) * math.pi * 2
        local dist = 8.0 + (i % 3) * 4.0
        local x = origin.x + math.cos(angle) * dist
        local y = origin.y + math.sin(angle) * dist
        local z = origin.z
        local found, groundZ = GetGroundZFor_3dCoord(x, y, z + 40.0, false)
        if found then
            z = groundZ
        end
        local entity = CreateObject(model, x, y, z, false, false, false)
        PlaceObjectOnGroundProperly(entity)
        FreezeEntityPosition(entity, true)
        crates[#crates + 1] = {
            id = ('%s:%d'):format(zoneId, i),
            index = i,
            entity = entity,
            weaponCrate = i <= #(Config.SessionWeapons or {})
        }
    end
    SetModelAsNoLongerNeeded(model)
end

RegisterNetEvent('pvp_hotzone_loot:client:start', function(zoneId, origin, enemyCount)
    spawnCrates(zoneId, vec3(origin.x, origin.y, origin.z), enemyCount)
end)

RegisterNetEvent('pvp_hotzone_loot:client:arm', function(zoneId, enemyCount)
    spawnCrates(zoneId, zoneOrigin(zoneId), enemyCount)
end)

RegisterNetEvent('pvp_hotzone_loot:client:stop', function()
    clearCrates()
end)

CreateThread(function()
    while true do
        local waitMs = 500
        if #crates > 0 then
            local coords = GetEntityCoords(PlayerPedId())
            for i = 1, #crates do
                local crate = crates[i]
                if crate.entity and DoesEntityExist(crate.entity) then
                    local crateCoords = GetEntityCoords(crate.entity)
                    if #(coords - crateCoords) <= (Config.InteractDistance or 2.0) then
                        waitMs = 0
                        BeginTextCommandDisplayHelp('STRING')
                        AddTextComponentSubstringPlayerName('Drücke ~INPUT_CONTEXT~ um die Vorratskiste zu öffnen')
                        EndTextCommandDisplayHelp(0, false, true, -1)
                        if IsControlJustReleased(0, 38) then
                            TriggerServerEvent('pvp_hotzone_loot:server:open', crate.id, crate.index, crate.weaponCrate)
                            DeleteEntity(crate.entity)
                            crate.entity = nil
                        end
                    end
                end
            end
        end
        Wait(waitMs)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        clearCrates()
    end
end)
