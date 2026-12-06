# Mac App Store copy

Paste-ready text for the **macOS** version of Mindrop in App Store Connect. The story is one
line: **capture ideas and info, then find them when you need them.** Every field below,
and every screenshot, says a part of it.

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
| Name | Keep the current one. |
| Subtitle | Keep the current one, or move both platforms to the story: `Capture now. Find it later.` [27] |
| Primary / secondary category | Utilities / Productivity |
| Age rating | 4+ |
| App Privacy | Unchanged by the Mac app: it collects nothing the iPhone app doesn't. Review it against [privacy.html](../../docs/privacy.html) and the App Privacy row in [../copy.md](../copy.md). |
| Price | Free, with one optional in-app purchase, Mindrop Supporter. Its perks are iPhone and iPad only for now, so the Mac description doesn't mention it. |

---

## macOS version 1.0 — English (U.S.)

**Promotional Text** — limit 170 [150]

```
Capture ideas and info the moment you have them, then find them when you need them. Press ⌃⌘M in any app, type a keyword, and Spotlight does the rest.
```

**Description** — limit 4000 [1,736]

```
Capture ideas and info the moment you have them, then find them when you need them.

Mindrop lives in your menu bar. Press Control-Command-M in any app, type a keyword and a value, and press Command-Return. Later, type that keyword in Spotlight: the value is right there in the results.

film recommendation → Arrival (2016)
gate → C24
printer ink → 305XL black
parking → Level B2 blue zone 147

CAPTURE
• One shortcut from any app. Mindrop opens with the cursor in place, ready for typing. Change the shortcut in Settings.
• A keyword and a value. That's all it takes.
• Text on the clipboard? Shift-Command-V puts it in the value.
• Keep it for a day, a week, a month or for good. A temporary memory leaves Spotlight on its own when it expires.
• Mindrop suggests a category, or you choose one.
• Save selected text from any app with Services › Save to Mindrop, or from the Share menu.

FIND
• Spotlight is the search. Type the keyword you chose and see what you saved.
• Click a result to open it in Mindrop, ready to copy.

KEEP AT HAND
• Your Stack holds the details you reach for most, right under the capture card.
• Copy one with a click, with the arrow keys and Return, or with Command-1 to 9.

PRIVATE WHEN IT MATTERS
• Mark a memory Sensitive. Spotlight shows only its keyword, and the value opens with Touch ID or your password.

ON YOUR OTHER DEVICES
• With iCloud Sync, your memories, folders and Stack stay up to date on your Mac, iPhone and iPad. Synced memories are end-to-end encrypted.
• Organize your library on iPhone and iPad; capture and find on the Mac.

STAYS OUT OF THE WAY
• No Dock icon, no windows: Mindrop lives in the menu bar and opens at login if you like.
• No account, no sign-in, no ads, no tracking.
```

**Keywords** — limit 100 [100], comma separated, no space after a comma. Words in the name
and subtitle are indexed already, so they are left out: the live listing's address
(`mindrop-spotlight-lookup`) says the name holds *Spotlight* and *Lookup*. If the live name
differs, swap in what it lacks.

```
menu bar,notes,quick capture,clipboard,snippets,ideas,remember,save,code,gate,shortcut,memo,info,pin
```

**What's New in This Version** — App Store Connect does not ask for it on a platform's first
version. From 1.1 on, write it per release.

**Support URL** · **Marketing URL** — the same as iOS, from [website.md](../website.md).

**Copyright** — `2026 Fatih Saglam`

**Version** — `1.0`, matching `MARKETING_VERSION` of the `MindropMac` target.

---

## macOS version 1.0 — Turkish

**Promosyon Metni** — sınır 170 [155]

```
Fikirleri ve bilgileri aklına geldiği anda yakala, gerektiğinde bul. Herhangi bir uygulamada ⌃⌘M'ye bas, anahtar kelimeyi yaz; gerisini Spotlight halleder.
```

**Açıklama** — sınır 4000 [1,702]

