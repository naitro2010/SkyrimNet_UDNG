Scriptname skyrimnet_UDNG_MCM extends SKI_ConfigBase

skyrimnet_UDNG_Groups Property groups Auto

bool player_action_allowed = false
int player_action_key

bool debug_key_allowed = false
int debug_key

int options = 0
String options_page = "options"

; Combination of NPC allowed actions 
bool Property npc_unequip_others_allowed Auto 
bool Property npc_unequip_player_allowed Auto 
bool Property npc_unequip_self_allowed Auto 
bool Property npc_equip_others_allowed Auto 
bool Property npc_equip_player_allowed Auto 
bool Property npc_equip_self_allowed Auto 
bool Property quest_devices_allowed Auto
float Property npc_unlock_chance = 100.0 Auto
float Property npc_unlock_smith_chance = 100.0 Auto
float Property npc_unlock_cooldown_hours = 2.0 Auto

Event OnInit() 
    npc_equip_others_allowed = true 
    npc_equip_player_allowed = true 
    npc_equip_self_allowed = false 
    npc_unequip_others_allowed = true 
    npc_unequip_player_allowed = true 
    npc_unequip_self_allowed = false 
    quest_devices_allowed = false
EndEvent 

Event OnConfigOpen()
    Pages = new String[1]
    Pages[options] = options_page
EndEvent 

Event OnPageReset(string page) 
    PageOptions() 
EndEvent 

Function PageOptions() 
    AddHeaderOption("Options")
    AddHeaderOption("")
    AddToggleOptionST("PlayerActionKeyToggle","Enable the Player Actions hot key",player_action_allowed)
    AddKeyMapOptionST("PlayerActionKeySet", "Player wear/remove DD on an NPC", player_action_key)

    AddHeaderOption("NPC can Equip Devices: ")
    AddHeaderOption("")
    AddToggleOptionST("NPC_Equip_Others","on other NPCs",npc_equip_others_allowed)
    AddToggleOptionST("NPC_Equip_Self","on themselves",npc_equip_self_allowed)
    AddToggleOptionST("NPC_Equip_Player","on the player",npc_equip_player_allowed)
    AddHeaderOption("NPC can Unequip Devices: ")
    AddHeaderOption("")    
    AddToggleOptionST("NPC_Unequip_Others","on other NPCs",npc_unequip_others_allowed)
    AddToggleOptionST("NPC_Unequip_Self","on themselves",npc_unequip_self_allowed)
    AddToggleOptionST("NPC_Unequip_Player","on the player",npc_unequip_player_allowed)
    AddHeaderOption("NPC unlock without key: ")
    AddHeaderOption("")
    AddSliderOptionST("NPC_Unlock_Chance","Success chance",npc_unlock_chance,"{0}%")
    AddSliderOptionST("NPC_Unlock_Smith_Chance","Success chance for smiths",npc_unlock_smith_chance,"{0}%")
    AddSliderOptionST("NPC_Unlock_Cooldown","Cooldown after failure",npc_unlock_cooldown_hours,"{1} h")
    AddEmptyOption()
    AddHeaderOption("                                      ")
    AddHeaderOption("Debug Options")
    AddHeaderOption("")
    AddToggleOptionST("Quest_Devices_Allowed","Allow NPCs to lock/unlock Quest Devices",quest_devices_allowed)
    AddToggleOptionST("DebugKeyToggle","Debug functions key",debug_key_allowed)
    AddKeyMapOptionST("DebugKeySet", "Manage devices as an NPC", debug_key)
EndFunction

; --------------------------------------------
;  NPC unlock
; --------------------------------------------

State NPC_Unlock_Chance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(npc_unlock_chance)
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(float value)
        npc_unlock_chance = value
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Chance an NPC without the key unlocks a device. NPCs with the key always succeed.")
    EndEvent
EndState

