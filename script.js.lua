-- OKAZAKI / DANCE - Full Synced Lua Script (Macho DUI)
-- Creator: Knoxxdawgz

local DUI_URL = "https://kherrydance-del.github.io/dance/"
local VK_F9 = 120
local VK_INS = 45
local VK_LEFT = 37
local VK_UP = 38
local VK_RIGHT = 39
local VK_DOWN = 40
local VK_ENTER = 13

local CTL_F9 = 56
local CTL_INS = 121
local CTL_UP = 172
local CTL_DOWN = 173
local CTL_LEFT = 174
local CTL_RIGHT = 175
local CTL_ENTER = 191

local duiObj = nil
local menuVisible = false
local activeStates = {}
local selectedTargetServerId = nil
local noclipPos = nil
local hudHidden = false
local savedMinimapState = nil

local tabOrder = { "main", "self", "combat", "online", "txmenu", "vehicle" }
local catalogByTab = {
    main = {
        "quick_heal_clean",
        "revive_switch_script",
        "txtp_waypoint",
        "txnoclip",
        "native_godmode",
        "txrepair",
        "toggle_hud_overlay"
    },
    self = {
        "self_godmode",
        "self_godmode_2",
        "self_super_godmode",
        "self_super_jump",
        "self_super_punch",
        "self_invisibility",
        "self_noclip",
        "self_infinite_stamina",
        "self_revive_slide_native",
        "self_revive_slide_script",
        "self_solo_session",
        "self_anti_carry",
        "self_anti_bring",
        "self_anti_freeze",
        "self_anti_spectate"
    },
    combat = {
        "combat_anti_godmode",
        "combat_anti_aim",
        "combat_kill_anti",
        "combat_passive_mode",
        "combat_kill_passive_mode",
        "combat_anti_head",
        "combat_kill_anti_head",
        "combat_bypass_safe_zone",
        "combat_kill_player",
        "combat_damage_multiplier",
        "combat_one_tap"
    },
    online = {
        "online_select_unselect",
        "online_player_names_ids",
        "online_delete_vehicle",
        "online_unseat_vehicle",
        "online_kill_engine",
        "online_launch_vehicle",
        "online_launch_player",
        "online_kill_player",
        "online_spectate"
    },
    txmenu = {
        "tx_godmode",
        "tx_noclip",
        "tx_superjump",
        "tx_repaircar",
        "tx_tp_waypoint"
    },
    vehicle = {
        "vehicle_repair_car",
        "vehicle_full_upgrades",
        "vehicle_burst_wheel",
        "vehicle_fly_toggle",
        "vehicle_easy_drive",
        "vehicle_v12_engine",
        "vehicle_turbo",
        "vehicle_godmode_car"
    }
}

local currentTabIdx = 1
local currentRowIdx = 1

local function sendDui(payload)
    if not duiObj then return end
    pcall(function()
        if type(MachoSendDuiMessage) == "function" then
            MachoSendDuiMessage(duiObj, json.encode(payload))
        end
    end)
end

local function ensureDui()
    if duiObj then return true end
    local ok, res = pcall(function()
        return MachoCreateDui(DUI_URL, 1920, 1080)
    end)
    if ok and res then
        duiObj = res
        pcall(function()
            if type(MachoShowDui) == "function" then
                MachoShowDui(duiObj)
            end
        end)
        Wait(600)
        return true
    end
    return false
end

local function setMenuVisible(state)
    local nextState = state and true or false
    if nextState and not ensureDui() then return end
    menuVisible = nextState

    pcall(function()
        if duiObj then
            if menuVisible and type(MachoShowDui) == "function" then
                MachoShowDui(duiObj)
            elseif (not menuVisible) and type(MachoHideDui) == "function" then
                MachoHideDui(duiObj)
            end
        end
    end)

    sendDui({
        action = "toggleMenu",
        visible = menuVisible
    })
end

local function isAnyKeyJustTriggered(vkCode, ctlCode)
    local hit = false
    pcall(function()
        if type(IsRawKeyJustPressed) == "function" and IsRawKeyJustPressed(vkCode) then
            hit = true
        end
    end)
    if hit then return true end

    pcall(function()
        if IsControlJustPressed(0, ctlCode) or IsDisabledControlJustPressed(0, ctlCode)
            or IsControlJustReleased(0, ctlCode) or IsDisabledControlJustReleased(0, ctlCode) then
            hit = true
        end
    end)

    return hit
end

