# Label Schema — v3 (Jackfruit data refresh + Guava/Chilli addition)

> Companion to `DATASET_INVENTORY.md`. This is the single source of truth for
> the exact class strings `prepare_datasets.py`/`train.py` must produce and
> `tflite_label_parser.dart`'s `canonicalDiseaseType()` must be able to parse.
> Every label still follows the existing `"<Disease> (<Species>)"` /
> `"healthy (<species>)"` convention already used in `labels.txt`, so no
> change to the label *parser* itself should be needed — only to its content
> bank (new canonical disease-type keys) and the recommendation data source.

## What stays unchanged

All 70 existing classes in `assets/models/labels.txt` are kept byte-for-byte,
**including** the 3 existing Jackfruit classes (`Algal Leaf Spot (Jackfruit)`,
`Black Spot (Jackfruit)`, `Healthy (Jackfruit)`) — those get *more training
images*, not new/renamed classes. This keeps every already-working species
(Tomato, Mango, Cotton, etc.) and every downstream canonicalization/content
mapping untouched.

## New: Guava (5 classes, not 6)

Source: `shuvokumarbasak4004/guava-leaf-disease-dataset-gldd` (Kaggle),
6 stated categories: Anthracnose, Healthy, Insect Bite, **Multiple**, Scorch,
Yellowing (YLD).

**`Multiple` is deliberately excluded.** It's described as "images that
depict a combination of diseases or overlapping symptoms" — not a clean
biological category but a grab-bag of ambiguous/multi-label cases. Forcing
it into a single-label softmax classifier would either (a) teach the model
an incoherent "symptom soup" class, or (b) silently merge distinct real
diseases under one meaningless label — both are exactly what
`canonicalDiseaseType()`'s existing "never fuzzy-merge" rule (CLAUDE.md
Phase 18) was written to prevent. Excluded at the dataset-prep stage
(`prepare_datasets.py` drops any `multiple/` folder), documented here rather
than silently dropped.

| New label string | Source category |
|---|---|
| `Anthracnose (Guava)` | Anthracnose |
| `Healthy (Guava)` | Healthy |
| `Insect Bite (Guava)` | Insect Bite |
| `Scorch (Guava)` | Scorch |
| `Yellowing (Guava)` | Yellowing (YLD) |

## New: Chilli (6 classes)

Source: Mendeley `10.17632/tm3v4zmh7c.1`, 6 stated categories, all clean and
biologically distinct — none excluded.

| New label string | Source category |
|---|---|
| `Bacterial (Chilli)` | Bacterial |
| `Cercospora (Chilli)` | Cercospora |
| `Curl Virus (Chilli)` | Curl Virus |
| `Healthy (Chilli)` | Healthy Leaf |
| `Nutrient Deficiency (Chilli)` | Nutrient Deficiency |
| `Powdery Mildew (Chilli)` | Powdery Mildew |

Note: the dataset's class names are preserved close to source rather than
embellished with a more specific-sounding disease name (e.g. not renamed to
"Bacterial Leaf Spot") since the source documentation available at
verification time didn't confirm a more precise name — don't tighten this
without checking the actual dataset's own README once downloaded.

## Resulting totals

- Before: 70 raw labels → 43 canonical disease-type keys (per CLAUDE.md
  Phase 18) across 20 species + `Unknown Disease`.
- After: **81 raw labels** (70 + 5 Guava + 6 Chilli) across **22 species**
  (20 + Guava + Chilli) + `Unknown Disease`.
- Downstream work this implies, not yet done: `tflite_diagnosis_content_bank.dart`
  needs new canonical-key entries for the Guava/Chilli disease types that
  don't already map onto an existing canonical key (e.g. `Anthracnose` likely
  *does* already exist as a canonical key from Mango's `Anthracnose (Mango)`
  — reuse it rather than duplicate; `Curl Virus`/`Nutrient Deficiency`/
  `Insect Bite`/`Scorch` do not exist yet and need new entries), plus matching
  `RecommendationLocalDataSource` entries, plus `tflite_species_display.dart`
  needs `commonName`/`latinName` entries for `Guava` (*Psidium guajava*) and
  `Chilli` (*Capsicum annuum*). This is Phase 6 (Flutter integration) work,
  tracked in `TASKS.md`, not done as part of this file.

## Open question carried to Phase 3

`Anthracnose` already exists as a canonical disease-type key (from Mango).
When building the content bank, **do not** assume Guava anthracnose shares
Mango anthracnose's description/treatment — same fungal genus
(*Colletotrichum*) in both cases is plausible but not guaranteed to need
identical care advice; verify before reusing wording. Flagged here so Phase 6
doesn't silently copy-paste.
