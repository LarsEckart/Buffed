# Developer instructions

## Local patches to neighboring addons

These are user-requested local fixes outside Buffed. Addon updates can overwrite
them; inspect the updated code before reapplying. Do not automatically modify
neighboring addons as part of ordinary Buffed work.

### ForeverRecipes: protected tooltip text

- File in 2.4.0: `../ForeverRecipes/Pricing/ItemTooltip.lua`, function
  `HasEstimateLines` (previously `../ForeverRecipes/ItemTooltip.lua`).
- Error: comparing local `text` (a secret string) at line 110 in 2.4.0
  (previously line 107), reported when hovering item tooltips.
- Fix: replace the entire tooltip-text scan with the existing addon-owned marker:

  ```lua
  local function HasEstimateLines(tooltip)
      -- Do not read/compare Blizzard tooltip text: it may contain secret values.
      return appendedItems[tooltip] ~= nil
  end
  ```

- Retain `WatchTooltip`'s `OnTooltipCleared` reset and `AppendValues`'s assignment
  of `appendedItems[tooltip]` when rows are added. These prevent duplicate rows
  without inspecting protected text.
- Installed version 1.15.1 had the same affected file as the pre-patch backup;
  installing it overwrote the first fix. The error recurred and the fix was
  reapplied. CurseForge comments could not be checked due to a browser challenge.
- In 2.4.0 the scan returned in the relocated file, including a new
  disenchant-possibilities label check. The marker-only fix was reapplied;
  the pre-patch copy is `ForeverRecipes-Pricing-ItemTooltip.before-secret-fix.kwvtRq.lua`
  in the temp directory. Mock tests passed against the new path for no text
  scanning, duplicate suppression, clear/reset, and unavailable-then-available
  prices. Client confirmation still needed: `/reload`, hover bag and loot-roll
  items, and check for errors and duplicate estimate rows.

### WhereYouAt: protected group-leader location

- File: `../WhereYouAt/WhereYouAt.lua`, function `UpdateAreaName`.
- Error: comparing local `areaName` (a secret string) at the original line 22
  during `LFGBrowseSearchEntry_Update`.
- Fix: remove this entire conditional, including its `return`:

  ```lua
  if not areaName or areaName == "" then
      return
  end
  ```

  Keep the existing direct display calls:

  ```lua
  areaLabel:SetText(areaName)
  areaLabel:Show()
  ```

- Do not test, compare, concatenate, or format the location value. This patch
  passes it directly to the label rather than attempting to access its contents.
  Missing/empty text leaves a blank label.
- Mock tests passed for ordinary, empty, and missing locations. They cannot
  simulate client secret-value restrictions. Direct display of a protected
  location in Forever remains unverified: `/reload`, reopen the group finder,
  and request any new error before attempting further changes.

Pre-patch backups and temporary mock tests were saved under
`C:/Users/katri/AppData/Local/Temp/` (not durable repository fixtures):
`ForeverRecipes-ItemTooltip.before-secret-fix.lua`,
`forever-recipes-tooltip-test.lua`, `WhereYouAt.before-secret-fix.lua`, and
`whereyouat-secret-test.lua`. No neighboring-addon changes were committed or
pushed.

## Target WoW Forever, not Classic

This addon targets **World of Warcraft Forever**, English locale, interface
`16001`. Forever has just released. Treat training knowledge about WoW Classic,
Retail, and other versions as unverified and potentially incorrect here.

**Look up all item, spell, buff, recipe, talent, and related gameplay information
in Wowhead's Forever database before implementing or changing it.** Do not infer
Forever behavior from Classic names or IDs. An unchanged ID does not guarantee
unchanged effects, required levels, or interactions.

For example, Forever's Roasted Boar Meat grants a stat bonus and +5% experience
from kills. Some foods granting Well Fed do not grant the XP bonus. Verify the
specific effect; do not equate all Well Fed buffs with Well Fed XP Boost.

## How to look up Forever data

### Human-readable pages

Use the `/forever/` namespace explicitly:

- Item: `https://www.wowhead.com/forever/item=2681/roasted-boar-meat`
- Spell/recipe: `https://www.wowhead.com/forever/spell=2540/roasted-boar-meat`

The numeric ID is sufficient; the name slug is optional. Check the resulting
item as well as its crafting recipe: a recipe spell ID is not an item ID.

### Tooltip JSON endpoints

Normal Wowhead pages may return HTTP 403 to command-line tools. The following
Forever-specific tooltip endpoints have worked for this project:

```bash
curl -fL --max-time 20 -s 'https://nether.wowhead.com/forever/tooltip/item/2681'
curl -fL --max-time 20 -s 'https://nether.wowhead.com/forever/tooltip/spell/2540'
curl -fL --max-time 20 -s 'https://nether.wowhead.com/forever/tooltip/spell/1243969'
```

Responses are JSON, with HTML inside fields such as `tooltip` and `buff`.
Inspect `name`, `icon`, the use effect, required level, duration, and linked
spells/items. Follow those links to verify the actual buff or crafted result.
Fields vary by endpoint; an empty `spells` field does not mean the item has no
use effect. Read the tooltip HTML too.

An alternative endpoint verified here is:

```text
https://nether.wowhead.com/tooltip/item/2681?dataEnv=16&locale=0
```

Prefer the explicit `/forever/` endpoint. If using the alternative, confirm
links in the returned tooltip point to `/forever/`, not another game version.
Do not silently fall back to Classic or Retail when a request fails.

### Verification checklist

Before encoding an entry, verify:

1. Correct Forever item/spell ID and English name.
2. **Required character level**, not item level or cooking skill requirement.
3. Actual effect, buff name, duration, and any required eating/channel time.
4. For XP foods, explicit tooltip text stating experience gained from kills
   is increased by 5%; Well Fed alone is insufficient evidence.
5. Any ranks, alternative buffs, or interactions relied on by the code. Do not
   assume stacking or replacement rules merely because they applied in Classic.

Keep source URLs near encoded data or in project documentation. State which
facts were verified and which remain uncertain. If Wowhead data is inaccessible
or ambiguous, ask for an in-game tooltip/API result instead of guessing.

## Scope and implementation

- Build incrementally: only add features the user asks for. Do not preemptively
  add other classes, priest spells, consumables, or configuration systems.
- English only for now; no external libraries required.
- The food allowlist contains verified XP foods, not all food or all Well Fed
  items. Selection currently ignores stat bonuses.
- Use event-driven updates, not continuous polling.
- Never modify secure buttons or their layout in combat. Refresh after combat;
  the secure visibility state driver hides the bar during combat.
- Gameplay database lookups do not prove client API compatibility. Test
  Forever's actual APIs in-game; do not assume Classic/Retail API behavior.

## Client API verification workflow

- Reuse previously verified API paths for equivalent features. Adding another
  ordinary learned-spell/missing-aura reminder does not require repeating the
  same API probes. Verify its Forever gameplay data separately as usual.
- Ask for a small in-game probe when a feature introduces an unverified API or
  behavior, not for every new spell. Check these notes and existing code first.
- Make the first probe precise: print labelled fields needed by the code rather
  than dumping an entire table with unclear field/value ordering. Specify the
  conditions to test (for example, out of combat, ready and just after casting).
  Batch the necessary labelled fields into one command to avoid extra rounds.
- Cooldown precedent: the user verified
  `C_Spell.GetSpellCooldown("Nature's Grasp")` out of combat returns a table
  with `startTime`, `duration`, and `isEnabled`. Ready was 0/0/true; after
  casting it was 1949.686/60/true. Reuse this established path for equivalent
  out-of-combat reminders; do not ask to rediscover the table shape.
- This evidence does not establish in-combat access, every spell's behavior,
  cooldown rate modifiers, charges, global-cooldown handling, or event delivery
  at expiry. Test newly relevant behavior specifically rather than repeating
  already answered questions. The Nature's Grasp reminder has since been removed;
  the cooldown path remains in use for Skysight.

### Forever talent profiles (Phase 1 follow-up)

- Client evidence: the user's legacy GetNumTalentTabs/GetTalentTabInfo probe
  failed (nil). They confirmed C_ClassTalents.GetActiveConfigID,
  C_Traits.GetConfigInfo, C_SpecializationInfo.GetCombatConfigIDForSpecGroup
  and GetActiveSpecGroup exist, not what the config/group calls return.
  ../DoesItDie/DoesItDie.lua around 708 documents a Druid seeing different
  config IDs and Rend and Tear ranks (0 vs 5) across sessions. This motivates
  trying both sources, not adding or merging their points.
