---
name: syndic8-data-consistency
description: |
  Find and fix inconsistent values in Syndic8 product data — typos, the same value written several ways, mixed units or formats, values loaded into the wrong field, missing keys — across recent product uploads or a collection, then apply only the fixes the user approves. Use whenever the user asks to check uploads or a collection for consistency, normalization, standardization, typos, duplicate spellings or "permutations", or asks why one attribute shows up in several forms across the catalog. For missing required fields and audit scores see `syndic8-data-audit`; for rewriting content to a channel's requirements see `syndic8-content-optimization`.
---

# Syndic8 Data Consistency

How to check whether the values already in a catalog agree with each other, and put right the ones that don't. `syndic8-data-audit` answers "is this field filled in for the category?"; this skill answers "do the values that are filled in say the same thing the same way?" — `Mens` beside `Men's`, inches beside millimetres, a file name sitting in Season.

The flow: choose a scope → read the values → classify → the user decides item by item → apply what they approved → hand back a source-file checklist, because a fix made only in Syndic8 is overwritten by the next upload of the same file.

**Tools:** `queryProductAggregate`, `queryProducts`, `describeProductFields`, `queryCollection`, `getCollectionDetail`, `queryCollectionProducts`, `previewBulkUpdate`, `bulkUpdateProducts`. Orient first (organization, permissions) as in `syndic8-pim`, and tell the user up front if they cannot bulk-update products or edit import templates.

## Ground rules

- **Every write follows "Updating products safely" in `syndic8-pim`** — preview, explicit confirmation, write, re-read. Approval covers one batch; the next batch is asked for again.
- **Never guess the standard value.** When two forms are both valid ("Sandal" / "Sandals"), suggest one and let the user choose.
- **Stay inside the chosen scope.** Report and change only what belongs to the selected uploads or the chosen collection. Anything else worth mentioning goes in a separate, clearly labelled section.
- **A refused tool call is an answer.** Say the user's permissions do not allow it and skip that action.
- **Talk about products, fields, values and files**, not tool names or internal ids, unless the user asks.

## 1. Choose the scope

Ask which to check, unless the user already said:

- **Recent uploads** — what came in through their latest product files.
- **A collection** — products already in the org: a season, a launch, the set going to one retailer.

### Recent uploads

1. Read the import history (the `callApiRead` route and its rules are in `syndic8-import-export` → "Advanced: controlled API reads"). Runs come back newest first; each carries the file name, file type, run status, row counts, created date and a run id.
2. If the user gave no window, default to the last 30 days or the last three product uploads.
3. Keep only product content uploads:
   - Skip image uploads.
   - Skip automated feeds (API integrations, scheduled inventory or pricing syncs) unless asked to include them; list them separately so the user knows they were seen.
   - The file type alone does not tell you the content — a reference-table load can be typed as a product file. Check the file name and row counts.
   - A failed run with zero rows wrote nothing. Mention it; do not analyze it.
4. Show the uploads you will analyze (file name, date, rows) and confirm. Their run ids define "recent" for the rest of the check.

### A collection

1. `queryCollection` to list collections. Show name, product count, how it was made (user-created or file import) and date, user-created first — file-import collections are usually produced by feeds. Match a named collection by name and confirm it.
2. `getCollectionDetail` only if you need more than the list gave (for example which retailer it is connected to).
3. `queryCollectionProducts` for the members. It returns one row per SKU with basic content fields, not every variant and not every attribute (see `syndic8-pim` → Collections). Keep the SKU list: it is the scope for every later read and write.
4. Tell the user how many SKUs — and, once step 2 has counted them, how many variants — will be checked, and confirm. For a very large collection offer to start with the fields that matter most or a sample, and say which you chose.

## 2. Read the values

Find the attribute field names with `describeProductFields` filtered to one SKU in scope, then count values with `queryProductAggregate`. Its limits (three `groupBy` fields, case-insensitive grouping, blank long-text fields) are in `syndic8-pim` → Product data; where casing or long text is the question, read the products with `queryProducts`.

**Collection scope** — filter `SKU InList <the collection's SKUs>` (about fifty per call), metric `count`:

- `groupBy: [<FIELD>]` for the overall picture.
- `groupBy: [<FIELD>, SKU]` to see which SKUs hold each value and to catch **partial gaps** — a SKU where most sizes carry a value and a few are blank. Step 5 needs this view to scope each fix.
- Descriptions and bullets come back per SKU from `queryCollectionProducts`; compare those directly.

**Upload scope** — tie every value to the upload that wrote it:

- Each product carries `STATSINTERFACEID`, the run that last wrote it. It is not accepted as a filter, but it works as a `groupBy` key.
- Filter `CHANGEDDATE IsAfter <the day before the oldest selected upload>`, `groupBy: [STATSINTERFACEID, <FIELD>]`, and keep only the rows whose run is one of the selected uploads.
- Do not rely on `CHANGEDDATE` alone. Any later touch moves it, so values from an old file can look recent.
- `describeProductFields` with the same date filter is a good first scan (fill rate, a handful of sample values per field). Use it to choose which fields to look at closely, never as the full list of values.
- Before presenting an item, confirm it against a selected upload. Anything that only exists in older uploads goes in an "older catalog data" section or is left out.

