# Mac App Store copy

Paste-ready text for the **macOS** version of Mindrop in App Store Connect. The story is one
line: **capture ideas and info, then find them when you need them. Some things are too
valuable to lose.** Every field below, and every screenshot, says a part of it.

**Status (7 December 2026):** the text for **macOS 1.1**, the Mac's first update. 1.0 is live
as the menu bar app with a required keyword; its listing still says "type a keyword and a value".
Everything below follows the iPhone listing ([../copy.md](../copy.md)) sentence for sentence,
changed only where the Mac works differently (the shortcut, Services, the panel, Touch ID; no
widgets, camera or Supporter). The owner asked for the Mac listing and screenshots to match
iOS on 7 December 2026; nothing has been entered in App Store Connect yet.

Mindrop's Mac app shares the iPhone app's bundle ID, so it is a second platform of the same
App Store record (universal purchase), not a separate app. Some fields belong to the record
and are shared with iOS; the rest are per platform. Character counts in brackets are what
the text uses; `python3` can recount them.

Film and TV lookup (TMDB) is on hold on every platform: nothing here mentions it.

---

## Shared with iOS — check, don't retype

These live under **App Information** and **App Privacy**, once for the whole record.
Changing them here changes the iPhone listing too.

| Field | Value |
|---|---|
| Name | `Mindrop: Quick Notes & Ideas` (TR `Mindrop: Hızlı Not ve Fikir`), from [copy.md](../copy.md). It goes live with the next version. |
| Subtitle | `Found in Spotlight when needed` (TR `Gerektiğinde Spotlight'ta bul`) |
| Primary / secondary category | Utilities / Productivity |
| Age rating | 4+ |
| App Privacy | Unchanged by the Mac app: it collects nothing the iPhone app doesn't. Review it against [privacy.html](../../docs/privacy.html) and the App Privacy row in [../copy.md](../copy.md). |
| Price | Free, with one optional in-app purchase, Mindrop Supporter. Its perks are iPhone and iPad only for now, so the Mac description doesn't mention it. |

---

## macOS version 1.1 — English (U.S.)

**Promotional Text** — limit 170 [109]. The same as iPhone.

```
Capture ideas and info, then find them in Spotlight when you need them. Some things are too valuable to lose.
```

**Description** — limit 4000 [2,490]. The iPhone description, with the Mac's ways in.

```
Capture ideas and info, then find them when you need them. Some things are too valuable to lose.

An idea on a walk. The gate on the departure board. The film a friend swears by. Press Control-Command-M in any app, save it in seconds, add a keyword if you like, and later type that word in Spotlight: what you saved is right there in the results. You don't even have to open Mindrop.

gate → C24
gift idea → Linen scarf from the Lisbon market
water shutoff → Under the kitchen sink, turn right
film recommendation → Arrival (2016)

No keyword in mind? Save the thought alone as a quick note. Its own words will find it.

CAPTURE IN SECONDS
• One shortcut from any app. Mindrop opens in the menu bar with the cursor in place, ready for typing. Change the shortcut in Settings.
• Text on the clipboard? Shift-Command-V puts it in the details.
• Save selected text from any app with Services › Save to Mindrop, or from the Share menu.
• Keep it for a day, a week, a month or for good. A temporary memory leaves Spotlight on its own when it expires.

FIND IT WHEN YOU NEED IT
• Spotlight is the search. Type the keyword, or a word from what you saved.
• Click a result to open it in Mindrop, ready to copy.
• Mindrop suggests a category on your Mac, Ideas among them for your own thoughts and plans. On iPhone and iPad, folders keep a trip or a project together.

KEEP IT AT HAND
• Your Stack keeps today's details right under the capture card. Copy one with a click, with the arrow keys and Return, or with Command-1 to 9.

DON'T LOSE IT
• With iCloud Sync, your memories, folders and Stack stay up to date on your Mac, iPhone and iPad. Synced memories are end-to-end encrypted.
• Encrypted backups go to your iCloud Drive automatically, and the three latest are kept.
• Deleted something by mistake? Recently Deleted on iPhone and iPad keeps it for 30 days.

PRIVATE WHEN IT MATTERS
• Mark a memory Sensitive. Spotlight shows only its keyword, and the value opens with Touch ID or your password. A sensitive value you copy leaves the clipboard after 90 seconds.

FREE, WITH NO ADS
• Every feature is free. No account, no sign-in, no ads, no tracking.
• No Dock icon, no windows: Mindrop lives in the menu bar and opens at login if you like.

WHAT IT IS NOT
Mindrop is not a password manager or a vault. An ordinary memory's value shows in Spotlight results, so anyone using your Mac can read it. Mark a memory Sensitive, or leave it out of Mindrop, if it shouldn't be read over your shoulder.
```

**Keywords** — limit 100 [97], comma separated, no space after a comma. Words in the name
and subtitle (quick, notes, ideas, found, spotlight, needed) are indexed already, so they are
left out.

