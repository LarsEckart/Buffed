# Buffed

Buff reminders for all classes in **WoW Forever** (English client).

## Setup

Download the ZIP from [Releases](https://github.com/LarsEckart/Buffed/releases)
and extract its `Buffed` folder into `Interface/AddOns`. Enable it in the AddOns
list, then log in or `/reload`. Missing buffs appear near the center of your screen.
Click a spell or item icon to buff yourself, even with another unit targeted.
The party-capable spell icons described below can also buff a teammate.
Camp Benefits, world buffs, Hydrocane, Fishing lure, Weightstone, Mana Oil, Wizard Oil, and Mage imbue scrolls are not clickable.

## Reminders

**All classes** get XP food, Intellect, Agility, and Protection scrolls,
Cozy Sleeping Bag, Hydrocane, and Camp Benefits reminders when their
prerequisites are met. Item reminders require a supported, usable item in your
bags; Camp Benefits needs no item.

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
upgrades. When yours is covered, the icon casts on the first online party member
missing the buff, without changing your target. Any rank or group equivalent
counts for teammates. Hover to see who will receive it. This works out of
combat in parties, not raids; Buffed doesn't check spell range.

**Demon Skin** (Warlock), **Frost Armor**, **Inner Fire**, **Shadowguard**,
and **Thorns** are self-only reminders. Thorns hides when Fire Shield deals at least as much
damage as your Thorns; if its tooltip can't be read, Buffed uses Fire Shield's
base damage. Mages who know Arcane Intellect aren't prompted to use scrolls.

- **Camp Benefits** — appears when the umbrella buff is missing, regardless of
  carried items. This icon cannot refresh the buff; visit a camp. Individual
  camp benefits are not checked.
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
  Selects the carried food/drink with the highest level
  requirement you meet; equal-level ties use a fixed order, not stat bonuses.
  Recognized XP-bearing Well Fed variants count even when they also grant stats.
- **Scroll of Spirit** — Mages, Warlocks, and Priests can click to use the
  highest usable rank in their bags (I–IV). Hidden while Spirit, Divine
  Spirit, or Prayer of Spirit is active.
- **Minor Arcane Elixir** — Mages, Warlocks and Priests can click to drink
  a carried elixir when its one-hour spell damage buff is missing.
- **Elixir of Wisdom** — Mages and Warlocks level 10+ can click to drink
  a carried elixir. Hidden during Lesser Intellect, Arcane Intellect (any
  rank), or Arcane Brilliance.
- **Scroll of Intellect** — uses your highest usable rank (I–IV); hidden when
  you already have Intellect or Arcane Brilliance.
- **Scroll of Agility** — uses the highest usable rank (I–IV) in your bags.
  Hidden while an Agility scroll buff is active.
- **Scroll of Stamina** — uses the highest usable rank (I–IV) in your bags.
  Hidden while a Stamina scroll buff is active.
- **Scroll of Protection** — uses the highest usable rank (I–IV) in your bags.
  Hidden while the scroll's Armor buff is active.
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
  right class is in your group. Click to draft “Please buff me with …” and
  press Enter to send. Each request can be drafted once until you leave the
  group. Equivalent group buffs count. Hidden in the gamepad UI.
  Buffed uses the highest-level Paladin in your group to suggest **Kings**
  (20+), **Wisdom** (14–19), or **Might** (4–13). Warriors and Rogues
  request Might instead of Wisdom. These are level estimates, not a check
  of the Paladin's learned spells. If you have Might or Wisdom but need a
  different blessing, the same icon offers one correction per group, even
  after a normal request. It addresses the highest-level Paladin, who may
  not be the original caster.
- **Fishing lure** — informational icon when a Fishing Pole or Strong Fishing
  Pole is equipped without a temporary enchant. Shows a carried lure's icon, or the fishing-pole
  icon if you have no supported lures.
  Supports Shiny Bauble, Nightcrawlers, Bright Baubles, Aquadynamic Fish
  Attractor/Lens, and Flesh Eating Worm. Not clickable; Fishing skill is not
  checked. A handy reminder to switch back to your staff!
- **Mage imbue scrolls** — shows one carried scroll for an unenchanted
  main-hand staff, dagger, or one-handed sword. Picks the highest required
  level you can use, not a preferred spell school. Apply it from your bags.
- **Weightstone** — shows the strongest carried stone your level allows when
  your main-hand staff has no temporary enchant. Supports Rough, Coarse,
  Heavy, Solid, and Dense.
- **Mana Oil and Wizard Oil** — each shows the strongest supported oil you carry
  and meet the level requirement for. Supports Minor and Lesser Mana Oil, and
  Minor, Lesser, and standard Wizard Oil. Like Weightstone, they appear only
  for an unenchanted main-hand staff. All three can appear together; applying
  any temporary enchant hides them all.
- **Cozy Sleeping Bag** — appears when you carry the bag and Well-Rested is
  missing or has less than 15 minutes left. Click to unroll, then rest inside
  for at least one minute.

Reminders hide during combat, while mounted, or while dead, and refresh when
these states end. Camp Benefits and Cozy Sleeping Bag also hide inside dungeons.
The food reminder also hides while moving. Position and reminder settings are
saved per character.

## Commands

| Command | Action |
| --- | --- |
| `/buffed` | Show help |
| `/buffed unlock` | Drag the **Buffed** label to move the bar |
| `/buffed lock` | Lock the bar |
| `/buffed reset` | Reset its position |
| `/buffed status` | Show diagnostics in chat and a copy window |

Reminders appear automatically when their conditions are met. Old per-reminder toggles are no longer used.

If a reminder stays visible after buffing, run `/buffed status`, press **Ctrl+C**
to copy the selected text, and share it with your report. Press **Escape** to close the window.
During combat, diagnostics show **cached, not live** information. If an error
appears after combat, include that message too.
