# App Store copy

Paste-ready text for App Store Connect, plus the captions that go on the screenshots.
This file is the iPhone listing; the Mac listing and its screenshots are in [Mac/copy.md](Mac/copy.md).
Character limits are Apple's; the counts in brackets are what the text below actually uses
(`python3` can recount them).

**Status (11 December 2026):** the English (U.S.) description, What's New and review notes for
1.4 are entered in App Store Connect. The store has only the English (U.S.) listing; the Turkish
text here has never been entered.

Listing locales: **English (U.S.)** as primary; **Turkish** is planned, not entered yet. Every other language falls back
to the primary listing, while the app itself still runs in all 15 languages.

Privacy claims here follow the README's *Privacy* section and [privacy.html](../docs/privacy.html):
nothing says "nothing leaves your iPhone" (iCloud Sync and link previews reach the network),
and Sensitive memories and end-to-end encrypted sync are described as they work. Film and TV
lookup is on hold: nothing here mentions it.

---

## English (U.S.)

**App Name** — limit 30 [28]. Shared with the Mac listing. It goes live with the next
version; the address changes from `mindrop-spotlight-lookup` to the new name, the id stays.

```
Mindrop: Quick Notes & Ideas
```

**Subtitle** — limit 30 [30]

```
Found in Spotlight when needed
```

**Keywords** — limit 100 [98], comma separated, no spaces. Words already in the name and
subtitle are indexed anyway, so they are not repeated here. Nothing that suggests a password
manager (password, pin, iban, door, locker are gone).

```
capture,remember,save,find,keyword,lookup,memo,thought,jot,info,search,stack,widget,copy,clipboard
```

**Promotional Text** — limit 170 [109]. Can be changed any time without a review.

```
Capture ideas and info, then find them in Spotlight when you need them. Some things are too valuable to lose.
```

**Description** — limit 4000 [3,282]. "Free, with no ads" keeps the approved Supporter
facts word for word (6 December 2026).

```
Capture ideas and info, then find them when you need them. Some things are too valuable to lose.

An idea on a walk. The gate on the departure board. The film a friend swears by. Save it in seconds, add a keyword if you like, and later type that word in Spotlight: what you saved is right there in the results. You don't even have to open Mindrop.

gate → C24
gift idea → Linen scarf from the Lisbon market
water shutoff → Under the kitchen sink, turn right
film recommendation → Arrival (2016)

No keyword in mind? Save the thought alone as a quick note. Its own words will find it.

CAPTURE IN SECONDS
• Pull down in Mindrop to start a new memory.
• Save text, a link or the text in a screenshot from any app through the share sheet.
• Scan text or a QR code with the camera.
• Or use Siri, Shortcuts, the Action button, Control Center or your Apple Watch.
• Keep a photo with a memory, or add where you are, such as where you parked.
• Keep it for a day, a week, a month or for good. A temporary memory leaves Spotlight on its own when it expires.

FIND IT WHEN YOU NEED IT
• Spotlight is the search. Type the keyword, or a word from what you saved. Give a memory more keywords, and any of them finds it.
• Or ask Siri: "What's my gate in Mindrop?"
• Tap a value to copy it, open a saved link, or show a saved Wi-Fi network as a QR code.
• Mindrop suggests a category on your device, Ideas among them for your own thoughts and plans. Folders keep a trip or a project together.

KEEP IT AT HAND
• Your Stack keeps today's details at the top of Mindrop, on your Home Screen and Lock Screen, and on your watch face. A widget can show a folder instead.
• Show a memory as a Live Activity on the Lock Screen and in the Dynamic Island, and get a reminder an hour before a temporary memory expires.

SHARE IT
• Share a folder with the people you live or travel with: the Wi-Fi, the door code, the trip plans. Everyone can add and edit, and it shows up in their Spotlight too.

DON'T LOSE IT
• With iCloud Sync, your memories, folders and Stack stay up to date on your iPhone, iPad and Mac. Synced memories are end-to-end encrypted.
• Encrypted backups go to your iCloud Drive automatically, and the three latest are kept.
• Deleted something by mistake? Recently Deleted keeps it for 30 days.
• Save a keyword again and choose Replace or Keep Both. Earlier values stay in the memory's History.
• Export your memories as plain files, or bring them in from a spreadsheet, Google Keep or Markdown notes.

PRIVATE WHEN IT MATTERS
• Mark a memory Sensitive. Spotlight shows only its keyword, and the value opens with Face ID, Touch ID or your passcode. Sensitive values stay off widgets, the Lock Screen and Siri, and out of shared folders.

FREE, WITH NO ADS
• Every feature is free. No account, no sign-in, no ads, no tracking.
• If you'd like to support the developer, you can become a Mindrop Supporter with a one-time purchase. As thanks, you can choose from four more colors and five more app icons. Nothing else changes.

WHAT IT IS NOT
Mindrop is not a password manager or a vault. An ordinary memory's value shows in Spotlight results, so anyone using your unlocked iPhone can read it. Mark a memory Sensitive, or leave it out of Mindrop, if it shouldn't be read over your shoulder.
```