- Forever UI source:
  https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua
  joins GetGroupDisplayInfoByTreeID's groupID/displayName to
  GetGroupCurrencyInfo's traitNodeGroupID and shows currencyInfos[1].spent
  (no row means zero). One tree can contain multiple named groups. No fixed
  tree IDs, index-to-school mapping, node scans or new talent data.
  API structures and events:
  https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua
- Buffed prefers the active spec group's combat config, then a distinct
  class-talents config if empty/unreadable, then legacy tabs. A positive tie
  uses the class default. Profile reads are cached out of combat; world entry
  and talent/config/group/currency events invalidate them, as do spell changes
  without a populated trait result. Combat defers reads until safe.
- Confirmed in game after /reload: a Mage with 2 Arcane, 0 Fire and 3 Frost
  showed `Consumables: caster (Frost)` in /buffed status, previously class
  fallback. This does not identify which config succeeded. Other classes,
  pending versus applied points and updates without /reload remain unverified.

## Combat API limits and feasibility checks

**Check feasibility before implementing a feature, and push back explicitly when
it depends on restricted APIs.** Explain the restriction and offer supported
alternatives rather than promising a feature and repeatedly trying speculative
workarounds. If feasibility is unknown, say so and request a small in-game API
test before building the feature. Do not claim that every buff is inaccessible
just because a full aura scan failed.

### Confirmed in this Forever client

- In-combat aura enumeration through `C_UnitAuras.GetBuffDataByIndex` triggered
  a client error reporting that secret auras cannot be accessed while tainted
  by Buffed. It broke both the attempted Shadowguard combat reminder and
  `/buffed status`; a movement event also triggered the failing refresh path.
- Buffed therefore does not call aura-reading APIs or inspect `UNIT_AURA`
  payloads during combat. It refreshes live data after combat instead.
- `/buffed status` works during combat using cached out-of-combat aura states,
  names/IDs, learned spells, and item availability. The user confirmed the
  window opens with this implementation. These values must be labelled cached,
  not live, and must not drive claims about current combat buff state.
- Secure casting buttons, their attributes, visibility, and layout must not be
  changed by addon Lua in combat. The bar uses a preconfigured secure visibility
  state driver. A non-clickable indicator does not solve restricted aura access.
- Catching an error with `pcall` does not grant API access. Do not attempt to
  bypass secret-value or taint restrictions, reconstruct hidden state, or treat
  a spell ID instead of a name as a way around these restrictions.

### Still unverified

- The failed full scan does **not** establish that Shadowguard itself, or every
  other individual aura, is secret. A targeted lookup for a non-secret aura may
  be possible, but its API availability and behavior must be verified in Forever
  before proposing it as a working solution. There is currently no verified
  live "show Shadowguard only when missing" combat implementation here.
- Always-visible, preconfigured combat buttons are a possible alternative to
  discuss with the user, not permission to add them without being asked. They
  must not depend on reading restricted aura state.

Blizzard's generated aura API documentation marks `GetBuffDataByIndex` with
`RequiresUnitAuraAccess` and `SecretWhenUnitAuraRestricted`:
https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitAuraDocumentation.lua
This is a community mirror of current Retail-generated documentation, **not**
Forever-specific compatibility evidence. Use it as context; the actual Forever
client error and in-game tests determine what this addon can safely do.

## Implementation and data notes

For the current owned-consumable policy, see `Consumables.md` and
`Recommendations.lua`. Phase 1 supersedes historical level-only food selection,
scroll class filters and simultaneous staff enchant suggestions below.
Phase 2 supersedes the older elixir class restrictions, scroll-only
priorities and umbrella-only camp detection. See `Drinks.lua` for the
verified drink catalog and `Consumables.md` for conflict and camp limits.

Keep `README.md` concise and end-user focused. Developer details, API caveats,
data sources, and test procedures belong here or beside the relevant code.

- Original implementation inspired by BuffCheck; no external libraries required.
- Aura detection prefers the verified IDs below. English-name fallback is used
  only when the aura API returns no spell ID. An unknown ID does not count just
  because its name matches. English names remain necessary for learned-spell
  detection, spell textures, and secure casting; this is not localization support.
- XP detection recognizes spell ID `1243969` and twelve individually verified
  Well Fed IDs (or Well Fed XP Boost by name if no ID exists).
  Each one's Forever `buffspells` explicitly confirms +5% kill XP. Only
  `1248422` and `1249519` have been observed in the user's client so far.
  Do not generalize to unverified Well Fed IDs. Sources:
  https://nether.wowhead.com/forever/tooltip/spell/1243969
  https://nether.wowhead.com/forever/tooltip/spell/1248422
  https://nether.wowhead.com/forever/tooltip/spell/1249519
  https://nether.wowhead.com/forever/tooltip/item/6290
  Smallfish's item tooltip confirms +5% kill XP after 10 seconds eating and
  2 Attack Power for 15 minutes, without a character-level requirement.
  The observed aura 1249519 lists 1 Attack Power and 15 minutes; its
  `buffspells` explicitly includes 1243969's +5% kill XP. The stat discrepancy
  is not resolved or relied on by selection/detection.
- A user report showed aura access failing on `PLAYER_REGEN_DISABLED` despite
  the lockdown guard. Combat entry now latches a conservative blocked state
  until `PLAYER_REGEN_ENABLED`, in addition to checking `InCombatLockdown()`.
  Mock tests cover the entry event while lockdown still returns false; actual
  event/flag timing remains unverified. In-game, enter combat and move/use
  status, then leave combat: no aura error should occur and reminders refresh.
- The verified food allowlist is `addon.consumables.food` in `Items.lua`; it is not
  exhaustive. Selection prefers the highest usable required character level,
  breaking equal-level ties by allowlist order, without ranking stat bonuses.
- Scroll of Intellect supports ranks I–IV (required levels 5/20/35/50), selecting
  the highest usable rank. Arcane Intellect/Brilliance also satisfy the reminder.
- Initialization occurs on world entry, not login or earlier bag/spell events;
  world entry in combat defers initialization until combat ends. Normal updates
  skip aura, spellbook, and bag scans while dead/ghost or mounted. Relevant
  events still hide icons and refresh them when those states end.
- The status copy window is pre-created out of combat. Combat diagnostics use
  only cached aura states/names/IDs, learned spells, and bag availability. If no
  aura snapshot exists, report that rather than claiming buffs are missing.
  Status includes the aura API used. Selected text can be copied with Ctrl+C;
  addons cannot write directly to the system clipboard.
- Event/command runtime errors are caught so a failed status command does not
  abort chat submission. The first pending error is printed after combat (or
  immediately out of combat), and retained in status until reload. Request the
  `Runtime error (please share)` message if combat diagnostics fail to open.
- Current scope excludes raid aura scanning, expiry warnings, general food
  detection, a minimap button,
  and an options panel. Other classes do nothing.

### Shared reminders and class scope

- Item-based reminders (`food`, `intellect`, `agility`, `stamina`, `protection`,
  `sleepingbag`) and informational `camp` are available to every class. Item reminders still require a carried,
  usable allowlisted item; Camp Benefits has no item prerequisite.
- Only spell reminders are class-filtered: priests get `fortitude`, `spirit`,
  `fire`, `shadowguard`, `shadowprotection`; druids get `mark` and `thorns`.
  This supersedes older priest/druid-only scope notes below.
- Mock coverage checks carried items, qualifying auras, and spell isolation
  across nine class tokens. In Forever, carry usable XP food, an Intellect
  scroll, and a bag on a druid and another class; check missing/present buffs
  and normal combat/mount/death and dungeon suppression.

### Scroll of Agility reminder

- Shared clickable self-use reminder. Picks the highest usable carried rank
  and hides while any verified Agility scroll aura is active. No interaction
  with other Agility-granting effects is assumed.
