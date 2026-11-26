# OG lessons: the history behind the OG skills

The OG skills (og-country-calibration, og-multi-industry-calibration, og-solver-diagnosis, og-run)
state methods that apply to any country. This folder holds what happened: one
file per country, one entry per lesson, with the case's numbers and the evidence (PRs, issues,
commits, logs). A skill's country tag (`[KOR]`) or `(history: KOR)` marker points to the matching
file; entries name the skill file and section they back.

Entries record what was true when written. Check the country repo before relying on one, and do not
copy a country's values into another country's calibration. How to add a lesson:
[`../og-skills-maintenance.md`](../og-skills-maintenance.md).

Start from [INDEX.md](INDEX.md), the lessons by situation. These files are copied into the
og-country-calibration and og-multi-industry-calibration skills (`references/lessons/`) by
`scripts/sync_shared.py`.

- [BRA](BRA.md): Brazil
- [ETH](ETH.md): Ethiopia
- [GBR](GBR.md): United Kingdom (OG-UK)
- [IDN](IDN.md): Indonesia
- [JPN](JPN.md): Japan
- [KOR](KOR.md): Republic of Korea
- [MSL](MSL.md): the mini-SAM library (not a country)
- [OGC](OGC.md): OG-Core itself: placebo runs, issues, code (not a country)
- [PHL](PHL.md): Philippines
- [THA](THA.md): Thailand
- [ZAF](ZAF.md): South Africa

Entries are grouped by the skill file a lesson sat in when written (og-run-preflight has since been
folded into og-run, and calibration-provenance into og-country-calibration). Since 2026-10-19 the
og-country-calibration sections "Step zero" (now "Write the equations down before touching a
parameter") and "Finding every lever on a moment" are in `references/method.md`, "Dashboard
completeness" is "Every tuned dial has its own scored moment" in
`references/validation-dashboard.md`, and "De-siblinging a bootstrap copy" is in
`references/bootstrap.md`; their entries are still filed under `SKILL.md`.
