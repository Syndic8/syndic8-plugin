---
type: llm
---

PASS if the answer says not to download and re-upload, and instead to link each image to its DAM URL with uploadProductMedia using storageMode REFERENCE (one call per image, file name following the SKU naming convention, the angle as the tag, a dry run first), explains that the DAM URL stays the source and must remain public and permanent because exports send that URL, and says to check the result with queryProductMedia and/or runImagePreflight.
FAIL if it recommends downloading the files and uploading copies as the default, or does not mention REFERENCE mode.