local function getClosestPlayerPed(myPed)
    local myCoords = GetEntityCoords(myPed)
    local closestPed = nil
    local closestServerId = nil
    local bestDist = 999999.0

    for _, playerId in ipairs(GetActivePlayers()) do
        local targetPed = GetPlayerPed(playerId)
        if targetPed ~= 0 and DoesEntityExist(targetPed) and targetPed ~= myPed then
            local tCoords = GetEntityCoords(targetPed)
            local dist = #(myCoords - tCoords)
            if dist < bestDist then
                bestDist = dist
                closestPed = targetPed
                closestServerId = GetPlayerServerId(playerId)
            end
        end
    end

    return closestPed, closestServerId
end

local function getTargetPed(myPed)
    if selectedTargetServerId then
        local playerIdx = GetPlayerFromServerId(selectedTargetServerId)
        if playerIdx and playerIdx ~= -1 then
            local tPed = GetPlayerPed(playerIdx)
            if tPed ~= 0 and DoesEntityExist(tPed) then
                return tPed, selectedTargetServerId
            end
        end
    end
    return getClosestPlayerPed(myPed)
end

local function healAndCleanPed(ped)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 100)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedDecorations(ped)
    ClearPedFacialDecorations(ped)
    ClearPedTasksImmediately(ped)
end

local function revivePed(ped, slideBoost)
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading, true, false)
    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z + 0.2, false, false, false)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 100)
    if slideBoost then
        local forward = GetEntityForwardVector(ped)
        ApplyForceToEntity(ped, 1, forward.x * 14.0, forward.y * 14.0, 1.5, 0.0, 0.0, 0.0, 0, true, true, true, false, true)
    end
end

local function tpToWaypoint(ped)
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return end
    local coords = GetBlipInfoIdCoord(blip)
    local veh = GetVehiclePedIsIn(ped, false)
    local target = (veh ~= 0 and DoesEntityExist(veh)) and veh or ped
    SetEntityCoordsNoOffset(target, coords.x, coords.y, coords.z + 1.0, false, false, false)
    local foundGround, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, 1000.0, false)
    if foundGround then
        SetEntityCoordsNoOffset(target, coords.x, coords.y, groundZ + 1.0, false, false, false)
    end
end

