# Project files for the workshop

The two assessed documents are `presentation.html` and `report.html` at the repository root. The PowerPoint in `output/powerpoint/` is a practice copy: each slide is an image of the HTML slide, and the twelve speaking slides carry the English notes. The thirteenth slide lists sources. The live talk uses `presentation.html`. An earlier editable PowerPoint is in `archive/earlier-drafts/`.

The slide PDF and English rehearsal script are in `output/reading-pdfs/`. The team's local sharing ZIP also includes a separate Chinese rehearsal guide, the bilingual question bank, their sources and a bilingual change summary. Slide 11 uses one horizontal scale for both cutoffs.

From the complete team project, `python tools/package_delivery.py <output-folder> --include-rehearsal` packages the verified sources, data and exports together. From the public repository, omit the final option to package the English materials. The packager checks each archive entry against its source. Keep the data and analysis plan with the code when sharing the reproducible project.