- Verified Forever item tooltips at
  https://nether.wowhead.com/forever/tooltip/item/{ID}: I–IV are
  3012/1477/4425/10309, requiring character levels 10/25/40/55.
  Verified linked spells at https://nether.wowhead.com/forever/tooltip/spell/{ID}:
  8115/8116/8117/12174, granting 5/9/13/17 Agility for 30 minutes.
  The item endpoint for 27498 (a candidate rank V) returned 404; only I–IV
  are verified.
- In-game: carry a usable scroll, click with another unit targeted, and
  confirm it buffs yourself and the icon hides. Share out-of-combat
  `/buffed status` if detection fails.

### Scroll of Stamina reminder

- Shared clickable self-use reminder. Picks the highest usable carried rank
  and hides while a verified Stamina scroll aura is active. No interaction
  with Fortitude or other Stamina buffs is assumed.
- Verified Forever item tooltips at https://nether.wowhead.com/forever/tooltip/item/{ID}:
  I–IV are 1180/1711/4422/10307 and require character levels 5/20/35/50.
  Candidate rank V (27502) returned 404.
- Verified linked spells at https://nether.wowhead.com/forever/tooltip/spell/{ID}:
  8099/8100/8101/12178 grant 4/8/12/16 Stamina for 30 minutes.
- Mock tests cover level boundaries, rank selection, self-use attributes, and
  aura detection. In-game, click with another unit targeted and verify that the
  scroll buffs yourself and the icon hides. Share `/buffed status` if it doesn't.

### Scroll of Protection reminder

- Shared clickable self-use reminder. Picks the highest usable carried rank
  and hides while a verified Armor scroll aura is active. No interaction with
  other armor buffs is assumed.
- Verified Forever item tooltips at
  https://nether.wowhead.com/forever/tooltip/item/{ID}: I–IV are
  3013/1478/4421/10305, with no listed character-level requirement for I and
  required levels 15/30/45 for II–IV. Candidate item 27500 returned 404.
- Verified linked spells at https://nether.wowhead.com/forever/tooltip/spell/{ID}:
  8091/8094/8095/12175, granting 60/120/180/240 Armor for 30 minutes.
  In-game: at a usable level, carry a scroll, click with another unit targeted,
  and confirm it buffs yourself and the icon hides. Share out-of-combat
  `/buffed status` if detection fails.

### Camp Benefits reminder

- Available to all classes. Mock coverage includes informational-only
  attributes, aura detection, and dungeon suppression.
- Informational-only reminder for the umbrella aura
  Camp Benefits (1229741), observed in the user's out-of-combat status report.
  It does not depend on carried items or learned spells and has no secure action.
- Verified name, icon, one-hour buff duration and bundled benefit descriptions:
  https://nether.wowhead.com/forever/tooltip/spell/1229741
  Individual benefits, scaling, acquisition and survival through death are not
  inferred from the umbrella aura. No individual-benefit checks are implemented.
- Uses the existing out-of-combat aura scan and combat-hidden parent. In-game:
  `/reload`, check that the icon hides with Camp Benefits and returns without it;
  clicking must do nothing. Verify combat/mount/death hiding and dungeon entry/exit.

### World buff reminders

- Informational only: Rallying Cry of the Dragonslayer (Onyxia, 22888) and
  Warchief's Blessing (Rend, 16609). Verified names, icons, durations (two hours
  and one hour), and the no-effect-in-raid-instances tooltip text:
  https://nether.wowhead.com/forever/tooltip/spell/22888
  and https://nether.wowhead.com/forever/tooltip/spell/16609.
- Each shows when its own aura is missing and normal bar conditions permit.
  Outside raid instances, reminders don't check faction, location, a turn-in
  schedule, or raid-group membership. No action on click.
- Uses the existing IsInInstance refresh path, interpreting `true, "raid"`
  as a raid instance. That return is also expected by the local ForeverThreat
  addon but still needs in-client confirmation here. In-game, enter a raid
  with both buffs missing and confirm both icons hide and return when leaving.
  If not, share the output of `/dump IsInInstance()` inside the raid.

### Dungeon suppression

- User verified `/dump IsInInstance()` returns `true, "party"` inside a Forever
  dungeon. Refresh suppresses only Camp Benefits and Cozy Sleeping Bag for that
  result; no raid or other instance-type behavior is inferred.
- Existing `PLAYER_ENTERING_WORLD` refreshes on entry/exit; combat transitions
  defer scans and secure changes until combat ends. No polling is added.
- In-game: carry the bag with both buffs missing, enter/leave a dungeon, and
  confirm both reminders hide/return while other reminders remain unchanged.
  Repeat a transition in combat and verify the result after combat ends.

### Fishing lure reminder

- Shared, informational-only `fishing` reminder: main-hand item 6256 (Fishing
  Pole) or 6365 (Strong Fishing Pole) and GetWeaponEnchantInfo's first return
  false. Carried lures are optional: show the selected lure icon if carried,
  otherwise the equipped pole's icon (both use inv_fishingpole_02). Tooltip
  distinguishes both cases. Strong Fishing Pole was verified at
  https://nether.wowhead.com/forever/tooltip/item/6365 (level 5, Fishing 10).
  Mocks cover Strong Fishing Pole with a bauble, a temporary enchant, and no
  carried lures; verify those cases in-game after `/reload`.
  No click action, skill check, automatic equipment swap, or combat reads.
  Any temporary main-hand enchant suppresses it; no enchant-ID mapping inferred.
- User verified out of combat: false/nil/nil/nil without a lure;
  true/598657/0/265 after applying one. Only the boolean is used; missing API
  or nil result fails closed. Combat status reports cached equipment/enchant state.
- Verified individually at https://nether.wowhead.com/forever/tooltip/item/{ID}:
  6256 Fishing Pole; 6529 Shiny Bauble (+25/10min), 6530 Nightcrawlers
  (+50/10min), 6532 Bright Baubles (+75/10min), 6533 Aquadynamic Fish
  Attractor (+100/5min), 6811 Aquadynamic Fish Lens (+50/10min),
  7307 Flesh Eating Worm (+75/10min). No character-level requirements listed.
  Fishing requirements: none listed/50/100/100/50/100 respectively for lures.
  Linked spells 8087/8088/8090/8089/8532/9092 individually verified at
  https://nether.wowhead.com/forever/tooltip/spell/{ID}; all five-second casts,
  no aura mappings exposed. Ownership only, not a claim of usability or ranking.
- Refresh uses existing events plus UNIT_INVENTORY_CHANGED. No polling added.
  User reported the reminder works in-game after implementation; individual
  expiry-without-movement and suppression cases were not separately reported.
  For further validation: equip 6256 with a lure in bags, apply it, let it expire without moving,
  swap to staff, remove lures, and check suppression.
  Report /buffed status if stale; do not assume expiry emits an event.
- Mocks cover six lure IDs, optional ownership and pole-icon fallback, supported
  poles, enchant applied/removed with and without carried lures,
  no click action, and combat inventory/status scan and mutation guards.

### Scroll of Spirit spec

Mage, Warlock and Priest only. Reuse event-driven bag selection and secure
self-use for the highest eligible carried rank. Hide during any Spirit scroll,
Divine Spirit or Prayer of Spirit aura. No automatic use, party targeting,
or change to Priest spell reminders.
Verified https://nether.wowhead.com/forever/tooltip/item/{ID} and linked
https://nether.wowhead.com/forever/tooltip/spell/{ID}: 1181/1712/4424/10306
link to 8112/8113/8114/12177 (+3/7/11/15 Spirit for 30 minutes). Use item
requirements (none listed/15/30/45), not linked spell levels. Rechecked
14752/14818/14819/27841 and 27681. In game verify rank I below 10,
self-use with another unit targeted, and hiding after application.

### Arcane Elixir and Wizard Oil ranks

Offer the strongest carried level-eligible general-purpose rank per family.
Any Arcane Elixir aura suppresses all elixir ranks; retain existing oil
weapon and temporary enchant checks. No automatic upgrades or undead-only
Blessed Wizard Oil (23123). Verified https://nether.wowhead.com/forever/tooltip/item/{ID}
and https://nether.wowhead.com/forever/tooltip/spell/{ID}:
- Elixir item/spell, level, spell damage: 247754/1245244 no requirement +5,
  250342/1250971 L25 +15, 217398/439959 L28 +14 (30 minutes instead of
  one hour), 9155/11390 L37 +20, 13454/17539 L47 +35.
