# Illustrated guide packaging

Keep the existing single-page wiki as the canonical player guide. Publish its Markdown `README.md`, generated `index.html`, `catalog.json` and `assets/` together in one documentation ZIP. The HTML copy provides an offline reading view; Markdown remains easy to read and update on GitHub. A complete adjacent asset folder keeps both formats portable.

The current Tallies guide already explains meetings, the account, all eleven work briefs, broker stories, Goods/orders, all 24 custom profiles, native supply bundles, information, refitting and integrations. Its 28 original PNG assets comprise the 24 item icons, two broker portraits, Tallies and the Sealed Case. Reuse them with relative links and their existing provenance. Item icons illustrate the mod's artwork; they are not proof of a completed native purchase.

The Markdown, HTML and catalog show release 0.12.1. Run `python -B tools/wiki_check.py` to verify the version, all 24 profiles, 28 owned images and local links. Put validation and remaining test limits in the release notes so the guide stays focused on play.

Recommended release contents:

- One normal gameplay ZIP, with a single installation copy.
- One illustrated-guide ZIP containing Markdown, HTML, catalog and assets.
- Short release notes, a scoped validation record and SHA-256 checksums.

Verify internal anchors, image paths and image hashes after extraction. Keep original artwork provenance with the source repository. A PDF is optional and should be separately rendered and checked if a printable edition is needed. The four-mod documentation collection can link these complete individual guides without duplicating their text or mixing their mechanics.

The release notes should lead with the repaired behavior, then list the exact source/browser/package and named native evidence, installation requirements, and remaining limits. Add cold-load and reconstructed paid-use outcomes only when their actual records are complete. Preserve prior tags and their original evidence.