local function repairVehicle(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return end
    SetVehicleFixed(veh)
    SetVehicleDeformationFixed(veh)
    SetVehicleUndriveable(veh, false)
    SetVehicleEngineHealth(veh, 1000.0)
    SetVehicleBodyHealth(veh, 1000.0)
    SetVehiclePetrolTankHealth(veh, 1000.0)
end

local function applyFullUpgrades(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return end
    SetVehicleModKit(veh, 0)
    for modType = 0, 49 do
        local maxMod = GetNumVehicleMods(veh, modType)
        if maxMod > 0 then
            SetVehicleMod(veh, modType, maxMod - 1, false)
        end
    end
    ToggleVehicleMod(veh, 18, true)
    ToggleVehicleMod(veh, 22, true)
    repairVehicle(veh)
end

local function setHudHidden(hidden)
    hudHidden = hidden and true or false
    if hudHidden then
        savedMinimapState = IsRadarHidden()
        DisplayHud(false)
        DisplayRadar(false)
    else
        DisplayHud(true)
        DisplayRadar(not savedMinimapState)
    end
end

local function resetStateEffect(id, ped, playerId, veh)
    if id == "txnoclip" or id == "tx_noclip" or id == "self_noclip" then
        noclipPos = nil
        FreezeEntityPosition(ped, false)
        SetEntityCollision(ped, true, true)
    elseif id == "native_godmode" or id == "self_godmode" or id == "self_godmode_2" or id == "self_super_godmode" or id == "tx_godmode" then
        local anyGod = activeStates["native_godmode"] or activeStates["self_godmode"] or activeStates["self_godmode_2"] or activeStates["self_super_godmode"] or activeStates["tx_godmode"]
        if not anyGod then
            SetEntityInvincible(ped, false)
            SetPlayerInvincible(playerId, false)
        end
    elseif id == "self_invisibility" then
        SetEntityVisible(ped, true, false)
    elseif id == "self_super_punch" then
        SetPlayerMeleeWeaponDamageModifier(playerId, 1.0)
        SetPlayerMeleeWeaponDefenseModifier(playerId, 1.0)
    elseif id == "combat_passive_mode" then
        SetLocalPlayerAsGhost(false)
    elseif id == "combat_damage_multiplier" or id == "combat_one_tap" then
        local anyDmg = activeStates["combat_damage_multiplier"] or activeStates["combat_one_tap"]
        if not anyDmg then
            SetPlayerWeaponDamageModifier(playerId, 1.0)
        end
    elseif id == "online_spectate" then
        NetworkSetInSpectatorMode(false, ped)
    elseif id == "vehicle_godmode_car" then
        if veh ~= 0 and DoesEntityExist(veh) then
            SetEntityInvincible(veh, false)
            SetVehicleCanBeVisiblyDamaged(veh, true)
        end
    elseif id == "vehicle_turbo" then
        if veh ~= 0 and DoesEntityExist(veh) then
            SetVehicleModKit(veh, 0)
            ToggleVehicleMod(veh, 18, false)
        end
    elseif id == "vehicle_v12_engine" then
        if veh ~= 0 and DoesEntityExist(veh) then
            SetVehicleEnginePowerMultiplier(veh, 1.0)
            SetVehicleEngineTorqueMultiplier(veh, 1.0)
        end
    end
end

local function onOptionToggled(id, enabled)
    if not id then return end
    local stateBool = enabled and true or false
    activeStates[id] = stateBool

    local ped = PlayerPedId()
    local playerId = PlayerId()
    local veh = GetVehiclePedIsIn(ped, false)

    if not stateBool then
        resetStateEffect(id, ped, playerId, veh)
    end

    if id == "quick_heal_clean" then
        healAndCleanPed(ped)
        activeStates[id] = false
    elseif id == "revive_switch_script" then
        revivePed(ped, false)
        activeStates[id] = false
    elseif id == "txtp_waypoint" or id == "tx_tp_waypoint" then
        tpToWaypoint(ped)
        activeStates[id] = false
    elseif id == "txnoclip" or id == "tx_noclip" or id == "self_noclip" then
        if stateBool then
            noclipPos = GetEntityCoords(ped)
            SetEntityCollision(ped, false, false)
            FreezeEntityPosition(ped, true)
        end
    elseif id == "native_godmode" or id == "self_godmode" or id == "self_super_godmode" or id == "tx_godmode" then
        SetEntityInvincible(ped, stateBool)
        SetPlayerInvincible(playerId, stateBool)
    elseif id == "txrepair" or id == "tx_repaircar" or id == "vehicle_repair_car" then
        repairVehicle(veh)
        activeStates[id] = false
    elseif id == "toggle_hud_overlay" then
        setHudHidden(stateBool)
    elseif id == "self_invisibility" then
        SetEntityVisible(ped, not stateBool, false)
    elseif id == "self_revive_slide_native" then
        revivePed(ped, false)
        activeStates[id] = false
    elseif id == "self_revive_slide_script" then
        revivePed(ped, true)
        activeStates[id] = false
    elseif id == "self_solo_session" then
        if stateBool then
            NetworkSessionLeaveSinglePlayer()
            SetRoutingBucketEntityLockdownMode(0, 0)
        end
        activeStates[id] = false
    elseif id == "combat_kill_player" then
        local targetPed = getTargetPed(ped)
        if targetPed and DoesEntityExist(targetPed) then
            SetEntityHealth(targetPed, 0)
        end
        activeStates[id] = false
    elseif id == "online_select_unselect" then
        if stateBool then
            local targetPed, tId = getClosestPlayerPed(ped)
            if targetPed and tId then
                selectedTargetServerId = tId
            else
                activeStates[id] = false
            end
        else
            selectedTargetServerId = nil
        end
    elseif id == "online_delete_vehicle" then
        local targetPed = getTargetPed(ped)
        if targetPed then
            local tVeh = GetVehiclePedIsIn(targetPed, false)
            if tVeh ~= 0 and DoesEntityExist(tVeh) then
                NetworkRequestControlOfEntity(tVeh)
                SetEntityAsMissionEntity(tVeh, true, true)
                DeleteVehicle(tVeh)
            end
        end
        activeStates[id] = false
    elseif id == "online_unseat_vehicle" then
        local targetPed = getTargetPed(ped)
        if targetPed then
            ClearPedTasksImmediately(targetPed)
            TaskLeaveVehicle(targetPed, GetVehiclePedIsIn(targetPed, false), 16)
        end
        activeStates[id] = false
    elseif id == "online_kill_engine" then
        local targetPed = getTargetPed(ped)
        if targetPed then
            local tVeh = GetVehiclePedIsIn(targetPed, false)
            if tVeh ~= 0 and DoesEntityExist(tVeh) then
                NetworkRequestControlOfEntity(tVeh)
                SetVehicleEngineHealth(tVeh, -4000.0)
                SetVehicleUndriveable(tVeh, true)
            end
        end
        activeStates[id] = false
    elseif id == "online_launch_vehicle" then
        local targetPed = getTargetPed(ped)
        if targetPed then
            local tVeh = GetVehiclePedIsIn(targetPed, false)
            local launchEnt = (tVeh ~= 0 and DoesEntityExist(tVeh)) and tVeh or targetPed
            NetworkRequestControlOfEntity(launchEnt)
            ApplyForceToEntity(launchEnt, 1, 0.0, 0.0, 45.0, 0.0, 0.0, 0.0, 0, true, true, true, false, true)
        end
        activeStates[id] = false
    elseif id == "online_launch_player" then
        local targetPed = getTargetPed(ped)
        if targetPed then
            NetworkRequestControlOfEntity(targetPed)
            ApplyForceToEntity(targetPed, 1, 0.0, 0.0, 35.0, 0.0, 0.0, 0.0, 0, true, true, true, false, true)
        end
        activeStates[id] = false
    elseif id == "online_kill_player" then
        local targetPed = getTargetPed(ped)
        if targetPed and DoesEntityExist(targetPed) then
            SetEntityHealth(targetPed, 0)
        end
        activeStates[id] = false
    elseif id == "online_spectate" then
        local targetPed = getTargetPed(ped)
        if targetPed and DoesEntityExist(targetPed) then
            NetworkSetInSpectatorMode(stateBool, targetPed)
        end
    elseif id == "vehicle_full_upgrades" then
        applyFullUpgrades(veh)
        activeStates[id] = false
    elseif id == "vehicle_burst_wheel" then
        if veh ~= 0 and DoesEntityExist(veh) then
            for i = 0, 7 do
                SetVehicleTyreBurst(veh, i, true, 1000.0)
            end
        end
        activeStates[id] = false
    elseif id == "vehicle_godmode_car" then
        if veh ~= 0 and DoesEntityExist(veh) then
            SetEntityInvincible(veh, stateBool)
            SetVehicleCanBeVisiblyDamaged(veh, not stateBool)
        end
    elseif id == "vehicle_turbo" then
        if veh ~= 0 and DoesEntityExist(veh) then
            SetVehicleModKit(veh, 0)
            ToggleVehicleMod(veh, 18, stateBool)
        end
    end

    sendDui({
        action = "setOption",
        id = id,
        enabled = activeStates[id] and true or false
    })
end

local function stepTab(delta)
    local totalTabs = #tabOrder
    currentTabIdx = (((currentTabIdx - 1 + delta) % totalTabs) + totalTabs) % totalTabs + 1
    currentRowIdx = 1
    sendDui({ action = delta > 0 and "nextTab" or "prevTab" })
end

local function stepRow(delta)
    local tabName = tabOrder[currentTabIdx]
    local items = catalogByTab[tabName] or {}
    if #items == 0 then return end
    currentRowIdx = (((currentRowIdx - 1 + delta) % #items) + #items) % #items + 1
    sendDui({ action = delta > 0 and "moveDown" or "moveUp" })
end

local function triggerCurrentRow()
    local tabName = tabOrder[currentTabIdx]
    local items = catalogByTab[tabName] or {}
    local itemId = items[currentRowIdx]
    if not itemId then return end
    local nextState = not (activeStates[itemId] and true or false)
    onOptionToggled(itemId, nextState)
end

pcall(function()
    if type(RegisterNUICallback) == "function" then
        RegisterNUICallback("okazakiToggle", function(data, cb)
            if type(data) == "table" then
                onOptionToggled(data.id, data.enabled and true or false)
            end
            if type(cb) == "function" then
                cb({ ok = true })
            end
        end)

        RegisterNUICallback("okazakiVisibility", function(data, cb)
            if type(data) == "table" and type(data.visible) == "boolean" then
                setMenuVisible(data.visible)
            end
            if type(cb) == "function" then
                cb({ ok = true })
            end
        end)
    end
end)

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local playerId = PlayerId()
        local veh = GetVehiclePedIsIn(ped, false)
        local sleep = 500

        if (activeStates["txnoclip"] or activeStates["tx_noclip"] or activeStates["self_noclip"]) and noclipPos then
            sleep = 0
            local speed = IsControlPressed(0, 21) and 2.5 or 0.9
            local heading = math.rad(GetGameplayCamRot(2).z)
            local fx, fy = -math.sin(heading), math.cos(heading)
            local rx, ry = math.cos(heading), math.sin(heading)

            if IsControlPressed(0, 32) then
                noclipPos = vector3(noclipPos.x + fx * speed, noclipPos.y + fy * speed, noclipPos.z)
            elseif IsControlPressed(0, 33) then
                noclipPos = vector3(noclipPos.x - fx * speed, noclipPos.y - fy * speed, noclipPos.z)
            end

            if IsControlPressed(0, 34) then
                noclipPos = vector3(noclipPos.x - rx * speed, noclipPos.y - ry * speed, noclipPos.z)
            elseif IsControlPressed(0, 35) then
                noclipPos = vector3(noclipPos.x + rx * speed, noclipPos.y + ry * speed, noclipPos.z)
            end

            if IsControlPressed(0, 22) then
                noclipPos = vector3(noclipPos.x, noclipPos.y, noclipPos.z + speed * 0.7)
            elseif IsControlPressed(0, 36) then
                noclipPos = vector3(noclipPos.x, noclipPos.y, noclipPos.z - speed * 0.7)
            end

            SetEntityCoordsNoOffset(ped, noclipPos.x, noclipPos.y, noclipPos.z, false, false, false)
        end

        if activeStates["self_super_jump"] or activeStates["tx_superjump"] then
            sleep = 0
            SetSuperJumpThisFrame(playerId)
        end

        if activeStates["self_super_punch"] then
            sleep = 0
            SetPlayerMeleeWeaponDamageModifier(playerId, 15.0)
            SetPlayerMeleeWeaponDefenseModifier(playerId, 5.0)
        end

        if activeStates["self_infinite_stamina"] then
            sleep = 0
            RestorePlayerStamina(playerId, 1.0)
        end

        if activeStates["self_godmode_2"] or activeStates["self_super_godmode"] then
            sleep = 0
            SetEntityInvincible(ped, true)
            SetPlayerInvincible(playerId, true)
            if GetEntityHealth(ped) < GetEntityMaxHealth(ped) then
                SetEntityHealth(ped, GetEntityMaxHealth(ped))
            end
        end

        if activeStates["self_anti_carry"] then
            sleep = 0
            DetachEntity(ped, true, true)
            ClearPedTasks(ped)
        end

        if activeStates["self_anti_bring"] then
            sleep = 0
            ClearPedTasksImmediately(ped)
        end

        if activeStates["self_anti_freeze"] then
            sleep = 0
            FreezeEntityPosition(ped, false)
        end

        if activeStates["self_anti_spectate"] then
            sleep = 0
            NetworkSetInSpectatorMode(false, ped)
        end

        if activeStates["combat_anti_godmode"] or activeStates["combat_kill_anti"] then
            sleep = 0
            for _, pId in ipairs(GetActivePlayers()) do
                local tPed = GetPlayerPed(pId)
                if tPed ~= 0 and tPed ~= ped then
                    SetEntityInvincible(tPed, false)
                    SetPlayerInvincible(pId, false)
                end
            end
        end

        if activeStates["combat_anti_aim"] then
            sleep = 0
            SetPedCanRagdollFromPlayerImpact(ped, false)
            SetPedSuffersCriticalHits(ped, false)
        end

        if activeStates["combat_passive_mode"] then
            sleep = 0
            SetLocalPlayerAsGhost(true)
            SetEntityNoCollisionEntity(ped, ped, false)
        elseif activeStates["combat_kill_passive_mode"] then
            sleep = 0
            for _, pId in ipairs(GetActivePlayers()) do
                SetNetworkVehicleResurrectEnabled(pId, true)
            end
            SetLocalPlayerAsGhost(false)
        end

        if activeStates["combat_anti_head"] then
            sleep = 0
            SetPedSuffersCriticalHits(ped, false)
        elseif activeStates["combat_kill_anti_head"] then
            sleep = 0
            for _, pId in ipairs(GetActivePlayers()) do
                local tPed = GetPlayerPed(pId)
                if tPed ~= 0 and tPed ~= ped then
                    SetPedSuffersCriticalHits(tPed, true)
                end
            end
        end

        if activeStates["combat_bypass_safe_zone"] then
            sleep = 0
            NetworkSetFriendlyFireOption(true)
            SetCanAttackFriendly(ped, true, false)
            DisablePlayerFiring(playerId, false)
        end

        if activeStates["combat_damage_multiplier"] then
            sleep = 0
            SetPlayerWeaponDamageModifier(playerId, 3.5)
        end

        if activeStates["combat_one_tap"] then
            sleep = 0
            SetPlayerWeaponDamageModifier(playerId, 100.0)
        end

        if activeStates["online_player_names_ids"] then
            sleep = 0
            for _, pId in ipairs(GetActivePlayers()) do
                local tPed = GetPlayerPed(pId)
                if tPed ~= 0 and DoesEntityExist(tPed) then
                    local coords = GetEntityCoords(tPed)
                    local sId = GetPlayerServerId(pId)
                    local pName = GetPlayerName(pId) or "Player"
                    local marker = (selectedTargetServerId == sId) and "~r~[TARGET] ~w~" or ""
                    SetTextScale(0.32, 0.32)
                    SetTextFont(4)
                    SetTextProportional(true)
                    SetTextColour(255, 90, 90, 235)
                    SetTextCentre(true)
                    SetTextOutline()
                    BeginTextCommandDisplayText("STRING")
                    AddTextComponentSubstringPlayerName(marker .. pName .. " ~s~[" .. tostring(sId) .. "]")
                    EndTextCommandDisplayText(0.5, 0.03 + (sId % 8) * 0.025)
                    DrawMarker(0, coords.x, coords.y, coords.z + 1.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.25, 0.25, 0.25, 239, 68, 68, 120, false, true, 2, false, nil, nil, false)
                end
            end
        end

        if veh ~= 0 and DoesEntityExist(veh) then
            if activeStates["vehicle_fly_toggle"] then
                sleep = 0
                local fSpeed = IsControlPressed(0, 21) and 2.2 or 1.0
                local fVec = GetEntityForwardVector(veh)
                local vCoords = GetEntityCoords(veh)
                local vHeading = GetEntityHeading(veh)
                if IsControlPressed(0, 32) then
                    SetEntityCoordsNoOffset(veh, vCoords.x + fVec.x * fSpeed, vCoords.y + fVec.y * fSpeed, vCoords.z, false, false, false)
                end
                if IsControlPressed(0, 34) then
                    SetEntityHeading(veh, vHeading + 1.5)
                elseif IsControlPressed(0, 35) then
                    SetEntityHeading(veh, vHeading - 1.5)
                end
                if IsControlPressed(0, 22) then
                    SetEntityCoordsNoOffset(veh, vCoords.x, vCoords.y, vCoords.z + fSpeed * 0.6, false, false, false)
                elseif IsControlPressed(0, 36) then
                    SetEntityCoordsNoOffset(veh, vCoords.x, vCoords.y, vCoords.z - fSpeed * 0.6, false, false, false)
                end
            end

            if activeStates["vehicle_easy_drive"] then
                sleep = 0
                SetVehicleHandlingFloat(veh, "CHandlingData", "fTractionCurveMax", 3.5)
                SetVehicleHandlingFloat(veh, "CHandlingData", "fLowSpeedTractionLossMult", 0.0)
            end

            if activeStates["vehicle_v12_engine"] then
                sleep = 0
                SetVehicleEnginePowerMultiplier(veh, 25.0)
                SetVehicleEngineTorqueMultiplier(veh, 2.5)
            end
        end

        Wait(sleep)
    end
end)

CreateThread(function()
    Wait(800)
    setMenuVisible(true)
    while true do
        Wait(0)
        if isAnyKeyJustTriggered(VK_F9, CTL_F9) or isAnyKeyJustTriggered(VK_INS, CTL_INS) then
            setMenuVisible(not menuVisible)
            Wait(350)
        end

        if menuVisible then
            if isAnyKeyJustTriggered(VK_UP, CTL_UP) then
                stepRow(-1)
                Wait(140)
            elseif isAnyKeyJustTriggered(VK_DOWN, CTL_DOWN) then
                stepRow(1)
                Wait(140)
            elseif isAnyKeyJustTriggered(VK_LEFT, CTL_LEFT) then
                stepTab(-1)
                Wait(160)
            elseif isAnyKeyJustTriggered(VK_RIGHT, CTL_RIGHT) then
                stepTab(1)
                Wait(160)
            elseif isAnyKeyJustTriggered(VK_ENTER, CTL_ENTER) then
                triggerCurrentRow()
                Wait(180)
            end
        end
    end
end)

pcall(function()
    AddEventHandler("onResourceStop", function(resName)
        if resName == GetCurrentResourceName() and duiObj then
            pcall(function()
                if type(MachoDestroyDui) == "function" then
                    MachoDestroyDui(duiObj)
                end
            end)
            duiObj = nil
        end
    end)
end)