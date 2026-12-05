# TiboRoleBind API for other addons

TiboRoleBind exposes one global table, `TiboRoleBind.API.v1`. Other addons can read what each key does, listen for changes and ring a key on the overlay. Nothing in the API changes a keybind: the layout belongs to the player.

> Status: added in 0.1.0 and only exercised in an offline simulation so far.

## Rules

- Every function takes your addon's name first (`callerID`, a non-empty string). It is used to keep your listener and your hint apart from others, and in error reports.
- List TiboRoleBind in your `.toc` as `## OptionalDeps: TiboRoleBind`, check that `TiboRoleBind and TiboRoleBind.API and TiboRoleBind.API.v1` exists, and call through `pcall`.
- Functions of `v1` keep their meaning. A change that would break a caller goes into a `v2` table beside it.
- Calls are safe in combat. TiboRoleBind itself only applies keybinds out of combat, so `PLAN_CHANGED` can arrive after a fight ends.

## Reading

| Function | Returns |
|---|---|
| `GetRoles(callerID)` | List of role ids (`"interrupt"`, `"builder"`, …) in TiboRoleBind's order. Hunters and warlocks also get `"pet_attack"` and `"pet_back"`. |
| `GetRoleAction(callerID, role)` | `nil`, or `{ kind = "spell" \| "item" \| "macro", name = <text>, spells = { <spell names> } }` for this character. `spells` holds every spell the key's macro can cast. |
| `GetKeysForRole(callerID, role)` | List of `{ key = <WoW key name>, label = <short name> }`, e.g. `{ key = "BUTTON4", label = "M4" }`. Empty when the role has no key or no spell. |
| `GetKeysForSpell(callerID, spell)` | The same list for a spell, given as a spell ID (any rank) or a localized name. Matching is by name. |

```lua
local api = TiboRoleBind and TiboRoleBind.API and TiboRoleBind.API.v1
if api then
    local ok, keys = pcall(api.GetKeysForSpell, "MyAddon", 6552) -- Pummel
    if ok and keys[1] then
        print("Pummel is on " .. keys[1].label)
    end
end
```

## Listening

`RegisterCallback(callerID, event, callback)` and `UnregisterCallback(callerID, event)`. One listener per caller and event; registering again replaces it. A listener that raises an error is removed and the error is reported once.

| Event | Arguments | When |
|---|---|---|
| `"PLAN_CHANGED"` | none | The keybinds were applied again: a key, a role's spell, the talent tree or the layout changed. Query again. |
| `"KEY_PRESSED"` | WoW key name | The player pressed a TiboRoleBind key. |

## Hinting

`SetHint(callerID, spell, r, g, b)` rings the overlay key that casts `spell` (ID or name) in your colour (`0..1` each; light blue when left out). One hint per caller; calling again moves it. `ClearHint(callerID)` removes it. When several hints land on one key, the most recently registered caller's colour is shown.

Hekili Forever's recommendations use the same rings (blue, green and red); see the manual.

## Other integration points

- **LibDataBroker-1.1:** when some addon has loaded it, TiboRoleBind registers a `launcher` object named `TiboRoleBind`.
- **Global tables:** `TiboRoleBindClassData.<CLASS>` holds the class tables and is read when keybinds are applied. It is not part of the stable API.
