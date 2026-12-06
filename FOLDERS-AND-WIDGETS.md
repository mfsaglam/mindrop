# Mindrop klasörleri ve widget’ları

Bu dosya, Mindrop’ta kayıtları düzenleme, türlerine göre kullanışlı detaylar gösterme ve seçili bilgileri iPhone ekranında görünür tutma konusunda konuştuğumuz ürün kararlarını toplar.

## Hızlı kayıt

Anahtar kelimeyi ve değeri girip kaydetmek temel akıştır. Kullanıcı klasör seçmeden kaydederse kayıt varsayılan klasöre eklenir. Klasörü, saklama süresini ve Yığın üyeliğini kayıt sırasında ya da sonradan belirleyebilir. Örneğin havaalanında `gate` ve `21` yazıp hemen kaydedebilir. Kayıt daha sonra Spotlight’ta aynı anahtar kelimeyle bulunur.

## Otomatik kategoriler ve klasörler

- **Kategori**, kaydın türünü belirtir. Wi‑Fi, Bağlantılar ve Kodlar gibi kategoriler otomatik belirlenir. **Medya** film, dizi ve kitapları toplar. Kesinleşen TMDB eşleşmeleri otomatik olarak Medya’ya alınır. Elle seçilen kategori korunur. **Fikirler** kullanıcının kendi düşüncelerini ve planlarını toplar: yapılacak, denenecek ya da yazılacak şeyler, hediye ve iş fikirleri.
- **Klasör**, kullanıcının kendi bağlamını belirtir. Her kayıt tek bir klasöre aittir. Mindrop başlangıçta Genel klasörünü sağlar. Kullanıcı İş, Aile veya Roma Seyahati gibi klasörler oluşturup kayıtlarını bunlara taşıyabilir.
- Standart iPhone’da ve iPhone Duo’nun dış ekranında ana ekran klasör listesidir ve klasöre dokunulunca kayıt ızgarası açılır. iPad, Mac ve iPhone Duo’nun geniş iç ekranında klasörler sol kenar çubuğunda, seçili klasörün kayıtları sağ sütunda görünür. İlk açılışta Genel seçilir. Silinmiş kayıt varsa Son Silinenler de listelenir.
- Kayıtları kategori başlıkları altında göster. iPad ve iPhone Duo’da kayıtlar kart ızgarasında, Mac’te sistem listesinde görünür. Kayıt detayı sağ sütunda açılır ve geri dönünce seçili klasörün kayıtları görünür. Dar iPad penceresinde veya iPhone Duo dış ekrana geçtiğinde düzen tek sütuna iner ve seçili klasör korunur. Örneğin İş klasöründe Wi‑Fi ve Bağlantılar ayrı bölümler olabilir.
- Klasörde Kayıt Seç ile birden fazla kaydı işaretle. Arama sonuçlarından ve filtrelenmiş kategorilerden seçime kayıt ekle. Arama veya kategori filtresi değiştiğinde ya da kaldırıldığında seçimi koru. Seçim menüsünden kayıtları başka bir klasöre taşı, Yığın’a ekle veya onaydan sonra Son Silinenler’e gönder. Seçimin bir bölümü Yığın’a eklenebiliyorsa eklenecek yeni kayıt sayısını menüde göster.
- Özel klasör, bağlam menüsündeki Klasörü Sil eylemi onaylandıktan sonra kaldırılır. İçindeki kayıtlar Son Silinenler’e gider ve buradan geri yüklenen kayıtlar Genel’e döner. Genel, varsayılan klasör olarak korunur.
- Klasör üyeliği olmayan kayıtları Genel’de göster. iCloud eşitlemesi açıksa özel klasörleri, adlarını ve kayıtların klasör üyeliğini cihazlar arasında eşitle. İlk eşitlemede mevcut yerel düzeni kayıt kimliklerini koruyarak aktar. Cihazda bulunmayan üyelik, açıkça Genel’e taşınmış üyelikten ayrı tutulur.

### Klasörleri koleksiyon olarak kullanmak

- **Favori Restoranlarım.** Kullanıcı Google Maps veya Apple Maps’ten bir restoranın paylaşım bağlantısını kaydeder. İster kayıt sırasında ister sonra bu klasöre ekler. Klasörde mekân adlarını listeler, bir kaydı açtığında sakladığı bağlantıyla haritaya gider.
- **İzlemek İstediğim Filmler.** Kullanıcı duyduğu film adını hızlıca kaydeder ve bu klasörde biriktirir. Film adı, uygun olduğunda yıl bilgisiyle birlikte listelenir. Eşleşen yapımın yatay görseli kayıt kartında ve klasörün küçük görsellerinde kullanılabilir.