```
menu bar,capture,remember,save,keyword,lookup,clipboard,snippets,shortcut,memo,thought,info,stack
```

**What's New in This Version** — 1.1 [473]. Assumes 1.0 was built from the menu bar
commits of 4 December 2026 (`3b48936`), before quick memories.

```
• Quick notes: type the details and save. A keyword is now optional; without one, words in the details find it in Spotlight.
• The details come first in the capture card, with the keyword under them.
• A new Ideas category for your own thoughts and plans.
• What you add to the Stack now goes on top.
• A sensitive value you copy leaves the clipboard after 90 seconds, and clipboard managers are asked not to keep it.
• Smaller fixes in the capture card and the Share menu.
```

**Support URL** · **Marketing URL** — the same as iOS, from [website.md](../website.md).

**Copyright** — `2026 Fatih Saglam`

**Version** — `1.1`, matching `MARKETING_VERSION` of the `MindropMac` and `MindropMacShare`
targets.

---

## macOS version 1.1 — Turkish

**Promosyon Metni** — sınır 170 [104]. iPhone'la aynı.

```
Fikirleri ve bilgileri yakala, gerektiğinde Spotlight'ta bul. Bazı şeyler kaybedilmeyecek kadar değerli.
```

**Açıklama** — sınır 4000 [2,549]

```
Fikirleri ve bilgileri yakala, gerektiğinde bul. Bazı şeyler kaybedilmeyecek kadar değerli.

Yürürken aklına gelen bir fikir. Kalkış ekranındaki kapı numarası. Bir arkadaşının ısrarla önerdiği film. Herhangi bir uygulamada Control-Command-M'ye bas, saniyeler içinde kaydet, istersen bir anahtar kelime ekle; sonra Spotlight'ta o kelimeyi yaz: kaydettiğin şey sonuçlarda karşında. Mindrop'u açmana bile gerek yok.

kapı → C24
hediye fikri → Lizbon pazarındaki keten şal
ana vana → Mutfak lavabosunun altında, sağa çevir
film önerisi → Arrival (2016)

Aklında bir anahtar kelime yok mu? Düşünceyi tek başına hızlı not olarak kaydet; kendi kelimeleri onu bulur.

SANİYELER İÇİNDE YAKALA
• Her uygulamadan tek kısayol. Mindrop menü çubuğunda, imleç yerinde, yazmaya hazır açılır. Kısayolu Ayarlar'dan değiştirebilirsin.
• Panoda metin mi var? Shift-Command-V onu ayrıntıya koyar.
• Herhangi bir uygulamada seçtiğin metni Hizmetler › Save to Mindrop ile ya da Paylaş menüsünden kaydet.
• Bir gün, bir hafta, bir ay ya da süresiz sakla. Süreli kayıt, süresi dolunca Spotlight'tan kendiliğinden çıkar.

GEREKTİĞİNDE BUL
• Arama Spotlight'ta. Anahtar kelimeyi ya da kaydettiğin şeyden bir kelimeyi yaz.
• Bir sonuca tıkla; Mindrop onu kopyalanmaya hazır açar.
• Mindrop Mac'inde bir kategori önerir; kendi düşüncelerin ve planların için Fikirler de aralarında. iPhone ve iPad'de klasörler bir seyahati ya da bir projeyi bir arada tutar.

EL ALTINDA TUT
• Yığın, günün bilgilerini kayıt kartının hemen altında tutar. Birini tıklayarak, ok tuşları ve Return ile ya da Command-1–9 ile kopyala.

KAYBETME
• iCloud ile eşzamanlama açıkken kayıtların, klasörlerin ve Yığın Mac, iPhone ve iPad'inde güncel kalır. Eşzamanlanan kayıtlar uçtan uca şifrelenir.
• Şifreli yedekler kendiliğinden iCloud Drive'ına gider; en yeni üçü saklanır.
• Yanlışlıkla mı sildin? iPhone ve iPad'deki Son Silinenler onu 30 gün saklar.

GEREKTİĞİNDE GİZLİ
• Bir kaydı Hassas olarak işaretle. Spotlight yalnızca anahtar kelimesini gösterir; değer Touch ID ya da parolanla açılır. Kopyaladığın hassas bir değer 90 saniye sonra panodan çıkar.

ÜCRETSİZ, REKLAMSIZ
• Tüm özellikler ücretsiz. Hesap yok, giriş yok, reklam yok, takip yok.
• Dock simgesi yok, pencere yok: Mindrop menü çubuğunda yaşar, istersen oturum açılınca başlar.

NE DEĞİLDİR
Mindrop bir parola yöneticisi ya da kasa değildir. Sıradan bir kaydın değeri Spotlight sonuçlarında görünür; Mac'ini kullanan herkes onu okuyabilir. Omzunun üstünden okunmasını istemediğin bir şeyi Hassas olarak işaretle ya da Mindrop'a koyma.
```

