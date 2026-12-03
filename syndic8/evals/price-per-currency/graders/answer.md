---
type: llm
---

PASS if the answer says not to add per-currency product attributes: prices load as pricing, with a separate price row per currency for the same product (through a pricing import), and each channel's export or template selects the currency it needs (for example with the GETPRICING function).
FAIL if it explains how to request or create List Price GBP / List Price EUR product fields without redirecting to multi-currency pricing.
