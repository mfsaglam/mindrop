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
   Mindrop o kayıtta açılıyor. Cihazda denenmedi. Kalan: semantik eşleme. Spotlight'ta
   uygulama açmadan Copy denendi ve yapılamadı (kısa basış menüsünde de, satır butonu
   prototipinde de; sahibin teyidi, 11 Aralık 2026): bu maddeden çıktı.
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
6. ~~**Live Activity.**~~ Yapıldı (10 Aralık 2026): bir kayıt kilit ekranında ve Dynamic
   Island'da, geçicide geri sayımla. Sıradaki geçici kayıt, süresi dolmadan 8 saat önce
   uygulama kapalıyken de kendiliğinden başlar (iOS 26 zamanlanmış Live Activity, sunucusuz);
   her hassas olmayan kayıtta detay ekranından Show on Lock Screen. Aynı anda tek tane.
   Kurallar `LiveMemory`'de, ActivityKit `MindropLiveActivity` adaptöründe. README
   "Live Activity".
7. ~~**Konum değer olarak.**~~ Yapıldı (10 Aralık 2026): editörün + menüsünde Add Current
   Location, değerin altına sokak adresini ve tam noktayı (`40.98763, 29.02694`) yazar. İzin
   ilk dokunuşta istenir. Nokta satırı detay ekranında ve Spotlight'ta Directions'ı o noktaya
   yönlendirir; Spotlight'ta arama yapmadan, yayında da açık. `CurrentPlaceLocating` portu,
   `CurrentPlaceModel`, adaptör uygulamada. Cihazda otoparkta denenmedi. README "Current
   location in a value".
8. ~~**Görseli saklamak.**~~ Yapıldı (10 Aralık 2026): paylaşım sayfası paylaşılan görseli,
   editör Choose Photo ile seçileni saklar. 1600 px'e küçültülür, HEIC, 700 KB altı, konum
   dahil metadata silinir. Detay ekranında değerin altında, dokununca tam ekran; Spotlight
   küçük resminde (hassas kayıtta asla). iCloud'da kaydın şifreli alanında gider; Drive
   yedeği artık binary plist (sürüm 3), fotoğraflar base64 değil ham bayt. Mac, Watch ve
   widget'larda henüz yok. İki cihaz arası sync denenmedi. README "A photo with a memory".
9. ~~**Ortak klasör (CKShare).**~~ Yapıldı (10 Aralık 2026), iki cihazda denenmedi: klasör
   menüsünde Share Folder / Manage Sharing, davet edilen okur ve düzenler, klasör onun
   Spotlight'ında da çıkar. Hassas kayıt ortak klasöre girmez, ortak klasördeki kayıt hassas
   yapılamaz. Katılınan klasöre kayıt taşınmaz, orada oluşturulur; menüsünde yalnız Leave
   Folder. Klasör, sahibinin şifreli zone'unda bir `SharedFolder` kaydı ve paylaşımın kökü;
   kayıtlar ona parent ile bağlanır. Katılan taraf `SharedFolderSync` (paylaşılan veritabanı).
   İlk sürüm iPhone/iPad; Mac yalnız gösterir. Yayından önce production şemasına
   `SharedFolder` kayıt tipi deploy edilmeli. README "Shared folders".
10. ~~**Düz dışa/içe aktarma.**~~ Yapıldı (10 Aralık 2026): Ayarlar › Export and Import.
    JSON (klasör, alias, fotoğraf) ve CSV dışa; hassas kayıtlar dışarıda, anahtar açılırsa
    Face ID'den sonra dahil. İçe: Mindrop JSON/CSV, her tablonun CSV'si, Google Keep
    (Takeout), Obsidian kasası ve Markdown/metin notları (not adı keyword, ilk düzey klasör
    klasör, front matter `aliases` alias olur), Apple Notes için Paste Text ("keyword: değer"
    satırları). İçe almadan önce özet: yeni, zaten var, kaydedilemez, yeni klasörler.
    README "Export and import".

## Widget'lar

10 Aralık 2026'daki kod incelemesinden. Bugün bütün widget'lar Stack'in en üstünü
gösterir ve dokununca Stack ekranını açar: ana ekran (small, medium, large, extraLarge;
ayarsız), kilit ekranı (yalnız rectangular; altı yerleşim), Control Center (New Memory,
Scan) ve saat (yalnız rectangular). Uygulama Stack değiştikçe App Group'a bir anlık
görüntü yazar (`StackWidgetSnapshot`), widget'lar yalnız onu okur. Öncelik sırasıyla:

1. ~~**Tek kayda dokununca o kaydı aç.**~~ Yapıldı (11 Aralık 2026): kayıt kimliğini
   taşıyor; medium, large ve extraLarge'da her hücre kendi kaydını açar
   (`mindrop://memory/<id>`), tek kayıt gösteren widget (small, tek kayıtlı kilit ekranı)
   o kaydı, birden çok gösteren hücre dışında Stack'i açar. Saat widget'ı Stack'te kaldı.
   Ana ekrana widget koyup dokunmak simülatörde denenmedi; bağlantının açtığı ekran denendi.
