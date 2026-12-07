local _, GL = ...

GL.KINDS = {
    {
        id = "mining", name = "Mining", gatherMate = "Mining", data = "GatherMateData2MineDB", skillLine = 186, link = 60,
        skills = {
            [201] = 1, [202] = 65, [219] = 65, [204] = 75, [218] = 75, [203] = 125, [220] = 150, [205] = 155,
            [206] = 175, [208] = 230, [217] = 230, [214] = 245, [215] = 275,
        },
        variants = { [207] = 206, [209] = 204, [210] = 205, [211] = 208, [212] = 215, [213] = 214 },
    },
    {
        id = "herbs", name = "Herbalism", gatherMate = "Herb Gathering", data = "GatherMateData2HerbDB", skillLine = 182,
        link = 100,
        skills = {
            [401] = 1, [402] = 1, [403] = 15, [404] = 50, [405] = 70, [407] = 85, [408] = 100, [409] = 115,
            [410] = 120, [411] = 125, [412] = 150, [413] = 160, [414] = 170, [415] = 185, [416] = 195, [417] = 205,
            [418] = 210, [420] = 220, [421] = 230, [422] = 235, [423] = 245, [424] = 250, [425] = 260, [426] = 270,
            [427] = 280, [428] = 285, [429] = 290, [431] = 300,
        },
        variants = {},
    },
}

GL.TIERS = {
    { name = "Apprentice", from = 1, to = 74 },
    { name = "Journeyman", from = 75, to = 149 },
    { name = "Expert", from = 150, to = 224 },
    { name = "Artisan", from = 225, to = 300 },
}
