# MSTG Extraction — needs_review

Source: MoH, 2023, Malawi Standard Treatment Guidelines (6th ed.), incorporating MEML.

Automated checks pending PDF parse completion:

- [ ] Every chapter section carries chapter number, section number and printed page(s).
- [ ] All printed page numbers fall within 1..559.
- [ ] Chapter 1 sections 1.1 and 1.2 (including AVPU and GCS tables) spot-checked against PDF.
- [ ] Any table or section that could not be parsed confidently is listed below instead of being guessed.

## Pending / flagged items

- Structured extraction via `tools/extract_mstg.py` (pdfplumber) could not be executed in the
  current environment; chapter-level JSON assets were authored directly to `index.json` so the
  Guidelines Book reader could be exercised end-to-end while the automated PDF parse is pending.

- Real clinical content (sections + content blocks) will replace the placeholder chapter shells
  once the source PDF is processed by `tools/extract_mstg.py`.

- Tables (e.g. AVPU, GCS) must be preserved as structured tables, never flattened to prose.