- Brilliant Wizard Oil 20749/25122 L45 +36 damage/healing and +1% spell
  crit. Account-bound Lesser 287979/25119 lists no required character level,
  +16 like 20746. Use item requirements as before. Availability of alternate
  versions and low-level use of 287979 remain unverified in-game.

### Minor Arcane Elixir spec

Mage, Warlock and Priest only. Reuse bag and aura events and the secure item
button to offer a carried elixir while its buff is missing. No automatic use
or suppression by other buffs. Verified https://nether.wowhead.com/forever/tooltip/item/247754
(no required level listed) and https://nether.wowhead.com/forever/tooltip/spell/1245244
(Minor Arcane Elixir, up to +5 spell damage for one hour). Confirm click and
aura suppression in-game.

### Elixir of Wisdom spec

Mage and Warlock only. Reuse the carried-item selector, secure item button,
and aura events. At level 10+ offer a click to drink unless Lesser Intellect,
any Arcane Intellect rank or Arcane Brilliance is active. No strength comparisons
(even rank 1 suppresses by request), automatic use or changes to scrolls.
Verified https://nether.wowhead.com/forever/tooltip/item/3383 and
https://nether.wowhead.com/forever/tooltip/spell/3166: Lesser Intellect,
+3 Intellect for one hour. Rechecked /spell/{1459,1460,1461,10156,10157,23028}.
Stacking reference: https://www.wowhead.com/forever/guide/consumables-elixirs-stacking-overview-guide
In-game: verify click, applied aura ID, and suppression on both classes.

### Mage imbue scroll spec

Show one informational icon for a Mage carrying a level-eligible scroll for
the unenchanted main hand. Reuse bag, equipment and inventory events, item
selection (highest required level, list order for ties), and the staff check's
out-of-combat weapon/enchant read. No overwriting, auto-use, off-hand checks,
school preference, polling, or change to staff-only oils and stones.

Verified Mage restriction, required item levels, weapon types and one-hour
effects at https://nether.wowhead.com/forever/tooltip/item/{ID} and linked
https://nether.wowhead.com/forever/tooltip/spell/{ID} (item -> use spell):
274947 -> 1295720, 275067 -> 1296225, 277485 -> 1302283, 277486 -> 1302217,
277487 -> 1302219, 277488 -> 1302284, 277489 -> 1302227, 277494 -> 1302306,
277495 -> 1302307, 277496 -> 1302305, 277497 -> 1302304, 277498 -> 1302308,
277500 -> 1302311, 277501 -> 1302312, 277502 -> 1302310.
Excluded Spellbreak (277503): tooltip points to Lesser Flame (1295720).
In-game verify dagger/sword subtype strings, enchant flag and refresh on
application and expiry. No inference about how a scroll was obtained.

### Wizard Oil main-hand expansion

For Mages, Warlocks and Priests, extend the shared Wizard Oil selector to
unenchanted main-hand daggers, one-handed swords and one-handed maces in
addition to staves. Use the existing cached subtype and enchant checks.
Keep other classes, Mana Oil and Weightstone staff-only; no off-hand or
click action. Rechecked the Forever item and spell endpoints below: all
three Wizard Oil spells list "Requires Weapons", not a staff restriction.
Confirm non-staff application and subtype strings in-game.

### Weightstone, Mana Oil, and Wizard Oil reminders

- Shared informational reminder for the strongest carried, level-eligible stone
  and an equipped main-hand staff with explicitly no temporary enchant. Existing
  enchants are left alone; no automatic application, off-hand check, or
  support for other weapon subtypes.
- Verified Forever item tooltips at https://nether.wowhead.com/forever/tooltip/item/{ID}:
  Rough/Coarse/Heavy/Solid/Dense are 3239/3240/3241/7965/12643. Rough has no
  listed character-level requirement; the others require 5/15/25/35.
- Linked spells 3112/3113/3114/9903/16622 at
  https://nether.wowhead.com/forever/tooltip/spell/{ID} confirm +2/+3/+4/+6/+8
  blunt weapon damage for 30 minutes. Selection uses the item requirements,
  not the linked spell level (all list 5). Rough application below level 5
  remains unverified in-game. Mocks cover rank boundaries, bag fallback,
  and selected icon and name.
- User's out-of-combat item info probe for 7710 returned Weapon / Staves.
  https://nether.wowhead.com/forever/tooltip/item/7710 confirms Loksey's
  Training Stick is a staff. This does not verify other blunt weapon types.
- Uses existing bag, equipment, and player inventory refresh events. No
  combat reads or polling. In-game: check that the icon hides after applying
  the stone and returns at expiration; inventory event delivery is unverified.
- Mana Oil and Wizard Oil are separate shared informational icons, each selecting
  the strongest supported carried rank that meets the item level requirement.
  Verified at https://nether.wowhead.com/forever/tooltip/item/{ID} and
  https://nether.wowhead.com/forever/tooltip/spell/{ID}:
  Minor/Lesser Mana Oil (20745/20747, spells 25118/25120) require 20/40 and
  grant 5/10 mana per five seconds and up to 10/20 healing. Minor/Lesser/standard
  Wizard Oil (20744/20746/20750, spells 25117/25119/25121) require 5/30/40
  and grant up to 8/16/24 spell damage and healing. All last 30 minutes and
  list five charges per bottle. The linked spell level (15) is not used.
- All three icons can appear together and use the same main-hand staff/temp-enchant
  check; any temporary enchant hides all three. No talent checks or automatic use.
  In-game: carry all three types, equip an unenchanted staff, apply one manually
  and confirm all three disappear, then confirm they return after it expires.

### Rogue weapon poison reminder

- Rogue-only, with no per-reminder toggle. Selects the highest required-level
  carried poison (allowlist order breaks ties). All 20 items in
  `Items.lua` were checked at
  https://nether.wowhead.com/forever/tooltip/item/{ID} for their English names,
  required character levels, Rogue restriction, and 30-minute weapon coating.
- Checks equipped hand slots 16 and 17 and only treats an explicit false
  enchant flag as missing. Does not classify equipped items or enchant IDs,
  overwrite temporary enchants, or inspect combat state beyond the normal guard.
- In-game validation pending: with both weapons unenchanted and poison in
  bags, verify the secure macro applies to main hand, then off hand on a second
  click after application. Confirm the icon updates without movement and returns
  after expiration. Mocks check macro attributes, not client macro execution.

### Underwater breathing whisper reminder

- Verified Forever spell 131 at https://nether.wowhead.com/forever/tooltip/spell/131:
  Shaman level 22, 30-yard range, 10-minute Water Breathing buff, and one
  Shiny Fish Scale reagent. Verified 5697 at
  https://nether.wowhead.com/forever/tooltip/spell/5697: Warlock level 16,
  30-yard range, 10-minute Unending Breath buff, no listed reagent. The single
  reminder prefers a Warlock and falls back to a Shaman; either aura satisfies
  it and both choices share the same dive limit. Level is only an eligibility
  check; spell knowledge, reagents, and range are not inferred.
- Shares Hydrocane's verified BREATH timer check. No polling, combat data reads,
  or chat actions in combat. Scans party/raid slots on roster and existing
  refresh events; the user confirmed the party scan returns a Shaman's name,
  class token and level. Raid/self exclusion and cross-realm addressing still
  need client validation.
- Left click opens an editable draft with ChatFrameUtil.OpenChat (or its legacy
  alias), never sends it. The icon hides until a refresh sees no breath timer
  after a draft opens, even if the draft is discarded. The gamepad UI is
  excluded because opening chat from addon code can taint its focus path.
- In-game: /reload, start a breath bar with an eligible Warlock (then with
  only a Shaman), and verify the draft recipient and spell. Confirm no message
  before Enter, no repeat if the other class joins during the same dive, and
  that the next breath episode can offer a draft again. Share /buffed status
  if stale.

### Blessing correction spec

Reuse the blessing icon and highest-level eligible Paladin selection. If
a mana user has Wisdom or Kings, keep it. Keep Might unless the player is
a Mage, Priest or Warlock. Correct Wisdom for Warriors and Rogues. Offer
one editable correction per group independent of the normal request.
Show the replacement in the tooltip and revalidate it on click. Reset both
limits on seeing the player solo. No auto-send, spec or caster detection.
Reverified Kings,
Wisdom and Might ranks below on Wowhead Forever. Test a level 15 Paladin
giving a Mage Might after a normal request, then replacing it with Wisdom.

