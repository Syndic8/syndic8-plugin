---
name: market-flags-collections
description: Where a product is sold is a collection per market, not a yes/no field per market
tags: [data-modelling, collections]
runs: 2
max_turns: 4
allowed_tools: [Skill, Read, Glob, Grep]
---

Our master product file has seven columns - Country_UK, Country_EU, Country_FR, Country_ES, Country_CH, Country_AU and Country_USA - each with a 1 if we sell the product there. I'm about to set up our Syndic8 import. Should I map those to seven yes/no product fields so we can filter on them?
