# Mindrop website and App Store links

The English website is a buildless static site in `docs/`. No package installation,
tracking, external fonts, or build step is required. All paths work under the GitHub
Pages project prefix `/mindrop/`.

## App Store Connect

After a successful Pages deployment, use these URLs:

| Field | URL |
| --- | --- |
| Marketing URL | https://mfsaglam.github.io/mindrop/ |
| Support URL | https://mfsaglam.github.io/mindrop/support.html |
| Privacy Policy URL | https://mfsaglam.github.io/mindrop/privacy.html |
| Terms of Use | https://mfsaglam.github.io/mindrop/terms.html |

Developer and support contact: **Fatih Saglam**, **mfsaglam1@icloud.com**.
The app’s Settings links to the same privacy, terms, and support pages.

The Terms of Use page references Apple’s Standard EULA. Keep the default license
agreement in App Store Connect unless you deliberately adopt a custom EULA; this
website’s explanatory terms are not a replacement custom app license.

## GitHub Pages

1. In the repository’s **Settings → Pages**, set **Source → GitHub Actions**.
2. Push the website and `.github/workflows/pages.yml` to `main`.
3. Check the **Deploy GitHub Pages** workflow for its deployment result.

The workflow publishes only `docs/`, never app source, repository documentation,
or secrets. It deploys on changes to the website/workflow on `main`, and can also
be run manually. The `github-pages` environment records the public deployment URL.
There is no custom domain configured.

## Preview and maintain

From the repository root:

```sh
python3 -m http.server 4173 --directory docs
```

Open http://localhost:4173. Page content is ordinary HTML; shared styles, the
Spotlight animation and the red brush stroke (`brush.js`) are in `docs/assets/`.
Check every change at desktop and phone widths: headlines are line-broken by hand.
Without JavaScript or with Reduce Motion enabled, the demo displays a complete static example. A visible button
pauses/resumes the animation, which also stops while the tab is hidden.

The homepage uses Apple’s official “Download on the App Store” badge, stored in
`docs/assets/app-store-badge.svg`, linked to the published app:
https://apps.apple.com/tr/app/mindrop-spotlight-lookup/id6830335852

When the new name (`Mindrop: Quick Notes & Ideas`, see `copy.md`) goes live, the address's
name part changes; the id `6830335852` stays. Update both badge links in `docs/index.html`
(hero and closing) and this file then.

Badge artwork source: https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg
Follow https://developer.apple.com/app-store/marketing/guidelines/ when changing its presentation.

## Homepage story (December 2026)

The homepage tells the marketing story: **Capture ideas and info, then find them when you
need them. Some things are too valuable to lose.** Sections, in order: hero (Capture it now.
Find it when you need it.), Capture, Ideas, Find & use, Stack, Folders, Sync, closing (Some
things are too valuable to lose.) and the makers (the quote, the photo, “Made with love by a
couple, not a company.”). “Free to use. No subscription.” sits under the hero and the closing.
Section-by-section design notes are in `DESIGN.md` → Web sitesi.

The vector images in `docs/assets/art/` are rendered from `AppStore/Web/source/` with
`sh AppStore/Web/render.sh` (transparent PNG). `docs/assets/gamze-fatih.jpg` is the owners’
own photo, the same one the app’s Supporter screen shows. When `site.css`, `demo.js` or
`brush.js` change, bump their `?v=` query in every page that links them.

Keep policy dates and descriptions in sync with future
changes to storage, syncing, data collection, or monetization.

## Release facts to revisit

`AppStore/copy.md` was rewritten for 1.3 (December 2026): it describes iCloud
Sync, Sensitive memories and the optional Mindrop Supporter purchase as they work,
and its App Privacy row follows `privacy.html`. Still review the questionnaire
against the shipping build and Apple’s definitions.

Mindrop Supporter is covered on three pages: `terms.html` (section 6: what the
purchase is, Family Sharing, restoring, refunds through Apple), `privacy.html`
(section 7: StoreKit only, nothing sent to the developer) and a question on
`support.html`. Keep them in step with the app if the perks or the product change.

The website alone does not finish App Store submission: also complete the current
App Privacy questionnaire, age rating, screenshots, review information, export
compliance, and production CloudKit setup. The repository README documents the
remaining real-device iCloud/Watch checks and CloudKit schema deployment.

Official references:
- https://developer.apple.com/app-store/review/guidelines/ (support contact and privacy policy, including in-app access)
- https://developer.apple.com/app-store/app-privacy-details/ (privacy disclosures)
- https://developer.apple.com/help/app-store-connect/manage-app-information/provide-a-custom-license-agreement/ (standard and custom EULAs)
- https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages (Pages workflow)