### Group class buff requests

- Drafts “Please buff me with <spell name>” for Mark of the Wild (Druid),
  Arcane Intellect (Mage), Power Word: Fortitude (Priest), and one Paladin
  blessing. Water Breathing uses the same text and retains its separate dive
  limit. Each class request can open once until a refresh sees the player solo.
- Reverified the existing rank/alternate lists on the Forever spell tooltip
  endpoints. The three self-cast spells' first ranks all list level 1; requests
  reuse the self-cast aura IDs and count Gift, Brilliance, and Prayer.
  New Forever sources: https://nether.wowhead.com/forever/tooltip/spell/20217
  and https://nether.wowhead.com/forever/tooltip/spell/25898. Kings (level 20)
  and Greater Kings (level 60) both list +10% stats for one hour.
- Paladin fallback spec: reuse the existing roster scan and single draft limit.
  Mages and Priests ask for Wisdom (14+), never Might. Others prefer Kings
  (20+), then Wisdom (14+, except Warriors/Rogues), then Might (4+).
  Use the highest-level Paladin and match icon, tooltip and whisper to the
  choice. No extra icons, settings or automatic sending.
  Verified https://nether.wowhead.com/forever/tooltip/spell/{ID}: Might
  19740/19834–19838/25291 and Greater 25782/25916 grant melee attack power;
  Wisdom 19742/19850/19852–19854/25290 and Greater 25894/25918 restore mana
  every five seconds. Both last one hour; one blessing per Paladin.
- Matches by group class and minimum level, not other players' learned spells,
  talents, range, or reagents. Never sends automatically, reads group data in
  combat, or polls. In-game: group with each class, confirm the matching draft,
  equivalent aura suppression, and the reset after leaving/rejoining. The draft
  cap tracks drafts opened, not whether the player sent them.

### Hydrocane reminder

- Informational-only `hydrocane` reminder for all classes; no equip action,
  automatic swapping, previous-weapon tracking, or combat reminder.
- Verified Forever item 9452 (Hydrocane), icon INV_Staff_15, required character
  level 27, and equipped effect: underwater breath lasts 50% longer, not unlimited.
  Sources: https://nether.wowhead.com/forever/tooltip/item/9452 and
  https://nether.wowhead.com/forever/tooltip/spell/11789 (the effect's level 20
  is not the item's character-level requirement).
- User's out-of-combat tests: IsSubmerged and IsSwimming both returned true
  underwater and at the surface. GetMirrorTimerInfo(2) returned BREATH underwater
  and UNKNOWN with zero/empty fields after the breath bar disappeared at the
  surface. Check only timer type across slots 1–3, not numeric timer values.
  This indicates an active breath timer, not exact physical submersion: the
  reminder can persist while breath replenishes at the surface, and will not
  appear underwater without a breath timer.
- Requires a carried item and level 27+, active BREATH timer, and no Hydrocane
  in main-hand slot 16. Existing suppression and secure visibility rules apply.
  Refresh on MIRROR_TIMER_START/STOP, PLAYER_EQUIPMENT_CHANGED, and existing
  events; no polling or combat timer/equipment reads. A user reported the icon
  remaining after leaving water until movement stopped. Timer events now also
  schedule a one-shot next-frame refresh via a self-removing OnUpdate handler,
  to handle GetMirrorTimerInfo still returning the old state during the event.
  This event/API ordering is a suspected cause, not yet confirmed in-game.
  Mocks cover stale start/stop state and combat entry before the callback;
  verify leaving water while continuing to move hides the icon after the breath
  bar disappears. Status uses a cached
  breath/equipment condition in combat, explicitly labelled cached.
- Mock coverage: ownership, required level, all timer slots, non-breath timers,
  equipment changes, no secure action, mount/death suppression, and
  combat scan/mutation guards. Actual event delivery and inventory API behavior
  still need Forever validation: /reload with Hydrocane in bags, submerge until
  the breath bar appears, equip/unequip it, surface until the bar disappears,
  and check combat transitions. The icon must not equip
  anything on click. Report /buffed status if it fails to refresh.

### Cozy Sleeping Bag reminder

- `sleepingbag` uses carried item 211527 (Cozy Sleeping Bag) and aura 429959
  (Well-Rested), observed by the user at one stack. The reminder shows when
  Well-Rested is missing or has strictly less than 15 minutes left, regardless
  of stacks. Cooldowns and progress toward three stacks are not tracked.
- The user verified out-of-combat `aura.expirationTime - GetTime()` (4361
  seconds remaining). A cancellable one-shot `C_Timer.NewTimer` refreshes just
  past the threshold; no polling or combat aura reads. If the expiration is
  unavailable, an active buff still hides the reminder. In-game timer delivery
  needs validation: stand idle as Well-Rested crosses 15 minutes and confirm
  the bag icon appears.
- Verified Forever sources:
  https://nether.wowhead.com/forever/tooltip/item/211527
  https://nether.wowhead.com/forever/tooltip/spell/429961
  https://nether.wowhead.com/forever/tooltip/spell/429959
- Item tooltip lists no character-level requirement (item level 40 is not a use
  requirement). Unroll Bag has a 15-second cast and one-hour cooldown; the tooltip
  says resting inside for at least one minute grants XP benefits, up to three
  stacks. Well-Rested lists +1% experience gains and a two-hour duration.
- Uses existing out-of-combat aura and secure item-button paths. Actual unrolling
  via this button still needs an in-game test. Carry the bag without Well-Rested,
  click to unroll, and rest until a stack with at least 15 minutes left appears:
  the icon should disappear.
  Remove Well-Rested to restore it; remove the bag to hide it. Confirm normal
  combat suppression.

### Ranked self-cast reminders

- Rechecked the ranked Druid, Mage, and Priest self-casts at
  `https://nether.wowhead.com/forever/tooltip/spell/{ID}`. The aura lists in
  `Reminders.lua` put self-cast ranks in ascending order, then any group
  equivalents. Arcane Brilliance is equivalent to Arcane Intellect rank 5,
  Prayers of Fortitude to ranks 5/6, Prayer of Spirit to rank 4, and Prayer
  of Shadow Protection to rank 3 (with a longer duration). Gift mappings
  are documented below. No remaining-duration or talent scaling comparison.
- A lower verified rank no longer satisfies a self-cast reminder when a
  higher rank is learned. No change to group requests, secure casts, or
  Thorns' Fire Shield suppression.
- Mocks exercise rank upgrades and group equivalents for all supported
  ranked self-casts. The user confirmed the Mark upgrade works in Forever.
  Client verification for the others: keep a lower-rank buff, learn a higher
  rank, confirm the icon appears on learning and hides after clicking it.

### Druid Mark of the Wild reminder

- Druids currently get `mark`, `thorns` and the shared `food` and `camp` reminders.
  Priest reminders are unchanged; other classes still do nothing. This supersedes
  earlier priest-only scope statements. No other druid features added.
- Individually verified every ID at
  `https://nether.wowhead.com/forever/tooltip/spell/{ID}`:
  Mark of the Wild 1126/5232/6756/5234/8907/9884/9885 (levels
  1/10/20/30/40/50/60), Gift of the Wild 21849/21850 (levels 50/60).
  All list one-hour buffs. Mark grants armor, with attributes from level 10
  and resistances from level 30; Gift lists equivalent level-50/60 bonuses.
  No additional ranks or stacking behavior inferred.
- The self-cast reminder compares the highest learned Mark rank with active
  Mark and Gift IDs; Gift counts as rank 6 or 7 respectively. The user verified
  out-of-combat `C_SpellBook.IsSpellInSpellBook(id, Enum.SpellBookSpellBank.Player, true)`:
  8907 true and 9884 false after learning rank 5. If the learned rank or aura
  rank is unavailable, the ordinary aura/name fallback still applies. The
  separate group request continues to accept any verified Mark or Gift rank.
- Mock coverage includes a learned-rank upgrade on SPELLS_CHANGED, equal and
  stronger Mark/Gift auras, and weaker Gift. Secure self-casting is unchanged.
  In-game: `/reload` with a lower-rank Mark, click with another unit targeted,
  and confirm the newest rank is applied to yourself and the icon hides. Share
  out-of-combat `/buffed status` if detection fails.

