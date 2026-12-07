# Mac App Store copy

Paste-ready text for the **macOS** version of Mindrop in App Store Connect. The story is one
line: **capture ideas and info, then find them when you need them. Some things are too
valuable to lose.** Every field below, and every screenshot, says a part of it.

**Status (7 December 2026):** the marketing refresh draft ([brief](../marketing-refresh-prompt.md)),
approved by the owner as a first draft; revisions are expected. Nothing has been entered in
App Store Connect.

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

## macOS version 1.0 — English (U.S.)

**Promotional Text** — limit 170 [143]

```
Capture ideas and info, then find them when you need them. Some things are too valuable to lose. Press ⌃⌘M in any app; Spotlight does the rest.
```

**Description** — limit 4000 [2,101]

```
Capture ideas and info, then find them when you need them. Some things are too valuable to lose.

Mindrop lives in your menu bar. Press Control-Command-M in any app, type what you want to keep, add a keyword if you like, and press Command-Return. Later, type that word in Spotlight: what you saved is right there in the results.

meeting decision → Launch moved to May 12
film recommendation → Arrival (2016)
gate → C24
printer ink → 305XL black

CAPTURE
• One shortcut from any app. Mindrop opens with the cursor in place, ready for typing. Change the shortcut in Settings.
• Type the details, and a keyword if you want one. No keyword? Words in the details will find it.
• Text on the clipboard? Shift-Command-V puts it in the details.
• Keep it for a day, a week, a month or for good. A temporary memory leaves Spotlight on its own when it expires.
• Mindrop suggests a category, or you choose one.
• Save selected text from any app with Services › Save to Mindrop, or from the Share menu.

FIND
• Spotlight is the search. Type the keyword you chose, or a word from what you saved.
• Click a result to open it in Mindrop, ready to copy.

KEEP AT HAND
• Your Stack holds the details you reach for most, right under the capture card.
• Copy one with a click, with the arrow keys and Return, or with Command-1 to 9.

DON'T LOSE IT
• With iCloud Sync, your memories, folders and Stack stay up to date on your Mac, iPhone and iPad. Synced memories are end-to-end encrypted.
• Encrypted backups go to your iCloud Drive automatically.
• Organize your library, and recover what you deleted, on iPhone and iPad.

PRIVATE WHEN IT MATTERS
• Mark a memory Sensitive. Spotlight shows only its keyword, and the value opens with Touch ID or your password.

STAYS OUT OF THE WAY
• No Dock icon, no windows: Mindrop lives in the menu bar and opens at login if you like.
• No account, no sign-in, no ads, no tracking.

WHAT IT IS NOT
Mindrop is not a password manager or a vault. An ordinary memory's value shows in Spotlight results, so anyone using your Mac can read it. Mark a memory Sensitive if it shouldn't be.
```

**Keywords** — limit 100 [97], comma separated, no space after a comma. Words in the name
and subtitle (quick, notes, ideas, found, spotlight, needed) are indexed already, so they are
left out.

```
menu bar,capture,remember,save,keyword,lookup,clipboard,snippets,shortcut,memo,thought,info,stack
```

**What's New in This Version** — App Store Connect does not ask for it on a platform's first
version. From 1.1 on, write it per release.

**Support URL** · **Marketing URL** — the same as iOS, from [website.md](../website.md).

**Copyright** — `2026 Fatih Saglam`

**Version** — `1.0`, matching `MARKETING_VERSION` of the `MindropMac` target.

---

## macOS version 1.0 — Turkish

**Promosyon Metni** — sınır 170 [156]

```
Fikirleri ve bilgileri yakala, gerektiğinde bul. Bazı şeyler kaybedilmeyecek kadar değerli. Herhangi bir uygulamada ⌃⌘M'ye bas; gerisini Spotlight halleder.
```

**Açıklama** — sınır 4000 [2,132]

