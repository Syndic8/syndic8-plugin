---
name: syndic8-data-modelling
description: |
  Decide where a piece of product information belongs in Syndic8 before loading or mapping it — a product field, a Trading Partner Override, pricing in each currency, a collection, a translation, or a rule in a channel's template. Use when the user is planning their data model or an import, brings a spreadsheet with a column per retailer, currency, country, market, region or language, asks "should this be a field?", "do I need a new attribute?", "how do I handle prices in EUR and GBP?", "how do I flag which products are sold in the UK?", "where do my Amazon and Walmart descriptions go?", "where does the retailer's part number or category go?", or "where do ETIM / UNSPSC / GS1 codes go?", or is moving from a PIM that has fields like description_amazon, price_eur or market_uk.
---

# Modelling your data in Syndic8

Syndic8 holds each fact about a product **once**. What a retailer, a market, a currency or a language sees is that one product through its own lens. Each lens is a separate feature, and using it is what keeps a catalog maintainable as channels are added.

Most product systems solve the same problem with more fields: `description_default`, `description_amazon`, `description_walmart`, `price_usd`, `price_eur`, `sold_in_uk`. Every new retailer, currency or country then adds a column to every product. Do not carry that pattern into Syndic8. When a source file arrives shaped that way, sort its columns into the mechanisms below before anything is loaded, and tell the user which mechanism each one belongs to and why.

## The rule

**A product field holds a fact that is true of the product whoever sells it, wherever, in whatever currency or language.** Test voltage, material, net weight, IP rating and color are fields. Anything that answers *for whom, where, at what price, in which language, or under which classification scheme* is not.