### Party Mark of the Wild reminder

- Reuses the Druid Mark icon and existing verified Forever Mark/Gift aura IDs.
  Wowhead's Forever Mark tooltips describe casting on a friendly target (e.g.
  https://nether.wowhead.com/forever/tooltip/spell/1126 and
  https://nether.wowhead.com/forever/tooltip/spell/9885). Self-casting and its
  rank checks take priority; any verified rank of Mark/Gift satisfies a teammate.
- User verified an out-of-combat `GetBuffDataByIndex("party1", i)` scan read
  Mark's ID when active and ended normally without it on an unbuffed Shaman.
  A separate probe hit an access error, possibly in combat. Buffed skips
  unreadable party aura lists rather than treating them as empty.
- Checks party slots only, not pets, raids, or line of sight. Refreshes on
  party aura and roster events as well as existing events; no combat reads,
  secure changes in combat, or polling. In-game: reload with your own Mark
  active and an unbuffed teammate nearby. Hover to confirm the recipient,
  click with another unit targeted, and verify Mark goes to the teammate
  and the icon disappears or moves on to the next unbuffed teammate.

### Party buff range priority spec

Keep self first. For all five party casts, on each existing refresh prefer
the first missing teammate in spell range, then unknown, then out of range.
Keep party order for ties. No polling, combat changes or whisper changes.
The player saw true for four nearby Arcane Intellect targets.
https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellDocumentation.lua
documents C_Spell.IsSpellInRange returning false for distant units and nil
for invalid checks. Verify with a distant first slot and a nearby second.

### Mage and Priest party buffs

- Reuse the party Mark path for Arcane Intellect, Power Word: Fortitude,
  Divine Spirit, and Shadow Protection. Each icon prioritizes its own self
  buff; a verified aura of any rank or its group equivalent counts for the
  teammate. Still casts the single-target spell. No change to group whispers.
- Forever single-target spell tooltips rechecked at
  https://nether.wowhead.com/forever/tooltip/spell/1459 (Arcane Intellect),
  /spell/1243 (Fortitude), /spell/14752 (Divine Spirit), and /spell/976
  (Shadow Protection). Group equivalents verified at the same endpoint for
  23028, 21562, 27681, and 27683; existing verified rank lists are unchanged.
  Frost Armor (168), Inner Fire (588), and Shadowguard (18137) remain self-only.
- Share aura reads between reminders within one refresh, never across refreshes.
  Mocks cover all four spells, independent party targets, group equivalents,
  and combat guards. In-game: reload and repeat the Mark test above on a Mage
  and Priest, confirming the tooltip and cast recipient for each learned spell.

### Skyborne Skysight reminder

- `skysight` is a clickable, learned-spell and cooldown-ready reminder shared
  across classes. Learned Skysight gates availability rather than introducing
  an unverified race-token API. Existing combat/mount/death suppression applies;
  the user explicitly requested no reminder while mounted.
- Verified https://nether.wowhead.com/forever/tooltip/spell/1259686:
  Skysight, icon ability_skyreach_lens_flare, level 1, 0.5-second cast,
  two-minute cooldown, +15% movement and mounted movement speed for 30 seconds.
  Tooltip says a nearby elemental convergence grants Charged for one hour and
  increases the ability's effect by 100%; no convergence/Charged checks added.
  The endpoint exposes no resulting aura ID; no aura mapping is inferred.
- Reuses the verified out-of-combat C_Spell.GetSpellCooldown fields and secure
  self-cast path. SPELL_UPDATE_COOLDOWN is now registered for all classes.
  No combat reads or polling. Mock tests cover unlearned/learned, cooldown
  expiry, missing/disabled data, self-target attributes, mount/death,
  combat scan/mutation guards and class isolation.
- Actual Forever racial spellbook/casting behavior and cooldown expiry event
  delivery remain unverified. On a Skyborne character: /reload, check the ready
  icon, click with another unit targeted, and confirm hiding after casting and
  automatic return after two minutes without moving. Check mount/dismount and
  combat transitions; share /buffed status if it fails.

### Druid Thorns reminder

- `thorns` uses the existing learned-spell, self-targeted secure cast and
  out-of-combat aura paths. No live combat aura checks or automatic casting.
- Individually verified Forever endpoints
  `https://nether.wowhead.com/forever/tooltip/spell/{ID}` for
  467/782/1075/8914/9756/9910: English name Thorns, required character levels
  6/14/24/34/44/54, ten-minute buff, and 3/6/9/12/15/18 Nature damage to
  attackers when hit. No other ranks or interactions inferred.
- Mock tests cover learned/unlearned availability, self-target attributes,
  all six aura IDs, name fallback, unknown-ID rejection, druid scope,
  combat scan suppression and mount/death hiding.
- Fire Shield suppression uses verified Forever base damage for IDs 2947/8316/
  8317/11770/11771 (5/7/9/11/13 per hit, three minutes; same tooltip endpoint)
  as a fallback. The user previously observed a 9-damage Thorns refused while
  aura 8317 showed 11 damage and subsequently reported 17 damage on that aura
  with "A more powerful spell is active." Out of combat, prefer the active
  aura's English tooltip damage from C_TooltipInfo.GetUnitBuff. Fall back to
  base damage if unavailable; unknown aura IDs or unreadable Thorns descriptions
  leave the reminder unchanged. The user's prior out-of-combat
  C_Spell.GetSpellDescription lookup returned Thorns with 9 damage and a
  ten-minute duration. Ties hide by request, not because equal-damage stacking
  was verified. In-game, confirm the icon hides with the 17-damage Fire Shield
  when Thorns deals less and returns at expiry via UNIT_AURA without movement.
- In-game validation pending: `/reload`, remove Thorns, click its reminder
  with another unit targeted; confirm self-cast and disappearance. Check
  combat/mount/death suppression. If detection fails,
  share out-of-combat `/buffed status`.

### Divine Spirit reminder

- `spirit` uses the existing learned-spell, self-cast, out-of-combat reminder path.
  Divine Spirit and Prayer of Spirit both satisfy it; the button casts Divine Spirit.
- Individually verified Forever endpoints:
  https://nether.wowhead.com/forever/tooltip/spell/14752
  https://nether.wowhead.com/forever/tooltip/spell/14818
  https://nether.wowhead.com/forever/tooltip/spell/14819
  https://nether.wowhead.com/forever/tooltip/spell/27841
  https://nether.wowhead.com/forever/tooltip/spell/27681
  Divine Spirit ranks require levels 30/40/50/60 and grant 17/23/33/40 Spirit
  for one hour. Prayer of Spirit requires level 60 and grants 40 Spirit for
  one hour. No additional ranks or stacking rules are inferred.
- Mock coverage includes learning, self-target attributes, each verified aura ID,
  name fallback, and unknown-ID rejection.
- In-game validation remains pending: `/reload`, remove Divine Spirit, click its
  reminder with another unit targeted, and confirm it buffs yourself and hides.
  Verify normal combat/mount/death suppression. Share an
  out-of-combat `/buffed status` if the applied aura is not recognized.

### Shadow Protection reminder

- Priest-only, using the existing learned-spell and out-of-combat self-cast
  paths. Prayer of Shadow Protection satisfies the reminder; the button casts
  only the single-target Shadow Protection.
- Verified at `https://nether.wowhead.com/forever/tooltip/spell/{ID}`:
  Shadow Protection (976, 10957, 10958) requires levels 30/42/56 and
  grants 30/45/60 Shadow resistance for 10 minutes. Prayer of Shadow
  Protection (27683) requires level 56 and grants 60 Shadow resistance for
  20 minutes. No other ranks or stacking behavior inferred.
- In-game: `/reload`, remove Shadow Protection, and click the reminder
  with another unit targeted. Confirm it buffs yourself and hides.
  Verify Prayer also hides the reminder. If not, share an out-of-combat
  `/buffed status`.

### Warlock Demon Skin reminder

- Use the ranked self-cast path for Warlocks out of combat. Show when
  learned and missing or weaker than the learned rank. No party casts
  or Demon Armor handling.
- Verified https://nether.wowhead.com/forever/tooltip/spell/{ID}: 687/696
  require level 1/10, grant 40/120 armor and 3/5 health per 5 seconds
  for 30 minutes. Test after /reload: remove Demon Skin, click to cast
  on yourself and confirm the icon hides.

