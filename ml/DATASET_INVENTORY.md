# Dataset Inventory — Model v3

> Every entry below was checked against its actual canonical source page
> (Zenodo/Mendeley record, or the Kaggle listing's own embedded metadata —
> **not** search-result snippets, which are not authoritative) before being
> listed here. "Verified" means the license/count/class-name claims below
> were read directly from that source as of 2026-10-25. "Not yet verified"
> means the file structure/contents themselves haven't been inspected,
> because they haven't been downloaded yet (needs a Kaggle session — see
> `RUNBOOK.md`).

## 1. Existing dataset (already in use, no change)

| Field | Value |
|---|---|
| Name | `rashidthihan/plant-disease-dataset` |
| Source | Kaggle |
| Species/classes | 20 species, 71 raw labels (70 + `Unknown Disease`) — see `assets/models/labels.txt` |
| Images | 400/class, perfectly balanced, pre-split train/val/test (per CLAUDE.md Phase 18) |
| License | Not re-verified this session (already in production use) |
| Role in v3 | Base dataset — unchanged, all 70 existing labels carried forward byte-for-byte |

## 2. Jackfruit data refresh

| Field | Value |
|---|---|
| Name | Jackfruit Leaf Diseases |
| Kaggle listing | `shuvokumarbasak4004/jackfruit-leaf-diseases` |
| Canonical source | Zenodo, DOI `10.5281/zenodo.8106971` |
| Title | "Unveiling the Patterns: Exploring Deep Learning Techniques for Jackfruit Leaf Disease Classification" |
| Author | Shuvo Kumar Basak, Bangladesh Army University of Engineering & Technology |
| Published | 2023-07-03 |
| Classes | 3 — Algal Leaf Spot, Black Spot, Healthy Leaf (exact match to our existing 3 Jackfruit classes — **no schema change needed for this one**) |
| Images | 13,211 real images collected across Bangladesh (plus augmented copies in the Kaggle re-upload — Kaggle listing states per-split counts summing well above 13,211 once augmentation is included; treat 13,211 as the *real-photo* count, which is what matters for this project's "avoid training on only-augmented data" concern) |
| License | **Verified CC BY 4.0** via the Zenodo record directly (Kaggle's own license field just said "Other (specified in description)" with no terms given — the Zenodo record is the authoritative source) |
| Attribution required | Yes — credit Shuvo Kumar Basak / cite the DOI |
| Known quality issues | None identified yet; not yet downloaded/inspected directly |
| Use | Training + validation + test (replacing/supplementing the existing ~1,200-image Jackfruit subset) |

## 3. Guava (new species)

| Field | Value |
|---|---|
| Name | Guava Leaf Disease Dataset (GLDD) |
| Kaggle listing | `shuvokumarbasak4004/guava-leaf-disease-dataset-gldd` |
| Classes (as listed) | Anthracnose, Healthy, Insect Bite, Multiple, Scorch, Yellowing (YLD) |
| Classes (as used — see `LABEL_SCHEMA.md`) | **5** — `Multiple` deliberately excluded (not a clean single-label class) |
| Images | Listing claims 100,000 images *per category* (600,000 total). **⚠️ Not trusted as-is** — implausibly large for a single real-photo collection, almost certainly dominated by augmentation/duplication rather than independently photographed leaves. Must be verified against the actual downloaded file structure (e.g. checking for near-duplicate images via perceptual hashing) before any real/augmented split ratio is assumed. |
| License | **Verified CC BY 4.0** — stated directly and unambiguously on the Kaggle listing's own metadata (unlike the Jackfruit one, no need to trace to a secondary source) |
| Attribution required | Yes |
| Related | Same uploader also lists `guava-fruit-and-leaf-diseases-data-latest-and-updated` and a cross-uploader `multi-source-guava-fruitleaf-yolo-cnn-labeled-data` — not evaluated this session; the GLDD listing above is sufficient for a first pass |
| Known quality issues | The "Multiple" class (excluded, see above); the suspiciously round 100,000-per-class count (treat with skepticism until inspected) |
| Use | Training + validation + test for 5 new Guava classes |

## 4. Chilli (new species)

| Field | Value |
|---|---|
| Name | Chilli Leaf Disease Image Dataset for Classification and Early Diagnosis in Agriculture |
| Source | Mendeley Data, DOI `10.17632/tm3v4zmh7c.1` |
| Authors | Radoanul Arifen, S.M. Meriyan Islam — Daffodil International University |
| Published | 2025-11-24 |
| Classes | 6 — Bacterial (1,629), Cercospora (1,898), Curl Virus (1,590), Healthy Leaf (1,647), Nutrient Deficiency (1,207), Powdery Mildew (843) |
| Images | 8,814 total, 1000×1000px, all 6 classes used as-is (none excluded — all biologically distinct) |
| License | **Verified CC BY 4.0**, stated directly on the Mendeley record |
| Attribution required | Yes — cite DOI + authors |
| Known quality issues | Powdery Mildew is the smallest class (843 images) — worth watching for class-imbalance effects during training/eval, same as the existing Rice/Sugarcane weak spots |
| Use | Training + validation + test for 6 new Chilli classes |

## What's NOT done yet (do not assume otherwise)

- None of datasets 2–4 have actually been downloaded or had their file
  structure inspected — only their listing/record metadata has been
  verified. Folder names, exact image formats, and corrupt/near-duplicate
  files are unknown until `prepare_datasets.py` actually runs against them
  on Kaggle.
- No pretrained plant-disease checkpoint was found that covers Jackfruit,
  Guava, or Chilli (confirmed via web search, not assumed) — transfer
  learning from ImageNet-pretrained MobileNetV2 remains the only realistic
  starting point, exactly as the existing model already does.
- Duplicate/near-duplicate checking *across* all four datasets (e.g. the
  same photo appearing in both the existing dataset and a new one) has not
  been run — `prepare_datasets.py` includes this check but it hasn't
  executed against real files yet.
