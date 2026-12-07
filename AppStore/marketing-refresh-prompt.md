# Prompt: Mindrop'un yeni pazarlama hikâyesi

Bu dosya, pazarlama materyallerini yenileyecek bir ajana verilecek talimattır. Aşağıdaki
metnin tamamını prompt olarak kullan.

---

Mindrop'un App Store metinlerini, App Store görsellerini ve web sitesini tek bir cümlenin
etrafında yeniden kuruyoruz. Uygulamanın kendisi değişmiyor: anlattığımız hikâye değişiyor.
Bu iş hem metin hem görsel üretimi. Önce karar önerileri getirirsin, ben onaylarım, sonra
üretirsin.

## Ana cümle

Sahibinin cümlesi, olduğu gibi:

> Capture ideas and info, then find them when you need. Because sometimes information is so
> valuable and you don't want to lose it.

- **İlk yarı zaten kararlaştırılmış.** `DESIGN.md` → "App Store görselleri" bölümündeki
  **Ana cümle** budur: *capture ideas and info, then find them when you need them*. Bugün
  yalnızca Mac serisinde ve Mac metninde uygulanmış durumda.
- **Yeni olan ikinci yarı: neden.** Bilgi bazen çok değerlidir ve onu kaybetmek istemezsin.
  Her yüzey önce bu iki yarıyı söylemeli: yakala ve bul, çünkü kaybetmek istemezsin.
