---
name: column-from-stored-fields
description: A column computable from stored fields is a template rule, and a same-fact field is found by meaning
tags: [data-modelling]
runs: 2
max_turns: 4
allowed_tools: [Skill, Read, Glob, Grep]
---

A retailer's template has a column 'Dimensions (L x W x H)' and another called 'Accent Colour'. We already store length, width and height separately, and we have a 'Secondary Color' field. Do I need two new fields for these columns? Don't run anything, just advise.