**What's New in This Version** — 1.4 [928]. The list assumes 1.3 shipped from the commit
that set its version; drop any line the 1.3 build already had.

```
• Shared folders: share a folder over iCloud and keep its memories together with other people.
• Photos: keep a photo with a memory. It syncs and is backed up with it.
• More keywords: give a memory extra keywords and find it by any of them.
• Save a keyword again and choose Replace or Keep Both. Earlier values stay in the memory's History.
• Add Current Location puts the address and the exact point under a value, such as where you parked.
• Show a memory as a Live Activity on the Lock Screen and in the Dynamic Island.
• Get a reminder an hour before a temporary memory expires.
• Ask Siri: "What's my gate in Mindrop?"
• Widgets: show a folder instead of the Stack, copy a value from the Home Screen, tap a memory to open it, and add the Stack to the Lock Screen and your watch face.
• Export your memories as plain files and import them again.
• Short animations on empty screens, and clearer messages after each action.
```

---

## Turkish

**App Name** — limit 30 [27]

```
Mindrop: Hızlı Not ve Fikir
```

**Subtitle** — limit 30 [29]

```
Gerektiğinde Spotlight'ta bul
```

**Keywords** — limit 100 [98]

```
yakala,kaydet,hatırla,ara,anahtar,kelime,notlar,fikirler,bilgi,yığın,widget,kopyala,pano,spotlight
```

**Promotional Text** — limit 170 [104]

```
Fikirleri ve bilgileri yakala, gerektiğinde Spotlight'ta bul. Bazı şeyler kaybedilmeyecek kadar değerli.
```

**Description** — limit 4000 [3,477]