| The value changes with… | Use | Instead of fields like |
|---|---|---|
| the retailer (title, description, bullets, keywords) | a **Trading Partner Override** on the shared field | `description_amazon`, `title_walmart` |
| the currency | **pricing**, one price row per currency | `price_gbp`, `price_eur` |
| the retailer's price | a **trading partner price override** | `amazon_price` |
| the market, country, region or channel it is sold in | **collections** | `market_uk`, `sold_in_eu` |
| the language | **translations** | `title_de`, `description_fr` |
| the retailer's attribute name or allowed values | **field mapping and valid-value pairing** in that retailer's template | a field named after the retailer's column |
| the retailer's category for the product | a **reference table** in that retailer's template | `amazon_category`, `distributor_node` |
| a number the retailer assigned (their item or part number) | that trading partner's **override** of one shared field | `retailer_x_part_number` |
| a classification standard (ETIM, UNSPSC, GS1 GPC, eCl@ss) | that standard's **export template** | `etim_class`, one field per feature code |
| the date (next year's price) | the **future price** slots in pricing | `price_next_year` |

## Deciding, column by column

Ask these in order and stop at the first yes.

1. **Is it already a field?** Check with `listAvailableFields` and `queryMatrix` for the product type before assuming something is missing. Product line, range and family columns almost always fit an existing grouping field; identifiers (SKU, UPC, GTIN, manufacturer part number), brand, country of origin, warranty, material and twelve bullets already exist.
2. **Is it a price or a cost?** It is pricing.
3. **Does it say where or to whom the product is sold?** It is a collection.
4. **Is it the same content reworded for one retailer?** It is a Trading Partner Override.
5. **Is it an identifier or category a retailer assigned?** It belongs to that trading partner: an override, or a lookup in its template.
6. **Is it a code from a classification standard?** It is produced by that standard's template.
7. **Is it the same text in another language?** It is a translation.
8. **Is it a real fact about the product that no existing field carries?** Then it is a candidate for a new field. See "When you do need a new field".

If a column is still unclear, ask what decision the value drives. The answer names the mechanism.

## What each mechanism gives you

### Prices and currencies → pricing

Prices are not product attributes. A product has pricing rows (list price, MSRP, MAP, wholesale cost), each with a currency. A second currency is a second row for the same product, loaded through a Pricing import. Each channel's template asks for the currency it needs (`FUNC:GETPRICING::MSRP;EUR`), so the same product exports in GBP to a UK retailer and EUR to a German one. A retailer-specific price is a price row scoped to that trading partner and wins on that retailer's export. Inspect with `describePricingFields` and `queryPricing`. Loading detail is in `syndic8-import-export`.

Say: *"Prices should be loaded as pricing in each currency rather than as product attributes. One product then has a GBP price and a EUR price, and each export picks the currency its retailer needs."*

### Markets, regions and assortments → collections

A market is a set of products. Build one collection per market (or region, channel, customer range, season) and connect it to the trading partners that serve that market. The connection's template supplies the currency and language; overrides supply any market-specific wording. Adding a product to a market, or withdrawing it, is a change to the collection and leaves the product record alone.

Use a smart collection when membership follows something the product really is (brand, product line, product type). Use a static collection when membership is a commercial decision someone makes: load the list once from the source file's market column, and from then on the collection is where it is maintained. Do not create a yes/no field just to drive a smart collection. Tools: `createCollection`, `addCollectionProducts`, `queryCollectionProducts`; connections are covered in `syndic8-trading-partners`.

Say: *"This should be controlled using collections instead of field attributes. A collection per market holds the products you sell there, and you connect it to that market's retailers."*

### Retailer-specific wording → Trading Partner Overrides

Keep one title, one description and one set of bullets. Where a retailer needs different wording, store it as that retailer's override of the same field. The retailer's export reads the override; every other channel reads the base value; templates need no change; a new retailer needs no new fields. There is no "default" copy of a field: the base value is the default. If the difference is a formula that applies to every product (truncate, prefix the brand), it is a convert rule in the template, not an override. Detail in `syndic8-trading-partners`.

Say: *"Keep one description on the product. Where a retailer needs different wording, that is an override: the same field, with a value only that retailer sees."*

### Retailer identifiers and categories → the trading partner

A part number, item id or supplier code a retailer assigned describes your relationship with that retailer. Store it as that trading partner's override of a single shared field, never as a field per retailer. The retailer's category for a product is worked out in the retailer's template from facts the product already holds (product type, product line) using a reference table, with an override for the occasional hand-picked exception. See `syndic8-templates` for reference tables.

### Retailer names and allowed values → mapping and valid values

A retailer calling the attribute something else is a field mapping. A retailer accepting only certain values (your "Midnight" must be their "Navy") is a valid-value pairing in that retailer's template. Your own value stays on the product. Never hold the retailer's version in a second field, and never rename your data to suit one retailer.

### Classification standards → a template

ETIM, UNSPSC, GS1 GPC and eCl@ss are output formats, like a retailer's item file. Set the standard up as a trading partner with a template. The class code is a constant or a lookup in that template; each feature column maps to the field that holds the fact, with valid-value pairing where the standard wants a coded value. Hold "test voltage" once; the ETIM export turns it into ETIM's feature and value codes. One fact stored once survives the next release of the standard and feeds every retailer too.

If your source data only exists in the standard's codes, translate it into plain product fields once at import and let the template translate it back.

### Languages → translations

Translations are held against the original text. An export asks for the language it needs (`FUNC:GETLANGUAGE`) and falls back to the original where no translation exists. There are no per-language fields.

## When you do need a new field

It happens: a category has a real attribute nothing carries yet. Before asking for one:

- Look again by meaning, not by name. The existing field may be called something different from your column header (`queryMatrix` for the product type lists what the category has).
- Name the fact, not its source. No retailer, distributor, standard, currency, country, language, season or year in the name, and do not copy a source header's spelling mistakes.
- Decide whether trading partners should be able to hold their own value for it. Physical and regulatory facts are the same for everyone; copy and retailer-facing values are overridable. This is chosen when the field is created.
- One field per fact. Two source files describing the same thing under two headers map to one field.

The field model is shared across the platform and is maintained by Syndic8, so a new field is a request to your Syndic8 contact, with the definition, an example value and the product type it applies to. Hold the column out of the first load rather than parking it in an unrelated field.

## How to advise

- Give the advice when you see the pattern, before any load or mapping work, and give the reason and what the user gains.
- Never silently create, repurpose or drop a column. If a column will not be loaded as a field, say where it is going instead.
- If the user still wants a per-retailer, per-currency or per-market field after hearing the alternative, record that it was their decision and note what it costs: every additional retailer, currency or market will need another one, and exports cannot use the built-in lens for it.