**Anahtar Kelimeler** — sınır 100 [99]

```
menü çubuğu,yakala,kaydet,hatırla,anahtar,kelime,pano,kısayol,notlar,fikirler,bilgi,yığın,spotlight
```

**Bu Sürümdeki Yenilikler** — 1.1 [468]. İngilizce metindeki varsayımla aynı.

```
• Hızlı notlar: ayrıntıyı yaz ve kaydet. Anahtar kelime artık isteğe bağlı; yoksa ayrıntıdaki kelimeler onu Spotlight'ta bulur.
• Kayıt kartında önce ayrıntı, altında anahtar kelime gelir.
• Kendi düşüncelerin ve planların için yeni Fikirler kategorisi.
• Yığın'a eklediğin kayıt artık en üste gelir.
• Kopyaladığın hassas bir değer 90 saniye sonra panodan çıkar; pano yöneticilerinden onu saklamamaları istenir.
• Kayıt kartında ve Paylaş menüsünde küçük düzeltmeler.
```

> The Turkish Services item stays **Save to Mindrop**: that is the menu title the app
> declares in `MindropMac-Info.plist`. Check what macOS shows on a Turkish Mac before
> submitting, and match it.

---

## Screenshots

Eight, 2880 × 1800 (16:10), PNG without an alpha channel, in [en-US/](en-US/). One set covers
every Mac size; the Turkish listing falls back to it. Upload them in this order: the first
three show in search results. They tell the iPhone set's story frame for frame, with the menu
bar panel's pieces in place of the iPhone's: the same headlines, the same examples, the same
light and dark order. The look (centred headlines, the red brush behind one word, the panel
drawn on its own and tilted a little) is in DESIGN.md → App Store görselleri.

| # | File | Headline (brushed word in **bold**) | Line under it | Component shown |
|---|---|---|---|---|
| 1 | `01.png` | **Note** it now to / Find it later. | Ideas are too valuable to lose. | Capture card (`Linen scarf from the Lisbon market` above `gift idea`) and its Spotlight line |
| 2 | `02.png` | Remember it **instantly** when it matters. | Months later, the birthday comes around. Type “gift” in Spotlight. | “gift” in Spotlight with Mindrop's result, and the memory opened in the panel with Copy |
| 3 | `03.png` | Note your ideas. before they’re gone. | No keyword needed. Its own words find it. | Capture card with the details only (`Story: the lighthouse keeper’s log`), and “lighthouse” in Spotlight |
| 4 | `04.png` | Capture it in a **keystroke.** | Press ⌃⌘M in any app, or save from the Share menu. | The shortcut keycaps; the capture card (`Arrival (2016)` above `film recommendation`) |
| 5 | `05.png` | Save the **recipe** to make it again. | Recipes, steps and advice, a search away. | `tiramisu` opened in the panel, four lines as the panel shows them, and Copy |
| 6 | `06.png` | Your trip, at a glance. | Gate, seat and hotel in your Stack. Copy one with a click or ⌘1–9. | The Stack with the Paris trip: gate, seat, room, hotel, hotel address; one copied, one expiring |
| 7 | `07.png` | **Backed** up & synced. | On your Mac, iPhone and iPad. End-to-end encrypted iCloud Sync, encrypted backups in iCloud Drive. | Settings' iCloud Sync and iCloud Drive Backups rows, and the panel's iCloud footer |
| 8 | `08.png` | “An app for recalling ideas and info instantly.” — Gamze & Fatih | Made with love by a **couple**, not a company. | None: the photo, the same quiet page as the other sets |

1.0's frames for Keep, Sensitive and a plain Spotlight list are gone, as on iPhone; the
description still covers both. App Store Connect keeps 1.0's seven screenshots until they are
replaced: delete them and upload these eight.

Sources and how to re-render them: [source/](source/) and [render.sh](render.sh). The panel's
styles are in [source/panel.css](source/panel.css), shared with the website's Mac panel image.

---

## App Review information

**Notes** (paste as is):

```
Mindrop for Mac lives only in the menu bar: it has no Dock icon and opens no window at launch. On first launch a short introduction opens under its menu bar icon (a magnifier with a text cursor).

To test:
1. Click the Mindrop icon in the menu bar, or press Control-Command-M from any app.
2. Type the details, press Return, optionally type a keyword (at least 4 characters), and press Command-Return.
3. Open Spotlight (Command-Space) and type the keyword, or a word from the details: the memory appears.
4. Turn on "Add to Stack" while saving to see the memory in the Stack below the capture card; click it to copy.

No account or sign-in is needed. iCloud Sync uses the reviewer's own iCloud account if signed in, and the app works fully without it.

The optional in-app purchase Mindrop Supporter is offered only in the iPhone and iPad app (Settings > Become a Supporter). The Mac app has no purchase in this version.
```

**Sign-in required** — No.