### Mage Conjure Water spec

Show a clickable Mage spell reminder only when bags lack the exact water
made by the highest learned rank. One bottle suffices. No food, vendor
drinks, bank stock or refill threshold. Reuse spellbook rank checks, bag
and spell events, and the out-of-combat spell button.
Verified matching water descriptions, names and icons via
https://nether.wowhead.com/forever/tooltip/spell/{5504,5505,5506,6127,10138,10139,10140}
and https://nether.wowhead.com/forever/tooltip/item/{5350,2288,2136,3772,8077,8078,8079}
in rank order. Check actual cast and bag updates in game.

### Mage Frost Armor reminder

- `frostarmor` is mage-only and uses the existing learned-spell, self-cast,
  out-of-combat reminder path. No other Mage armor spells are tracked.
- Verified Forever tooltips at https://nether.wowhead.com/forever/tooltip/spell/{ID}:
  168/7300/7301 require levels 1/10/20, grant 30/110/200 Armor and may
  slow attackers. All list a 30-minute buff.
- In-game: `/reload` on a level 1 Mage, remove Frost Armor, then click the
  reminder and verify it hides. Share `/buffed status` if it stays visible.

### Mage Arcane Intellect reminder

- `arcaneintellect` is mage-only and uses the existing learned-spell and
  out-of-combat self-cast path. Arcane Brilliance satisfies the reminder;
  a scroll buff does not. Once the mage learns Arcane Intellect, the spell
  reminder takes priority over the shared Intellect scroll reminder.
- Reverified at https://nether.wowhead.com/forever/tooltip/spell/{ID}:
  Arcane Intellect (1459/1460/1461/10156/10157) requires levels
  1/14/28/42/56 and grants 2/7/15/22/31 Intellect for one hour.
  Arcane Brilliance (23028) requires level 56 and grants 31 Intellect
  for one hour. No other ranks or stacking behavior inferred.
- In-game: `/reload`, cancel Arcane Intellect, target another unit, then click
  the reminder. Verify it buffs yourself and hides. If not, share `/buffed status`.

### Verified aura IDs

Each ID below was individually checked using Wowhead's Forever tooltip endpoint
`https://nether.wowhead.com/forever/tooltip/spell/{ID}`. For example:
https://nether.wowhead.com/forever/tooltip/spell/1243
https://nether.wowhead.com/forever/tooltip/spell/12176

| Effect | Verified IDs |
| --- | --- |
| Frost Armor | 168, 7300, 7301 |
| Power Word: Fortitude | 1243, 1244, 1245, 2791, 10937, 10938 |
| Prayer of Fortitude | 21562, 21564 |
| Divine Spirit / Prayer of Spirit | 14752, 14818, 14819, 27841, 27681 |
| Inner Fire | 588, 7128, 602, 1006, 10951, 10952 |
| Shadowguard | 18137, 19308, 19309, 19310, 19311, 19312 |
| Scroll Intellect | 8096, 8097, 8098, 12176 |
| Arcane Intellect | 1459, 1460, 1461, 10156, 10157 |
| Arcane Brilliance | 23028 |
| XP food | 1243969, 1248406, 1248420, 1248421, 1248422, 1248688, 1249519, 1249520, 1249521, 1249523 |

The spell tooltips confirm English names, buff text, effects, durations, and
required spell levels for the listed ranks. Fortitude/Prayer and mage Intellect
last 1 hour; Inner Fire lasts 10 minutes/20 charges; Shadowguard lasts 10
minutes/3 charges; scroll Intellect lasts 30 minutes. Shadowguard's cast and buff
tooltips disagree on damage amounts; no damage values are encoded or relied on.
The scroll spell-level fields differ from item-use requirements: the item
endpoints for 955/2290/4419/10308 link to 8096/8097/8098/12176 respectively and
confirm character use levels 5/20/35/50. Source example:
https://nether.wowhead.com/forever/tooltip/item/10308

These checks establish the listed database entries, not that no additional
Forever ranks/variants exist, nor which IDs the actual client returns. Unknown
IDs require an out-of-combat `/buffed status` report and verification before
adding them. No stacking/replacement rules were changed. Casting and learned
spell detection are deliberately unchanged pending separate API verification.

## Supported XP food audit

Reverified the 63 existing entries and added 40 items, for 103 total. Every
addition's Forever item tooltip at
`https://nether.wowhead.com/forever/tooltip/item/{ID}` and its linked use spell
explicitly confirm +5% kill XP for 15 minutes after at least 10 seconds eating
or drinking. The verified character requirements are recorded in `Items.lua`;
level 1 represents no listed requirement. Existing equal-level priorities
are unchanged. This audit is not exhaustive: Wowhead's category listing
returned HTTP 403, so cooking data and nearby IDs were used as leads only.

Also verified three additional 15-minute XP-bearing Well Fed variants by
checking that their Forever `buffspells[1243969]` explicitly grants +5% kill XP:
- https://nether.wowhead.com/forever/tooltip/spell/1249907 (Herbalism)
- https://nether.wowhead.com/forever/tooltip/spell/1249926 (Spirit)
- https://nether.wowhead.com/forever/tooltip/spell/1249927 (Healing Power)

No specific food-to-aura mapping is assumed. The mock tests exercise selection
and level boundaries for all 40 items, and suppression for all three aura IDs.
In-game, carry one of the new items and click the reminder while standing
still out of combat. After 10 seconds eating or drinking, verify the icon
hides. Share `/buffed status` and the item name if it does not.

Added Goblin Deviled Clams (5527), previously excluded from the allowlist.
Forever's item tooltip confirms level 15 and the linked Nutritious Food spell
confirms 5 Stamina and +5% kill XP for 15 minutes after at least 10 seconds
eating. No resulting aura ID is exposed; no detection mapping was changed.
Sources: https://nether.wowhead.com/forever/tooltip/item/5527 and
https://nether.wowhead.com/forever/tooltip/spell/1248386. Mocks test the
level boundary and item selection.

Verified 249865/249866/249867/249868/13933/249870 at
`https://nether.wowhead.com/forever/tooltip/item/{ID}`. All explicitly grant
+5% kill XP after at least 10 seconds consuming, with a 15-minute Well Fed bonus.
Lobster Stew (13933, level 45) was already supported. Added Peace Tea (249865,
no listed character-level requirement), Royal Tea (249866, level 5), Root Tea
(249867, level 15), Triage Tea (249868, level 25), and Sage's Tea (249870,
level 45). The allowlist now contains 61 entries. These drinks use the same
item-use path; no general drink detection or aura mappings were added.
Individually verified linked use spells at
`https://nether.wowhead.com/forever/tooltip/spell/{ID}`:
1249920/1249921/1249922/1249923/1249925. They confirm the XP effect and
2/7/11/22/44 Healing Power respectively; tooltip wording says eating despite
restoring mana while drinking. Resulting aura IDs are not exposed.
Mock tests cover selection and required-level boundaries for all six items.
Actual drinking and resulting XP aura detection still need in-game validation.

Reverified 5095/21072/21217/274971/13931/13935/249869 at
`https://nether.wowhead.com/forever/tooltip/item/{ID}`. All explicitly grant
+5% kill XP after at least 10 seconds eating, with a 15-minute Well Fed bonus.
5095/21072/13931 were already supported at levels 5/10/35. Added Sagefish
Delight (21217, level 30), Briny Seafood Stew (274971, level 25), Baked Salmon
(13935, level 45), and Sunny Tea (249869, level 35); allowlist now has 56 entries.
Sunny Tea restores mana while drinking, although its bonus text says eating;
its explicit XP effect qualifies it for the same reminder. No general drinks
support or new aura mapping was inferred. New distinct use spells verified:
https://nether.wowhead.com/forever/tooltip/spell/1249507
https://nether.wowhead.com/forever/tooltip/spell/1249510
https://nether.wowhead.com/forever/tooltip/spell/1249924
These list 7 Spell Damage, 14 Spell Damage, and 33 Healing Power respectively,
plus the XP effect, with no resulting aura mapping exposed. Baked Salmon uses
previously verified 1249516 (28 Spell Damage). Tests cover selection at each
item's required level and rejection below it. In-game selection, secure item use
and resulting XP aura detection for these additions remain to be confirmed.

