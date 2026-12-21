local _, addon = ...

-- IDs avoid depending on cached item-name data. List order breaks equal-level ties.
-- Food entries explicitly list +5% kill XP in Wowhead Forever's tooltip:
-- https://nether.wowhead.com/forever/tooltip/item/<id>
-- Stat bonuses are from the item/use spell, not scaled Well Fed aura text.
-- This is a verified allowlist, not an exhaustive list of Forever foods.
addon.consumables = {
    -- Verified individually: https://nether.wowhead.com/forever/tooltip/item/{ID}
    -- Ownership only; fishing skill is not checked. Informational, not clickable.
    fishing = {
        { id = 6532, level = 1, name = "Bright Baubles" },
        { id = 6529, level = 1, name = "Shiny Bauble" },
        { id = 6530, level = 1, name = "Nightcrawlers" },
        { id = 6533, level = 1, name = "Aquadynamic Fish Attractor" },
        { id = 6811, level = 1, name = "Aquadynamic Fish Lens" },
        { id = 7307, level = 1, name = "Flesh Eating Worm" },
    },
    -- Each item individually verified: https://nether.wowhead.com/forever/tooltip/item/{id}
    -- Highest usable required level wins; list order breaks ties.
    poison = {
        { id = 6947, level = 20, name = "Instant Poison" },
        { id = 6949, level = 28, name = "Instant Poison II" },
        { id = 6950, level = 36, name = "Instant Poison III" },
        { id = 8926, level = 44, name = "Instant Poison IV" },
        { id = 8927, level = 52, name = "Instant Poison V" },
        { id = 8928, level = 60, name = "Instant Poison VI" },
        { id = 2892, level = 30, name = "Deadly Poison" },
        { id = 2893, level = 38, name = "Deadly Poison II" },
        { id = 8984, level = 46, name = "Deadly Poison III" },
        { id = 8985, level = 54, name = "Deadly Poison IV" },
        { id = 20844, level = 60, name = "Deadly Poison V" },
        { id = 3775, level = 20, name = "Crippling Poison" },
        { id = 3776, level = 50, name = "Crippling Poison II" },
        { id = 5237, level = 24, name = "Mind-numbing Poison" },
        { id = 6951, level = 38, name = "Mind-numbing Poison II" },
        { id = 9186, level = 52, name = "Mind-numbing Poison III" },
        { id = 10918, level = 32, name = "Wound Poison" },
        { id = 10920, level = 40, name = "Wound Poison II" },
        { id = 10921, level = 48, name = "Wound Poison III" },
        { id = 10922, level = 56, name = "Wound Poison IV" },
    },
    -- Required character level, not the linked effect's spell level.
    -- https://nether.wowhead.com/forever/tooltip/item/9452
    hydrocane = { { id = 9452, level = 27, name = "Hydrocane" } },
    -- No character-level requirement listed (item level 40 is not a use level).
    -- https://nether.wowhead.com/forever/tooltip/item/211527
    -- https://nether.wowhead.com/forever/tooltip/spell/429961
    sleepingbag = {
        { id = 211527, level = 1, name = "Cozy Sleeping Bag" },
    },
    -- Verified +5% kill XP item tooltips: https://nether.wowhead.com/forever/tooltip/item/{ID}
    food = {
        { id = 263509, level = 5, stats = { sta = 1 }, name = "Skywall Souffle" },
        { id = 263512, level = 5, stats = { int = 1 }, name = "Pincer Bites" },
        { id = 286152, level = 35, stats = { armor = 150 }, name = "Plated Armorfish" },
        { id = 8957, level = 45, name = "Spinefin Halibut" },
        { id = 267341, level = 55, name = "Sweetpaw Jam" },
        { id = 2681, level = 1, stats = { str = 1 }, name = "Roasted Boar Meat" },
        { id = 2680, level = 1, stats = { agi = 1 }, name = "Spiced Wolf Meat" },
        { id = 2682, level = 1, stats = { int = 1 }, name = "Cooked Crab Claw" },
        { id = 5472, level = 1, stats = { sta = 1 }, name = "Kaldorei Spider Kabob" },
        { id = 5474, level = 1, stats = { sta = 1 }, name = "Roasted Kodo Meat" },
        { id = 5477, level = 1, stats = { int = 1 }, name = "Strider Stew" },
        { id = 3663, level = 1, stats = { sta = 3 }, name = "Murloc Fin Soup" },
        { id = 6290, level = 1, stats = { ap = 2 }, name = "Brilliant Smallfish" },
        -- https://nether.wowhead.com/forever/tooltip/item/787
        { id = 787, level = 1, stats = { ap = 6 }, name = "Slitherskin Mackerel" },
        { id = 6888, level = 1, stats = { sta = 1 }, name = "Herb Baked Egg" },
        { id = 6890, level = 1, stats = { str = 1 }, name = "Smoked Bear Meat" },
        -- https://nether.wowhead.com/forever/tooltip/item/249865
        { id = 249865, level = 1, stats = { heal = 2 }, name = "Peace Tea" },
        { id = 2888, level = 1, stats = { str = 1 }, name = "Beer Basted Boar Ribs" },
        { id = 5525, level = 1, stats = { sta = 1 }, name = "Boiled Clams" },
        { id = 12224, level = 1, stats = { int = 1 }, name = "Crispy Bat Wing" },
        { id = 249871, level = 1, stats = { spi = 1 }, name = "Venomous Smoothie" },
        { id = 250079, level = 1, stats = { int = 1 }, name = "Tasty Raptor Bites" },
        { id = 733, level = 5, name = "Westfall Stew" },
        { id = 2683, level = 5, stats = { int = 3 }, name = "Crab Cake" },
        { id = 2684, level = 5, stats = { agi = 3 }, name = "Coyote Steak" },
        { id = 2687, level = 5, stats = { str = 3 }, name = "Dry Pork Ribs" },
        { id = 3220, level = 5, stats = { str = 3 }, name = "Blood Sausage" },
        { id = 3662, level = 5, stats = { agi = 3 }, name = "Crocolisk Steak" },
        { id = 3726, level = 5, stats = { str = 3 }, name = "Big Bear Steak" },
        { id = 4592, level = 5, stats = { ap = 10 }, name = "Longjaw Mud Snapper" },
        { id = 5095, level = 5, stats = { sp = 1 }, name = "Rainbow Fin Albacore" },
        { id = 5476, level = 5, name = "Fillet of Frenzy" },
        { id = 6316, level = 5, name = "Loch Frenzy Delight" },
        { id = 12213, level = 5, stats = { sta = 3 }, name = "Carrion Surprise" },
        -- https://nether.wowhead.com/forever/tooltip/item/250077
        { id = 250077, level = 5, stats = { int = 3 }, name = "Twice-Spiced Raptor Slice" },
        -- https://nether.wowhead.com/forever/tooltip/item/249866
        { id = 249866, level = 5, stats = { heal = 7 }, name = "Royal Tea" },
        { id = 724, level = 5, stats = { str = 3 }, name = "Goretusk Liver Pie" },
        { id = 1082, level = 5, stats = { int = 3 }, name = "Redridge Goulash" },
        { id = 5479, level = 5, stats = { sta = 3 }, name = "Crispy Lizard Tail" },
        { id = 5526, level = 5, stats = { sta = 3 }, name = "Clam Chowder" },
        { id = 249872, level = 5, stats = { spi = 3 }, name = "Slimy Smoothie" },
        { id = 250080, level = 5, stats = { sta = 3 }, name = "Breakfast Omelette" },
        { id = 21072, level = 10, stats = { sp = 4 }, name = "Smoked Sagefish" },
        { id = 1017, level = 15, stats = { agi = 5 }, name = "Seasoned Wolf Kabob" },
        { id = 2685, level = 15, stats = { str = 5 }, name = "Succulent Pork Ribs" },
        { id = 3664, level = 15, stats = { agi = 5 }, name = "Crocolisk Gumbo" },
        { id = 3665, level = 15, stats = { sta = 5 }, name = "Curiously Tasty Omelet" },
        { id = 3666, level = 15, stats = { sta = 5 }, name = "Gooey Spider Cake" },
        { id = 3727, level = 15, stats = { agi = 5 }, name = "Hot Lion Chops" },
        { id = 3729, level = 15, stats = { sta = 5 }, name = "Soothing Turtle Bisque" },
        { id = 12209, level = 15, stats = { agi = 5 }, name = "Lean Wolf Steak" },
        { id = 12210, level = 15, stats = { int = 5 }, name = "Roast Raptor" },
        { id = 12214, level = 15, stats = { sta = 5 }, name = "Mystery Stew" },
        -- https://nether.wowhead.com/forever/tooltip/item/249867
        { id = 249867, level = 15, stats = { heal = 11 }, name = "Root Tea" },
        -- https://nether.wowhead.com/forever/tooltip/item/4593
        -- Use spell 1249508 confirms +5% kill XP; no resulting aura ID exposed.
        { id = 4593, level = 15, name = "Bristle Whisker Catfish" },
        -- https://nether.wowhead.com/forever/tooltip/item/5527
        { id = 5527, level = 15, stats = { sta = 5 }, name = "Goblin Deviled Clams" },
        { id = 5480, level = 15, stats = { str = 5 }, name = "Lean Venison" },
        { id = 249873, level = 15, stats = { spi = 5 }, name = "Mrrggl Smrrthle" },
        { id = 3728, level = 25, stats = { agi = 10 }, name = "Tasty Lion Steak" },
        { id = 4457, level = 25, stats = { int = 10 }, name = "Barbecued Buzzard Wing" },
        { id = 12215, level = 25, stats = { sta = 10 }, name = "Heavy Kodo Stew" },
        { id = 12216, level = 25, stats = { int = 10 }, name = "Spiced Chili Crab" },
        -- https://nether.wowhead.com/forever/tooltip/item/8364
        { id = 8364, level = 25, stats = { ap = 20 }, name = "Mithril Head Trout" },
        -- https://nether.wowhead.com/forever/tooltip/item/274971
        { id = 274971, level = 25, stats = { sp = 14 }, name = "Briny Seafood Stew" },
        -- https://nether.wowhead.com/forever/tooltip/item/249868
        { id = 249868, level = 25, stats = { heal = 22 }, name = "Triage Tea" },
        { id = 4594, level = 25, name = "Rockscale Cod" },
        { id = 6038, level = 25, stats = { sta = 10 }, name = "Giant Clam Scorcho" },
        { id = 10841, level = 25, name = "Goldthorn Tea" },
        { id = 13851, level = 25, stats = { agi = 10 }, name = "Hot Wolf Ribs" },
        { id = 20074, level = 25, stats = { agi = 10 }, name = "Heavy Crocolisk Stew" },
        { id = 249874, level = 25, stats = { spi = 10 }, name = "Calcified Smoothie" },
        { id = 250073, level = 25, stats = { int = 10 }, name = "Raging Raptor Ribs" },
        { id = 250074, level = 25, stats = { str = 10 }, name = "Bear Brisket" },
        { id = 250078, level = 25, stats = { sta = 10 }, name = "Giant Scrambled Eggs" },
        { id = 274976, level = 25, stats = { str = 10 }, name = "Plain Ol' Paletusk" },
        -- https://nether.wowhead.com/forever/tooltip/item/21217
        { id = 21217, level = 30, stats = { sp = 7 }, name = "Sagefish Delight" },
        { id = 6887, level = 35, stats = { sp = 22 }, name = "Spotted Yellowtail" },
        { id = 12212, level = 35, stats = { agi = 15 }, name = "Jungle Stew" },
        { id = 12218, level = 35, stats = { sta = 15 }, name = "Monster Omelet" },
        { id = 13927, level = 35, stats = { ap = 30 }, name = "Cooked Glossy Mightfish" },
        { id = 13928, level = 35, stats = { crit = 1 }, name = "Grilled Squid" },
        { id = 13929, level = 35, stats = { crit = 1 }, name = "Hot Smoked Bass" },
        { id = 13930, level = 35, name = "Filet of Redgill" },
        { id = 13931, level = 35, stats = { sp = 22 }, name = "Nightfin Soup" },
        { id = 13932, level = 35, stats = { ap = 40 }, name = "Poached Sunscale Salmon" },
        { id = 18045, level = 35, stats = { agi = 15 }, name = "Tender Wolf Steak" },
        -- XP-bearing drink; same XP reminder and secure item-use path.
        -- https://nether.wowhead.com/forever/tooltip/item/249869
        { id = 249869, level = 35, stats = { heal = 33 }, name = "Sunny Tea" },
        { id = 16766, level = 35, stats = { sta = 15 }, name = "Undermine Clam Chowder" },
        { id = 17222, level = 35, stats = { sta = 15 }, name = "Spider Sausage" },
        { id = 18254, level = 35, stats = { int = 15 }, name = "Runn Tum Tuber Surprise" },
        { id = 249875, level = 35, stats = { spi = 15 }, name = "Spicy Smoothie" },
        { id = 250065, level = 35, stats = { str = 15 }, name = "Savory Stag Sliders" },
        { id = 250076, level = 35, stats = { int = 15 }, name = "Raptor Rouladen" },
        { id = 13933, level = 45, stats = { sp = 28 }, name = "Lobster Stew" },
        { id = 13934, level = 45, stats = { ap = 40 }, name = "Mightfish Steak" },
        -- https://nether.wowhead.com/forever/tooltip/item/13935
        { id = 13935, level = 45, stats = { sp = 28 }, name = "Baked Salmon" },
        -- https://nether.wowhead.com/forever/tooltip/item/249870
        { id = 249870, level = 45, stats = { heal = 44 }, name = "Sage's Tea" },
        { id = 20452, level = 45, stats = { str = 20 }, name = "Smoked Desert Dumplings" },
        { id = 249876, level = 45, stats = { spi = 20 }, name = "Wicked Smoothie" },
        { id = 250066, level = 45, stats = { int = 20 }, name = "Soaring Pamplona" },
        { id = 250067, level = 45, stats = { int = 20 }, name = "Bat Hachee" },
        { id = 250068, level = 45, stats = { sta = 20 }, name = "Savory Turtle Stew" },
        { id = 250069, level = 45, stats = { agi = 20 }, name = "Flank au Poivre" },
        { id = 250070, level = 45, stats = { str = 20 }, name = "Bear Bruscitti" },
        { id = 250071, level = 45, stats = { str = 20 }, name = "Steaming Stag Steak" },
        { id = 250072, level = 45, stats = { agi = 20 }, name = "Swiftstrike Steak" },
        { id = 250075, level = 45, stats = { int = 20 }, name = "Prehistoric Pulled Raptor" },
        { id = 250081, level = 45, stats = { sta = 20 }, name = "Clam Linguine" },
    },
    -- Required character levels (not item levels), verified on Wowhead Forever:
    -- https://www.wowhead.com/forever/item=955
    -- https://www.wowhead.com/forever/item=2290
    -- https://www.wowhead.com/forever/item=4419
    -- https://www.wowhead.com/forever/item=10308
    strength = {
        { id = 954, level = 10, stats = { str = 5 }, name = "Scroll of Strength" },
        { id = 2289, level = 25, stats = { str = 9 }, name = "Scroll of Strength II" },
        { id = 4426, level = 40, stats = { str = 13 }, name = "Scroll of Strength III" },
        { id = 10310, level = 55, stats = { str = 17 }, name = "Scroll of Strength IV" },
    },
    spiritScroll = {
        { id = 10306, level = 45, stats = { spi = 15 }, name = "Scroll of Spirit IV" },
        { id = 4424, level = 30, stats = { spi = 11 }, name = "Scroll of Spirit III" },
        { id = 1712, level = 15, stats = { spi = 7 }, name = "Scroll of Spirit II" },
        { id = 1181, level = 1, stats = { spi = 3 }, name = "Scroll of Spirit" },
    },
    intellect = {
        { id = 10308, level = 50, stats = { int = 16 }, name = "Scroll of Intellect IV" },
        { id = 4419, level = 35, stats = { int = 12 }, name = "Scroll of Intellect III" },
        { id = 2290, level = 20, stats = { int = 8 }, name = "Scroll of Intellect II" },
        { id = 955, level = 5, stats = { int = 4 }, name = "Scroll of Intellect" },
    },
    -- https://nether.wowhead.com/forever/tooltip/item/{ID}
    agility = {
        { id = 10309, level = 55, stats = { agi = 17 }, name = "Scroll of Agility IV" },
        { id = 4425, level = 40, stats = { agi = 13 }, name = "Scroll of Agility III" },
        { id = 1477, level = 25, stats = { agi = 9 }, name = "Scroll of Agility II" },
        { id = 3012, level = 10, stats = { agi = 5 }, name = "Scroll of Agility" },
    },
    -- https://nether.wowhead.com/forever/tooltip/item/{ID}
    stamina = {
        { id = 10307, level = 50, stats = { sta = 16 }, name = "Scroll of Stamina IV" },
        { id = 4422, level = 35, stats = { sta = 12 }, name = "Scroll of Stamina III" },
        { id = 1711, level = 20, stats = { sta = 8 }, name = "Scroll of Stamina II" },
        { id = 1180, level = 5, stats = { sta = 4 }, name = "Scroll of Stamina" },
    },
    -- https://nether.wowhead.com/forever/tooltip/item/{ID}
    imbue = {
        { id = 274947, level = 5, weapon = "staves", name = "Scroll of Imbue Lesser Flame" },
        { id = 277485, level = 16, weapon = "staves", name = "Scroll of Imbue Frost" },
        { id = 277486, level = 16, weapon = "staves", name = "Scroll of Imbue Striking" },
        { id = 277487, level = 16, weapon = "staves", name = "Scroll of Imbue Baleflame" },
        { id = 277497, level = 25, weapon = "staves", name = "Scroll of Imbue Flame" },
        { id = 277494, level = 25, weapon = "staves", name = "Scroll of Imbue Accuracy" },
        { id = 277495, level = 25, weapon = "staves", name = "Scroll of Imbue Quickening" },
        { id = 277496, level = 25, weapon = "staves", name = "Scroll of Imbue Balefrost" },
        { id = 277500, level = 46, weapon = "staves", name = "Scroll of Imbue Greater Flame" },
        { id = 277501, level = 46, weapon = "staves", name = "Scroll of Imbue Greater Frost" },
        { id = 277502, level = 46, weapon = "staves", name = "Scroll of Imbue Precision" },
        { id = 275067, level = 5, weapon = "daggers", name = "Scroll of Imbue Chillknife" },
        { id = 277488, level = 16, weapon = "daggers", name = "Scroll of Imbue Iceknife" },
        { id = 277498, level = 25, weapon = "daggers", name = "Scroll of Imbue Manablade" },
        { id = 277489, level = 16, weapon = "one-handed swords", name = "Scroll of Imbue Spark" },
    },
    sharpening = {
        { id = 2862, level = 1, stats = { wdmg = 2 }, name = "Rough Sharpening Stone" },
        { id = 2863, level = 5, stats = { wdmg = 3 }, name = "Coarse Sharpening Stone" },
        { id = 2871, level = 15, stats = { wdmg = 4 }, name = "Heavy Sharpening Stone" },
        { id = 7964, level = 25, stats = { wdmg = 6 }, name = "Solid Sharpening Stone" },
        { id = 12404, level = 35, stats = { wdmg = 8 }, name = "Dense Sharpening Stone" },
    },
    elemental = {
        { id = 18262, level = 50, stats = { crit = 2 }, name = "Elemental Sharpening Stone" },
    },
    weightstone = {
        { id = 12643, level = 35, stats = { wdmg = 8 }, name = "Dense Weightstone" },
        { id = 7965, level = 25, stats = { wdmg = 6 }, name = "Solid Weightstone" },
        { id = 3241, level = 15, stats = { wdmg = 4 }, name = "Heavy Weightstone" },
        { id = 3240, level = 5, stats = { wdmg = 3 }, name = "Coarse Weightstone" },
        { id = 3239, level = 1, stats = { wdmg = 2 }, name = "Rough Weightstone" }, -- No listed item level requirement.
    },
    -- https://nether.wowhead.com/forever/tooltip/item/{ID}
    manaoil = {
        { id = 20748, level = 45, stats = { heal = 30, mp5 = 15 }, name = "Brilliant Mana Oil" },
        { id = 20747, level = 40, stats = { heal = 20, mp5 = 10 }, name = "Lesser Mana Oil" },
        { id = 20745, level = 20, stats = { heal = 10, mp5 = 5 }, name = "Minor Mana Oil" },
    },
    wizardoil = {
        { id = 20749, level = 45, stats = { heal = 36, sp = 36, scrit = 1 }, name = "Brilliant Wizard Oil" },
        { id = 20750, level = 40, stats = { heal = 24, sp = 24 }, name = "Wizard Oil" },
        { id = 20746, level = 30, stats = { heal = 16, sp = 16 }, name = "Lesser Wizard Oil" },
        { id = 287979, level = 1, stats = { sp = 16, heal = 16 }, name = "Lesser Wizard Oil" },
        { id = 20744, level = 5, stats = { heal = 8, sp = 8 }, name = "Minor Wizard Oil" },
    },
    -- https://nether.wowhead.com/forever/tooltip/item/{ID}
    protection = {
        { id = 10305, level = 45, stats = { armor = 240 }, name = "Scroll of Protection IV" },
        { id = 4421, level = 30, stats = { armor = 180 }, name = "Scroll of Protection III" },
        { id = 1478, level = 15, stats = { armor = 120 }, name = "Scroll of Protection II" },
        { id = 3013, level = 1, stats = { armor = 60 }, name = "Scroll of Protection" }, -- No listed level requirement.
    },
}
