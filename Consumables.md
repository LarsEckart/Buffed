# Owned consumables — approved scope

Show only what the player owns or can do now. No shopping lists, settings, pricing, raid planner, new dependencies or runtime network access. Preserve secure clicks, combat suppression, cached diagnostics and event-driven refreshes.

1. Use NoHitJerome's Forever consumes data as leads, verify against Wowhead Forever, and bundle local stats. Detect the dominant talent tree out of combat with a class fallback. Score carried, level-eligible XP foods, scrolls and compatible weapon buffs. Avoid competing recommendations and active effects. Preserve special-purpose workflows.
2. Separately extend owned recommendations to elixirs and flasks, account for stacking/conflicts across categories, and check individual camp benefits. Verify data and client APIs before extending the checks.

## Phase 1 sources and decisions

- Parsed only the JSON tool-data from https://nohitjerome.com/wow-forever/tools/consumes/ (snapshot labelled 2026-12-12). The 108 food, 24 scroll and 18 weapon entries are represented locally. No remote code, prices or market data are loaded. Keep account-bound Lesser Wizard Oil 287979 and the existing special-purpose items too.
- Checked names, required character levels, effects and linked use spells at https://nether.wowhead.com/forever/tooltip/item/{ID} and https://nether.wowhead.com/forever/tooltip/spell/{ID}. Use item requirements even when spell levels differ. All foods explicitly list +5% kill XP after 10 seconds, with a 15-minute bonus. New item → spell pairs: 263509→1248377, 263512→1248379, 286152→1319311, 8957→1249514, 267341→1294006. Use spells are not aura IDs; no new Well Fed mappings assumed.
- Strength I–IV: 954→8118, 2289→8119, 4426→8120, 10310→12179 (+5/9/13/17 for 30 minutes). Sharpening: 2862→2828, 2863→2829, 2871→2830, 7964→9900, 12404→16138 (+2/3/4/6/8 sharp weapon damage). Elemental 18262→22756 (+2% melee crit); Brilliant Mana Oil 20748→25123 (+15 mp5, +30 healing). All 30 minutes. Item subtypes are conservative English allowlists, not proof of client application.
- Recommendations.lua uses the tool's role weights for relevant stats, scaling crit by level/60. Treat Holy Priest as healing; Discipline defaults to caster. Below 60 all food shares the same XP benefit, so zero-stat picks remain eligible. Keep defensive scrolls with positive weights. Prefer known equivalent spells, one Intellect consumable and one main-hand coating. These preferences are not claims about stacking. Unknown weapons and unknown enchant flags get no generic coating.

## Phase 2 — owned drinks and conflicts

- Checked all 59 elixir and 7 flask entries from the same snapshot, plus
  Lesser Arcane Elixir 217398. `Drinks.lua` records each English item, minimum
  character level (1 if none listed), linked spell ID, English buff and stats.
  Sources: https://nether.wowhead.com/forever/tooltip/item/{ID} and
  https://nether.wowhead.com/forever/tooltip/spell/{ID}. Every linked spell
  has buff text. Durations: one hour except Firewaters and 217398 (30 min)
  and flasks (two hours). 274276 links to 1293743, named Natural Accuracy
  despite the Swiftness item's haste effect. Score only the unconditional
  30 Stamina of Natural flasks. Recognize 13513→17629 (Chromatic Resistance)
  without suggesting situational resistance. No new item-use API: like
  scrolls, check bags and required level, not the brief shared use cooldown.
- Use the tool's weights and stat groups, not its market or budget filters.
  Rank positive carried candidates by score, then fewer groups and lower ID;
  greedily reserve every group, also reserving Stamina for Brute Force.
  Reject hybrids useful only for incidental crit or Stamina. Require a matching
  dominant tree for school damage. Holy Priest retains Phase 1 healer policy.
  Keep general spell damage, school damage, food, weapon coatings and one
  flask separate. The flask limit is explicit in the tooltips. Other groupings
  are conservative recommendation policy from the tool, **not** evidence
  of every pair stacking in the client. Never recommend replacing an active
  covered effect, even when its item is gone. Learned or active Fortitude,
  Arcane Intellect and Divine Spirit take priority, including group variants.