State NPC_Unlock_Smith_Chance
    Event OnSliderOpenST()
        SetSliderDialogStartValue(npc_unlock_smith_chance)
        SetSliderDialogDefaultValue(100.0)
        SetSliderDialogRange(0.0, 100.0)
        SetSliderDialogInterval(1.0)
    EndEvent
    Event OnSliderAcceptST(float value)
        npc_unlock_smith_chance = value
        SetSliderOptionValueST(value, "{0}%")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Same, for blacksmiths.")
    EndEvent
EndState

State NPC_Unlock_Cooldown
    Event OnSliderOpenST()
        SetSliderDialogStartValue(npc_unlock_cooldown_hours)
        SetSliderDialogDefaultValue(2.0)
        SetSliderDialogRange(0.0, 24.0)
        SetSliderDialogInterval(0.5)
    EndEvent
    Event OnSliderAcceptST(float value)
        npc_unlock_cooldown_hours = value
        SetSliderOptionValueST(value, "{1} h")
    EndEvent
    Event OnHighlightST()
        SetInfoText("Game hours an NPC can't attempt another unlock after failing.")
    EndEvent
EndState

; --------------------------------------------
;  Player Action Key
; --------------------------------------------

State PlayerActionKeyToggle
    Event OnSelectST()
        player_action_allowed = !player_action_allowed
        SetToggleOptionValueST(player_action_allowed)
        if !player_action_allowed
            UnregisterForKey(player_action_key)
        else
            RegisterForKey(player_action_key)
        endif
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will turn on the the player action key.\n")
    EndEvent
EndState

State PlayerActionKeySet
    Event OnKeyMapChangeST(int key_code, string conflictControl, string conflictName)
        bool continue = True
        if conflictControl != "" 
            String msg = None 
            if (conflictName != "")
                msg = "This key is already mapped to:\n'" + conflictControl + "'\n(" + conflictName + ")\n\nAre you sure you want to continue?"
            else
                msg = "This key is already mapped to:\n'" + conflictControl + "'\n\nAre you sure you want to continue?"
            endIf

            continue = ShowMessage(msg, true, "$Yes", "$No")
        endif 
        if continue 
            UnregisterForKey(player_action_key)
            player_action_key = key_code
            if player_action_allowed
                RegisterForKey(player_action_key)
            endif
            SetKeymapOptionValueST(player_action_key)
        endif 
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the player to add/remove DD devices from NPC in crosshairs.\n")
    EndEvent
EndState

; --------------------------------------------
; Hot Keys 
; --------------------------------------------

State DebugKeyToggle
    Event OnSelectST()
        debug_key_allowed = !debug_key_allowed
        SetToggleOptionValueST(debug_key_allowed)
        if !debug_key_allowed
            UnregisterForKey(debug_key)
        else
            RegisterForKey(debug_key)
        endif
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Enables the debug Hotkey.\n")
    EndEvent
EndState

State DebugKeySet
    Event OnKeyMapChangeST(int key_code, string conflictControl, string conflictName)
        bool continue = True
        if conflictControl != "" 
            String msg = None 
            if (conflictName != "")
                msg = "This key is already mapped to:\n'" + conflictControl + "'\n(" + conflictName + ")\n\nAre you sure you want to continue?"
            else
                msg = "This key is already mapped to:\n'" + conflictControl + "'\n\nAre you sure you want to continue?"
            endIf

            continue = ShowMessage(msg, true, "$Yes", "$No")
        endif 
        if continue 
            UnregisterForKey(debug_key)
            debug_key = key_code
            if debug_key_allowed
                RegisterForKey(debug_key)
            endif
            SetKeymapOptionValueST(debug_key)
        endif 
    EndEvent
    Event OnHighlightST()
        SetInfoText("Aim at an NPC, then choose whose devices they manage.")
    EndEvent
EndState

Event OnKeyDown(int key_code)
    if UI.IsTextInputEnabled()
        return 
    endif 

    if key_code == player_action_key && player_action_allowed
        Actor target = Game.GetCurrentCrosshairRef() as Actor 
        if target == None 
            Trace("OnKeyDown: A actor was not found in the crosshairs")
            return 
        endif 