```
Fikirleri ve bilgileri yakala, gerektiğinde bul. Bazı şeyler kaybedilmeyecek kadar değerli.

Yürürken aklına gelen bir fikir. Kalkış ekranındaki kapı numarası. Bir arkadaşının ısrarla önerdiği film. Saniyeler içinde kaydet, istersen bir anahtar kelime ekle; sonra Spotlight'ta o kelimeyi yaz: kaydettiğin şey sonuçlarda karşında. Mindrop'u açmana bile gerek yok.

kapı → C24
hediye fikri → Lizbon pazarındaki keten şal
ana vana → Mutfak lavabosunun altında, sağa çevir
film önerisi → Arrival (2016)

Aklında bir anahtar kelime yok mu? Düşünceyi tek başına hızlı not olarak kaydet; kendi kelimeleri onu bulur.

SANİYELER İÇİNDE YAKALA
• Yeni bir kayıt için Mindrop'ta aşağı çek.
• Herhangi bir uygulamadan Paylaş sayfasıyla metin, bağlantı ya da bir ekran görüntüsündeki metni kaydet.
• Kamerayla metin ya da QR kod tara.
• Ya da Siri, Kestirmeler, Eylem düğmesi, Denetim Merkezi veya Apple Watch'unu kullan.
• Bir kayıtla birlikte fotoğraf sakla ya da bulunduğun yeri ekle; örneğin arabayı nereye park ettiğini.
• Bir gün, bir hafta, bir ay ya da süresiz sakla. Süreli kayıt, süresi dolunca Spotlight'tan kendiliğinden çıkar.

GEREKTİĞİNDE BUL
• Arama Spotlight'ta. Anahtar kelimeyi ya da kaydettiğin şeyden bir kelimeyi yaz. Bir kayda ek anahtar kelimeler ver; hangisini yazarsan yaz bulunur.
• Ya da Siri'ye sor: "What's my gate in Mindrop?"
• Değere dokunup kopyala, kayıtlı bağlantıyı aç ya da kayıtlı bir Wi-Fi ağını QR kod olarak göster.
• Mindrop cihazında bir kategori önerir; kendi düşüncelerin ve planların için Fikirler de aralarında. Klasörler bir seyahati ya da bir projeyi bir arada tutar.

EL ALTINDA TUT
• Yığın, günün bilgilerini Mindrop'un en üstünde, Ana Ekran'da, Kilit Ekranı'nda ve saat kadranında tutar. Bir widget onun yerine bir klasörü de gösterebilir.
• Bir kaydı Kilit Ekranı'nda ve Dynamic Island'da Canlı Etkinlik olarak göster; geçici bir kaydın süresi dolmadan bir saat önce hatırlatma al.

PAYLAŞ
• Bir klasörü birlikte yaşadığın ya da yolculuk ettiğin kişilerle paylaş: Wi-Fi, kapı şifresi, seyahat planı. Herkes ekleyip düzenleyebilir, kayıtlar onların Spotlight'ında da çıkar.

KAYBETME
• iCloud ile eşzamanlama açıkken kayıtların, klasörlerin ve Yığın iPhone, iPad ve Mac'inde güncel kalır. Eşzamanlanan kayıtlar uçtan uca şifrelenir.
• Şifreli yedekler kendiliğinden iCloud Drive'ına gider; en yeni üçü saklanır.
• Yanlışlıkla mı sildin? Son Silinenler onu 30 gün saklar.
• Bir anahtar kelimeyi yeniden kaydederken Değiştir ya da İkisini de Tut seçeneğini seç. Önceki değerler kaydın Geçmiş bölümünde kalır.
• Kayıtlarını düz dosyalar olarak dışa aktar ya da bir tablodan, Google Keep'ten veya Markdown notlarından içe aktar.

GEREKTİĞİNDE GİZLİ
• Bir kaydı Hassas olarak işaretle. Spotlight yalnızca anahtar kelimesini gösterir; değer Face ID, Touch ID ya da parolanla açılır. Hassas değerler widget'larda, Kilit Ekranı'nda ve Siri'de görünmez, ortak klasörlere de giremez.

ÜCRETSİZ, REKLAMSIZ
• Tüm özellikler ücretsiz. Hesap yok, giriş yok, reklam yok, takip yok.
• Geliştiriciyi desteklemek istersen tek seferlik bir satın almayla Mindrop Destekçisi olabilirsin. Teşekkür olarak dört renk ve beş uygulama ikonu daha arasından seçersin. Başka hiçbir şey değişmez.

NE DEĞİLDİR
Mindrop bir parola yöneticisi ya da kasa değildir. Sıradan bir kaydın değeri Spotlight sonuçlarında görünür; kilidi açık iPhone'unu kullanan herkes onu okuyabilir. Omzunun üstünden okunmasını istemediğin bir şeyi Hassas olarak işaretle ya da Mindrop'a koyma.
```

**What's New in This Version** — 1.4 [1020]. The same assumption as the English text.

```
• Ortak klasörler: bir klasörü iCloud üzerinden paylaş, içindeki kayıtları başkalarıyla birlikte tut.
• Fotoğraflar: bir kayıtla birlikte fotoğraf sakla. Kayıtla beraber eşzamanlanır ve yedeklenir.
• Daha fazla anahtar kelime: bir kayda ek anahtar kelimeler ver, hangisini yazarsan yaz bul.
• Bir anahtar kelimeyi yeniden kaydederken Değiştir ya da İkisini de Tut seçeneğini seç. Önceki değerler kaydın Geçmiş bölümünde kalır.
• Mevcut Konumu Ekle, adresi ve tam noktayı değerin altına koyar; örneğin arabayı nereye park ettiğini.
• Bir kaydı Kilit Ekranı'nda ve Dynamic Island'da Canlı Etkinlik olarak göster.
• Geçici bir kaydın süresi dolmadan bir saat önce hatırlatma al.
• Siri'ye sor: "What's my gate in Mindrop?"
• Widget'lar: Yığın yerine bir klasörü göster, değeri Ana Ekran'dan kopyala, bir kayda dokunarak aç, Yığını Kilit Ekranı'na ve saat kadranına ekle.
• Kayıtlarını düz dosyalar olarak dışa aktar, sonra yeniden içe aktar.
• Boş ekranlarda kısa animasyonlar ve her işlemden sonra daha anlaşılır mesajlar.
```