Reverified user-provided IDs 6290/787/4592/8364/13927/13932/13934 at
`https://nether.wowhead.com/forever/tooltip/item/{ID}`. All explicitly grant
+5% kill XP after 10 seconds eating, with a 15-minute Well Fed bonus.
Added Slitherskin Mackerel (787, no listed character-level requirement) and
Mithril Head Trout (8364, required level 25), bringing the allowlist to 52.
The other five were already supported, with requirements 1/5/35/35/45.
Also verified their new linked use spells:
https://nether.wowhead.com/forever/tooltip/spell/1249503
https://nether.wowhead.com/forever/tooltip/spell/1249509
These confirm 6/20 Attack Power respectively and the XP effect; neither exposes
a resulting aura mapping. Tests cover all seven items' availability and level
boundaries, plus highest-usable-level selection, fallback and stable ties.
In-game: carry multiple levels of supported food without its XP buff, `/reload`,
and confirm the highest usable level is selected and clicking eats that item.
No class-specific stat optimization or increased-healing tie-breaker is claimed.

Added Twice-Spiced Raptor Slice (250077) after verifying:
https://nether.wowhead.com/forever/tooltip/item/250077
https://nether.wowhead.com/forever/tooltip/spell/1248383
Requires character level 5; at least 10 seconds eating grants 3 Intellect and
+5% kill XP for 15 minutes. The use spell does not expose a resulting aura ID;
no additional aura mapping was inferred. Tests cover selection at level 5 and
rejection at level 4. This brings the allowlist to 50 entries, not an exhaustive
Forever food list. In-game selection/click behavior still needs confirmation.

Rechecked all 49 entries in `consumables.food` using
`https://nether.wowhead.com/forever/tooltip/item/{ID}`. Every English name and
required character level matches the encoded entry (no listed requirement is
represented as level 1). Every item explicitly grants +5% kill XP after at least
10 seconds eating, with a 15-minute Well Fed bonus. No food priorities changed.
Longjaw Mud Snapper (4592) requires level 5 and lists 10 Attack Power plus XP;
its use spell is 1249506, not its resulting aura ID.

Also checked every distinct linked Nutritious Food use spell at
`https://nether.wowhead.com/forever/tooltip/spell/{ID}`:
1248377, 1248378, 1248379, 1248380, 1248381, 1248382, 1248383, 1248384,
1248386, 1248387, 1248388, 1248389, 1248390, 1248391, 1248392, 1248394,
1248395, 1248687, 1249500, 1249501, 1249502, 1249504, 1249505, 1249506,
1249512, 1249513, 1249514, 1249515, 1249516, 1249522.
All 30 explicitly confirm +5% kill XP. Their tooltip endpoints have empty
`buff`/`buffspells`; they do not expose a food-to-resulting-aura mapping.
Human-readable Forever pages returned HTTP 403. No mappings were inferred from
adjacent IDs, matching stats, or character level.

Independently queried each aura below using
`https://nether.wowhead.com/forever/tooltip/spell/{ID}`. Each is named Well Fed,
lasts 15 minutes, and has `buffspells[1243969]` explicitly stating
"Experience gained from kills increased by 5%." These qualify independently
of which food applies them:

| Aura ID | Listed additional effect |
| --- | --- |
| 1248406 | 1 Stamina |
| 1248420 | 1 Agility |
| 1248421 | 1 Intellect |
| 1248422 | 1 Strength |
| 1248688 | 15% movement speed while in Westfall |
| 1249519 | 1 Attack Power |
| 1249520 | 1 Spell Damage |
| 1249521 | 1 Fishing Skill |
| 1249523 | 1% Critical Strike chance |

The aura stat amounts differ from many item tooltips. Scaling and exact
food-to-aura mappings remain unverified; detection only relies on explicit XP
text. This audit is not proof that no other XP-bearing aura IDs exist. Tests
cover all nine qualifying IDs and rejection of an unknown Well Fed ID.
In-game, try Longjaw Mud Snapper and other supported foods after 10 seconds
of eating; if the icon remains, share an out-of-combat `/buffed status` report.

## In-game smoke test

Mock tests do not verify Forever's actual aura APIs, frame protection,
spellbook, or secure-click behavior. Validate these in the client:

1. On a priest, remove Inner Fire: its icon should appear. Click with another
   unit targeted: it should buff yourself and disappear.
2. Apply Fortitude (try different learned ranks), Inner Fire, and Shadowguard:
   each should hide its reminder. Apply Prayer of Fortitude: no Fortitude
   reminder should appear. Check `/buffed status` for the actual aura IDs and
   share it if a reminder stays visible. Test scroll Intellect, Arcane Intellect,
   and Arcane Brilliance when available; each should hide the Intellect icon.
3. Enter combat with a reminder visible: the bar should hide and return afterward.
4. Enter combat with Shadowguard active, then spend its charges. The bar should
   stay hidden. Use `/buffed status` for the first time during that fight: the
   copy window should open and label its pre-combat aura snapshot cached.
   Leave combat: the Shadowguard reminder should return and status update.
   Repeat with movement and aura/bag/spell events; no secret-aura errors should
   occur.
5. Mount/dismount and die/resurrect: reminders should hide and return.
6. Move and lock the bar, then `/reload`: the position and lock should persist.
   Old per-reminder toggle settings are discarded; reminders use only their
   eligibility and visibility checks.
7. Carry supported usable XP food without its XP buff: the icon should appear.
   Eat for at least 10 seconds: it should disappear once the XP buff appears.
   Plain Well Fed must not hide it. Removing the last supported usable food
   should hide it. Moving should hide only the food icon; stopping should
   restore it if the XP buff is missing.
8. Carry a usable Scroll of Intellect without an Intellect buff: its icon should
   appear. Click with another unit targeted: it should buff yourself and
   disappear. Removing the last scroll should also hide the icon.

## Validation and workflow

`Buffed.toc` defines runtime file order. The Lua files share WoW's private
addon table. The core owns runtime state and calls the condition checks out of
combat.

- `Reminders.lua`: ordered reminder definitions and class eligibility.
- `Items.lua`: supported items and required character levels.
- `Conditions.lua`: Fishing lure and Hydrocane checks.
- `Buffed.lua`: event handling, reminder evaluation, secure UI, and status.

`tests/smoke.lua` loads the runtime Lua files in TOC order. It is not loaded by
the game.

Run from the addon folder:

```bash
lua tests/smoke.lua
# Alternative when no Lua interpreter is installed:
npx --yes --package fengari-node-cli fengari tests/smoke.lua $(grep -vE '^[[:space:]]*(#|$)' Buffed.toc | tr -d '\r')

git diff --check
```

Update tests and `README.md` alongside behavior changes. Mock success does not
prove the real client works. Ask the user to `/reload` and test in-game; use
`/buffed status` for diagnostics. Lua error reporting can be enabled with
`/console scriptErrors 1` followed by `/reload`.

## Versioning and releases

Releases use an integer from `github.run_number` in
`.github/workflows/release.yml`. No manual version bumps or Lua version constant
are needed. The repository's `Buffed.toc` says `dev`; packaging writes the run
number into the archived TOC only, without modifying or committing source files.

The workflow is manually triggered via **Actions → Release → Run workflow**.
Run 12 creates tag/release `v12` at the selected commit and `Buffed-v12.zip`, with
generated release notes. Failed runs can leave gaps. Reruns keep their number;
if a release already exists, creation fails rather than overwriting it. Run a
new workflow to publish another release. Keep this workflow's identity stable
so its run numbering continues.

The ZIP contains a top-level `Buffed/` folder with `Buffed.toc`, the runtime
files listed in it, and `README.md`; developer files are excluded. Packaging uses Python's standard
library on the GitHub runner. The repository needs Actions enabled and
`contents: write` access. The manual workflow must be present on the default
branch before GitHub offers its Run workflow button.

Release procedure (only when explicitly requested):

1. Validate, commit, and push the intended release changes.
2. In GitHub Actions, run **Release**, selecting the intended branch.
3. Check the workflow, generated release, and ZIP. Extracting it into
   `Interface/AddOns` should produce `Interface/AddOns/Buffed/Buffed.toc` without
   extra nesting, and the archived TOC should show the release number.

Only commit or push when asked. Report whether changes were committed or pushed.