;        skyrimnet_UDNG_Groups groups = (self as Quest) as skyrimnet_UDNG_Groups
        groups.UpdateDevices(target)
    ElseIf key_code == debug_key && debug_key_allowed
        Actor speaker = Game.GetCurrentCrosshairRef() as Actor 
        if speaker == None 
            Trace("OnKeyDown: A actor was not found in the crosshairs")
            return 
        endif 

        ManageDevicesAsNPC(speaker)
    endif
EndEvent

Function ManageDevicesAsNPC(Actor speaker)
    if speaker.IsChild()
        return
    endif

    Actor player = Game.GetPlayer()
    Actor[] nearby = MiscUtil.ScanCellActors(player, 1000)
    Actor[] targets = new Actor[128]
    targets[0] = speaker
    targets[1] = player

    UIListMenu menu = UIExtensions.GetMenu("UIListMenu") as UIListMenu
    menu.AddEntryItem("Self (" + speaker.GetDisplayName() + ")")
    menu.AddEntryItem("Player")

    int count = 2
    int i = 0
    while i < nearby.Length && count < targets.Length - 1
        Actor candidate = nearby[i]
        if candidate != None && candidate != speaker && candidate != player && !candidate.IsChild()
            targets[count] = candidate
            menu.AddEntryItem(candidate.GetDisplayName())
            count += 1
        endif
        i += 1
    endwhile

    menu.AddEntryItem("Cancel")
    menu.OpenMenu()
    int selection = menu.GetResultInt()
    if selection >= 0 && selection < count
        groups.UpdateDevices(targets[selection], speaker, quest_devices_allowed)
    endif
EndFunction


Function Trace(String msg, bool notification=false) 
    if notification 
        Debug.Notification(msg) 
    endif 
    Debug.Trace("[skyrimnet_UDNG_MCM] "+msg) 
EndFunction 

; --------------------------------------------
;  Allowable actions 
; --------------------------------------------
State Quest_Devices_Allowed
    Event OnSelectST()
        quest_devices_allowed = !quest_devices_allowed
        SetToggleOptionValueST(quest_devices_allowed)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow Quest devices to be equipped\n")
    EndEvent
EndState
State NPC_Equip_Others
    Event OnSelectST()
        npc_equip_others_allowed = !npc_equip_others_allowed
        SetToggleOptionValueST(npc_equip_others_allowed)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the NPCs to equip devices on other NPCs.\n")
    EndEvent
EndState

State NPC_Equip_Self
    Event OnSelectST()
        npc_equip_self_allowed = !npc_equip_self_allowed
        SetToggleOptionValueST(npc_equip_self_allowed)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the NPCs to equip devices on themselves.\n")
    EndEvent
EndState

State NPC_Equip_Player
    Event OnSelectST()
        npc_equip_player_allowed = !npc_equip_player_allowed
        SetToggleOptionValueST(npc_equip_player_allowed)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the NPCs to equip devices on the player.\n")
    EndEvent
EndState

State NPC_Unequip_Player
    Event OnSelectST()
        npc_unequip_player_allowed = !npc_unequip_player_allowed
        SetToggleOptionValueST(npc_unequip_player_allowed)
        skynet_DeviousScript.RegisterDeviousActions(self)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the NPCs to unequip devices on the player.\n")
    EndEvent
EndState

State NPC_Unequip_Self
    Event OnSelectST()
        npc_unequip_self_allowed = !npc_unequip_self_allowed
        SetToggleOptionValueST(npc_unequip_self_allowed)
        skynet_DeviousScript.RegisterDeviousActions(self)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the NPCs to unequip devices on themselves.\n")
    EndEvent
EndState

State NPC_Unequip_Others
    Event OnSelectST()
        npc_unequip_others_allowed = !npc_unequip_others_allowed
        SetToggleOptionValueST(npc_unequip_others_allowed)
        skynet_DeviousScript.RegisterDeviousActions(self)
        ForcePageReset()
    EndEvent
    Event OnHighlightST()
        SetInfoText("Will allow the NPCs to unequip devices on other NPCs.\n")
    EndEvent
EndState