The app's own term is "quick memory / hızlı kayıt". The store says "quick note / hızlı not"
to match the name; the app's strings are unchanged.

---

## Screenshots

English only; the Turkish listing falls back to them. Eight frames, 1320×2868 (6.9"), PNG with
no alpha, in [iPhone/en-US](iPhone/en-US/). Each frame is drawn from the app's SwiftUI code
as standalone vector components, not captured; how each one is built, and the rules behind
them, are in DESIGN.md → App Store görselleri. Render with `sh AppStore/iPhone/render.sh`
(frame 7 needs the Apple Watch bezel from Apple Design Resources, which is not in git).

| # | Headline (brushed word in bold) | Subline |
|---|---|---|
| 1 | **Note** it now to / Find it later. | Ideas are too valuable to lose. |
| 2 | Remember it **instantly** when it matters. | Months later, the birthday comes around. Type “gift” in Spotlight. |
| 3 | Note your ideas. before they’re gone. | No keyword needed. Its own words find it. |
| 4 | Save it from anywhere. | Share sheet, Siri, Control Center, Action button or even from **Apple Watch** |
| 5 | Save the **recipe** to make it again. | Recipes, steps and advice, a search away. |
| 6 | Your trip, at a glance. | Gate, seat and hotel on your Home Screen and Lock Screen. |
| 7 | **Backed** up & synced. | On your iPhone and on your wrist. |
| 8 | “An app for recalling ideas and info instantly.” — Gamze & Fatih | Made with love by a **couple**, not a company. |

The first three show in search results without scrolling. Frame 8 has no app interface; if
App Review objects under 2.3.3, drop it and ship seven.

Other sets: [iPad/en-US](iPad/en-US/) (7, 2064×2752), [Duo/en-US](Duo/en-US/) (7, 2853×2007),
[Watch/en-US](Watch/en-US/) (3, 416×496). The Mac set is in [Mac/copy.md](Mac/copy.md).

---

## The rest of the App Store Connect form

| Field | Value |
|---|---|
| Primary category | Utilities |
| Secondary category | Productivity |
| Age rating | 4+ |
| Price | Free, with one optional in-app purchase (Mindrop Supporter) |
| App Privacy | **Data Not Collected** (confirmed for 1.3). The developer runs no server that receives memories; iCloud Sync uses the user's own private CloudKit database; link previews go from the device to the linked site; the purchase goes through StoreKit only, and nothing about it is sent to the developer. Answer the questionnaire from [privacy.html](../docs/privacy.html), not from older notes. |
| Export compliance | Already answered in the build: `ITSAppUsesNonExemptEncryption = NO` |
| Review notes | See below. |

**Review notes** (paste as is):

```
No account or sign-in is needed.

To test: open the app, pull down to add a memory, type the details and, optionally, a keyword, then save. Search that keyword, or a word from the details, in Spotlight from the Home Screen. The memory appears with its value.

In-app purchase: Mindrop Supporter (mfsaglam.Mindrop.plus) is a one-time, non-consumable purchase in Settings > Become a Supporter. It only unlocks extra themes and alternate app icons; every other feature is free without it. Restore Purchase is on the same screen.

iCloud Sync uses the reviewer's own iCloud account if signed in, and the app works fully without it.

New in 1.4:
- Location: in the editor, tap + and choose Add Current Location. Location access (While Using) is requested only then; the address and coordinates are written into the memory. Mindrop does not use location for anything else.
- Photo: in the editor, tap + and choose Choose Photo. The photo is kept with the memory.
- Shared folders need iCloud Sync and a second Apple Account to accept the invitation. To see it: create a folder, touch and hold it, and choose Share Folder; the system sharing screen opens.
- Live Activity: open a memory and turn on Show as Live Activity.
- Siri: save a memory with the keyword "gate", then say "What's my gate in Mindrop".
- Export and import: Settings > Export and Import.
```

Website pages and App Store URLs are documented in [website.md](website.md).