```
Fikirleri ve bilgileri yakala, gerektiğinde bul. Bazı şeyler kaybedilmeyecek kadar değerli.

Mindrop menü çubuğunda yaşar. Herhangi bir uygulamada Control-Command-M'ye bas, saklamak istediğini yaz, istersen bir anahtar kelime ekle ve Command-Return ile kaydet. Sonra Spotlight'ta o kelimeyi yaz: kaydettiğin şey sonuçlarda karşında.

toplantı kararı → Lansman 12 Mayıs'a kaydı
film önerisi → Arrival (2016)
kapı → C24
yazıcı mürekkebi → 305XL siyah

YAKALA
• Her uygulamadan tek kısayol. Mindrop imleç yerinde, yazmaya hazır açılır. Kısayolu Ayarlar'dan değiştirebilirsin.
• Ayrıntıyı yaz, istersen bir anahtar kelime ekle. Anahtar kelime yok mu? Ayrıntıdaki kelimeler onu bulur.
• Panoda metin mi var? Shift-Command-V onu ayrıntıya koyar.
• Bir gün, bir hafta, bir ay ya da süresiz sakla. Süreli kayıt, süresi dolunca Spotlight'tan kendiliğinden çıkar.
• Mindrop bir kategori önerir, istersen sen seçersin.
• Herhangi bir uygulamada seçtiğin metni Hizmetler › Save to Mindrop ile ya da Paylaş menüsünden kaydet.

BUL
• Arama Spotlight'ta. Seçtiğin kelimeyi ya da kaydettiğin şeyden bir kelimeyi yaz.
• Bir sonuca tıkla; Mindrop onu kopyalanmaya hazır açar.

EL ALTINDA TUT
• Yığın, en sık ihtiyaç duyduğun bilgileri kayıt kartının hemen altında tutar.
• Birini tıklayarak, ok tuşları ve Return ile ya da Command-1–9 ile kopyala.

KAYBETME
• iCloud ile eşzamanlama açıkken kayıtların, klasörlerin ve Yığın Mac, iPhone ve iPad'inde güncel kalır. Eşzamanlanan kayıtlar uçtan uca şifrelenir.
• Şifreli yedekler kendiliğinden iCloud Drive'ına gider.
• Kütüphaneni düzenlemek ve sildiğini geri almak iPhone ve iPad'de.

GEREKTİĞİNDE GİZLİ
• Bir kaydı Hassas olarak işaretle. Spotlight yalnızca anahtar kelimesini gösterir; değer Touch ID ya da parolanla açılır.

YOLUNA ÇIKMAZ
• Dock simgesi yok, pencere yok: Mindrop menü çubuğunda yaşar, istersen oturum açılınca başlar.
• Hesap yok, giriş yok, reklam yok, takip yok.

NE DEĞİLDİR
Mindrop bir parola yöneticisi ya da kasa değildir. Sıradan bir kaydın değeri Spotlight sonuçlarında görünür; Mac'ini kullanan herkes onu okuyabilir. Okunmasını istemediğin bir şeyi Hassas olarak işaretle.
```

**Anahtar Kelimeler** — sınır 100 [99]

```
menü çubuğu,yakala,kaydet,hatırla,anahtar,kelime,pano,kısayol,notlar,fikirler,bilgi,yığın,spotlight
```

> The Turkish Services item stays **Save to Mindrop**: that is the menu title the app
> declares in `MindropMac-Info.plist`. Check what macOS shows on a Turkish Mac before
> submitting, and match it.

---

## Screenshots

Seven, 2880 × 1800 (16:10), PNG without an alpha channel, in [en-US/](en-US/). One set covers
every Mac size; the Turkish listing falls back to it. Upload them in this order: the first
three show in search results. The look (centred headlines, the red brush behind one word, the
panel drawn on its own and tilted a little) is in DESIGN.md → App Store görselleri.

| # | File | Headline (brushed word in **bold**) | Line under it | Component shown |
|---|---|---|---|---|
| 1 | `01.png` | **Note** it now to / Find it later. | Ideas are too valuable to lose. | Capture card (`Launch moved to May 12` above `meeting decision`) and its Spotlight line |
| 2 | `02.png` | Capture it in a **keystroke.** | Press ⌃⌘M in any app. Type it, and it's saved. | The shortcut keycaps; the capture card (`C24` above `gate`) |
| 3 | `03.png` | Find it in **Spotlight.** | Type the keyword you chose. What you saved is right there. | Three Spotlight lines |
| 4 | `04.png` | Keep it at hand. | Pin details to your Stack. Copy one with a click or ⌘1–9. | The Stack: five rows, one copied, one expiring |
| 5 | `05.png` | Keep it a day. Or for good. | Let a gate number expire tonight and keep a recipe for years. Mindrop can sort it for you. | The capture card with the options under it: Category, Keep, Sensitive, Add to Stack |
| 6 | `06.png` | Private things stay private. | Mark a memory Sensitive. Spotlight shows only its keyword; Touch ID shows the rest. | A sensitive Spotlight line (`door code · 🔒`) and the locked memory |
| 7 | `07.png` | “An app for recalling ideas and info instantly.” — Gamze & Fatih | Made with love by a **couple**, not a company. | None: the photo, the same quiet page as the other sets |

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
```

**Sign-in required** — No.
