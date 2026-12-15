# docs/store: store listing package (build 1.1.5+126)

| File / folder | Goes where |
|---|---|
| `PUBLISH_GUIDE_AR.md` | Arabic step-by-step guide for the owner: upload, listing, App content, checklist |
| `listing_en.md`, `listing_ar.md`, `listing_tr.md` | Name, short description, full description, "What's new" per language (counts inside) |
| `screens/{ar,en,tr}/01..08_*.png` | Phone screenshots, 1080x1920, upload in file-name order |
| `feature_{ar,en,tr}.png` | Feature graphic 1024x500 (no alpha) |
| `../store-assets/icon-512.png` | App icon 512x512 (same for all languages) |
| `captions.json` | Screenshot captions and feature-graphic text, read by the generator |
| `ads_creatives.md` | Older notes on ad creatives (not part of this release) |
| `_raw/` | Untracked raw captures (generated, not committed) |

Regenerate the images: `flutter test test/tool/store_screens_test.dart --timeout 20m`, then `python tools/store_compose.py`.
Refresh the character counts: `python tools/store_counts.py docs/store/listing_{en,ar,tr}.md`.
The raw captures run with ads switched off in the fake ad service, so no image shows an ad button.
