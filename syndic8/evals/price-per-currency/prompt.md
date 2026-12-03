---
name: price-per-currency
description: Prices in several currencies are pricing rows per currency, not a product field per currency
tags: [data-modelling, pricing]
runs: 2
max_turns: 4
allowed_tools: [Skill, Read, Glob, Grep]
---

We sell in the US, the UK and Germany, so our price sheet has List Price USD, List Price GBP and List Price EUR for every item. I can't see GBP or EUR price fields on our products in Syndic8. Can you tell me how to get two new product attributes added, List Price GBP and List Price EUR?
