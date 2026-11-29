# Malawi Standard Treatment Guidelines (MSTG) — Guidelines Book Feature

## Source
- Title: Malawi Standard Treatment Guidelines (MSTG), 6th Edition, incorporating the Malawi Essential Medicines List (MEML).
- Publisher / author: Ministry of Health, Malawi, 2023.
- Citation: "MoH, 2023, Malawi Standard Treatment Guidelines, sixth Edition."
- Full citation: Ministry of Health, Malawi. (2023). Malawi Standard Treatment Guidelines (6th ed.), incorporating the Malawi Essential Medicines List (MEML). Lilongwe: Ministry of Health.

## Content pipeline
- Script: `tools/extract_mstg.py` (`--pdf <path> --out assets/book`).
- Outputs: `assets/book/index.json`, `assets/book/chapter_<NN>.json`, `assets/book/needs_review.md`.
- Extraction metadata: chapter, section, printed page(s), source id `MSTG-6th-2023`.
- No paraphrasing; wording preserved; artefact fixes logged; unparseable items flagged in `needs_review.md`.

## UI / UX
- Entry: "Guidelines Book" (nav tab / links from Knowledge and Sources).
- Cover, TOC (printed page numbers), reader (PageView pagination, next/prev, go-to-chapter, page indicator, font size, light/dark/sepia, bookmarks, continue-where-left-off, in-book search + highlight).
- Read aloud via existing TTS (English only, respects Settings TTS toggle).

## Attribution / safety / governance
- Cover, Sources screen, reader footer, copy/export: full citation / "Source: MoH, 2023, Malawi Standard Treatment Guidelines, 6th ed., p.[printed page]".
- Disclaimer: informational only, not a diagnosis; emergency → nearest facility.
- Book is English only; no MT.

## Tests / acceptance
- Unit: JSON parse, pagination, search, bookmark/progress.
- Widget: TOC→chapter→page; footer on every page; citation on cover/Sources.
- Script check: chapter/section/page metadata; pages 1..559; Ch.1 §1.1/§1.2 spot-check incl. AVPU/GCS tables.

## Current status
- Extraction script delivered; extraction run pending on the source PDF.
- Implementation in progress.
