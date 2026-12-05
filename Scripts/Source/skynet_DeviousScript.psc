Scriptname skynet_DeviousScript
Function SendPapyrusEvent(String content, Actor source) Global
    if source == None
        return
    endif
    source.SendModEvent("SkyrimNetDDUDNG_Event", content)
EndFunction

bool Function IsBlockedDevice(Armor device) global
    if device == None
        return true
    endif
    return device.HasKeyword(Keyword.GetKeyword("zad_QuestItem")) || device.HasKeyword(Keyword.GetKeyword("zad_BlockGeneric"))
EndFunction

Function LockDeviceOnActor(Actor akOriginator, string paramsJson, Form inventoryDevice) Global
    if akOriginator == None || akOriginator.IsChild()
        return
    endif
    Armor deviceInventory = inventoryDevice as Armor
    Actor akTarget = ResolveTarget(akOriginator, paramsJson)
    if deviceInventory == None || akTarget == None
        return
    endif
    String failure = akOriginator.GetDisplayName()+" couldn't find a "+deviceInventory.GetName()+" to lock on "+akTarget.GetDisplayName()
    if akTarget.IsChild() || !TargetAllowed(akOriginator, akTarget, true)
        SendPapyrusEvent(failure, akOriginator)
        return
    endif
    zadLibs libs_local = Game.GetFormFromFile(0x00F624, "Devious Devices - Integration.esm") as zadlibs
    if libs_local == None
        return
    endif
    skyrimnet_UDNG_MCM mcm = Game.GetFormFromFile(0x00800, "SkyrimNetUDNG.esp") as skyrimnet_UDNG_MCM
    if !mcm.quest_devices_allowed && (IsBlockedDevice(deviceInventory) || IsBlockedDevice(libs_local.GetRenderedDevice(deviceInventory)))
        SendPapyrusEvent(failure, akOriginator)
        return
    endif
    if libs_local.LockDevice(akTarget, deviceInventory, false)
        SendPapyrusEvent(akOriginator.GetDisplayName()+" locked a "+deviceInventory.GetName()+" on "+akTarget.GetDisplayName(), akOriginator)
    else
        SendPapyrusEvent(akOriginator.GetDisplayName()+" tried to lock a "+deviceInventory.GetName()+" on "+akTarget.GetDisplayName()+" but it didn't fit", akOriginator)
    endif
EndFunction

bool Function DDNG_IsEligible(Actor akActor, string contextJson, string paramsJson) global
    if akActor.IsChild()
        return false
    endif
    return true;
EndFunction

Function RegisterDeviousActions(skyrimnet_UDNG_MCM mcm) global

    String refinement = ""
    if !mcm.npc_unequip_others_allowed
        refinement = "other NPCs"
    endif
    if !mcm.npc_unequip_self_allowed
        if refinement != ""
            refinement += ", "
        endif
        refinement += "themselves"
    endif
    if !mcm.npc_unequip_player_allowed
        if refinement != ""
            refinement += ", "
        endif
        refinement += "player"
    endif

    if refinement != ""
        refinement = "; target may not be: "+refinement
    endif

    UnregisterLegacyUnlockActions()

    SkyrimNetApi.RegisterSubCategory("BDSMUNLOCK","unlock a gag, collar, chastity belt, or other BDSM device on a target","skynet_DeviousScript","DDNG_IsEligible","",1,"","UNEQUIP")

    SkyrimNetApi.RegisterAction("UnlockDevice", "Unlock one device a target is wearing. Without the matching key the attempt can fail"+refinement, \
                                "skynet_DeviousScript", "UnlockDevice_IsEligible", \
                                "skynet_DeviousScript", "UnlockDevice", \
                                "", "PAPYRUS_NESTED_ACTION", \
                                1, "{\"target\": \"Actor\", \"device\": \"exact device name from the target's Locked Devices list\"}","UNEQUIP")
