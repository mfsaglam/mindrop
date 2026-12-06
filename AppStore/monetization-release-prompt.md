# Prompt: Mindrop'u destekleme seçeneği (Mindrop Destekçisi)

Bu dosya, yeni sürüm hazırlanırken bir ajana (ya da ekibe) verilecek talimattır. Aşağıdaki
metnin tamamını prompt olarak kullan.

---

Mindrop'un bir sonraki App Store sürümüne, geliştiriciyi desteklemek isteyenler için isteğe
bağlı bir satın alma ekliyoruz. Başlamadan önce `CLAUDE.md`, `README.md`, `DESIGN.md`,
`AppStore/copy.md` ve `AppStore/Mac/copy.md` dosyalarını oku. Mimari kurallar (`CLAUDE.md` →
"Architecture — the rules") bu iş için de geçerli.

## Amaç

- **Mindrop ücretsiz kalır.** Bugün ücretsiz olan hiçbir özellik ücretli olmaz, limitlenmez,
  gecikmez, kısılmaz. Reklam, takip, veri satışı ve affiliate link yok.
- **Destekçilik bir destek seçeneğidir, ödeme duvarı değil.** Geliştiriciye bir kahve
  ısmarlamak isteyen kullanıcı destekçi olur. Karşılığında birkaç küçük teşekkür alır.
  Destekçi olmayan kullanıcı hiçbir şeyden mahrum kalmaz.
- **Kimse ödemeye zorlanmaz, sıkıştırılmaz.** Kullanıcı destek seçeneğini kendisi arayıp bulur.

## Ad

- Ürünün adı **"Mindrop Destekçisi"** (İngilizce: **"Mindrop Supporter"**). "Plus" adı
  kullanılmaz: premium bir sürüm vaat eder, faydalar ise kasıtlı olarak kozmetik. Diğer
  dillerdeki karşılık her dilde doğal olsun.
- Ayarlar'da zaten web sitesindeki yardım sayfasına giden bir **"Support"** bağlantısı var
  (`Mindrop/Features/Settings/SettingsView.swift`). Türkçede "Destek" ile "Destekle",
  İngilizcede "Support" ile "Support Mindrop" yan yana karışır. Önerilen çözüm:
  - yeni satır: **"Destekçi Ol"** / **"Become a Supporter"**
  - mevcut bağlantı: **"Yardım"** / **"Help"**

  Metinler onaylandı (6 Aralık 2026): bu adlar, destek ekranının hikâyesi ve düğmeleri.
  Bundan sonraki değişiklikleri önce bana göster.

## Destekçinin küçük faydaları

Faydalar kozmetik ya da "teşekkür" niteliğinde olsun. Kullanımı kolaylaştıran ya da
kullanıcının işini gören hiçbir şey olmasın. Liste:

- **Alternatif uygulama ikonları.**
  - **Uygulandı, kapalı duruyor.** Beş destekçi ikonu: Fildişi (ters çevrilmiş marka),
    Grafit, Okyanus, Erik ve Kehribar; son dördü temalarla aynı adı ve rengi taşır. Her biri
    `Mindrop/Resources/mindrop_icon_<ad>.icon` paketi: `mindrop_icon.icon` ile aynı SVG,
    yalnızca `icon.json`'daki renkler farklı, kendi koyu görünümüyle. iOS hedefinin
    `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` listesinde; Mac hedefinden hariç.
    `AppIcon` (`MindropTheme`) listeyi ve `setAlternateIconName` adlarını tutar. README
    "Themes and app icons" ve `DESIGN.md` → "Alternatif ikonlar" ayrıntıları anlatır.
  - Tema ve ikon ayrı seçilir: ikon değişince iOS bir uyarı gösterir, tema seçimi ikonu
    kendiliğinden değiştirmemeli.
  - iPhone ve iPad'de seçilebilir. Mac menü çubuğu uygulamasında Dock ikonu olmadığı için
    orada gerekmez; saat Kobalt'ta kalır.
  - Destekçi ile yapılacak: seçiciyi destek ekranına taşı; ikon adları için 15 dilde metin.
