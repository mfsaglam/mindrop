# Mindrop yol haritası

9 Aralık 2026'da yapılan ürün incelemesi ve rakip kıyasından çıkan öncelikli özellik
listesi. README.md mevcut davranışın, CLAUDE.md mimari kuralların ve borç listesinin
kaynağıdır; burası yalnız "sırada ne var" sorusunu cevaplar.

## Mindrop bugün nerede

Tek keyword + değer, keyword'süz hızlı kayıt, sabit kategoriler (Apple Intelligence ile),
klasörler, Stack (ana ekran, kilit ekranı, saat yüzü widget'ı), geçici kayıt (süre dolunca
Spotlight'tan düşer), hassas kayıt (Face ID, panoda 90 saniye), kart/IBAN/kurtarma cümlesi
düzeni, Wi-Fi QR, bağlantı önizlemesi, paylaşım sayfası (metin, link, görselden OCR ve QR),
Scan, Siri/Shortcuts/Action button/Control Center, Watch'tan dikte ile kayıt, Mac menü
paneli, CKSyncEngine ile uçtan uca şifreli sync, Recently Deleted, iCloud Drive yedekleri,
15 dil, temalar ve Supporter satın alması, iPhone Duo.

## Rakip kıyası

| Özellik | Mindrop | Apple Notes | Google Keep | Data Jar | RemSheet / Cheatsheet | Anybox | Paste / Snippety |
|---|---|---|---|---|---|---|---|
| Değer Spotlight sonucunda okunur (uygulama açılmadan) | ✅ | ❌ | ❌ | ❌ | ❌ | kısmen (link) | ❌ |
| Keyword → değer modeli | ✅ | ❌ | ❌ | ✅ (Shortcuts için) | ✅ | ❌ | ✅ (snippet) |
| Geçici kayıt, otomatik düşme | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ (pano geçmişi) |
| Face ID ile gizli değer | ✅ | ✅ (kilitli not) | ❌ | ❌ | ✅ (tüm uygulama) | ❌ | ❌ |
| Görselden metin/QR okuyan paylaşım | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Watch'tan kayıt | ✅ | ✅ (iOS 26) | ❌ | ❌ | ✅ | ❌ | ❌ |
| Mac'te küresel kısayol paneli | ✅ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| Uçtan uca şifreli sync | ✅ | ADP'ye bağlı | ❌ | ❌ | ❌ | ❌ | ❌ |
| **Birden fazla keyword / etiket** | ❌ | ✅ | ✅ | ❌ | ❌ | ✅ | ✅ |
| **Başkasıyla paylaşma (ortak klasör)** | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Hatırlatma / bildirim** | ❌ | ❌ | ✅ (konum kalktı) | ❌ | ❌ | ❌ | ❌ |
| **Görsel ek olarak saklama** | ❌ (sadece metni) | ✅ | ✅ | ✅ (dosya) | ❌ | ✅ | ✅ |
| **Dışa/içe aktarma** | şifreli yedek | ✅ | ✅ | ✅ | ❌ | ✅ | ✅ |
| **Her uygulamada yapıştırma (klavye)** | ❌ | ❌ | ❌ | ❌ | ✅ (Cheatsheet) | ❌ | ✅ |
| Android / web | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ |

Kalın satırlar Mindrop'un geride kaldığı yerler. Rakiplerin hiçbiri aynı bilgiyi tekrar
tekrar güncellemek (her seyahatte yeni gate) için tasarlanmamış ve hiçbiri sesle geri
çağırmayı yapmıyor. Google Keep'in 2025'te konum hatırlatmalarını kaldırması küçük bir fırsat.

## Sıradaki iş: Spotlight'ta Top Hit

İlk geliştirilecek ve ilk test edilecek özellik (sahibin kararı, 9 Aralık 2026).

**Durum (9 Aralık 2026): kod tamam, cihaz ölçümü bekliyor.** Entity yeni `MindropEntities`
hedefinde (yalnız iOS ve Mac uygulaması linkler). Priority kuralı `SpotlightEntity` içinde:
Stack 200–300, kullanılan 21–101, kalan 1. Extension kayıtları `withoutEntity` ile işaretlenir,
uygulama ön plana gelince entity'yi ekler. Debug'daki Spotlight Experiments'ta priority
anahtarı, Top Hit gözlem butonları ve Spotlight Log var. README cihaz listesinde 12–15. adımlar
ölçülecek; sonuç README'nin Spotlight bölümüne yazılacak.

İlk cihaz ölçümü (9 Aralık 2026, README'de ayrıntısı): sonuçlar çoğunlukla Mindrop
bölümünde geldi; bir kez, keyword tam yazılınca Top Hit oldu ama kart satırı baştan kesti ve
değer görünmedi. Sonuca dokununca uygulama açılmadı (entity sorgusu kütüphaneyi bekliyordu;
düzeltildi, cihazda doğrulanacak). İkinci ölçüm (aynı gün, entity açık/kapalı): Top Hit iki durumda da aynı; Spotlight onu
keyword'ün ya da çizilen satırın başıyla eşleşen aramaya veriyor, değerin ortasındaki
kelimeye vermiyor. Entity kapalıyken kart çerçeveli, kategori ikonlu, satır tam ve dokununca
açılıyor; açıkken bunların hepsi bozuluyor. **Karar: entity yayında kapalı** (Debug'da anahtarla
açılabilir, index format 16). Kod Siri için (P0-3) duruyor; orada entity'yi Spotlight
öğesine bağlamadan, yalnız App Intents tarafında kullanmak denenmeli.

Deney: iOS 27'nin `notes` şemasıyla (`@AppEntity(schema: .notes.note)`) Top Hit kartının
Notes'unki gibi zenginleşip zenginleşmediği denendi. Kart değişmedi; kod kaldırıldı.
Spotlight'ın zengin kartları (Notes, Takvim) Apple uygulamalarına özgü; üçüncü parti
sonucun kartında yalnız ikon ve satır bizim elimizde.
Uygulamanın ana vaadi Spotlight araması; Books gibi
sonucun büyük kartta en üstte çıkması hedef. Satır içinde kelime vurgulama
third-party'ye kapalı; Top Hit'i Spotlight kendi modeliyle seçiyor ama sinyalleri biz
veriyoruz. Bugün gönderilenler: `userCreated`, `lastUsedDate`, `rankingHint`
(`SpotlightUsage`), `thumbnailData`.

Eklenecekler:

- `MemoryEntity` (`AppEntity`, `displayRepresentation` ile başlık, alt başlık ve
  kategori görseli) ve `OpenMemoryIntent` (`OpenIntent`), Spotlight sonucunu entity
  üstünden açmak için. Share extension'lar `MindropIntents`'i linklemediğinden hedef
  yerleşimi (yeni bir entity hedefi mi, `MindropSpotlight` mı) tasarımda kararlaştırılır.
- `CSSearchableItemAttributeSet.associateAppEntity(_:priority:)` (iOS 26): Apple,
  yüksek priority'li öğeleri önerilerde ve sonuçlarda öne çıkardığını yazıyor. Kural
  paket içinde test edilir: Stack'tekiler en yüksek, sonra kullanım sayısı, kalanı 1.
  Extension'ın entity'siz indekslediği kayıtları uygulama ön plana gelince yeniden indeksler.
- `ShowInAppSearchResultsIntent`, mevcut `CoreSpotlightContinuation` yolunun entity
  karşılığı.
- `currentIndexFormatVersion` artar; Debug'daki Spotlight Experiments'a priority
  anahtarı ve "son Top Hit" gözlemi eklenir. Top Hit'e çıkıp çıkmadığı yalnız gerçek
  iPhone'da doğrulanabilir; README'nin cihaz kontrol listesine madde eklenir.
- Şematize edilmemiş entity'ler için Apple, `IndexedEntity`'nin Spotlight arayüzünde
  davranış değiştirmediğini söylüyor; beklenti priority ve açılış yolundan, görünümden değil.

Test planı: paket testleri priority kuralını ve entity'nin alanlarını kapsar; asıl ölçüm
gerçek iPhone'da, README'deki cihaz kontrol listesine eklenen adımlarla yapılır (Stack'teki
bir kayıt keyword'üyle arandığında Top Hit kartında çıkıyor mu, sık açılan kayıt sıradan
kaydın üstüne geçiyor mu, extension'dan kaydedilen kayıt uygulama açıldıktan sonra aynı
yere geliyor mu). Sonuç README'nin Spotlight bölümüne, ölçüldüğü gibi yazılır.

## P0: çekirdeği güçlendiren, rakiplerin yapamadığı

1. ~~**Aynı keyword'le kaydetmede "Değiştir / İkisini de tut" ve değer geçmişi.**~~
   Yapıldı (10 Aralık 2026): editör ve Save to Mindrop eşleşen keyword'de (büyük/küçük harf
   ayrımı olmadan) Değiştir / İkisini de Tut diye soruyor; Siri, Shortcuts, Watch ve Mac
   paneli sormadan ikisini de tutuyor. Her değer değişikliği eski değeri son 10'la sınırlı
   "Önceki"ye yazıyor; iCloud'la şifreli alanda sync ediliyor, Spotlight'a girmiyor.
   README "Saving a keyword again".
2. ~~**Ek keyword'ler (alias).**~~ Yapıldı (10 Aralık 2026): editörde "Add Another
   Keyword" ile en fazla 3 alias; Spotlight satırı `C24 · gate · kapı`. Keyword'de `ı`, `ö`,
   `’` gibi harfler varsa editör düz yazımı (`Kadikoy`) alias olarak öneriyor. Alias'la
   kaydetmek de Değiştir / İkisini de Tut sorusunu açıyor. Ölçülecek: alias'la yapılan
   aramanın Top Hit'e çıkıp çıkmadığı. README "More keywords (aliases)".
3. **Siri ve Spotlight'ta App Entity.** Memory'yi `AppEntity` + `IndexedEntity` yapmak:
   "Siri, what's my gate?" ile sesle okuma (Watch ve CarPlay dahil), Spotlight sonucunda
   uygulama açılmadan Copy aksiyonu (iOS 26 `relatedAppEntityIdentifier`, macOS 26 Spotlight
   Actions) ve Spotlight'ın semantik eşlemesi. `displayName` dışındaki alanların eşlenmediği
   bulguyu değiştirebilir; önce Debug'da Spotlight Experiments altında doğrulanmalı.
   `MindropIntents` hedefine girer.

   Sesle okuma yapıldı (10 Aralık 2026): "What's my ‹gate› in Mindrop" ve Shortcuts'ta
   Get Memory (`ReadMemoryIntent`, `MindropEntities`). Entity keyword'le adlanıyor, alias'lar
   eşanlamlı; keyword'lü son 100 kayıt ifadelere giriyor. Hassas kayıt sesli okunmuyor,
   Mindrop o kayıtta açılıyor. Cihazda denenmedi. Kalan: Spotlight'ta uygulama açmadan
   Copy (kısa basış menüsünde; satır butonu prototipi reddedildi) ve semantik eşleme.
4. ~~**CI.**~~ Yapıldı (9 Aralık 2026): `.github/workflows/tests.yml` paket testlerini
   `main` ve `develop` push'larında ve PR'larda macOS'ta koşturur. Uygulama hedeflerinin
   build'i henüz CI'da yok.

## P1: kullanım senaryolarını tamamlayan

5. ~~**Süresi dolmadan bildirim.**~~ Yapıldı (10 Aralık 2026): her geçici kayıt için 1 saat
   önce yerel bildirim (keyword, değer; hassasta yalnız keyword), 1 More Day ve Keep Forever
   düğmeleri uygulamayı açmadan süreyi değiştirir. Ayarlar'da Expiry Reminders ile kapanır;
   izin ilk geçici kayıtta istenir. `ExpiryReminder` kuralları ve koordinatör pakette,
   `MindropNotifications` adaptörü `ExpiryReminderScheduling` portunun arkasında. README
   "Temporary memories". Konum hatırlatması gizlilik duruşuyla çelişir, yapılmadı.
6. **Live Activity.** `gate → C24` süresi dolana kadar Dynamic Island'da. ActivityKit portu.
7. **Konum değer olarak.** `parking` kaydına mevcut konumu bir satır olarak eklemek;
   `MapLink` zaten adresten harita açıyor. CoreLocation portu, izin yalnız o anda.
8. **Görseli saklamak.** Paylaşım sayfası görseli okuyup atıyor; otopark tabelasının
   fotoğrafı çoğu zaman metinden değerli. Küçültülmüş tek görsel eki, Spotlight küçük
   resminde de gösterilebilir. Depolama ve sync maliyeti var.
9. **Ortak klasör (CKShare).** "Ev" klasörü partnerle paylaşılır ve onun Spotlight'ında da
   çıkar: Wi-Fi, kapı kodu, ana vana. Uçtan uca şifreli zone'la uyumlu; en büyük iş kalemi.
10. **Düz dışa/içe aktarma.** JSON/CSV dışa, Apple Notes ve Keep'ten içe. Drive yedeği
    (şifreli, Mindrop'a özel) bunu karşılamıyor.

## Widget'lar

10 Aralık 2026'daki kod incelemesinden. Bugün bütün widget'lar Stack'in en üstünü
gösterir ve dokununca Stack ekranını açar: ana ekran (small, medium, large, extraLarge;
ayarsız), kilit ekranı (yalnız rectangular; altı yerleşim), Control Center (New Memory,
Scan) ve saat (yalnız rectangular). Uygulama Stack değiştikçe App Group'a bir anlık
görüntü yazar (`StackWidgetSnapshot`), widget'lar yalnız onu okur. Öncelik sırasıyla:

1. **Tek kayda dokununca o kaydı aç.** `StackWidgetSnapshot.Record` kimlik taşımıyor,
   bütün widget `mindrop://stack`'e gidiyor. Kimlik eklenince medium ve large'da her hücre
   kendi kaydını açar. Aşağıdaki 5 ve 6'nın da önkoşulu.
2. **Kilit ekranına inline ve circular aileleri.** Saatin üstündeki tek satır
   (`C24 · gate`) "bir bakışta değer" vaadinin en yalın hali; circular tek kısa değer ya
   da yeni kayıt düğmesi. Saatte de inline, circular ve corner yok.
3. **Geçici kayıtlarda geri sayım.** Kayıt `expiresAt`'i taşıyor ama yalnız filtre için.
   Sistem zamanlayıcı metni, zaman çizelgesi yenilenmeden kendi akar.
4. **Akıllı Yığın için önem sinyali.** Sağlayıcılar relevance vermiyor; süresi yaklaşan
   kayıt varken yüksek puan, iPhone widget yığınında ve saatin Smart Stack'inde öne çıkarır.
5. **Widget'tan kopyalama.** Hücrede kopyala düğmesi. Widget'tan çalışan bir intent'in
   panoya yazmasına sistem izin vermeyebilir; önce küçük bir deneyle doğrulanır.
6. **Klasör ya da sabit kayıt widget'ı.** Ana ekran widget'ı ayarsız, kilit ekranındaki
   yalnız yerleşim soruyor. Uzantı kütüphaneyi görmediği için klasörlerin de anlık
   görüntüye yazılması gerekir.
7. **Kilit ekranı yerleşim kuralını pakete taşı.** Yerleşim başına kapasite ve yazı
   boyutu `MindropControls/LockScreenStackContent.swift` içinde, testsiz (CLAUDE.md kural
   3). Anlık görüntüyü okuyan kod da üç sağlayıcıda tekrarlanıyor.

Bilinen sınırlar, iş değil: anlık görüntüyü yalnız ana uygulama yazar, başka cihazdaki
Stack değişikliği uygulama push ile uyanana ya da açılana kadar widget'a yansımaz; kilit
ekranında anahtar kelime bilerek gösterilmez (Single Focus'ta küçük bir satıra yer var);
Mac'te ayrı widget uzantısı yok, iPhone widget'ları masaüstünde sistem üzerinden görünür.

## P2: yüzeyler

11. Klasör widget'ı (yukarıda, Widget'lar 6); Watch'ta arama ve okuma
    (bugün yalnız kayıt ve Stack); Mac panelinde arama ve temalar; Mac'te pano öğesini
    kalıcı kayda çevirme (macOS 26 pano geçmişi en çok 7 gün tutuyor).
12. Özel klavye ile her uygulamada yapıştırma. Hassas değerler için uygun değil ve Full
    Access gerektirdiği için gizlilik vaadiyle gerilir. Düşük öncelik.

## Bilerek dışarıda bırakılanlar

Android/web (Anybox da Apple-only), parola yöneticisi özellikleri (DESIGN.md reddediyor),
zengin metin ve checklist (bu bir not uygulaması değil), keyword önerme (ürün ilkesi:
keyword'ü hep kullanıcı yazar), film ve dizi araması (beklemede, CLAUDE.md).

## Kaynaklar

Data Jar, RemSheet, Cheatsheet, Snippety, Drafts ve Here We Note App Store sayfaları;
Anybox incelemeleri (numericcitizen.me, supasidebar.com); TextExpander ve Switching to Mac
pano yöneticisi karşılaştırmaları (2026); MacRumors iOS 26 Notes rehberi; 9to5Mac ve
MacRumors macOS 26 / 26.1 Spotlight yazıları; Gadget Hacks'in Google Keep hatırlatma
haberi; ClickUp Keep vs Notes karşılaştırması.