EndFunction

; Removes the per-device actions of earlier versions.
Function UnregisterLegacyUnlockActions() global
    String[] names = new String[22]
    names[0] = "Collar"
    names[1] = "Belt"
    names[2] = "Gag"
    names[3] = "Binder"
    names[4] = "Yoke"
    names[5] = "ElbowTie"
    names[6] = "StraitJacket"
    names[7] = "Corset"
    names[8] = "Hood"
    names[9] = "HobbleSkirt"
    names[10] = "Gloves"
    names[11] = "Suit"
    names[12] = "Harness"
    names[13] = "Blindfold"
    names[14] = "AnkleShackles"
    names[15] = "Clamps"
    names[16] = "PlugVaginal"
    names[17] = "PlugAnal"
    names[18] = "PiercingsNipple"
    names[19] = "PiercingsVaginal"
    names[20] = "ArmCuffs"
    names[21] = "LegCuffs"
    int i = names.Length
    while 0 < i
        i -= 1
        SkyrimNetApi.UnregisterAction("ExtCmdUnequip"+names[i])
    endwhile
    SkyrimNetApi.UnregisterAction("ExtCmdUnequipBra")
    SkyrimNetApi.UnregisterAction("ExtCmdUnequipPetSuit")
EndFunction

; -------------------------------- 
; Helper Function 
; -------------------------------- 

bool Function TargetAllowed(Actor akOriginator, Actor akTarget, bool locking) global 
    skyrimnet_UDNG_MCM mcm=Game.GetFormFromFile(0x00800, "SkyrimNetUDNG.esp") as skyrimnet_UDNG_MCM 
    if locking
        if akTarget == Game.GetPlayer() 
            if !mcm.npc_equip_player_allowed 
                Debug.Trace("[SkyrimNet_UDNG] TargetAllowed player is not allowed")
                return false 
            endif 
        elseif akTarget == akOriginator 
            if !mcm.npc_equip_self_allowed 
                Debug.Trace("[SkyrimNet_UDNG] TargetAllowed self is not allowed")
                return false 
            endif 
        elseif !mcm.npc_equip_others_allowed 
            Debug.Trace("[SkyrimNet_UDNG] TargetAllowed other is not allowed")
            return false 
        endif 
    else
        if akTarget == Game.GetPlayer() 
            if !mcm.npc_unequip_player_allowed 
                Debug.Trace("[SkyrimNet_UDNG] TargetAllowed player is not allowed")
                return false 
            endif 
        elseif akTarget == akOriginator 
            if !mcm.npc_unequip_self_allowed 
                Debug.Trace("[SkyrimNet_UDNG] TargetAllowed self is not allowed")
                return false 
            endif 
        elseif !mcm.npc_unequip_others_allowed 
            Debug.Trace("[SkyrimNet_UDNG] TargetAllowed other is not allowed")
            return false 
        endif 
    endif
    return true 
EndFunction 


