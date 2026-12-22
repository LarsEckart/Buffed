# Buffed Settings and shopping list — approved scope

Open a native two-tab window with `/buffed` (Settings) or `/buffed status` (copyable Debug). Allow left-dragging the title bar on either tab. Clamp the window to the screen and retain its position only until reload or logout, without new settings. Preserve slash commands, per-character bar lock, secure gameplay and cached combat diagnostics. Settings controls the lock and an opt-in consumables stock list (off by default); persist its profile in BuffedDB (Max by default).

Rank the full profile using level, specialization, equipment, learned spells and internal conflicts, regardless of inventory or active effects. Show bag totals beside each recommendation: red 0, yellow 1–5, green 6+. Keep existing saved preferences and shortcuts. No restock alerts or gameplay changes. Show category headings, item icons and native hover tooltips in a scrollable Settings-only list. Recompute on opening or changing the visible list and relevant events, never poll or inspect protected combat state. Budget uses predefined economical essentials and limited elixirs, Max performance choices, Luxury adds flasks and compatible extras/defenses. No live pricing, purchasing, dependencies, gameplay reminders for unowned items, or changes to owned-item priorities.

Shift+left-click an item row to insert its link into active chat. Otherwise fill one search field with its name, in order: focused visible profession recipe search, visible Blizzard Auction House buy search, then visible profession recipe search. Use the existing CraftingPage recipe list or minimized search box and its native text-change handler. Never change professions or filters beyond the search text. Explain the shortcut in the tooltip. No opening windows, submitting searches or handling clicks on headings.

## Implementation notes

The second ranking pass uses the verified Items.lua and Drinks.lua catalogs independently of owned-item selection. Budget caps food and essential elixirs at required level 25 and scrolls/coatings at 30; armor elixirs are tank-only in Budget. Max omits dedicated defenses except for tanks. Luxury opens the remaining defense and flask slots. These are policy thresholds, not claims about prices. Weapon recommendations ignore temporary enchants and use stat-ranked coatings rather than guessing an imbue school. Account-bound Lesser Wizard Oil is excluded (https://nether.wowhead.com/forever/tooltip/item/287979).

Forever UI reference: https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns — Blizzard_SharedXML/Mainline/SharedUIPanelTemplates (top tabs), Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates (basic frame), Blizzard_Menu/DropdownButton.lua (menu generation).

Test tab navigation, copy, settings persistence, profile selection, filtering, live refresh and combat boundaries with the smoke harness. Check layout, dropdown, scrolling, tooltips and secure clicks in Forever after reload.
