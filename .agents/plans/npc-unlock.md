# NPC unlock rework

Scope: unlocking only. Locking stays as is (lock actions come from the native DLL, no source).

## Changes
- Replace the 22 `ExtCmdUnequip*` actions with one `UnlockDevice(target, device)` action. Unregister the old names.
- `device` is matched case-insensitively against the inventory and rendered names of the target's worn DD devices; the exact item is unlocked.
- Bio submodule (render mode `action`, used by the drilldown) lists each nearby actor's worn `zad_Lockable` items by name.
- NPC holding `zadlibs.GetDeviceKey(device)` always succeeds.
- Without key: roll against MCM chance (default 15%); `JobBlacksmithFaction` members use the smith chance (default 75%).
- Failed roll: NPC cooldown (default 2 game hours, StorageUtil); `UnlockDevice` not eligible meanwhile.
- Quest/blocked devices unlock only when "quest devices allowed" is on.
- MCM: three sliders for the above.

## Not done
- Lock inventory check (needs DLL).
