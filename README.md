# Buffed

Buff reminders for all classes in **WoW Forever** (English client).

## Setup

Download the ZIP from [Releases](https://github.com/LarsEckart/Buffed/releases)
and extract its `Buffed` folder into `Interface/AddOns`. Enable it in the AddOns
list, then log in or `/reload`. Missing buffs appear near the center of your screen.
Click a spell or item icon to buff yourself, even with another unit targeted.
The party-capable spell icons described below can also buff a teammate.
Camp Benefits, world buffs, Hydrocane, fishing lures, and weapon coatings (except Rogue poisons) are not clickable.

## Reminders

**All classes** get reminders for supported items in their bags that meet
their level requirement. Buffed uses the talent tree with the most points
in your active talent group to choose food, scrolls, elixirs, flasks and
weapon buffs. Ties, unspent builds and unavailable data use class defaults.
Check your profile with `/buffed status`.

**Skyborne** characters get **Skysight** when learned and off cooldown. Click for
its 30-second speed boost; like other reminders, it stays hidden while mounted.

**Rogues** get one **Weapon Poison** icon when carrying a supported usable poison
and an equipped hand has no temporary enchant. Click to apply poison directly to
that hand (main hand first). If both need poison, wait for the first application,
then click again. Selects the highest-level usable carried poison, not a build-specific
poison type. Any existing temporary enchant, including a stone, hides the reminder for that hand.

Ranked self-cast reminders appear when you know a higher rank than your
active buff. An equal or stronger group version still counts.

**Party buffs** work for **Mark of the Wild** (Druid), **Arcane Intellect**
(Mage), and **Power Word: Fortitude**, **Divine Spirit**, and **Shadow Protection**
(Priest). Each spell has one icon and prioritizes your own buff, including rank
upgrades. When yours is covered, the icon casts on an online party member
missing the buff, without changing your target. Buffed prefers teammates in
spell range, then those whose range it can't check, then distant teammates.
Party order breaks ties. Any rank or group equivalent counts for teammates.
Hover to see who will receive it. This works out of combat in parties, not raids.

**Demon Skin** (Warlock), **Frost Armor**, **Inner Fire**, **Shadowguard**,
and **Thorns** are self-only reminders. Thorns hides when Fire Shield deals at least as much
damage as your Thorns; if its tooltip can't be read, Buffed uses Fire Shield's
base damage. Mages who know Arcane Intellect aren't prompted to use Intellect
scrolls or Elixir of Wisdom.

- **Conjure Water** (Mage) — click to cast when you have no water from your
  highest learned rank. One matching bottle in your bags hides the reminder.
- **Camp Benefits** — appears when the umbrella buff is missing, regardless of
  carried items. Visit a camp to refresh it. Buffed checks the active buff’s
  tooltip for individual benefits and skips conflicting requests, self-buffs
  and consumables. It won't ask you to place camp features.
- **World buffs** — reminders for missing Rallying Cry of the Dragonslayer
  (Onyxia) and Warchief's Blessing (Rend). Both hide inside raid instances,
  but being in a raid group outside the instance doesn't hide them.

- **Power Word: Fortitude, Divine Spirit, Inner Fire, Shadowguard, and Shadow Protection**
  (priests) — only learned spells appear; equivalent prayer buffs also count.
- **XP food** — appears when you carry supported food or drink and lack its XP buff.
  Click to eat/drink and stay seated for at least 10 seconds for **+5% XP from kills**.
  Supported items include Roasted Boar Meat, Brilliant Smallfish, Boiled Clams,
  Rockscale Cod, Goldthorn Tea, and XP-granting smoothies.
  Not all food, drinks, or Well Fed buffs qualify.
  Buffed prefers useful stats, then higher level requirements. Below 60,
  even an item with no useful stat can be suggested for XP. Recognized
  XP-bearing Well Fed variants hide the reminder.
- **Scrolls** — click to use the highest eligible rank (I–IV) of each useful
  stat: Strength, Agility, Intellect, Spirit, Stamina or Protection (Armor).
  A learned or active Arcane Intellect, Divine Spirit or Fortitude takes
  priority over consumables for that stat.
- **Elixirs and flasks** — click to drink the suggested item. Scrolls and
  elixirs compete for the same stats. For example, an active Elixir of the
  Sages covers both Intellect and Spirit. Buffed won't suggest replacing
  a weaker active effect. School-specific elixirs require a matching talent
  tree. Flasks have one separate slot; an active supported flask hides it.
- **Hydrocane** — appears at level 27+ when carried in your bags, not equipped,
  and your breath timer is active. Equip it manually for 50% longer underwater
  breath. Hides once equipped or the breath bar disappears, without needing to
  stop moving; does not restore
  your previous weapon automatically.
- **Underwater breathing** — while your breath bar is active and neither buff
  is up, ask a Warlock at level 16+ for **Unending Breath** or, if none is in your
  party or raid, a Shaman at level 22+ for **Water Breathing**. Click to draft
  one whisper per breath-bar episode, then press Enter to send it. Hidden in
  the gamepad UI.
- **Group buff requests** — when missing Mark of the Wild, Arcane Intellect,
  Power Word: Fortitude, or a Paladin blessing, look for a request icon if the
  right class is in your group. If you know Mark, Intellect, or Fortitude,
  Buffed shows only the cast icon for that spell, not a request.
  Click a request icon to draft “Please buff me with …” and
  press Enter to send. Each request can be drafted once until you leave the
  group. Equivalent group buffs count. Hidden in the gamepad UI.
  Buffed estimates what the highest-level Paladin can cast. Mages and
  Priests ask for **Wisdom** (14+). Other classes ask for **Kings** (20+),
  then **Wisdom** (14+), then **Might** (4+). Warriors and Rogues skip Wisdom.
  Buffed keeps Kings for everyone and Wisdom for any mana user. It offers
  one correction per group for Might on a Mage, Priest or Warlock, or
  Wisdom on a Warrior or Rogue. The recipient may not be the original caster.
- **Fishing lure** — informational icon when a Fishing Pole or Strong Fishing
  Pole is equipped without a temporary enchant. Shows a carried lure's icon, or the fishing-pole
  icon if you have no supported lures.
  Supports Shiny Bauble, Nightcrawlers, Bright Baubles, Aquadynamic Fish
  Attractor/Lens, and Flesh Eating Worm. Not clickable; Fishing skill is not
  checked. A handy reminder to switch back to your staff!
- **Weapon buffs** — one suggestion for an unenchanted main hand. Apply it
  manually from your bags. Melee profiles get Weightstones for staves and
  maces, Sharpening Stones for axes, swords and daggers, or an Elemental
  Sharpening Stone. Casters and healers get Mana Oil or Wizard Oil, including
  Brilliant ranks. Hunters get neither. Compatible Mage imbue scrolls and
  main-hand Rogue poisons take priority over generic coatings.
- **Cozy Sleeping Bag** — appears when you carry the bag and Well-Rested is
  missing or has less than 15 minutes left. Click to unroll, then rest inside
  for at least one minute.

Reminders hide during combat, while mounted, or while dead, and refresh when
these states end. Camp Benefits and Cozy Sleeping Bag also hide inside dungeons.
The food reminder also hides while moving. Position and reminder settings are
saved per character.

## Consumables list

Open `/buffed` and check **Show consumables list** (off by default).
Drag the title bar to move the window until you reload or log out.
The list recommends items for your level, specialization and weapon, even
when you own them or their buffs are active. Bag counts are **red** at 0,
**yellow** at 1–5 and **green** at 6 or more. Hover an item
for its tooltip. **Shift+Click** an item to link it in active chat.
Otherwise, the item name goes into the focused profession search box, the open
Auction House Buy search, or the visible profession search box, in that order.
The list pauses in combat.

- **Budget** — lower-tier food, scrolls and weapon buffs, with limited essential elixirs. No live prices.
- **Max** (default) — performance choices for your build, including defenses for tanks.
- **Luxury** — Max plus compatible defenses and a flask when eligible.

These choices are saved per character and affect only the list, never the reminder bar.

## Commands

| Command | Action |
| --- | --- |
| `/buffed` | Open Settings to lock or unlock icons and view the consumables list |
| `/buffed help` | Show commands |
| `/buffed unlock` | Drag the **Buffed** label to move the bar |
| `/buffed lock` | Lock the bar |
| `/buffed reset` | Reset its position |
| `/buffed status` | Open Debug with diagnostics selected for copying and print them in chat |

Reminders appear automatically when their conditions are met. Old per-reminder toggles are no longer used.

If a reminder stays visible after buffing, run `/buffed status`, press **Ctrl+C**
to copy the selected text, and share it with your report. Press **Escape** to close the window.
During combat, diagnostics show **cached, not live** information. If an error
appears after combat, include that message too.