### Film ve harita detayları

- **Film ve dizi kayıtları.** Beklemede: TMDB eşleştirmesi şimdilik kapalı, uygulama TMDB’ye görsel dahil istek göndermez. Özellik açıldığında: başlıkla veya IMDb bağlantısıyla kaydet. Tek bir sonuç, başlık ve yıl ile ya da IMDb kimliğiyle doğrulanırsa eşleşme otomatik uygulanır. Diğer güçlü adaylar detay ekranında onaya sunulur. Eşleşmede önce TMDB’nin yatay görseli, o yüklenemezse afiş kullanılır. Görseller ve yapım bilgileri kayıt tamamlandıktan sonra yüklenir. [TMDB API kullanım koşulları](https://developer.themoviedb.org/docs/faq)
- **Harita bağlantısı.** Google Maps veya Apple Maps paylaşım bağlantısının işaret ettiği yer güvenilir biçimde belirlenebiliyorsa detayda mekân adını, varsa adresini ve işaretli küçük bir harita önizlemesini göster. Asıl bağlantıyı sakla ve **Google Maps’te aç** veya **Apple Haritalar’da aç** eylemi sun. Konumu çözülemeyen bağlantılarda da aynı açma eylemi kullanılabilir. Küçük harita için konum elde edilebilen kayıtlarda iOS’taki MapKit önizlemesini değerlendir. [MapKit harita görüntüleri](https://developer.apple.com/documentation/mapkit/mkmapsnapshotter) · [Apple Maps bağlantıları](https://developer.apple.com/documentation/mapkit/unified-map-urls) · [Google Maps bağlantıları](https://developers.google.com/maps/documentation/urls/get-started)

## Geçici kayıtlar

**Geçici**, saklama süresi olan kayıtların otomatik göründüğü bir listedir. Kullanıcı mevcut saklama süresi seçeneğinden **7 gün** gibi bir süre belirleyebilir. Liste, her kayıt için *“2 gün kaldı”* gibi kısa bir bilgi gösterebilir.

Örneğin `gate` kaydı aynı anda Roma Seyahati klasöründe ve Geçici listesinde görünür. Süresi dolduğunda Çöp Kutusu’na taşınır ve Spotlight sonuçlarından çıkarılır. Widget’ta gösterilecek bir sonraki kaydı seçerken de süresi dolmuş kayıt atlanır.

## Yığın ve widget’lar

**Yığın**, kullanıcının bir süre gözünün önünde tutmak istediği kayıtların sıralı listesidir. iPhone’da ana ekranın en üstündeki Yığın şeridinin başlığından, iPad ve Mac’te kenar çubuğundan açılır. Örneğin `parking` kaydı Seyahat klasöründen ve Yığın’dan açılabilir. iCloud eşitlemesi açıksa Yığın üyeliği ve sırası cihazlar arasında eşitlenir. Üyelik ve sıra ayrı birleştirilir, böylece bir cihazdan çıkarılan kayıt başka cihazdaki sıralama değişikliğiyle geri gelmez.

- **Yığında Göster** seçeneği yeni kayıt formunda ve kayıt detayında yer alır. Yeni seçimler listenin sonuna eklenir.
- Yığın’a uygun bir kaydın bağlam menüsünde **Yığına Ekle** eylemi **Kopyala**’nın hemen altında yer alır.
- **Kayıt Seç** eylemi, tüm klasörlerdeki uygun kayıtları klasör başlıklarına göre listeler. Kullanıcı arayabilir ve birden fazla kaydı ekleyebilir.
- Yığın’da anahtar kelime küçük, değer belirgin görünür. Kullanıcı sıra değiştirerek önceliği belirler. iPhone ve iPad’de bir satırı sola kaydırınca **Yığından Çıkar** görünür. Tam kaydırma üyeliği hemen kaldırır ve kayıt kendi klasöründe kalır.
- Yığın’da hassas olmayan, süresi dolmamış ve aktif kayıtlar görünür. Bir kayıt yeniden uygun hale gelirse Yığın’daki konumundan açılabilir.

### Widget davranışı

- Widget, düzenin kapasitesine göre Yığın’ın başından uygun kayıtları alır.
- Widget’ın ekrana yerleştirilmesi iOS üzerinden yapılır. Kullanıcı widget’ı ekledikten sonra içeriği Mindrop’tan yönetir. Yenilemenin zamanlamasını iOS belirler. [Widget ekleme](https://support.apple.com/en-us/118610) · [Widget yenileme](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date/)
- Hassas kayıtların değerlerine ve QR kodlarına Mindrop’taki kilit açma akışı üzerinden erişilir. Widget yalnızca hassas olmayan değerleri gösterir.
- Mindrop, sıralı ve uygun Yığın kayıtlarının gösterilecek anahtar kelimesini, değerini ve varsa bitiş tarihini widget’a özel App Group’taki `widget-stack.json` dosyasına yazar. Kilit ekranı ve Ana Ekran widget’ları bu dosyayı okur.
- Kopya değiştiğinde Mindrop dosyayı atomik olarak yeniler ve WidgetKit’ten güncelleme ister. Widget, görünür kayıtların bitiş tarihleri için sıradaki uygun kayıtları timeline’a önceden yerleştirir.

### Ana Ekran widget’ı ve uygulama önizlemesi

Ana Ekran widget’ında değer bir bakışta okunmalı. Bu yüzden orta ve daha büyük boylar kayıtları **mozaik** düzende gösterir: her kayıt, değerinin uzunluğuna göre satırın üçte birini, yarısını ya da tamamını alır. `C24`, `18A` ve `412` gibi 1–4 karakterlik değerler üçte bir hücrede en büyük yazıyla yan yana durur. `EU 42` ve `09:30` gibi 9 karaktere kadar değerler yarım hücreye, daha uzun ve çok satırlı değerler tam satıra yerleşir. Böylece otopark konumu gibi uzun değerler kesilmeden okunur.

Satırlar Yığın sırasıyla dolar. Bir satırda boşluk kalırsa sıradaki ilk sığan kayıt o boşluğa geçer. Kalan boşluk satırdaki hücrelere oranla paylaştırılır. Yer bulamayan kayıtlar o boyda gösterilmez. Yalnızca kayıt içeren satırlar çizilir ve widget’ın yüksekliğini paylaşır: kısa değerli satır kompakt kalır, tam satırdaki uzun değer satır sayısı arttıkça daha fazla yükseklik alır ve sığdığı kadar satıra uzar. Yığın’da tek kayıt varsa orta ve büyük boy da küçük boyun tek kayıt görünümünü kullanır; uzun bir değerin tamamı okunabilir. Anahtar kelime küçük ve kobalt, değer büyük ve kalın görünür. Kural, `MindropWidgetData` içindeki `StackWidgetMosaic` türünde tanımlıdır.

Küçük boy widget, Yığın’daki ilk uygun kaydı gösterir. Kısa değer widget’ın izin verdiği en büyük yazıyla görünür. Çok satırlı bir değerde ilk satır büyük, devamı daha küçük yazıyla altında yer alır.

Orta boy widget iki satırlık mozaikte en fazla altı kayıt gösterir. Örneğin `C24`, `18A` ve `412` üst satırda yan yana durur, otopark konumu alt satırın tamamını kullanır.

Büyük boy widget iPhone ve iPad’de dört satırlık mozaikte en fazla on iki kayıt gösterir. Çok büyük boy widget iPad’de iki sütunda dörder satır kullanır. Okuma sırası önce sol sütunda yukarıdan aşağıya, sonra sağ sütundadır.

Tüm boylar dokunulduğunda Mindrop’ta Yığın’ı açar. Yığın boşsa widget, kayıt seçme eylemini gösterir. Yeni kayıt eklemek her an bir dokunuş uzaklıkta olmalı: Yığın’da kayıt varken her boyun sağ üst köşesinde kobalt bir artı düğmesi durur ve Mindrop’u doğrudan Yeni Kayıt ekranıyla açar. Düğme ilk satırın köşesinin üstündedir. Altındaki hücrenin anahtar kelimesi düğmeden önce biter, değerler ve diğer hücreler yerinde kalır. Ana Ekran’da widget’a uzun basınca açılan menü sisteme aittir, uygulama bu menüye eylem ekleyemez.

Mindrop ana ekranında **Yığın** başlığı, sağında kayıt sayısı ve şevronla, widget mozaiğinin ilk satırını gösteren şeridin üzerinde yer alır. Başlık Yığın ekranını, şeritteki bir hücre o kaydı açar. Yığın boşken **Kayıt Seç** düğmesi doğrudan kayıt seçiciyi açar. Şerit widget’larla aynı mozaik kuralını (`StackWidgetMosaic`) kullanır ama yüksekliği metne göredir; widget’ın gerçek boyundaki önizlemesi Yığın ekranındadır ve boyunu orada seçilen boydan, Ana Ekran’daki widget’tan ya da önerilen boydan alır. Ana Ekran’daki widget’ın boyunu ise kullanıcı seçer, widget kendi boyunu değiştiremez. Uygulamadaki Yığın önizlemesi zeminsizdir, sadece çizgiler, yazılar ve ince bir çerçeve; Yığın kayıt satırları düz kobalt yüzeye sahiptir. Widget kendi gradyanını kullanır.

### Kilit ekranı düzenleri

iPhone’da saatin altındaki dikdörtgen Yığın widget’ı (`accessoryRectangular`) altı düzen sunar. Varsayılan düzen Otomatik’tir. Kullanıcı kilit ekranını özelleştirirken eklenmiş widget’a dokunup **Düzen** alanından seçim yapar. Widget’a normal görünümde dokununca Mindrop’ta Yığın açılır.

Kilit ekranında yalnızca değerler görünür, anahtar kelime yazılmaz. Değerleri kullanıcı kendisi kaydettiği için neyin ne olduğunu bilir; anahtar kelimenin alacağı yer daha büyük değerlere kalır. VoiceOver her değeri anahtar kelimesiyle birlikte okur.

| Düzen | Kapasite | Yerleşim |
| --- | --- | --- |
| Otomatik | En fazla 6 kayıt | Ana Ekran’daki mozaik kuralıyla en fazla iki satır. Kayıtlar tek satıra sığıyorsa tek satırda büyük yazı kullanılır: `C24` ve `18A` yan yana 34 pt, üç kısa değer 28 pt. Bir uzun değer veya dördüncü kısa değer ikinci satırı açar; iki satırda kısa değerler 24 pt, uzun değer tam genişlikte 15 pt. |
| Tek odak | 1 kayıt | Tek değer 40 pt. Uzun değer üç satıra kadar uzar. Örnek değer `C24`. |
| Alt alta | 2 kayıt | İki değer dikey dizilir ve tam genişliği kullanır. `C24` ile `B2 · Mavi · 147` gibi farklı uzunluktaki değerler aynı anda okunabilir. |
| Yan yana | 2 kayıt | Eşit iki sütunda `C24` ve `18A` gibi kısa değerler büyük yazıyla durur. |
| Öncelikli | 3 kayıt | Yığın’ın ilk değeri üstte tam genişlikte ve daha büyük gösterilir. İki kısa değer altta yan yana yer alır. |
| Dörtlü ızgara | En fazla 4 kısa kayıt | İki sütun ve iki satırda kapı, koltuk, oda ve dolap gibi kısa değerler gösterilir. İlk değer 9 karakterden uzunsa üstte tam genişliği kullanır ve altta en fazla iki değer gösterilir. |

Hiçbir düzende tek kayıt varsa Tek odak gibi görünür. Değer sığmazsa önce küçülür; Otomatik’te sığmayan kayıt bir sonraki satıra ya da widget’ın dışına kalır. Taslaktaki `#263554` → `#101522` gradient’i duvar kâğıdını temsil eder. Widget, kilit ekranının sistem görünümüne uyum sağlar. [Apple’ın widget tasarım rehberi](https://developer.apple.com/design/human-interface-guidelines/widgets)

### Apple Watch

Dikdörtgen komplikasyon watchOS 9 ve sonrasında uygun kadranlarda Yığın’ın ilk uygun kaydını gösterir. watchOS 10 ve sonrasında aynı widget, Akıllı Gruplama’da ilk iki uygun kaydı alt alta gösterir. Dokunulduğunda saatteki salt okunur Yığın ekranı açılır.

iPhone, Yığın’daki ilk altı uygun kaydın anahtar kelimesini, değerini ve varsa bitiş tarihini WatchConnectivity üzerinden gönderir. Saat bu kopyayı widget ile aynı App Group’ta saklar ve süre dolumlarını yerelde uygular. Düzenleme ve silmeler en son kopya saate ulaştığında yansır.

### Sonraki seçenekler

- Widget ayarlarında Yığın’ın ilk kaydı ile kullanıcının sabitlediği belirli bir kayıt arasında seçim sunmak.
- Kilit ekranında saatin üstünde kısa tek satır, saatin altında yuvarlak alanda ise `21` gibi birkaç karakter göstermek.
- Kilit ekranının altına veya Denetim Merkezi’ne doğrudan kayıt ekranını açan bir **Yeni kayıt** kontrolü eklemek.

[Yapılandırılabilir widget’lar](https://developer.apple.com/documentation/widgetkit/making-a-configurable-widget) · [Kilit ekranı ve Denetim Merkezi kontrolleri](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system)