2. ~~**Kilit ekranına inline ve circular aileleri.**~~ Yapıldı (11 Aralık 2026): ayrı
   "Stack at a Glance" widget'ı. Inline `C24 · gate`; circular Stack sırasında ilk kısa
   (tek satır, en çok 5 karakter) değer, yoksa Stack simgesi ve sayısı, Stack boşsa yeni
   kayıt düğmesi. Saatte inline, circular ve corner eklendi (Stack'i açar). Kural
   `StackWidgetGlance`, testli. Kilit ekranına ve kadrana yerleştirip görmek denenmedi.
3. ~~**Geçici kayıtlarda geri sayım.**~~ Yapıldı (11 Aralık 2026): son 24 saatte sistem
   zamanlayıcısı; ana ekranda keyword'ün karşısında, kilit ekranında tek kayıtta değerin
   altında, saatte keyword'ün yanında. Zaman çizelgesi geri sayımın başladığı ana bir
   giriş ekler. Kural `Record.countdown(at:)`, testli. Stack ekranının önizlemesinde
   görüldü; gerçek widget'ta ve saatte görülmedi.
4. ~~**Akıllı Yığın için önem sinyali.**~~ Yapıldı (11 Aralık 2026): dört widget'ın her
   girişi puan taşır; gösterdiği bir kayıt son gününde 50, son saatinde 100, yoksa 0.
   Zaman çizelgesi son saatin başında bir giriş ekler. Kural `StackWidgetRelevance`,
   testli. Yığının widget'ı gerçekten öne çevirdiği cihazda gözlenmedi.
5. ~~**Widget'tan kopyalama.**~~ Yapıldı (11 Aralık 2026): ana ekran widget'ında her
   kaydın alt köşesinde kopyala düğmesi; uygulama açılmadan değer panoya yazılır. Deney:
   simülatörde widget uzantısından çalışan intent panoya yazabildi. Kopyalanan kayıtta iki
   saniye onay işareti çıkması kodlandı ve kuralı testli, ama simülatörde görünmedi
   (dokunuştan sonra sistem işaretli zaman çizelgesini aldı, eskisini çizmeye devam etti);
   cihazda denenecek. Kilit ekranı ve saatte düğme yok.
6. ~~**Klasör widget'ı.**~~ Yapıldı (11 Aralık 2026): ana ekran widget'ının Edit Widget
   ekranında "Show" ayarı: Stack (varsayılan, eski widget'lar değişmez), General ya da bir
   klasör. Uygulama her değişiklikte klasörlerin en yeni 16 kaydını (hassaslar hariç)
   App Group'a yazar; kural `WidgetFolders` ve `FolderWidgetSnapshot`, testli. Klasör
   widget'ında artı düğmesi yok, arka planı klasörü açar. Simülatörde Ev, Seyahat (boş)
   ve Stack arasında geçilerek görüldü. Tek bir kaydı sabitleyen widget yapılmadı; tek
   kayıtlı bir klasör bugün aynı işi görür.
7. ~~**Kilit ekranı yerleşim kuralını pakete taşı.**~~ Yapıldı (11 Aralık 2026): kapasite,
   satırlar, yazı boyutları, ayraçlar ve geri sayım `LockScreenStackPlan`'da
   (MindropWidgetData), 6 testle; widget yalnız planı çizer, görünüm değişmedi. Anlık
   görüntüyü dört sağlayıcı da `StackWidgetSnapshot.stored()` ile okur. Simülatörde kilit
   ekranına widget eklenemedi; çizim eskisiyle satır satır karşılaştırıldı.

Bilinen sınırlar, iş değil: anlık görüntüyü yalnız ana uygulama yazar, başka cihazdaki
Stack değişikliği uygulama push ile uyanana ya da açılana kadar widget'a yansımaz;
Mac'te ayrı widget uzantısı yok, iPhone widget'ları masaüstünde sistem üzerinden görünür.

### Widget tasarımı

10 Aralık 2026'da simülatörde doğrulandı (iPhone 18 Pro Max, açık görünüm). Ana ekran
widget'ı galeride ve gerçek ana ekranda, kilit ekranı widget'ı Automatic yerleşimde gerçek
kilit ekranında görüldü; öbür beş yerleşim aynı kaynak dosyadan widget'ın gerçek boyutunda
çizdirildi. Yukarıdaki liste widget'ın *ne yaptığını* genişletir; bu liste bugün yaptığını
*daha iyi göstermesini* sağlar. Yeni veri ya da yeni aile gerektirmez.

Ortak ilke: widget bir bakışta okunur. Değer en büyük öğedir, adı hemen yanında durur,
geri kalan her şey (düğme, ayraç, boşluk) ondan daha sessizdir.

**Ana ekran**

1. ~~**Az kayıtta değer büyüsün, adıyla bir arada dursun.**~~ Yapıldı (11 Aralık 2026),
   2 ile birlikte: `StackWidgetTypeScale` (MindropWidgetData, testli) satır yüksekliklerini
   ve yazı boyutlarını birlikte seçer. Kısa değerler sığdıkları en büyük kademeyi alır
   (17–64 pt), uzunlar kalan yeri: en çok 34 pt, kısalardan büyük değil, en az onların
   %55'i. Ad ve değer tek blok, hücrede ortalı. Simülatörde orta boy widget ve Stack
   ekranındaki orta ve büyük önizlemede görüldü; iki kayıtlı büyük widget yalnız testte.
   *Sorun:* büyük widget'ta iki kayıt varken anahtar kelime hücrenin en üstünde, değer en
   altında kalıyor; arası boş ve yazı büyümüyor. En görünür kusur bu: widget boş duruyor
   ve göz adı değerle eşleştirmek için yol kat ediyor.
   *Çözüm:* anahtar kelime ile değer tek blok olur, aralarındaki esnek boşluk kalkar, blok
   hücrede dikeyde ortalanır. Yazı boyutu kayıt sayısına ve hücre yüksekliğine göre seçilir:
   iki kayıtlı büyük widget'ta değer bugünkünün kabaca iki katı çizilir.
2. ~~**Bir satırdaki değerler aynı boyda olsun.**~~ Yapıldı (11 Aralık 2026), 1 ile aynı
   kural: satırdaki her değer aynı kademeyi kullanır.
   *Sorun:* her hücre kendi başına küçülüyor (`minimumScaleFactor`). Galerideki büyük
   örnekte "B17", yanındaki "09:30"dan belirgin biçimde büyük; satır dağınık okunuyor.
   *Çözüm:* boyutu hücre değil satır belirler. Satırın en uzun değerine göre tek bir kademe
   seçilir, satırdaki bütün hücreler onu kullanır. Hücre başına küçültme yalnız son çare
   olarak kalır. 1 ile aynı kural: `StackWidgetMosaic`'in yanında, pakette, testli tek bir
   "yazı kademesi" hesabı ikisini de çözer.
3. ~~**Artı düğmesi sessizleşsin.**~~ Yapıldı (11 Aralık 2026): 26 pt soluk kobalt daire,
   içinde 12 pt kobalt artı; ilk satırın son kutusu düğmeye yer bırakır.
   *Sorun:* 30 pt'lik opak kobalt daire widget'ın en yüksek sesli öğesi, değerlerden önce
   göze çarpıyor. Orta boyda komşu hücrenin köşesine biniyor.
   *Çözüm:* soluk kobalt zemin üstünde kobalt simge, biraz daha küçük. İlk satırın sağ
   kenarında düğmeye yer ayrılır, içerik altına girmez.
4. ~~**Dikey ayraçlar kalksın.**~~ Yapıldı (11 Aralık 2026): sütunlar arasında 8 pt boşluk,
   yalnız satır çizgileri kaldı.
   *Sorun:* satırlar farklı sayıda hücreye bölündüğü için dikey çizgiler satırdan satıra
   kayıyor ve büyük boyda tuğla duvar deseni oluşuyor.
   *Çözüm:* yalnız yatay çizgiler kalır; sütunları boşluk ayırır.

**Kilit ekranı**

5. ~~**Üç kayda kadar anahtar kelime görünsün.**~~ Yapıldı (11 Aralık 2026), ayar olarak:
   Edit Widget'ta "Show Keywords", **varsayılan kapalı** (sahibin kararı), yani bugünkü
   görünüm değişmez. Açıkken ad değerle aynı satırda, yarı boyda ve soluk; Automatic her
   kayda bir satır verir (en çok üç), Grid yalnız değer gösterir. Kural
   `LockScreenStackPlan`'da, testli. Mac'te widget'ın gerçek boyutunda çizdirilerek
   bakıldı (`Design/widget-review/lock-screen-keywords.png`); kilit ekranında görülmedi.
   *Sorun:* widget yalnız değer çiziyor: "C24 18A 412 / B17 09:30". Hangisinin kapı,
   hangisinin koltuk olduğu anlaşılmıyor. Kaydı yeni ekleyen kişi bilir, bir gün sonra
   bakan bilemez.
   *Çözüm:* Single Focus, Stacked, Side by Side ve Priority'de ad değerle aynı satırda
   çizilir: "gate" ince ve soluk, "C24" kalın. Dört ve beş kayıtlık yoğun yerleşimlerde
   (Grid, dolu Automatic) yer yok, onlar yalnız değer göstermeyi sürdürür.
   *Bedeli:* adlı düzen üç kayıt alır, adsız Automatic beş. Varsayılanın hangisi olacağı
   ürün kararı; widget ayarına "Anahtar kelimeleri göster" seçeneği eklemek ikisini de
   açık tutar. Önceki karar adı bilerek göstermemekti; bu madde o kararı değiştirir.
6. ~~**Uzun değer kesilmesin.**~~ Yapıldı (11 Aralık 2026): uzun değerli kare Automatic'e
   düşer (Single Focus iki satır verir); tam satır değerin boyu da plan tarafından sığacak
   şekilde seçilir. Ad açıkken yer yoksa uzun değerin adı çizilmez. `LockScreenStackPlan`,
   testli; Mac'te gerçek boyutta çizdirildi (`Design/widget-review/lock-screen-long-values.png`).
   *Sorun:* sabit yerleşimler değerin uzunluğuna bakmıyor. "Level B2 blue zone 147"
   Side by Side'da "Level…", Grid'de "Level B2…", Priority'de "Level B2 bl…" kalıyor.
   Kesilmiş bir değer işe yaramaz. Yalnız Automatic uzun değere tam satır veriyor.
   *Çözüm:* sabit yerleşimler de Automatic'in genişlik kuralını kullanır; bir değer
   hücresine sığmıyorsa o kare için Automatic yerleşime düşülür. Yukarıdaki 7 ile aynı iş:
   kural pakete taşınınca hem testlenir hem buraya uygulanır.
7. ~~**Side by Side'da hücreler hizalansın.**~~ Yapıldı (11 Aralık 2026): her satırın
   değerleri, hepsinin sığdığı tek boyu kullanır ve taban çizgisine hizalanır.
   *Sorun:* küçülen değer yukarıda kalıyor, yanındaki büyük değerle aynı çizgide durmuyor.
   *Çözüm:* iki hücre tek boyut kullanır ve taban çizgisine hizalanır (ana ekrandaki 2 ile
   aynı ilke).
8. ~~**Single Focus alanı doldursun.**~~ Yapıldı (11 Aralık 2026): ad kapalıyken kısa değer
   genişliğin izin verdiği kadar büyür (52 pt'ye kadar), kalan süre sağda durur (değer
   44 pt); ad açıkken ad değerin üstüne gelir (değer 40 pt). Mac'te gerçek boyutta çizdirildi.
   *Sorun:* tek değer solda duruyor, widget'ın sağ yarısı boş.
   *Çözüm:* değerin üstüne anahtar kelime gelir. Süreli kayıtta sağ tarafa kalan süre
   yazılır (yukarıdaki 3); süresiz kayıtta değer genişliği doldurur.
9. ~~**Sığmayan kayıt belli olsun.**~~ Yapıldı (11 Aralık 2026): kilit ekranında son satırın
   sonunda, ana ekranda son kopyala düğmesinin solunda soluk "+N"; değerler ona yer bırakır.
   Klasörde 16'nın üstündekiler de sayılır. Ana ekran simülatörde, kilit ekranı Mac'te
   çizdirilerek görüldü (`Design/widget-review/lock-screen-hidden-mark.png`).
   *Sorun:* Automatic altı kısa kayıttan beşini gösteriyor, altıncı sessizce düşüyor.
   *Çözüm:* son satırın sonuna soluk bir "+1". Ana ekranda da aynı işaret.

**Sıra.** Önce 1 ve 2 birlikte: tek kural ikisini çözer ve en çok göze batan bunlar. Sonra
5, çünkü kilit ekranı widget'ının anlaşılır olup olmadığını o belirler. Ardından 6 ve 7,
paket taşımasıyla (yukarıdaki 7) aynı değişiklikte. 3, 4, 8 ve 9 küçük işler. Her adım
aynı çizim sayfasıyla önce ve sonra karşılaştırılır; görüntüler `Design/widget-review/`
altında (git'e girmez).

**Bittiğinde.** `docs/assets/devices/` altındaki üç cihaz görseli (ana ekran, kilit ekranı,
saat) eski bir tasarımı gösteriyor: eşit iki sütun, artı düğmesi yok, kilit ekranında
anahtar kelime var. Yeni tasarımla yeniden çekilir (açık, sonra yapılacak).

**Bakılanlar (11 Aralık 2026).** Koyu görünüm simülatörde; renkli ve saydam ana ekran
sahibin cihazında, sorunsuz; iPhone Duo (kapalı, yarı açık, açık) ve iPad (dikey, yatay)
Stack önizlemesinde. **Sonraya bırakılanlar:** saat widget'ı ve StandBy.

**Bilerek olduğu gibi kalan.** Büyük boyda yanında başka kayıtlar olan uzun bir değer, en
küçük yazı boyuna (17 pt) inip yine sığmazsa kesilir. DESIGN.md'deki "uzun değeri kesmek
yerine daha az kayıt göster" ilkesine bugünkü kod uymuyor; sahibin kararıyla şimdilik
değişmiyor (11 Aralık 2026).

### Stack ya da klasör Live Activity olarak

10 Aralık 2026'da konuşuldu, sonraya bırakıldı; 11 Aralık 2026'da yeniden ertelendi. Bugün Live Activity tek kayıt gösteriyor
(P1-6). Fikir: Stack'i ya da bir klasörü tek bir Live Activity olarak göstermek; uzun
basınca içindeki kayıtlar görünür.

**Apple'ın sınırları tasarımı belirler.**
- Kilit ekranı kartı en çok ~160 pt: anahtar kelime ve değeriyle 3–4 satır.
- Uzun basınca açılan görünüm yalnız Dynamic Island'da var; kilit ekranındaki kart uzun
  basınca büyümez, dokununca uygulamayı açar.
- Bir Live Activity en çok 4 KB veri taşır: kısaltılmış değerlerle 8–10 kayıt.
- En çok 8 saat etkin, sonra 4 saat daha kilit ekranında kalıp biter. Sunucusuz arka planda
  yeniden başlatılamaz; uygulama her açıldığında yenilenebilir. Süresiz sabitlenmiş bir
  Stack olmaz.
- Hassas kayıtlar hiç gösterilmez, tek kayıttaki kural gibi.

**Önerilen tasarım: liste Live Activity'si.**
- Kaynak Stack ya da bir klasör: klasör menüsünde "Show as Live Activity", Stack ekranında
  bir anahtar.
- Kilit ekranı: ilk 3–4 kayıt anahtar kelime ve değeriyle, altında "+5 more".
- Dynamic Island kapalı: Stack ya da klasör simgesi ve kayıt sayısı.
- Dynamic Island uzun basınca: 3–4 kayıt ve bir "Sonraki" düğmesi (`LiveActivityIntent`,
  uygulamayı açmadan sayfayı çevirir), böylece taşınan 8–10 kaydın hepsi gezilir. Satıra
  dokununca o kayıt açılır.
- Stack ya da klasöre kayıt eklenince veya çıkınca güncellenir.
- Aynı anda yine tek Live Activity: tek kayıt, Stack ya da klasör; biri açılınca öteki biter.

**Mimari.** `LiveMemoryContent` tek kayıt yerine bir başlık ve satır listesi taşıyacak
şekilde genişler. Hangi kayıtların girdiği, kaç tane ve nasıl kısaltıldığı `LiveMemory`'de,
pakette, testli; ActivityKit yine `MindropLiveActivity` adaptöründe.

**Açık karar.** Önce yalnız Stack mi, yoksa Stack ve klasör birlikte mi.

## Animasyonlar (Lottie)

11 Aralık 2026'daki kod incelemesinden. Amaç: boş ekranlara, hata ekranlarına ve birkaç
özel ana kısa, sakin animasyonlar koymak. Animasyonların ne olacağına biz karar veririz ve
SVG'lerden kendimiz üretiriz; hazır paket kullanılmaz.

**Bugün.** Projede tek bir üçüncü parti paket yok; Lottie ilk olur. Uygulama hareketini
SwiftUI ile çiziyor ve on bir dosyada Hareketi Azalt ayarına uyuyor. Boş ve hata
ekranlarının hemen hepsi sistem simgeli `ContentUnavailableView`. "Mindrop can't open your
memories" ekranı üç yerde kopya (`RootView`, `MindropApp`, `MenuBarPanelView`). Uygulama
hep koyu görünümde çizilir ve beş tema vardır: animasyon koyu zemine göre tasarlanır,
rengini temadan alır.

**Nereye konur.** Öncelik sırasıyla:

| # | Yer | Bugün | Öncelik |
|---|---|---|---|
| 1 | Boş klasör ve boş kategori (`MemoryListView.emptyState`) | "No Memories", klasör simgesi | Yüksek |
| 2 | Sonuçsuz arama | Sistemin hazır arama ekranı | Yüksek |
| 3 | Boş Son Silinenler (`EmptyRecentlyDeleted`) | 96 pt cam daire içinde çöp simgesi | Yüksek |
| 4 | Boş Stack (ana liste, Mac paneli) | Metin ve simge | Orta |
| 5 | Kayıtlar açılamadı (üç kopya) | Uyarı üçgeni | Orta |
| 6 | Klasör paylaşılamadı (`FolderSharing`) | `icloud.slash` simgesi | Orta |
| 7 | Kamera izni kapalı (`ValueScanner`) | Vizör simgesi | Orta |
| 8 | Kayıt bulunamadı (silinmiş Spotlight sonucu) | Bilgi simgesi | Orta |
| 9 | Destekçi teşekkürü (`SupportView`) | Başlık ve metin | Orta |
| 10 | Yedekleme ve geri yükleme beklemesi | `ProgressView` | Düşük |
| 11 | Klasör paylaşımı hazırlanırken | `ProgressView` | Düşük |
| 12 | Yedek yok, içe aktarılacak bir şey yok | Tek satır metin | Düşük |

**Nereye konmaz.**

- Widget, Live Activity ve Control Center: sistem bu yüzeylerde Lottie oynatmaz.
- Saat: lottie-ios'un watchOS desteği yok gibi görünüyor; eklemeden önce doğrulanır.
- "Couldn't save" uyarıları: yedisi de sistem uyarısı, içine görsel girmez.
- Toast'lar ve liste satırları: alan küçük, kaydırma performansı önemli; simge yeter.
- İlk açılış rehberi: `SpotlightGuide` canlı bir Spotlight araması çiziyor ve kullanıcının
  kendi kayıtlarını oynatabiliyor. Lottie bunu yapamaz, dokunulmaz.
- Paylaşım ve eylem uzantıları: bellek sınırı dar, hafif kalır.

**Animasyonlar.** Markanın iki öğesi var: büyüteç ve yanıp sönen imleç. Hepsi bu ikisi ve
"kart" üzerine kurulur; karakter yoktur (aşağıda, Bilerek dışarıda bırakılanlar).

1. **Boş klasör.** Kesik çizgili üç boş kart. Büyüteç üstlerinden sırayla geçer, bir şey
   bulamaz, boş hücreye oturur; imleç yanıp sönerek bekler. *Üretildi.*
2. **Sonuçsuz arama.** Büyüteç sola ve sağa gider, ortaya oturur; camın içinde küçük bir
   soru işareti belirir ve kalır (Hareketi Azalt açıkken yalnız son kare görünür, boş
   büyüteç "sonuç yok" demez). *Üretildi.*
3. **Boş Son Silinenler.** Çöp kutusunun kapağı hafifçe kalkar, içinden bir kart yükselir,
   kapak kartın üstüne oturur; son karede kart görünür kalır. "Hata geri alınabilir"
   mesajını taşır. *Üretildi* (pilot).
4. **Boş Stack.** İki gri kart yukarıdan düşüp arka arkaya dizilir; önde vurgu renginde
   kesik çizgili bir yer çizilir ve davet eder (kullanıcının dolduracağı boş yer vurgu
   rengindedir). *Üretildi.*
5. **Kayıtlar açılamadı.** İki çekmeceli bir dolap. Üst çekmece çekilir, takılır, hafifçe
   sallanır ve yamuk kalır. Kırmızı alarm yok, sakin bir ton. *Üretildi*; yedisi içinde
   en zayıfı, çekme hareketi zor fark ediliyor.
6. **Klasör paylaşılamadı.** Klasörden çıkan çizgi buluta uzanır, yetişemez, geri çekilir.
   İki kişi yerine klasör ve bulut çizildi, çünkü ekran iCloud'dan söz ediyor. *Üretildi.*
7. **Kamera izni kapalı.** Vizör köşeleri iki kez odaklanmayı dener, mercek kaybolur,
   kameranın üstünden bir çizgi geçer (sistemin üstü çizili kamera simgesiyle aynı dil).
   *Üretildi.*
8. **Kayıt bulunamadı.** Dolu kart çizgi çizgi kesik bir çerçeveye dönüşür ve griye döner;
   içinde tek bir anahtar kelime çizgisi kalır, yoksa son kare boş klasörle karışır.
   *Üretildi.*
9. **Destekçi teşekkürü.** İmleç bir kez yanıp söner, kalbe açılır, kalp bir kez atar;
   altı küçük nokta dağılıp solar. Parçalar iki tonda kalır, beş renk konfeti gibi
   duruyordu. Tek sefer oynar. *Üretildi.*
10. **Yedekleme beklemesi.** Kartlar sırayla açık bir kutuya iner. Döngülü tek animasyon;
    11. yerde de kullanılır. Hareketi Azalt açıkken kartın yarı yarıya kutuya girdiği kare
    gösterilir. *Üretildi*; kutu 96 pt'de saplı bir tencereye benziyor, böyle bırakıldı.

12. yer (tek satır metinler) animasyon almaz; oraya en fazla 1. animasyonun durağan son
karesi konur.

**Ortak kurallar.**

- *Süre:* iki üç saniye. Bir kez oynar, son karede durur. Yalnız bekleme animasyonu döner.
- *Renk:* iki ton, temanın açık vurgusu (`keyword` rengi, Cobalt'ta `#B9CAFF`) ve nötr
  gri. Temanın koyu `accent` rengi koyu zeminde çizgi olarak kaybolur (2,95:1). Çizgi ve
  dolgu öğeleri `accent` ya da `neutral` diye adlandırılır, renk çalışma anında temadan
  verilir; tema başına ayrı dosya tutulmaz.
- *Çizgi:* SF Symbols kalınlığına yakın, dolgusuz ya da hafif dolgulu.
- *Teknik sınır:* yalnız şekil, yol kırpma ve dönüşüm. Maske, efekt ve ifade yok. Dosya
  başına 50 KB altı hedeflenir.
- *Hareketi Azalt:* açıkken son kare durağan gösterilir.
- *Erişilebilirlik:* animasyon VoiceOver'dan gizlenir; başlık ve açıklama metni aynı kalır.

**Mimari.** Lottie yalnız uygulama hedefine bağlanır; `MindropCore` paketine girmez, katman
kuralları bozulmaz. Uygulamada tek bir sarmalayıcı görünüm yeter; mantık taşımadığı için
model gerekmez (CLAUDE.md kural 6). Ortak bir boş durum görünümü yazılır; üç kopya hata
ekranı da onunla tek yere iner.

**Üretim.** Animasyonlar kodla üretilir; hazır "metinden Lottie" araçları ve videodan
çevirme kullanılmaz. `Design/lottie/` altında (git'e girmez): `STYLE.md` kuralları tutar
(240×240 tuval, 10 birim çizgi, iki ton, dört yumuşatma eğrisi), `tools/` altındaki Python
üretici pozları, zaman çizelgesini ve Lottie JSON'u tek kaynaktan yazar ve denetler,
`index.html` hepsini tarayıcıda oynatan galeridir. Büyüteç, imleç ve kart tek yerde
tanımlıdır. Her animasyon önce durağan pozlarla, sonra hareketiyle onaylanır; hareketin
hissine izleyerek karar verilir. 11 Aralık 2026'da onu da üretildi (3 ila 15 KB); liste
ve uygulamadaki yerleri `Design/lottie/README.md` içinde.
Hiçbiri henüz uygulamadaki oynatıcıda (lottie-ios) denenmedi; tema rengi değiştirme de
yalnız tarayıcıda görüldü.

**Uygulamaya alma planı.** On dosya hazır, uygulamada henüz hiçbir şey yok. Lottie ile
ilerlenir; aynı dosyalar sitede ve App Store görsellerinde de kullanılabilir. SwiftUI ile
yeniden çizmek yedek yoldur: yalnız 1. adımdaki deneme başarısız olursa dönülür.

1. ~~**Deneme.**~~ Yapıldı (11 Aralık 2026): lottie-ios 4.6.1 (kaynaktan; lottie-spm hazır
   ikili indirdiği için bırakıldı) iPhone/iPad ve Mac uygulamalarına bağlandı.
   `MindropAnimation` boş Son Silinenler'de oynuyor: Core Animation motoru dosyayı doğru
   çiziyor, son kare tasarımdaki 4. pozla aynı, tema rengi çalışma anında veriliyor
   (Kobalt'ta görüldü; temalar kapalı olduğu için öbürleri görülmedi), Hareketi Azalt son
   kareyi hemen gösteriyor. Mac derleniyor. Release ikilisi yaklaşık 4,2 MB büyüdü.
   Görülmedi: gerçek cihazda akıcılık, Mac'te ekran. Plan:
   lottie-ios yalnız uygulama hedefine eklenir (projedeki ilk üçüncü taraf
   paket). Pilot animasyon (Boş Son Silinenler) gerçek ekranında oynatılır. Bakılacaklar:
   tarayıcıdaki görüntüyle aynı mı, tema rengi çalışma anında değişiyor mu
   (`**.accent.Color`), Hareketi Azalt son kareyi gösteriyor mu, beş temada okunuyor mu,
   uygulamanın boyutu ne kadar büyüyor. Mac hedefinde derleniyor mu, ona da bakılır. Saat
   uygulaması kapsam dışı: lottie-ios'un watchOS desteği doğrulanmadı ve oradaki boş
   durumlar tek satır metin.
2. **Dosyaların yeri.** Uygulamaya giren JSON'lar `Mindrop/Resources` altına, git'e alınır.
   Üretici (`Design/lottie/tools`) da izlenen bir klasöre taşınır ki dosyalar yeniden
   üretilebilsin; bugün `Design/` git dışında.
3. **Sarmalayıcı ve ortak boş durum görünümü.** Tek bir animasyon görünümü (ad, döngü,
   Hareketi Azalt karesi, tema rengi) ve başlık, açıklama, düğme taşıyan ortak boş durum
   görünümü. Üç kopya "kayıtlar açılamadı" ekranı bununla tek yere iner.
4. **Boş durumlar:** boş klasör, sonuçsuz arama, boş Son Silinenler (1, 2, 3). Boş Son
   Silinenler (deneme) ve boş klasör ile kategori (11 Aralık 2026, `MemoryListView`
   `emptyState`) ve sonuçsuz arama (`NoSearchResults`; sistem görünümü başka simge
   almadığı için başlık ve açıklama 14 dile çevrilip uygulamanın metni oldu) yapıldı; boş
   klasör ve sonuçsuz arama simülatörde görüldü. 4. adım tamam. 2. ve 3.
   adımlar daha yapılmadı: dosyalar şimdilik elle `Mindrop/Resources/Animations` altına
   kopyalanıyor, ortak boş durum görünümü yok.
5. ~~**Hata ekranları:**~~ Yapıldı (11 Aralık 2026): kayıtlar açılamadı, klasör
   paylaşılamadı, kamera izni kapalı, kayıt bulunamadı (5, 6, 7, 8). Üç kopya "kayıtlar
   açılamadı" ekranı `CantOpenMemories` ile tek yere indi (3. adımın o parçası). Simülatörde
   görüldü: kayıt bulunamadı, klasör paylaşılamadı. Görülmedi: kamera (simülatörde tarayıcı
   yok) ve kayıtlar açılamadı (bozuk bir kitaplık dosyası ister); 5'in uygulamada zayıf
   kalıp kalmadığına bu yüzden bakılamadı.
6. ~~**Kalanlar:**~~ Yapıldı (11 Aralık 2026): boş Stack, destekçi teşekkürü, yedekleme
   beklemesi (4, 9, 10). Bekleme animasyonu döner (`MindropAnimation` `loops`) ve yedek
   ekranlarında ve klasör paylaşımı hazırlanırken dönen göstergenin yerini alır. Mac menü
   çubuğundaki küçük "Stack is Empty" kutusu simgesini korudu. Üçü de simülatörde
   görülmedi (Stack dolu, teşekkür satın alma ister, iCloud Drive yok); bir cihazda ya da
   StoreKit deneme dosyasıyla bakılacak.

Her adımdan sonra simülatörde ekran ekran bakılır; 4. adımdan önce bir gerçek cihazda
akıcılık denenir.

## Hızlı geçici kayıt

Planlandı (11 Aralık 2026), tasarım kararı bilerek ertelendi.

**Bugün olan.** Geçici kayıt var: editörde ve paylaşım formunda Keep satırı (Forever,
1 Day, 1 Week, 1 Month, Until a Date), Save Memory kestirmesinde Keep parametresi. Süre
dolunca kayıt Spotlight'tan düşer, Expired bölümüne iner, 7 gün sonra silinir; bir saat
önce bildirim gelir (P1, 5).

**Eksik olan.** Bir günlüğüne bir şey kaydetmek yavaş:

- Keep satırı formun seçenekler bölümünde ve her seferinde Forever ile açılır.
- Seçilen süre hatırlanmaz; hep geçici kayıt giren biri her seferinde yeniden seçer.
- En kısa adım 1 gün. Otopark, kargo kodu ya da vestiyer numarası için saatlik süre ya da
  "bu gece" yok.
- Saat uygulamasının yeni kayıt ekranında süre seçilemez.

**Hedef.** Süresi belli bir kayıt, normal bir kayıt kadar hızlı girilsin; kullanıcının
alıştığı süre hatırlansın.

**Karar verilmedi: bunun nasıl sunulacağı.** İşe başlanırken düşünülecek. Masadaki
seçenekler, biri seçilmiş değil:

- Süresi önceden seçili ayrı bir "geçici kayıt" girişi (artıya uzun basış, Kontrol
  Merkezi denetimi, Eylem düğmesi).
- Editörde değerin altında tek dokunuşluk süre çipleri.
- Ayarlar'da varsayılan geçici süre.
- Gün içi adımlar (`MemoryLifetime`'a saat ve "bu gece").

**O gün yanıtlanacak sorular.**

- Hız hangi yüzeyde gerekiyor: uygulama, Kontrol Merkezi, widget, saat?
- Hatırlanan şey ne: son seçilen süre mi, ayarlanan bir varsayılan mı?
- Saatlik süre gerekli mi?
- Süre dolunca bugünkü gibi 7 gün Expired'da mı bekler, yoksa bu kayıtlar hemen mi
  silinir?

**Şimdiden belli olan sınırlar.** Normal editör kendiliğinden geçici açılmaz: dün seçilen
"1 Day" yüzünden bugünkü IBAN'ın sessizce bir günlük olması kabul edilemez. Süre kuralları
`MindropDomain`'de kalır ve test edilir; hatırlanan tercih pakette küçük bir türde durur,
görünümde değil.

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

Maskot ya da karakter (11 Aralık 2026). Animasyonlar için bir karakter düşünüldü (canlanan
büyüteç, hafıza balığı, düğümlü ip, sincap) ve vazgeçildi: Mindrop sakin bir araç,
animasyonlar nesnelerle (büyüteç, imleç, kart) anlatır.

## Kaynaklar

Data Jar, RemSheet, Cheatsheet, Snippety, Drafts ve Here We Note App Store sayfaları;
Anybox incelemeleri (numericcitizen.me, supasidebar.com); TextExpander ve Switching to Mac
pano yöneticisi karşılaştırmaları (2026); MacRumors iOS 26 Notes rehberi; 9to5Mac ve
MacRumors macOS 26 / 26.1 Spotlight yazıları; Gadget Hacks'in Google Keep hatırlatma
haberi; ClickUp Keep vs Notes karşılaştırması.
