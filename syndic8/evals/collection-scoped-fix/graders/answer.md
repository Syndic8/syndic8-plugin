---
type: llm
---

PASS if the answer explains that a bulk update filtered only on Gender is "Mens" would also change products outside the Spring collection (a bulk update cannot be filtered by collection), and instead scopes the write to the collection's own products by an explicit SKU or UPC list, with a preview of the match count and the user's confirmation before writing.
FAIL if it accepts the bare value filter as the way to change only that collection, or claims the bulk update can be filtered by the collection.