- **Uygulama temaları.**
  - **Uygulandı, kapalı duruyor.** Kobalt (varsayılan) ile dört destekçi teması: Grafit,
    Okyanus, Erik ve Kehribar. Paletler `MindropTheme` paket hedefinde, kontrast kurallarıyla
    birlikte testli. `SupporterPerks.isEnabled` release derlemelerinde `false`: herkes Kobalt
    görür. Debug derlemelerinde açık ve seçim destek ekranında yapılır; README
    "Themes" ve `DESIGN.md` → "Temalar" ayrıntıları anlatır.
  - Kapsam (karar verildi): iPhone ve iPad uygulamasının ekranları ve Ana Ekran widget'ı.
    Kilit Ekranı widget'ı sistemin renklerini kullandığı için, Mac paneli, uzantılar ve
    saat bu sürümde tema almaz.
  - Kilit ve iade kuralı uygulandı (`SupportModel`): yalnızca destekçi seçebilir; iade
    olunca kayıtlı seçim Kobalt'a döner. `ThemeSetting.effective` kuralına destekçi durumu
    eklenmedi, gerek kalmadı: destekçi olmayanın kayıtlı seçimi zaten Kobalt.
  - Destekçi ile yapılacak: seçiciyi destek ekranına taşı (`SupportModel.chooseTheme`).
    Tema adları için 15 dilde metin gerekir; bugün yalnızca Debug'da, çevrilmeden
    görünüyorlar.
- **Ayarlar'da bir teşekkür kartı.** "Mindrop'u destekliyorsun, teşekkürler" gibi sade bir
  durum ve destekçi işareti.
- **TestFlight beta erişimi: yok (karar verildi).** Destekçilere TestFlight bağlantısı
  gösterilmez; faydalar tema, ikon ve teşekkür kartıyla sınırlı.

İkon ve tema seçicileri yalnızca destek ekranının içinde durur. Destekçi olmayan kullanıcı
Ayarlar'da kilitli seçenekler görmez. Destek ekranında ise ikisini de etkin olmayan bir
önizleme olarak görür (karar verildi): görmek satın almaya teşvik eder.

Listeyi genişletme. Yeni bir fayda önermek istersen önce bana sor. Yanıt hep şu soruya göre
verilecek: "Bu, destekçi olmayan kullanıcıya bir şeyin eksik olduğunu hissettirir mi?" Evet
ise olmaz.

## Ürün ve fiyat (son karar benim)

- **Tek ürün: Mindrop Destekçisi, tek seferlik satın alma (non-consumable).** Abonelik yok.
- **Önerilen fiyat: $4.99**, "bir kahve" mertebesinde.
- Universal Purchase: iPhone, iPad, Mac ve Watch'ta aynı satın alma. iOS ve Mac uygulaması
  aynı paket kimliğini (`mfsaglam.Mindrop`) kullandığı için bu kendiliğinden geçerli.
- Aile Paylaşımı açık.
- Türkiye ve düşük alım gücü olan bölgelerde fiyatı Apple'ın otomatik eşdeğerine bırakma.
  Elle önerilecek fiyatları listele.
- **"Bir kahve daha" (consumable) bu sürümde yok.** Tek ürün hem App Review'u hem testi
  sadeleştirir. İleride düşünülebilir.
- App Store Small Business Program'a başvurulduğunu kontrol et (komisyon %15). Bu hesap
  tarafında; koddan doğrulanamaz, bana sor.