; Resolves "target", or "debug_target" (self, player or a nearby actor's display name) from the debug key.
; GetJsonActor can't be used for debug_target, since the nearby targets are preloaded by the C code.
Actor Function ResolveTarget(Actor akOriginator, String paramsJson) global
    Actor player = Game.GetPlayer()
    String debug_target = SkyrimNetApi.GetJsonString(paramsJson, "debug_target","")
    Debug.Trace("[SkyrimNet_UDNG] paramsJson: "+paramsJson+" debug_target:"+debug_target)
    if debug_target == ""
        return SkyrimNetApi.GetJsonActor(paramsJson, "target", player)
    endif
    if debug_target == "self"
        return akOriginator
    endif
    if debug_target == "player"
        return player
    endif
    Actor[] actors = MiscUtil.ScanCellActors(player, 1000)
    int j = actors.length - 1
    while 0 <= j
        if actors[j].GetDisplayName() == debug_target
            return actors[j]
        endif
        j -= 1
    endwhile
    Debug.Notification("failed to find other:"+debug_target)
    return None
EndFunction

; --------------------------------
; Unlock
; --------------------------------

String Function UnlockCooldownKey() global
    return "SkyrimNetUDNG_UnlockCooldownUntil"
EndFunction

bool Function UnlockDevice_IsEligible(Actor akActor, string contextJson, string paramsJson) global
    if akActor.IsChild() || akActor.IsInCombat()
        return false
    endif
    return Utility.GetCurrentGameTime() >= StorageUtil.GetFloatValue(akActor, UnlockCooldownKey())
EndFunction

; Device slot keywords. Heavy bondage covers armbinders, yokes, elbow ties and straitjackets.
Keyword[] Function UnlockKeywords(zadlibs libs) global
    Keyword[] kws = new Keyword[24]
    kws[0] = libs.zad_DeviousBelt
    kws[1] = libs.zad_DeviousBra
    kws[2] = libs.zad_DeviousCollar
    kws[3] = libs.zad_DeviousArmCuffs
    kws[4] = libs.zad_DeviousLegCuffs
    kws[5] = libs.zad_DeviousHeavyBondage
    kws[6] = libs.zad_DeviousHobbleSkirt
    kws[7] = libs.zad_DeviousAnkleShackles
    kws[8] = libs.zad_DeviousPetSuit
    kws[9] = libs.zad_DeviousCorset
    kws[10] = libs.zad_DeviousClamps
    kws[11] = libs.zad_DeviousGloves
    kws[12] = libs.zad_DeviousHood
    kws[13] = libs.zad_DeviousSuit
    kws[14] = libs.zad_DeviousGag
    kws[15] = libs.zad_DeviousPlugVaginal
    kws[16] = libs.zad_DeviousPlugAnal
    kws[17] = libs.zad_DeviousHarness
    kws[18] = libs.zad_DeviousBlindfold
    kws[19] = libs.zad_DeviousBoots
    kws[20] = libs.zad_DeviousPiercingsNipple
    kws[21] = libs.zad_DeviousPiercingsVaginal
    kws[22] = libs.zad_DeviousBondageMittens
    kws[23] = libs.zad_DeviousPonyGear
    return kws
EndFunction

; Index into UnlockKeywords of the worn device named `name` (inventory or rendered name, case-insensitive), or -1.
int Function FindWornDevice(zadlibs libs, Keyword[] kws, Actor akTarget, String name) global
    int i = 0
    while i < kws.Length
        Armor inventory = None
        if kws[i] != None && akTarget.WornHasKeyword(kws[i])
            inventory = libs.GetWornDevice(akTarget, kws[i])
        endif
        if inventory != None
            if inventory.GetName() == name
                return i
            endif
            Armor rendered = libs.GetRenderedDevice(inventory)
            if rendered != None && rendered.GetName() == name
                return i
            endif
        endif
        i += 1
    endwhile
    return -1
EndFunction

String Function WornDeviceNames(zadlibs libs, Keyword[] kws, Actor akTarget) global
    String names = ""
    int i = 0
    while i < kws.Length
        if kws[i] != None && akTarget.WornHasKeyword(kws[i])
            Armor inventory = libs.GetWornDevice(akTarget, kws[i])
            if inventory != None
                if names != ""
                    names += ", "
                endif
                names += inventory.GetName()
            endif
        endif
        i += 1
    endwhile
    return names
EndFunction

bool Function RollUnlock(Actor akOriginator, skyrimnet_UDNG_MCM mcm) global
    float chance = mcm.npc_unlock_chance
    Faction smiths = Game.GetFormFromFile(0x05091D, "Skyrim.esm") as Faction
    if smiths != None && akOriginator.IsInFaction(smiths)
        chance = mcm.npc_unlock_smith_chance
    endif
    return Utility.RandomFloat(0.0, 100.0) < chance
EndFunction

Function UnlockDevice(Actor akOriginator, string contextJson, string paramsJson) global
    Actor akTarget = ResolveTarget(akOriginator, paramsJson)
    if akOriginator == None || akTarget == None || akTarget.IsChild()
        return
    endif
    if !TargetAllowed(akOriginator, akTarget, false)
        return
    endif
    zadlibs libs = Game.GetFormFromFile(0x00F624, "Devious Devices - Integration.esm") as zadlibs
    skyrimnet_UDNG_MCM mcm = Game.GetFormFromFile(0x00800, "SkyrimNetUDNG.esp") as skyrimnet_UDNG_MCM
    if libs == None || mcm == None
        return
    endif

    String o_name = akOriginator.GetDisplayName()
    String t_name = akTarget.GetDisplayName()
    String name = SkyrimNetApi.GetJsonString(paramsJson, "device", "")
    Keyword[] kws = UnlockKeywords(libs)
    int found = FindWornDevice(libs, kws, akTarget, name)
    if found < 0
        Debug.Trace("[SkyrimNet_UDNG] UnlockDevice no worn device named '"+name+"' on "+t_name)
        SendPapyrusEvent(o_name+" looked for a "+name+" to unlock on "+t_name+", but "+t_name+" is wearing: "+WornDeviceNames(libs, kws, akTarget), akOriginator)
        return
    endif

    Keyword kw = kws[found]
    Armor inventory = libs.GetWornDevice(akTarget, kw)
    Armor rendered = libs.GetRenderedDevice(inventory)
    String device = inventory.GetName()
    if !mcm.quest_devices_allowed && (IsBlockedDevice(inventory) || IsBlockedDevice(rendered))
        SendPapyrusEvent(o_name+" can't unlock "+t_name+"'s "+device+"; its lock resists all attempts", akOriginator)
        return
    endif

    Key deviceKey = libs.GetDeviceKey(inventory)
    bool hasKey = deviceKey != None && akOriginator.GetItemCount(deviceKey) > 0
    if !hasKey && !RollUnlock(akOriginator, mcm)
        StorageUtil.SetFloatValue(akOriginator, UnlockCooldownKey(), Utility.GetCurrentGameTime() + mcm.npc_unlock_cooldown_hours / 24.0)
        SendPapyrusEvent(o_name+" tried to unlock "+t_name+"'s "+device+" without a key, and failed", akOriginator)
        return
    endif

    if !libs.UnlockDevice(akTarget, inventory, rendered, kw, false, !mcm.quest_devices_allowed)
        SendPapyrusEvent(o_name+" tried, and failed, to unlock "+t_name+"'s "+device, akOriginator)
        return
    endif
    if hasKey
        SendPapyrusEvent(o_name+" unlocks "+t_name+"'s "+device+" with a key", akOriginator)
    else
        SendPapyrusEvent(o_name+" manages to unlock "+t_name+"'s "+device+" without a key", akOriginator)
    endif
EndFunction

;-------------------------------------------------------------------
; Decorators
;-------------------------------------------------------------------

Function RegisterDeviousDecorators() global 
    SkyrimNetApi.RegisterDecorator("ddudng_get_devices", "skynet_DeviousScript","ddudng_get_devices")
EndFunction 

String Function ddudng_get_devices(Actor akSpeaker) global 
    zadLibs zlibs =Game.GetFormFromFile(0x00F624, "Devious Devices - Integration.esm") as zadlibs
    if zlibs == None || akSpeaker == None
        return "[]"
    endif

    Armor[] devices = new Armor[42]
    String[] names = new String[42]
    devices[0] = zlibs.armbinder
    names[0] = "armbinder"
    devices[1] = zlibs.beltPadded
    names[1] = "beltPadded"
    devices[2] = zlibs.beltIron
    names[2] = "beltIron"
    devices[3] = zlibs.plugIron
    names[3] = "plugIron"
    devices[4] = zlibs.plugPrimitive
    names[4] = "plugPrimitive"
    devices[5] = zlibs.plugInflatable
    names[5] = "plugInflatable"
    devices[6] = zlibs.plugSoulgem
    names[6] = "plugSoulgem"
    devices[7] = zlibs.braPadded
    names[7] = "braPadded"
    devices[8] = zlibs.cuffsPaddedArms
    names[8] = "cuffsPaddedArms"
    devices[9] = zlibs.cuffsPaddedLegs
    names[9] = "cuffsPaddedLegs"
    devices[10] = zlibs.cuffsPaddedCollar
    names[10] = "cuffsPaddedCollar"
    devices[11] = zlibs.cuffsPaddedComplete
    names[11] = "cuffsPaddedComplete"
    devices[12] = zlibs.collarPosture
    names[12] = "collarPosture"
    devices[13] = zlibs.gagBall
    names[13] = "gagBall"
    devices[14] = zlibs.gagPanel
    names[14] = "gagPanel"
    devices[15] = zlibs.gagRing
    names[15] = "gagRing"
    devices[16] = zlibs.gagStrapBall
    names[16] = "gagStrapBall"
    devices[17] = zlibs.gagStrapRing
    names[17] = "gagStrapRing"
    devices[18] = zlibs.blindfold
    names[18] = "blindfold"
    devices[19] = zlibs.cuffsLeatherArms
    names[19] = "cuffsLeatherArms"
    devices[20] = zlibs.cuffsLeatherLegs
    names[20] = "cuffsLeatherLegs"
    devices[21] = zlibs.cuffsLeatherCollar
    names[21] = "cuffsLeatherCollar"
    devices[22] = zlibs.harnessBody
    names[22] = "harnessBody"
    devices[23] = zlibs.harnessCollar
    names[23] = "harnessCollar"
    devices[24] = zlibs.collarPostureLeather
    names[24] = "collarPostureLeather"
    devices[25] = zlibs.plugIronVag
    names[25] = "plugIronVag"
    devices[26] = zlibs.plugIronAn
    names[26] = "plugIronAn"
    devices[27] = zlibs.plugPrimitiveVag
    names[27] = "plugPrimitiveVag"
    devices[28] = zlibs.plugPrimitiveAn
    names[28] = "plugPrimitiveAn"
    devices[29] = zlibs.plugSoulgemVag
    names[29] = "plugSoulgemVag"
    devices[30] = zlibs.plugSoulgemAn
    names[30] = "plugSoulgemAn"
    devices[31] = zlibs.plugInflatableVag
    names[31] = "plugInflatableVag"
    devices[32] = zlibs.plugInflatableAn
    names[32] = "plugInflatableAn"
    devices[33] = zlibs.beltPaddedOpen
    names[33] = "beltPaddedOpen"
    devices[34] = zlibs.plugChargeableVag
    names[34] = "plugChargeableVag"
    devices[35] = zlibs.plugTrainingVag
    names[35] = "plugTrainingVag"
    devices[36] = zlibs.collarRestrictive
    names[36] = "collarRestrictive"
    devices[37] = zlibs.corset
    names[37] = "corset"
    devices[38] = zlibs.glovesRestrictive
    names[38] = "glovesRestrictive"
    devices[39] = zlibs.yoke
    names[39] = "yoke"
    devices[40] = zlibs.piercingVSoul
    names[40] = "piercingVSoul"
    devices[41] = zlibs.piercingNSoul
    names[41] = "piercingNSoul"

    String devices_str = "" 
    int i = devices.length
    while 0 < i
        i -= 1
        if akSpeaker.GetItemCount(devices[i]) > 0
            if devices_str != "" 
                devices_str += ","
            endif 
            devices_str += "\""+names[i]+"\""
        endif 
    endwhile 
    return "["+devices_str+"]"
EndFunction