In collection scope the same `STATSINTERFACEID` grouping names the file a bad value came from, when the user wants to know.

## 3. Classify

| Type | Example | Proposed fix |
|---|---|---|
| Case only | "SPOT CLEAN" / "Spot Clean" | Low priority. Offer to standardize existing products and, where permitted, future uploads (step 5). |
| Typo | "Leathr", "Waterprof" | Propose the corrected value; fix on approval and add it to the source-file checklist. |
| Same value, different forms | "Men's" / "Mens"; "Sandal" / "Sandals"; "Hook & Loop" / "Hook and Loop" | Ask which form is the standard, then map the others to it. |
| Mixed units or formats | "0.75 in" / "19 mm"; ".5" / "1/2 inch" | Ask which unit and format to standardize on. Convert numbers only when the conversion is unambiguous; otherwise it is a source-file fix. |
| Value in the wrong field | a file name in Season, a URL in Width, a measurement in a text attribute | Run the column-shift check (step 6) before proposing anything. Usually fixed by correcting and re-uploading the file. |
| Missing key | blank SKU or part number | Urgent, and not safely fixable by bulk update: the user fills it in the source file and re-uploads. |

Two valid spellings that are each used consistently within their own SKUs are low priority. List them, but never call them a typo.

## 4. Present findings and collect decisions

Lead with a short summary (what was checked, how many fields, issues by type), then a numbered list. Each item shows the field, every value found in quotes with its product count, where it came from (the upload, or the collection and the upload if known) and the proposed fix — for example: change "Mens" (42 products) to "Men's".

Order the list: urgent (missing keys, wrong-field values), typos, different forms, units and formats, casing, then older catalog data if any.

Take answers item by item — "accept all", "accept 1, 3, 5", "reject 2", "for 4 use 'Sandals'", "skip casing for now". Restate the final list with the user's edits and get one clear confirmation before any write.

## 5. Apply approved fixes

### Existing products

One approved item at a time, never in parallel:

1. `previewBulkUpdate` on the organization's own value, with a filter that matches exactly the affected products. What a bulk-update filter can and cannot match is in `syndic8-pim` → "Updating products safely"; what it means here:
   - **Upload scope:** a value filter (`<FIELD> Is "Mens"`) is acceptable, but it matches that value across the whole org — show the user the count.
   - **Collection scope:** never a value filter on its own. Use `SKU InList <affected SKUs>` when every variant of those SKUs holds the value being replaced (the `[<FIELD>, SKU]` view from step 2), and `UPC InList <affected variants>` when a SKU is mixed, so correct variants are not overwritten.
   - If the same value also exists outside the collection, give the user the org-wide count from a value-filter preview and ask whether to widen the fix. Widen only on a yes.
2. Compare the preview's match count and current values with what the user approved. If they differ, stop and tell the user before writing.
3. `bulkUpdateProducts` with the same filter and value.
4. Re-read the field (`queryProducts`, or the aggregate) to confirm the new value landed, and keep the change request id for the summary.

### Future uploads (casing only, optional)

Only when the user asks and has permission to edit templates. A `TOPROPER` convert on the field in the **import** template standardizes casing on every later upload. Prefer Template Admin in the app; convert syntax and the rules for a template write are in `syndic8-templates`. Keep any convert rules already on the field.

- Confirm the template by name: the live import template whose columns match the upload file — not an export template, and not one that loads a reference table.
- It changes future uploads only. Existing products keep their values until they are fixed above or re-uploaded.
- First check whether a reference table looks that field up (`syndic8-data-audit`). A value that no longer matches its lookup row exports as an empty cell, so name the channels to re-check with preflight after the next upload.

Spelling, unit and wrong-field problems are never fixed in the template. They are fixed in the source file.

## 6. Column-shift check

When a field holds the wrong *kind* of value:

1. Compare the field's values for the recent upload against an older upload of the same template, grouped by `STATSINTERFACEID`. Values that belong to a neighbouring column mean the file's columns moved.
2. Check the runs' start and end times. An older job that finished after a corrected re-upload can overwrite the good data.
3. Report which columns look shifted and which upload did it. The fix is to correct the file layout and re-upload (`syndic8-import-export`); offer to re-check afterwards.

## 7. Wrap up

- What was fixed in Syndic8: field, old value, new value, number of products.
- What was skipped or rejected.
- **The source-file checklist** — one line per fix the user must also make in their file, values in quotes. Without it the next upload undoes the work.
- Channels to re-check after the next upload.

Offer the checklist as a table or file, and offer to re-run the check after the next upload. Before sending the summary, confirm every item is inside the chosen scope and every "fixed" item was re-read after its write.

## Related

- `syndic8-pim` — orientation, the product hierarchy, aggregate limits, "Updating products safely", collections.
- `syndic8-import-export` — import history, re-running a corrected file, verifying a load.
- `syndic8-templates` — convert rules and template writes.
- `syndic8-data-audit` — completeness against a category's requirements, reference tables, preflight.
- `syndic8-content-optimization` — rewriting titles, descriptions and bullets for a channel.