```
Fikirleri ve bilgileri aklına geldiği anda yakala, gerektiğinde bul.

Mindrop menü çubuğunda yaşar. Herhangi bir uygulamada Control-Command-M'ye bas, bir anahtar kelime ve değer yaz, Command-Return ile kaydet. Sonra Spotlight'ta o kelimeyi yaz: değer sonuçlarda karşında.

film önerisi → Arrival (2016)
kapı → C24
yazıcı mürekkebi → 305XL siyah
otopark → B2 mavi bölge 147

YAKALA
• Her uygulamadan tek kısayol. Mindrop imleç yerinde, yazmaya hazır açılır. Kısayolu Ayarlar'dan değiştirebilirsin.
• Bir anahtar kelime ve bir değer. Hepsi bu.
• Panoda metin mi var? Shift-Command-V onu değere koyar.
• Bir gün, bir hafta, bir ay ya da süresiz sakla. Süreli kayıt, süresi dolunca Spotlight'tan kendiliğinden çıkar.
• Mindrop bir kategori önerir, istersen sen seçersin.
• Herhangi bir uygulamada seçtiğin metni Hizmetler › Save to Mindrop ile ya da Paylaş menüsünden kaydet.

BUL
• Arama Spotlight'ta. Seçtiğin kelimeyi yaz, kaydettiğini gör.
• Bir sonuca tıkla; Mindrop onu kopyalanmaya hazır açar.

EL ALTINDA TUT
• Yığın, en sık ihtiyaç duyduğun bilgileri kayıt kartının hemen altında tutar.
• Birini tıklayarak, ok tuşları ve Return ile ya da Command-1–9 ile kopyala.

GEREKTİĞİNDE GİZLİ
• Bir kaydı Hassas olarak işaretle. Spotlight yalnızca anahtar kelimesini gösterir; değer Touch ID ya da parolanla açılır.

DİĞER CİHAZLARINDA
• iCloud Senkronizasyonu ile kayıtların, klasörlerin ve Yığın Mac, iPhone ve iPad'inde güncel kalır. Senkronize edilen kayıtlar uçtan uca şifrelenir.
• Kütüphaneni iPhone ve iPad'de düzenle; Mac'te yakala ve bul.

YOLUNA ÇIKMAZ
• Dock simgesi yok, pencere yok: Mindrop menü çubuğunda yaşar, istersen oturum açılınca başlar.
• Hesap yok, giriş yok, reklam yok, takip yok.
```

**Anahtar Kelimeler** — sınır 100 [100]

```
menü çubuğu,not,hızlı kayıt,pano,fikir,hatırla,kaydet,kod,kapı,kısayol,anahtar,bilgi,şifre,pin,liste
```

> The Turkish Services item stays **Save to Mindrop**: that is the menu title the app
> declares in `MindropMac-Info.plist`. Check what macOS shows on a Turkish Mac before
> submitting, and match it.

---

## Screenshots

Six, 2880 × 1800 (16:10), PNG without an alpha channel, in [en-US/](en-US/). One set covers
every Mac size; the Turkish listing falls back to it. Upload them in this order: the first
three show in search results.

| # | File | Headline (accent in **bold**) | Line under it | Component shown |
|---|---|---|---|---|
| 1 | `01.png` | Capture it now. **Find it later.** | Save an idea or a detail under a keyword. Spotlight brings it back when you need it. | Capture card (`film recommendation → Arrival (2016)`) and its Spotlight line |
| 2 | `02.png` | Capture it **in a keystroke.** | Press ⌃⌘M in any app. Type a keyword and a value, and it's saved. | The shortcut keycaps; the capture card (`gate → C24`) |
| 3 | `03.png` | Find it in **Spotlight.** | Type the keyword you chose. What you saved is right there. | Three Spotlight lines: `gate`, `film recommendation`, `printer ink` |
| 4 | `04.png` | Keep it **at hand.** | Pin details to your Stack. Copy one with a click or ⌘1–9. | The Stack: five rows, one copied, one expiring |
| 5 | `05.png` | Keep it a day. **Or for good.** | Let a gate number expire tonight and keep a recipe for years. Mindrop can sort it for you. | The options: Category, Keep, Sensitive, Add to Stack |
| 6 | `06.png` | Private things **stay private.** | Mark a memory Sensitive. Spotlight shows only its keyword; Touch ID shows the rest. | A sensitive Spotlight line (`door code · 🔒`) and the locked memory |

Sources and how to re-render them: [source/](source/) and [render.sh](render.sh).

---

## App Review information

**Notes** (paste as is):

```
Mindrop for Mac lives only in the menu bar: it has no Dock icon and opens no window at launch. On first launch a short introduction opens under its menu bar icon (a magnifier with a text cursor).

To test:
1. Click the Mindrop icon in the menu bar, or press Control-Command-M from any app.
2. Type a keyword (at least 4 characters), press Tab, type a value, and press Command-Return.
3. Open Spotlight (Command-Space) and type the keyword: the memory appears with its value.
4. Turn on "Add to Stack" while saving to see the memory in the Stack below the capture card; click it to copy.

No account or sign-in is needed. iCloud Sync uses the reviewer's own iCloud account if signed in, and the app works fully without it.
```

**Sign-in required** — No.
