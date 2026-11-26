<!-- GENERATED FILE - do not edit here.
     Source: docs/og-lessons/OGC.md
     Regenerate: python scripts/sync_shared.py -->

# OG-Core (OGC): lessons behind the OG skills

What happened behind lessons in og-multi-industry-calibration that come from OG-Core itself:
placebo runs on OG-Core's own defaults, OG-Core issues, and reading its code. They record what was
true of the ogcore named in each entry; check the ogcore you run.

Contents (by the skill file each entry backs; search a file for its `###` headings)
- og-multi-industry-calibration/references/inputs.md
- og-multi-industry-calibration/references/alignment.md

## og-multi-industry-calibration/references/inputs.md

### Public capital: gamma, gamma_g and epsilon are not broadcast across industries

- **Lesson:** (inputs.md, Public capital, Fragile step) with M > 1, `gamma`, `gamma_g` and
  `epsilon` need one value per industry in the overlay, even when equal to the base;
  `delta_tau_annual`, `inv_tax_credit`, `cit_rate` and `Z` take a value per industry and broadcast.
- **What happened:** `Specifications` extrapolates `Z`, `delta_tau_annual`, `cit_rate` and
  `inv_tax_credit` to (T+S) × M, and `tau_c` to (T+S) × I, but leaves `gamma`, `gamma_g` and
  `epsilon` as given; the firm functions read `p.gamma[m]`, `p.gamma_g[m]` and `p.epsilon[m]` for
  each industry m, so a one-element list raises an IndexError at m = 1 (the OG-ZAF audit hit
  this with `gamma`). OG-PHL's and OG-ZAF's overlays carry `gamma_g` and `epsilon` as M equal
  values.
- **Evidence:** `ogcore/parameters.py` (`tp_param_list2`, `tp_param_list3`) and `ogcore/firm.py`
  in the OG-Core master checkout `~/Projects/og-runs/ogcore-master-aa6c/OG-Core`, read on
  2026-11-26; overlays in the PHL and ZAF entries ("Packaging").
- **When:** 2026-11.

## og-multi-industry-calibration/references/alignment.md

### The preference conversion: the identical-industry placebo

- **Lesson:** (alignment.md, The preference conversion, Check) two identical industries with one
  good, then with the good split into equal shares, separate the units effect of the composite
  price from everything else; converting `chi` by `k^(σ−1)` or normalising the index restores the
  one-good result.
- **What happened:** on OG-Core's defaults (ogcore 0.19.1, J = 7, σ = 1.5): one good gives `r`
  0.06285 and labour 0.3330; two identical goods with `chi` as calibrated give `r` 0.07560 (up
  127bp) and labour 0.3647 (up 9.5%), with `p_tilde` 2; the normalised index gives back the
  one-good values to about 1e-13. The follow-up note shows `chi` × 2^(σ−1) and the normalised
  index give identical results to every printed digit, including the solved `factor` and the
  industry prices.
- **Evidence:** [OG-Core#1218](https://github.com/PSLmodels/OG-Core/issues/1218) ("Splitting one
  consumption good into two identical goods changes the steady state", opened 2026-09-08);
  `~/Projects/og-price-discussion/placebo/` (`placebo_identical_industries.py`,
  `placebo_identical_industries_results.json`, `run_log_2026-09-08.txt`) and
  `OG_price_functions/composite_price_followup.tex` (local).
- **When:** 2026-09 (ogcore 0.19.1).