- Camp Benefits 1229741 lists nine feature labels in `buffspells`. Read only
  those labels in the out-of-combat umbrella tooltip via the existing
  C_TooltipInfo.GetUnitBuff path. No inference from numeric amounts, hidden
  subspells, or the umbrella alone. Report positives in status; suppress
  competing self-casts and drafts, not party casts. Suppress matching direct
  scroll/elixir groups as a precaution (the tool reports a Stamina test, not
  all combinations). Don't expand all-stat bonuses into every stat group.
  Keep the existing umbrella reminder. No individual placement prompts:
  carrying a feature cannot establish a nearby campfire with space, profession
  eligibility, faction and shared cooldown readiness. No verified placement
  API here. Unknown or protected tooltip content makes no new recommendation.
- Verified camp item→use spell pairs using the same endpoints: 279960→1307254
  (Might), 279944→1307392 (Strength of Earth), 279962→1307251 (Arcane
  Intellect), 279968→1307244 (Fortitude), 279973/279972→1307239/1307240
  (Divine Spirit), 279956→1307259 (Wisdom), 279976→1307234 (Mark),
  279967→1307245 (Kings), 279979→1307229 (Moonkin Aura). Rechecked the
  relevant class spell and group variants in Reminders.lua. Basic Campfire
  Kit 279981→1307227 lists up to three features. Feature placement spells
  list a nearby fire and shared one-hour cooldown.

## Client checks

Out of combat, /reload and check /buffed status. Mage Arcane 2 / Fire 0 /
Frost 3 should show "Consumables: caster (Frost)". Recheck after applying
points or switching talent groups without reloading. The old talent-tab
probe failed on Forever. If the profile is wrong, share the status line
and these labelled checks out of combat, in order (temporary globals):

    /run local s=C_SpecializationInfo local g=(s.GetActiveSpecGroup or GetActiveSpecGroup)() BuffedProbe=s.GetCombatConfigIDForSpecGroup(g) print("group",g,"combat",BuffedProbe,"active",C_ClassTalents.GetActiveConfigID())
    /run local t=C_Traits print("display",type(t.GetGroupDisplayInfoByTreeID),"currency",type(t.GetGroupCurrencyInfo)) for _,id in ipairs(t.GetConfigInfo(BuffedProbe).treeIDs) do print("tree",id) end

If both show "function", run these two commands:

    /run local t=C_Traits BuffedIDs={} for _,i in ipairs(t.GetConfigInfo(BuffedProbe).treeIDs) do for _,d in ipairs(t.GetGroupDisplayInfoByTreeID(i)) do print("group",d.groupID,d.displayName) tinsert(BuffedIDs,d.groupID) end end
    /run for _,g in ipairs(C_Traits.GetGroupCurrencyInfo(BuffedProbe,BuffedIDs)) do print("group",g.traitNodeGroupID,"spent",g.currencyInfos[1] and g.currencyInfos[1].spent) end BuffedProbe,BuffedIDs=nil,nil

Carry competing foods, scrolls and coatings. Check selection after bag and weapon swaps, scroll self-use, application/expiry, combat entry and exit, and new food aura suppression. Compare profiler metrics under the same conditions as before (parent AGENTS.md). Mock tests cannot validate client restrictions, event timing or stacking.

For Phase 2, carry a scroll, a competing elixir, a hybrid and two flasks.
Check /buffed status, click with another unit targeted, and verify suppression
after drinking the last copy, after expiration, and across combat. Check the
camp feature list against the actual tooltip and verify conflicting self-casts
and drafts hide without affecting party targets. Share status and buff tooltip
text if IDs, label detection or stacking differ.