- **Cümlenin son halini sen önereceksin.**
  - Ham cümle İngilizce açısından cilalanmalı. "when you need" eksik kalıyor ("when you need
    them"). "so valuable and you don't want to lose it" daha kısa ve güçlü söylenebilir.
  - İngilizce için iki ya da üç seçenek getir. Her birinin Türkçe karşılığını yaz: doğal
    Türkçe olsun, çeviri kokmasın.
  - Anlamı değiştirme.

## Başlamadan önce oku

- **Proje kuralları:** `CLAUDE.md` ve `skills/mindrop-design/SKILL.md`.
- **`README.md`:**
  - Ürün davranışının kaynağı.
  - Özellikle şu bölümler: Quick memories, Sensitive memories, iCloud sync and Recently
    Deleted, iCloud Drive backups, Temporary memories, Apple Watch, New Memory from anywhere,
    The Mac: menu bar only, Privacy, Mindrop Supporter purchase.
- **`DESIGN.md`:**
  - Ürün vaadi, Gerçek kullanım örnekleri, Ortak marka dili.
  - Web sitesi (sahneler ve fotoğraf tarifleri dahil).
  - App Store görselleri ve her serinin tarifi.
- **Bugünkü metinler:**
  - `AppStore/copy.md`: iPhone, İngilizce ve Türkçe.
  - `AppStore/Mac/copy.md`: Mac; ana cümleyle yazılmış ilk örnek.
  - `AppStore/website.md`.
- **Satın alma:** `AppStore/monetization-release-prompt.md` ve `AppStore/in-app-purchase.md`
  (Mindrop Destekçisi ve onaylanmış metinler).
- **Web sitesi:** `docs/index.html`, `docs/assets/site.css`, `docs/assets/demo.js`.
- **Hukuki sayfalar:** `docs/privacy.html`, `docs/terms.html`, `docs/support.html`.
- **Görsel üretim hattı:** Mac serisinin kaynağı `AppStore/Mac/source/` (HTML ve
  `RenderPage.swift`), betiği `AppStore/Mac/render.sh`.

## Verilmiş kararlar

### Vurgu: önemli bilgiler ve fikirler

Ton bugünkünden biraz daha ağır. Anlatı "kaybetmek istemeyeceğin" bilgilere ve fikirlere
odaklanıyor: aklına gelen bir fikir, verdiğin bir karar, birinin önerdiği bir şey, ileride
gerekecek bir talimat.

Gerçek kullanım örnekleri (`DESIGN.md`) kalır: havaalanında kapı, videoda duyulan film,
bakım adımları. Bunlar küçük ama o an değerli bilgilerdir. Bunlara fikir örnekleri ekle.
Uygulamada bir "Ideas" kategorisi var, ve anahtar kelimesi olmayan hızlı kayıtlar bir fikri
anında yakalamaya uyar. Yeni örnekleri önce bana öner.

"Kaybetmemek" iki anlama gelir. İkisini de yalnızca gerçek özelliklerle karşıla:

- **Unutmamak:**
  - Saniyeler içinde, her yerden kayıt: paylaşım sayfası, Siri, Kestirmeler, Denetim
    Merkezi, Apple Watch, Mac'te ⌃⌘M.
  - Spotlight'ta seçtiğin kelimeyle geri bulma.
  - Yığın ve widget'larla el altında tutma.
- **Veriyi kaybetmemek:**
  - Uçtan uca şifreli iCloud eşzamanlama.
  - iCloud'da tarihli yedekler ve şifreli iCloud Drive yedekleri.
  - 30 gün Son Silinenler.

**Mindrop bir parola yöneticisi ya da kasa değildir.**
- Sıradan bir kaydın değeri Spotlight'ta görünür.
- Hassas kayıt değeri Spotlight'tan çıkarır ve Face ID ile açar, ama ayrı şifreli bir kasa
  değildir (`privacy.html` 3. bölüm).
- "Güvende", "asla kaybolmaz", "kasa", "şifrelerin için" gibi vaatler yok.
- Önemli bilgi vurgusu bu beklentiyi yaratmamalı. Ne zaman gerekiyorsa sınırı açıkça söyle.
  Bugünkü "What it is not" bölümü bunun örneği.

### Uygulama adı

- **Bugünkü durum:**
  - Yayındaki ad: **"Mindrop: Spotlight Lookup"**.
  - App Store adresi: `apps.apple.com/tr/app/mindrop-spotlight-lookup/id6830335852`.
  - `AppStore/copy.md`'deki "Mindrop — Keyword Lookup" yayındaki adla uyuşmuyor: eski bir
    taslak.
  - Uygulama henüz çok kullanıcı çekmedi, ad değişebilir.
- **"Mindrop" sabit kalır.** Ana cümleye uyan **3–5 ad** öner. Her biri için:
  - Ad (en fazla 30 karakter) ve ona uyan alt başlık (en fazla 30 karakter).
  - Neden işe yarayacağı: hangi aramalarda çıkacağı (ASO) ve ana cümlenin hangi yarısını
    taşıdığı.
  - "Spotlight" kelimesi kalacak mı? Arama değerini ve "Spotlight" kelimesini adda tutup
    tutmamayı değerlendir.
  - Türkçe listede ad aynı mı kalacak, yoksa Türkçe bir karşılığı mı olacak? Öner.
  Seçimi ben yaparım.
- **Adın teknik sonuçları:**
  - Ad iOS ve Mac'in ortak kaydına aittir; yalnızca yeni bir sürüm gönderilirken değişir.
  - Adres kısmı yeni adla değişir, uygulama kimliği (`id6830335852`) aynı kalır.
  - Ad yayına girince `docs/index.html`'deki iki App Store rozet bağlantısını ve
    `AppStore/website.md`'yi güncelle.
  - Uygulamanın ana ekrandaki adı (`CFBundleDisplayName`) "Mindrop" kalır.

### Diller

Mağaza metinleri İngilizce (ana dil) ve Türkçe. Görseller yalnızca İngilizce; Türkçe liste
onlara düşer. Web sitesi İngilizce kalır.

### Kapsam

1. **App Store metinleri, iPhone ve Mac, İngilizce ve Türkçe:** ad, alt başlık, tanıtım
   metni, açıklama, anahtar kelimeler ve 1.3 için "Yenilikler". Karakter sınırlarına uy ve
   sayıları yaz.
2. **Görseller:** iPhone (6,9 inç), iPad (13 inç), iPhone Duo, Mac ve Apple Watch serileri.
   Mac serisi ana cümleyle zaten hazırlandı; ikinci yarıya göre gözden geçir.
3. **Web sitesi:**
   - `docs/index.html`'in hikâyesi, başlıkları, meta açıklamaları ve Open Graph metinleri.
   - Gerekirse `support.html`'in giriş metni.

### Değişmeyenler

- **Mindrop Destekçisi:**
  - Açıklamadaki "Ücretsiz, reklamsız" bölümünün olguları ve tonu onaylandı (6 Aralık 2026):
    tüm özellikler ücretsiz; tek seferlik satın alma; teşekkür olarak dört renk ve beş
    ikon; başka hiçbir şey değişmiyor.
  - Bu bölümün sözlerini yeni hikâyeye uydurabilirsin, ama değiştirdiğin hali bana göster.
  - Destekçilik pazarlamada öne çıkarılmaz, görsellerde yer almaz.
  - Görseller varsayılan Kobalt tema ve ikonla çekilir. Destekçi temalarını göstermek
    istersen önce sor.
- **Gizlilik ve hukuk:**
  - App Privacy etiketi "Data Not Collected" kalır.
  - `privacy.html`, `terms.html` ve `support.html`'in hukuki içeriği yeni güncellendi.
    Ad değişmedikçe bunlara dokunma.
  - Her gizlilik iddiası README'nin "Privacy" bölümüyle ve `privacy.html`'le birebir uyumlu
    olmalı.
- **Film ve dizi araması (TMDB) beklemede ve kapalı.** Bu özellik hiçbir yerde anılmaz.
  "film recommendation → Arrival (2016)" düz metin olarak kaydedilmiş bir örnek olarak
  kalabilir.
- **Mac yalnızca menü çubuğunda yaşar.** Dock ikonu ve pencere yok. Mac'te bu sürümde
  Destekçi yok.
- **Ekran görüntüsü kuralları (`DESIGN.md` → App Store görselleri):**
  - Cihaz çerçevesi yok, uygulama ekranından kırpılıp büyütülmüş parça yok.
  - Öne çıkan parça, uygulamanın SwiftUI kodundan nokta nokta aktarılmış, tek başına duran
    bir bileşen olarak vektörle çizilir.
  - Görselin üstünde uygulama adı ya da logo satırı yok.
  - Başlıklar Bricolage Grotesque 700 ile dizilir; palet `DESIGN.md`'dekidir.
  - Başlık ve odak noktası 160 px genişlikte de okunmalı.
  - Mac serisinin HTML → PNG üretim hattını diğer seriler için de kullan.
  - `DESIGN.md`'deki iPhone, iPad, Duo ve Watch tarifleri hâlâ cihaz çerçevesi ve
    "büyüt" anlatıyor. Bunlar bu kurala göre yeniden yazılacak.
- **Web sitesinin iskeleti:** açılış yerleşimi ve Spotlight animasyonu kalır
  (`DESIGN.md` → Web sitesi). Değişen, anlatılan hikâye. Hareketi Azalt açıkken ve
  JavaScript kapalıyken de animasyonun durağan bir örnek gösterdiğini koru.
- **Gerçek uygulama:**
  - Görsellerdeki bileşen ve değerler bugünkü uygulamayla eşleşmeli.
  - iPhone ana ekranı Yığın, Son Kaydedilenler ve Klasörler olarak yeniden kuruldu. `docs/assets`
    altındaki bazı çekimler (`screens/library.jpg` gibi) bundan eski olabilir; kontrol et.
  - Simülatör üçüncü taraf Spotlight sonuçlarını göstermez: gerçek Spotlight ekranı ancak
    fiziksel iPhone'dan alınır.
  - Mac için `--screenshot-demo` modu var (README "The Mac: menu bar only").

## Çalışma sırası ve onay noktaları

Her onay noktasında dur, önerini bana göster ve onayımı bekle. Onaydan önce üretim yapma.

1. **Envanter.** Bugünkü metinleri, görsel serilerini ve web sitesini oku. Yeni hikâyeyle
   çelişen ya da eskimiş her iddiayı ve ekranı listele: dosya, satır, neden.
2. **Onay 1, hikâye:**
   - Ana cümlenin son hali, İngilizce ve Türkçe.
   - 3–5 ad ve alt başlık.
   - Mesaj hiyerarşisi: her yüzeyin ilk cümlesi ve sonra söyleyecekleri.
   - Yeni örnekler (fikir ve önemli bilgi örnekleri, anahtar kelime → değer biçiminde).
   - "Kaybetmemek" vaadini taşıyan özelliklerin listesi.
3. **Onay 2, metin ve kurgu:**
   - iPhone ve Mac App Store metinleri, İngilizce ve Türkçe, karakter sayılarıyla.
   - Her görsel serisi için kare kare kurgu: başlık, alt metin, vurgulanan kelime, gösterilen
     bileşen, örnek veri.
   - Web sitesinin bölüm bölüm yeni metni ve hangi görseli kullandığı.
4. **Üretim.**
   - Görselleri hedef ölçülerde, alfa kanalı olmayan PNG olarak üret.
   - Web sitesini güncelle. `python3 -m http.server 4173 --directory docs` ile masaüstü ve
     mobil genişlikte, açık ve koyu görünümde kontrol et.
   - Bana önizlemeleri göster.
5. **Belgeler.** Verilen her yeni kararı ilgili yere yaz:
   - `DESIGN.md`: ana cümle, seriler, web.
   - `AppStore/copy.md`, `AppStore/Mac/copy.md`, `AppStore/website.md`.
   - Bu dosyaya "Uygulandı" notları.

## Sınırlar

- **Uygulama kodu:**
  - Uygulama kodunu yalnızca görseller için demo verisi ya da çekim modu gerekiyorsa
    değiştir, ve önce sor.
  - Yeni özellik uydurma: her iddia README'ye ya da uygulamanın gerçek davranışına
    dayanmalı.
- **Ton:**
  - Karanlık desen yok. Sahte aciliyet, suçluluk ya da korku yok ("bilgilerini kaybetme
    riski" gibi korkutma dili kullanma).
  - Değer anlatısı sakin ve güven veren bir tonda olsun.
- **Görsel kaynakları:**
  - Yeni fotoğraf ya da yapay zekâ ile üretilmiş görsel kullanmadan önce sor.
  - `DESIGN.md`'deki sahneler ve Nano Banana tarifleri başlangıç noktası.
  - Kullanılan fotoğrafların lisansını kaydet.
- **Onay ve gönderim:**
  - Hiçbir şeyi App Store Connect'e girme.
  - Commit ve push için önce bana sor.

## Bitti sayılması için

- Ana cümle, ad ve alt başlık benim onayımla kararlaştırıldı ve `DESIGN.md`'ye yazıldı.
- iPhone ve Mac için İngilizce ve Türkçe mağaza metinleri:
  - sınırların içinde;
  - her gizlilik iddiası README ve `privacy.html` ile uyumlu;
  - Destekçi bölümünün olguları korunmuş.
- iPhone, iPad, Duo, Mac ve Watch serileri yeni kurguyla, doğru ölçülerde üretildi.
  Kaynakları ve üretim betikleri depoda.
- Web sitesi yeni hikâyeyi anlatıyor. Bağlantıları çalışıyor. Mobilde ve masaüstünde,
  açık ve koyu görünümde kontrol edildi.
- Kalan açık işler listelendi: fiziksel cihazda çekilecek ekranlar, ad yayına girince
  güncellenecek bağlantılar ve onay bekleyen her şey.

---

## Uygulandı (7 Aralık 2026)

Sahip Onay 1'i (ana cümle, ad, örnekler) ve Onay 2'yi ilk taslak olarak onayladı; revizyonlar
beklenir. Hiçbir şey App Store Connect'e girilmedi, commit yok.

- **Ana cümle ve ad:** `DESIGN.md` → App Store görselleri. “Capture ideas and info, then find
  them when you need them. Some things are too valuable to lose.” Ad `Mindrop: Quick Notes &
  Ideas` / `Found in Spotlight when needed` (TR `Mindrop: Hızlı Not ve Fikir` / `Gerektiğinde
  Spotlight'ta bul`); yeni sürümle yayına girer.
- **Mağaza metinleri:** `AppStore/copy.md` (iPhone) ve `AppStore/Mac/copy.md`, İngilizce ve
  Türkçe, karakter sayılarıyla. Destekçi olguları kelimesi kelimesine korundu; “What it is not”
  bölümüne “or a vault” eklendi. “iCloud'da tarihli yedekler” pazarlamadan çıktı: yeni yedekler
  yalnızca şifreli iCloud Drive yedekleri.
- **Görseller:** iPhone (8), iPad (7), Duo (7), Mac (7), Watch (3); kaynak ve `render.sh`
  her serinin klasöründe. Görsel dil (ortalı başlık, kırmızı fırça, koyu ve açılı bileşenler,
  sessiz sayfa) `DESIGN.md`'de.
- **Web sitesi:** `docs/index.html` yeni hikâyeyle; vektör görseller `docs/assets/art/`
  (kaynak `AppStore/Web/`), fırça, “Biz” bölümü ve “Free to use. No subscription.”.
  `support.html`'in yalnızca ilk SSS cevabı değişti. Masaüstünde (1440, 1024) ve telefonda
  (390) kontrol edildi. Eski beş çerçeveli çekim sahibin onayıyla silindi.
- **Uygulama:** Destekçi ekranındaki imza “Gamze & Fatih” oldu (sahibin isteği).

### Açık işler

- Ad yayına girince: `docs/index.html`'deki iki rozet bağlantısı ve `AppStore/website.md`.
- Sahibin onayı bekleyen fırça kelimeleri: iPad 3 “Ideas,”, iPad 4 ve Duo 4 “One folder.”,
  Mac 2 “keystroke.”.
- Watch serisinde üç ekranın saati farklı (18:13, 18:14, kadranda 14:39); watchOS simülatörü
  durum çubuğu saatini sabitlemiyor. Aynı saatte yeniden çekilebilir.
- Mac'te otomatik iCloud Drive yedeği imzalı sürümde bir kez doğrulanmalı.
- Sessiz sayfa (arayüzsüz son kare) App Review 2.3.3'e takılırsa çıkarılır.
- Web: koyu görünüm ayrı bir tema değil (site her zaman kendi koyu/kâğıt bölümleriyle çizilir);
  `privacy.html` §2'deki yedek metni bu işin dışında güncelleniyor (Back Up Now artık iCloud
  Drive yedeği); bu yenileme hukuki içeriğe dokunmadı.
- Gerçek Spotlight ekranı gerekirse yalnızca fiziksel iPhone'dan alınır; bu yenilemede
  gerekmedi (Spotlight satırları vektör).