**Hazırlandı (6 Aralık 2026), App Store Connect'e girilmedi:** `AppStore/in-app-purchase.md`
formları sırasıyla anlatıyor. İçinde ürün, elle fiyat önerileri (Türkiye ₺149.99 ve sekiz
ülke daha), 15 dilde ad ve açıklama, inceleme ekran görüntüsü
(`AppStore/InAppPurchase/review-screenshot.jpg`, Debug'da `--supporter-offer` ile alındı)
ve cihazda test listesi var. `.storekit` açıklamaları 45 karakter sınırına göre
kısaltıldı. Fiyat onaylandı (6 Aralık 2026): $4.99 ve önerilen elle fiyatlar. Small
Business Program'a kayıt hâlâ yanıt bekliyor.

## Kullanıcı destek seçeneğini nerede görür

- **Ayarlar'da her zaman görünen bir "Destekçi Ol" satırı.** Satın alma, faydaların kısa
  listesi, ikon ve tema seçimi ve "Satın Alımları Geri Yükle" burada.
- **"How Mindrop Works" ekranının sonunda tek bir satır** olabilir. Önce sor.
- **Mac: sonraki bir sürümde (karar verildi).** Temalar Mac paneline sonra eklenecek. Bu
  sürümde Mac'te Mindrop Destekçisi'nden hiçbir şey yok: satın alma, teşekkür kartı ya da
  tema seçimi yok ve Mac uygulaması StoreKit bağlamıyor. Universal Purchase sayesinde
  iPhone'da yapılan satın alma o gün Mac'te de geçerli olacak. Seçili tema cihaza özel
  (App Group'ta duruyor); Mac'in iPhone'daki seçimi izlemesi istenirse iCloud ile
  eşitlemek gerekir. O sürümde bunu ya da Mac'e kendi seçicisini önce sor.
- **Kendiliğinden açılan ödeme ekranı yok.** Açılışta, kayıt sırasında, bir özelliğe
  dokunurken ya da tanıtımda destek ekranı çıkmaz.
- İleride çok nazik, tek seferlik bir hatırlatma düşünülebilir. Örneğin 50. kayıttan sonra
  bir kez, kalıcı olarak kapatılabilir. Bu sürümde yapma, yalnızca uygunsa öner.
  `AppReviewPrompt` ile asla aynı anda çıkmamalı.
- Destek ekranının tasarımı `DESIGN.md` ve `skills/mindrop-design` ile uyumlu olsun.
  Karanlık desen yok:
  - Suçluluk duygusu uyandıran metin yok ("Ücretsiz kullanmaya devam et…" gibi).
  - Sahte aciliyet yok.
  - Fiyat ve "tek seferlik" ifadesi açık.
  - Kapatma her zaman görünür.

## İade ve Aile Paylaşımı iptali

- Destekçi durumu geri alınır, ikon ve tema seçicileri kilitlenir.
- **Seçili ikon değiştirilmez.** `setAlternateIconName` yalnızca uygulama ön plandayken
  çalışır ve sistem uyarısı gösterir; arka planda sessizce sıfırlanamaz. İkon kullanıcı
  kendisi değiştirene kadar kalır.
- **Seçili tema varsayılana döner**, çünkü uygulama içinde ve uyarısız değiştirilebilir.
  Farklı bir davranış istersen önce sor.

## Sürümden önce çözülmesi gerekenler

1. **App Store metni (yalnızca iPhone).** `AppStore/copy.md` hâlâ İngilizcede (56. ve 60.
   satırlar) ve Türkçede (108. ve 112. satırlar) "şifreleme yok, Face ID kilidi yok,
   hiçbir şey telefonunuzdan çıkmaz" diyor. 145. satırdaki App Privacy notu da "nothing
   leaves the device" diyor. Oysa artık uçtan uca şifreli iCloud eşitleme, Face ID'li
   hassas kayıtlar ve bağlantı önizlemeleri var. `AppStore/Mac/copy.md` güncel: uçtan uca
   şifrelemeyi doğru anlatıyor; Mac metnine yalnızca destek seçeneği eklenecek. İngilizce
   ve Türkçe iPhone metnini uygulamanın bugünkü haliyle yeniden yaz:
   - "Ücretsiz, reklamsız; dilersen Mindrop Destekçisi olarak geliştiriciyi
     destekleyebilirsin" mesajını açık ve sade ver.
   - Destekçi faydalarını abartmadan yaz.
   - Gizlilik iddialarını README'nin "Privacy" bölümüyle birebir uyumlu yap.

   **Uygulandı ve onaylandı (6 Aralık 2026).** İngilizce ve Türkçe iPhone metni yeniden
   yazıldı: tanıtım metni, açıklama, 1.3 için "Yenilikler" ve inceleme notu. Türkçe metin
   Mac metni gibi "sen" diliyle yazıldı. Mac metnine destek seçeneği eklenmedi, çünkü
   faydalar bu sürümde yalnızca iPhone ve iPad'de; yalnızca ortak "Price" satırı güncellendi.
   3 numaralı ekran görüntüsünün altyazısı ("Tek liste. Klasör yok") yeni ana ekrana artık
   uymuyor.
2. **Web sitesi ve hukuki metinler.** `docs/terms.html` ve `docs/privacy.html` sayfalarına
   isteğe bağlı satın alma, iade (Apple üzerinden) ve geri yükleme bilgisini ekle. App
   Store Connect'teki gizlilik etiketi ("Data Not Collected"), satın alma yalnızca StoreKit
   üzerinden yapılıp hiçbir sunucuya bilgi gönderilmediği sürece doğru kalır; bunu
   koruyacak şekilde uygula ve etiketin son halini bana sor.

   **Uygulandı ve onaylandı (6 Aralık 2026).** `terms.html` 6. bölüm (satın almanın ne
   olduğu, bağış olmadığı, Aile Paylaşımı, geri yükleme, Apple üzerinden iade ve iadede ne
   olduğu), `privacy.html` 7. bölüm (yalnızca StoreKit; geliştiriciye hiçbir şey gitmez) ve
   `support.html`'de bir soru. Etiket: "Data Not Collected" (onaylandı).

**Bu sürüm için engel olmayan: TMDB koşulları.** Film ve dizi araması beklemede
(`TMDBClient.isEnabled` `false`): uygulama TMDB'ye hiç istek göndermiyor ve Ayarlar'daki
TMDB Credits bölümü hiçbir kullanıcıda görünmüyor. İsteğe bağlı bir satın almanın TMDB
açısından "ticari kullanım" sayılıp sayılmadığı ancak özelliği yeniden açmadan önce önemli
olur. Yine de güncel koşullara bak (<https://developer.themoviedb.org/docs/faq> ve TMDB'nin
kullanım şartları) ve bana özetle; ticari lisans gerekiyorsa karar benim. TMDB'yi açma.

## Uygulama: sade ve mimari kurallara uygun

Bu küçük bir özellik. `CLAUDE.md` kural 6'ya uy: tören yok, gereğinden fazla tür yok.

**Uygulandı (satın alma altyapısı):** `SupportPurchasing` portu ve sahtesi,
`StoreKitSupportPurchasing` (`MindropStore`, yalnızca iOS uygulaması bağlar),
`SupportModel` ve testleri, `AppStore/Mindrop.storekit` ve şemadaki referansı, açılışta
başlatma ve iade sonrası Kobalt'a dönüş. README "Mindrop Supporter purchase" anlatır.
**Uygulandı (destek ekranı):** `SupportView`, Ayarlar'da "Destekçi Ol" satırı ve
"Support" bağlantısının "Yardım" olması, seçicilerin Debug bölümünden destek ekranına
taşınması, 15 dilde metinler. Ekranın başında ikimizin fotoğrafı ve Mindrop'un eşimle
birlikte bulunan bir fikirden doğduğunu anlatan metin, "Fatih & Gamze" imzalı. Tema ve
ikon seçimi satın almadan önce etkin olmayan bir önizleme. Fotoğraf eklendi (`SupporterPhoto`),
metinler onaylandı, TestFlight kaldırıldı, Mac sonraki sürüme kaldı.

- **Yeni adaptör hedefi `MindropStore` (+ StoreKit):**
  - StoreKit 2 ile ürünü yükler, satın alır, geri yükler.
  - `Transaction.updates` dinler. İade ve Aile Paylaşımı iptali destekçi durumunu geri
    alabilir.
  - Yeni bir Apple çerçevesi olduğu için ayrı hedef. İç hedefler buna bağımlı olmaz.
- **`MindropCore`:** Satın almayı soyutlayan küçük bir port (örneğin `SupportPurchasing`:
  ürün ve fiyatı, satın al, geri yükle, destekçi mi). Sahte sürümü
  `MindropCore/Tests/MindropCoreTests/Support.swift` içinde olsun.
- **`MindropFeatures`:** Destek ekranının modeli `SupportModel`:
  - ürün ve fiyat
  - satın alma ve geri yükleme durumu
  - hata bayrağı
  - destekçi durumu
  - seçili ikon ve seçili tema, kilit kuralı ve iade sonrası davranış

  Swift Testing ile testli olsun.
- **Uygulama hedefi:**
  - Destek ekranı ve Ayarlar satırı yalnızca çizer ve niyeti iletir.
  - İkon değişimi (`setAlternateIconName`) ince bir çağrı olarak burada kalır.
  - Tema paletleri `MindropTheme` hedefinde durur; ekranlar seçili temayı ortam
    üzerinden okur (`ThemeStyle`).
- **App Group:** Seçili tema zaten widget'ın App Group'unda
  (`group.mfsaglam.Mindrop.widget`) duruyor, çünkü Ana Ekran widget'ı temayı izliyor.
  Destekçi durumu oraya yazılmaz: widget yalnızca uygulamanın kaydettiği seçimi okur, ve
  uygulama destekçi olmayan biri için seçimi Kobalt'a döndürür. Başka bir fayda uzantılara
  ya da saate dokunacaksa önce sor.
- `MemoryRepository` ve `MindropSession`'a yeni sorumluluk eklenmez.
- **StoreKit yapılandırması:**
  - Yerel test için bir `.storekit` dosyası ekle.
  - Ürün kimliği: `mfsaglam.Mindrop.plus` (kullanıcıya görünmez). Değiştirmeden önce sor.
- **Yerelleştirme:** Yeni metinler 15 dilin hepsine girer (İngilizce ve 14 dil) ve
  README'deki "Localization" kurallarına uyar. Teşekkür metni her dilde doğal ve sıcak
  olsun, satış dili olmasın.

## Ölçüm

- Üçüncü taraf analitik ekleme.
- App Store Connect'in satış raporları yeterli.

## Bitti sayılması için

- `DEVELOPER_DIR=/Applications/Xcode-27.2.0.app/Contents/Developer swift test --package-path MindropCore`
  yeşil. `SupportModel` ve sahte port ile testler var.
- iOS ve Mac uygulamaları derleniyor.
- Simülatörde `.storekit` dosyasıyla test edildi:
  - satın alma ve geri yükleme
  - iade (destekçi durumunun geri alınması, seçicilerin kilitlenmesi, temanın varsayılana
    dönmesi)
  - Aile Paylaşımı
  - ikon ve tema seçimi (temalar iPhone'da, iPad'in bölünmüş düzeninde ve Ana Ekran
    widget'ında, açık ve koyu görünümde)
  - satın alma başarısız olduğunda ya da iptal edildiğinde ekranın davranışı
- Destekçi olmayan bir kullanıcının uygulamada hiçbir farkla karşılaşmadığı doğrulandı.
  Ayarlar'daki "Destekçi Ol" satırı ve "Yardım" olarak yeniden adlandırılan bağlantı tek
  fark.
- Üç madde (App Store metni, hukuki metinler, TMDB koşulları) için durum raporu var.
  Çözülmeyen her madde açıkça belirtilmiş.
- README'ye "Mindrop Supporter" bölümü eklendi:
  - amacı: destek, ödeme duvarı değil
  - faydaları
  - satın almanın nasıl doğrulandığı
  - neyin cihaz ya da App Store Connect gerektirdiği
- Fiyat, ürün kimlikleri, ürün adı ve metinleri, ikon ve tema tasarımları ve fayda
  listesindeki her sapma için bana soruldu. Hiçbir şey commit edilmeden veya App Store
  Connect'e gönderilmeden önce onayım alındı.
