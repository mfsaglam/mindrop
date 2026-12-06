# Mindrop Supporter in App Store Connect

Everything App Store Connect needs for the one in-app purchase, in the order the forms ask
for it. Nothing here has been entered in App Store Connect yet: the owner does it, and
decides every line marked **Decision**. The product is described in
[monetization-release-prompt.md](monetization-release-prompt.md) and in the README's
*Mindrop Supporter purchase*.

---

## 1. Before the product: the account

- **Paid Applications Agreement.** Business › Agreements: the Paid Apps agreement must be
  active, with tax and banking filled in. Without it the product cannot be sold, and
  sandbox purchases fail too.
- **Small Business Program.** **Decision:** is the account enrolled? It sets Apple's
  commission at 15% instead of 30%. It can't be checked from the code.

## 2. Create the product

Apps › Mindrop › Monetization › In-App Purchases › **+**

| Field | Value |
|---|---|
| Type | **Non-Consumable** |
| Reference Name | `Mindrop Supporter` (only you see it; up to 64 characters) |
| Product ID | `mfsaglam.Mindrop.plus`. The app asks for exactly this (`StoreKitSupportPurchasing.productID`). It can never be changed or reused, even after the product is deleted. |

## 3. Availability

All countries and regions where Mindrop is sold. Leave **Remove from sale** off.

## 4. Price

**Approved (6 December 2026): $4.99** in the United States, with the manual prices below.

- **Base country:** United States, $4.99. Apple fills every other storefront with its own
  equivalent, and keeps it in step with exchange rates and taxes.
- **Manual prices** where Apple's equivalent is far above a coffee (the brief asks not to
  leave these automatic). Set them with **Edit › Adjust prices manually** for each country.
  A manual price no longer follows Apple's updates, so review them once a year. In
  Türkiye in particular, the lira moves fast.

| Storefront | Apple's equivalent for $4.99 | Manual price (approved) |
|---|---|---|
| Türkiye | ₺299.99 since 3 Dec 2026 (was ₺249.99) | **₺149.99** |
| India | ₹499 | **₹249** |
| Brazil | R$29.90 | **R$14.90** |
| Mexico | MX$99 | **MX$59** |
| Indonesia | Rp 99,000 | **Rp 49,000** |
| Vietnam | ₫149,000 | **₫59,000** |
| Egypt | EGP 249.99 before 3 Dec 2026, raised since | **EGP 99.99** |
| Pakistan | PKR 1,300 | **PKR 600** |
| Nigeria | NGN 7,900 | **NGN 2,900** |

The equivalents come from public price-tier tables (October 2026) and press reports of
Apple's 3 December 2026 update, not from App Store Connect: check the live value there
before choosing. If a suggested amount isn't a price point Apple offers, take the
nearest one. The suggestions are about half of Apple's equivalent, close to the price of
a coffee in each country.

## 5. Family Sharing

**Turn On.** The app says "A one-time purchase, shared with your family.", and the terms
promise it. Once on, it can't be turned off for this product.

## 6. Localizations

Display name: 30 characters at most. Description: 45 at most. Every line below fits. The names are
the app's own (`Localizable.xcstrings`, key "Mindrop Supporter"). English and Turkish match
`AppStore/Mindrop.storekit`.

| Language | Display Name | Description |
|---|---|---|
| English (U.S.) | Mindrop Supporter | Themes and icons as thanks for your support. |
| Turkish | Mindrop Destekçisi | Desteğin için teşekkür: tema ve ikonlar. |
| Arabic | داعم Mindrop | سمات وأيقونات شكرًا لدعمك. |
| German | Mindrop-Unterstützer | Designs und Symbole als Dank für deine Hilfe. |
| Spanish (Spain) and Spanish (Mexico) | Apoyo a Mindrop | Temas e iconos para agradecer tu apoyo. |
| French | Soutien de Mindrop | Thèmes et icônes pour vous remercier. |
| Hindi | Mindrop समर्थक | आपके समर्थन के लिए धन्यवाद: थीम और आइकन। |
| Italian | Sostenitore di Mindrop | Temi e icone per ringraziarti del supporto. |
| Japanese | Mindropサポーター | ご支援へのお礼に、テーマとアイコンを。 |
| Korean | Mindrop 서포터 | 응원에 감사하는 마음으로 드리는 테마와 아이콘. |
| Dutch | Mindrop-supporter | Thema's en symbolen als dank voor je steun. |
| Portuguese (Brazil) | Apoiador do Mindrop | Temas e ícones como agradecimento pelo apoio. |
| Russian | Поддержка Mindrop | Темы и значки в благодарность за поддержку. |
| Chinese (Simplified) | Mindrop 支持者 | 主题和图标，感谢你的支持。 |
| Chinese (Traditional) | Mindrop 支持者 | 主題和圖像，感謝你的支持。 |

Add all fifteen, the same languages the app runs in.

## 7. Review information

- **Screenshot:** [InAppPurchase/review-screenshot.jpg](InAppPurchase/review-screenshot.jpg)
  (1320 × 2868). It shows the support screen before buying, with the price button. To
  retake it: run a Debug build with `--supporter-offer`, open Settings › Become a Supporter
  and scroll to the button.
- **Review notes:**

```
Mindrop Supporter is an optional, one-time purchase. Every feature of Mindrop is free without it. As thanks, it unlocks extra color themes for the app and its Home Screen widget, and five alternate app icons.

To find it: Settings (gear icon, top left) > Become a Supporter. Before buying, the themes and icons are shown as an inactive preview. After buying, they can be chosen on the same screen. Restore Purchase is below the purchase button.
```

- **Promotional image:** leave it empty. It is only needed to promote the purchase on the
  App Store, and the brief says nobody should be pushed toward it.
- **Tax category:** keep "Match to parent app".

## 8. Submit with version 1.3

A first in-app purchase is reviewed together with an app version. On the iOS 1.3 version
page, in **In-App Purchases and Subscriptions**, select Mindrop Supporter, then submit the
version. App Review notes for the app itself are in [copy.md](copy.md).

App Privacy doesn't change: **Data Not Collected** (confirmed for 1.3). StoreKit handles the
purchase, and nothing about it is sent to the developer.

## 9. Test on a device before submitting

The `.storekit` file covers local testing in Xcode only. Before submitting, also test on a
device with a Sandbox account (Settings › Developer › Sandbox Apple Account) or through
TestFlight. Sandbox and TestFlight purchases cost nothing.

- [ ] The price appears in the button, in the device's currency.
- [ ] Buying unlocks the themes and icons, and the thank-you card appears.
- [ ] Cancelling and a failed purchase leave the screen as it was.
- [ ] Restore Purchase works after deleting and reinstalling the app.
- [ ] A family member (Family Sharing) gets the perks.
- [ ] A refund (Xcode › Debug › StoreKit › Manage Transactions, or a Sandbox refund) returns the theme to Cobalt and keeps the icon.
