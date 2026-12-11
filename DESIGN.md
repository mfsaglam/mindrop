# Mindrop tasarım dili

## Ürün vaadi

**Mindrop, fikirleri ve bilgileri aklındayken yakalamak ve gerektiğinde geri bulmak için var. Bazı şeyler kaybedilmeyecek kadar değerli.** Bu bir yürüyüşte gelen fikir, duyduğun bir isim, gördüğün bir kod, bir arkadaşın verdiği tarif ya da o anda verdiğin bir karar olabilir. İhtiyaç beş dakika sonra da, bir yıl sonra da ortaya çıkabilir.

- **Kaydet.** Kullanıcı, bilgi hâlâ aklındayken birkaç saniye içinde kaydedebilmeli. Önce ayrıntıyı yazar; isterse sonradan hatırlayacağı bir anahtar kelime ekler. Anahtar kelimesi olmayan hızlı kayıt kendi kelimeleriyle bulunur; bir fikri anında yakalamak için uygundur.
- **Geri bul.** Spotlight ana erişim yüzeyi. Kullanıcı gerektiğinde o kelimeyi arar ve gösterilebilen değeri doğrudan sonuçtan okur. Hassas kayıt Spotlight’ta kilitli anahtar kelime olarak bulunur. Değeri görmek için uygulamadaki mevcut kilit açma akışı kullanılır.
- **Kullan.** Uygulamada kayıt oluşturmak, kategorilere göz atmak, detayları okumak ve kaydın türüne uygun eylemi yapmak kolay olmalı.

Bir kullanım hikâyesi anlatırken kayıt anını, daha sonra hatırlanan kelimeyi ve bulunan değeri birbirine bağla. `parking` → `Level B2 blue zone 147`, `printer ink` → `305XL black` ve `shoe size` → `EU 42` örnekleri uygulamada, web’de ve mağazada aynı anlamı taşıyabilir. Ekran çekimlerinde gerçek kullanım senaryolarını örnek değerlerle göster.

## Gerçek kullanım örnekleri

Bu senaryolar geliştiricinin kendi kullanımından geliyor. Bunları uygulama ekran görüntülerinde, pazarlama metinlerinde ve “Böyle de kullanabilirsin” anlatımında kullan.

- **Havaalanındaki kapı numarası.** Kalkış kapısını gördüğünde `gate` anahtar kelimesiyle `C24` gibi bir değer kaydet. Terminalde yürürken kapıyı hatırlamak istediğinde Spotlight’a `gate` yaz ve kaydettiğin numarayı gör. Bu örnek, birkaç dakika sonra işe yarayan kısa bir bilgiyi anlatır. Görselde anahtar kelimeyi ve kapı numarasını gerçek Spotlight sonucunda göster.
- **YouTube’da duyulan film veya dizi önerisi.** Video oynarken duyduğun adı `film önerisi` ya da `dizi önerisi` gibi aklına gelecek bir kelimeyle kaydet. İzleyecek bir şey aradığında, videoyu hangi gün izlediğini hatırlaman gerekmeden kaydettiğin adı bul. Hızlı kayıt ekranı ile günler sonra çıkan Spotlight sonucunu aynı film veya dizi adıyla bağla.
- **Eşyaların periyodik bakım talimatları.** Kahve makinesi ya da robot süpürge gibi bir eşyanın bakım adımlarını, kılavuz elinin altındayken `kahve makinesi bakımı` gibi bir anahtar kelimeyle kaydet. Haftalar veya aylar sonra bakım yaparken kelimeyi ara ve kaydı açıp adımları oku. Bu örnekte detay ekranı, birden fazla satırı olan bir bilginin nasıl okunup kullanıldığını gösterir.

Pazarlama yenilemesinde (6–7 Aralık 2026, sahibin onayıyla) bu örneklere fikirler ve kaybedilmek istenmeyen bilgiler eklendi. Bütün App Store serilerinde ve web’de aynı veri kullanılır:

| Tür | Anahtar kelime → değer |
| --- | --- |
| Fikir, anahtar kelimesiz | *Story: the lighthouse keeper’s last log entry* (Spotlight’ta “lighthouse” bulur) |
| Fikir | `gift idea` → Linen scarf from the Lisbon market · `talk idea` → Why small notes beat big systems · `name ideas` → Tidewell, Lumen Lane, Northbook |
| Biri verdi | `tiramisu` → Giulia’s way: 3 eggs, 250 g mascarpone, 3 tbsp sugar. Dip the ladyfingers in cold espresso, just a second each. Dust with cocoa and chill overnight. |
| Biri önerdi | `film recommendation` → Arrival (2016) (düz metin kayıt; film araması anılmaz) |
| Karar | `meeting decision` → Launch moved to May 12 |
| Talimat | `water shutoff` → Under the kitchen sink, turn right · `descale sage` → bakım adımları |
| Seyahat (Paris trip klasörü) | `gate` → C24 · `seat` → 18A · `hotel` → Le Petit Jardin · `hotel address` → 9 rue des Gobelins, 75013 Paris · `room` → 412 · `check-in` → From 3 pm |

Türkçe metinlerde aynı örnekler doğal karşılıklarıyla kullanılır (`hediye fikri`, `ana vana`, `film önerisi`, `toplantı kararı`). Parola ya da kapı kodu gibi örnekler pazarlamada öne çıkarılmaz: Mindrop bir parola yöneticisi ya da kasa değildir.

## Ortak marka dili

Yüzeyleri aynı marka işareti, palet, anlaşılır örnekler ve sakin bir görsel hiyerarşi birbirine bağlar. Sıcaklığı web’de kâğıt tonuyla, hızlı erişim hissini ise anahtar kelime ve değerin rahat okunmasıyla ver.

| Karar | Kullanım |
| --- | --- |
| Bricolage Grotesque | Web ve App Store’daki pazarlama başlıklarında **700**, kısa marka açıklamalarında **400** kullan. Web’deki ikincil metinlerin rolü aşağıdaki tipografi bölümünde tanımlıdır. Uygulama ekranları ve Spotlight, platform tipografisiyle çalışır. |
| Kobalt mavisi `#3456D1` | Ana marka rengi. Varsayılan uygulama ikonunun zemini ve pazarlama yüzeylerindeki vurgular. |
| Gece laciverti `#101522` | Ana ekran gradient’inin bitiş rengi, koyu modda sheet zemini ve koyu ikonun zemini. Web’de koyu bölümlerin zemini ve açık bölümlerin metin rengi. |
| Mavi-lacivert `#263554` | Koyu modda ana ekran gradient’inin sol üst başlangıç rengi. |
| Açık kobalt `#B9CAFF` | Gece laciverti zemin üzerindeki koyu mod QI işareti. |
| Mavi-gri `#25324A` | Koyu modda sheet ve form satırlarının zemini. How Mindrop Works ekranındaki Spotlight önizleme paneli de bu tonu kullanır. |
| Sıcak kırık beyaz `#F7F4EC` | Kâğıt hissi veren ikincil web zemini. |
| Fırça kırmızısı `#E5412D` | Pazarlama başlıklarında vurgulanan tek kelimenin arkasındaki fırça darbesi. Üstündeki yazı fildişi `#FCFAF5`. Yalnızca App Store görsellerinde ve web’de; uygulamada kullanılmaz. |

Uygulama ikonunda **büyüteç ve imleç** birlikte QI işaretini oluşturur. Varsayılan görünümde kobalt mavisi `#3456D1` zemin üzerinde fildişi `#FCFAF5`, koyu görünümde gece laciverti `#101522` zemin üzerinde açık kobalt `#B9CAFF` kullan. Büyüteç kalın bir halka ve halkaya bağlı kısa, yuvarlak sapla Q gibi okunur. İmleç benzer kalınlıkta tek bir dikey çizgidir. İki şekli kapsülsüz, birlikte ortalanmış ve ikon genişliğinin yaklaşık %65’ini kaplayacak biçimde yerleştir. Ana ekran boyutunda ikisinin de okunabilirliğini kontrol et. Mevcut sürümü temsil eden görsellerde o sürümün gerçek ikonunu kullan.

Uygulama ikonu, Control Center’daki Yeni Kayıt kontrolü, Mac menü çubuğu, paylaşım uzantıları ve web’deki marka işareti aynı QI çizimini kullanır. Sistem şablonlarında renk ve boşluk platforma göre uygulanır. Ana çizim [Icon Composer SVG katmanında](Mindrop/Resources/mindrop_icon.icon/Assets/01-search-mark.svg) tutulur.

Uygulama içi eylemler ve kategoriler için SF Symbols kullan. Kategorinin simgesi listede, detayda, menüde ve Spotlight sonucunda aynıdır. Kategori renkleri mevcut paleti kullanır. Uygulamadaki renkli kategori kutularında açık zemine siyah, orta ve koyu zemine beyaz simge yerleştir.

## İnce düşünülmüş ayrıntılar

Mindrop’ta özen, kullanıcının tam ihtiyaç duyduğu anda fark ettiği küçük ayrıntılarda hissedilmeli. Bir ayrıntı bilgiyi daha rahat okutabilir, bir eylemin sonucunu anlaşılır kılabilir veya aynı hikâyeyi uygulamadan web’e ve App Store’a taşıyabilir.

- **Uygulama.** Kopyalama eyleminin ardından görünen kısa “Kopyalandı” geri bildirimi kullanıcıya işlemin tamamlandığını söyler. Bir kodda benzer karakterlerin kolay ayırt edilmesi de aynı özenin tipografideki karşılığıdır.
- **Web.** Açılışın altında bir örnek kaydın anahtar kelimesiyle değerini ayıran ince çizgi, hem hızlı okumayı sağlar hem de küçük bir indeks kartını çağrıştırır.
- **App Store.** Başlıkta sözü edilen fayda, altındaki gerçek ekranda bir bakışta görülebilmeli. Bir örnek sonraki görselde devam ediyorsa anahtar kelime ve değer aynı kalmalı.

Bir ayrıntıyı değerlendirirken hangi anda fark edildiğine ve kullanıcıya ne kattığına bak. Özeni küçük ekranda, uzun bir değerle ve bir işlemin hemen sonrasında da kontrol et.

## Uygulama

İlk tasarım çalışması uygulamada yapılacak. Klasör içi ızgara için karar verildi: Ana Ekran widget’ının mozaik dili (aşağıda, “Klasör içindeki kayıt kartları”). iPhone ana ekranının yerleşimi için de karar verildi (aşağıda, “Ana ekran”). Açık kararlar, kategori renginin ağırlığı, kobaltın uygulamadaki rolü ve detay eylemlerinin konumudur. Bunları mevcut davranışları göz önünde bulundurarak değerlendir. iPad ve Mac’te yerleşimi kendi ekran alanına ve platform davranışına göre ele al.

iPhone, iPad ve Mac’te Mindrop’un ana ekranları sistem görünümü açıkken de koyu kobalt paletini kullanır. Klasör içi ve kayıt detayı sol üstte `#263554` ile başlayan ve sağ alta doğru gece laciverti `#101522` tonuna inen gradyanı kullanır. iPhone’un klasör listesi de aynı gradyanı kullanır. Ayarların ve formların zemini gece lacivertidir. Form satırları mavi-gri `#25324A` kullanır. Koyu zemindeki metin, simgeler ve kontroller koyu görünümün kontrast renklerini kullanır. Kayıt kartları ile klasör, Yığın ve Son Silinenler yüzeyleri ortak düz kobalt zemin bileşenini kullanır. Yığın’ın widget önizlemesi bunun dışındadır: zeminsizdir (aşağıda). Opaklık yüzeye göre ayarlanabilir. Köşe yarıçapları tek bir ölçekten seçilir: küçük resim ve rozetlerde **6 pt**, kartın içindeki görsel ve panellerde **12 pt**, kayıt kartı, klasör satırı, Yığın önizlemesi ve Son Silinenler satırında **22 pt**, detaydaki değer kartı ve yanındaki panellerde **32 pt**. Sistem form satırları ve metin alanları platformun kendi köşesini, ikon çizimleri kendi oranını kullanır. [Ölçek](Mindrop/App/PlatformUI.swift) Kategori simgeleri kategori rengini kullanır.

- **Kayıt ekleme.** Anahtar kelime ve değeri girişin odağı yap. iPhone ve iPad’de kayıt formunda anahtar kelime alanının klavyesindeki İleri tuşu odağı değer alanına taşır. Dört karakterden kısa bir anahtar kelimeyle kaydetmeye çalışıldığında Spotlight açıklamasını 1,5 saniye sistem pembesiyle vurgula. Değer boşsa yuvarlatılmış satırın tamamını pembe çerçeveyle işaretle ve kullanıcı bilgi girene kadar çerçeveyi göster. Her geçersiz kaydetme denemesinde uyarı metni ve boş değer alanı kısa süre sağa sola sallanır. Odağı ilk düzeltilmesi gereken alana taşı. Hareketi Azalt açıkken yalnızca renk vurgusu uygulanır. Kullanıcı daha sonra neyi arayacağını kayıt anında anlayabilmeli. Uygulama içinden ve paylaşım menüsünden kaydetme akışlarını göz önünde bulundur. Mevcut otomatik kategorileştirme ve sonradan düzenleme, hızlı kaydın bir parçasıdır.
- **App Store puanlaması.** Uygulamanın Yeni Kayıt ekranında beş başarılı kayıttan sonra, form kapandığında ve uygulama ön plandaysa StoreKit puanlama isteğini planla. Son istekten sonra en az beş yeni kayıt, 120 gün ve yeni bir uygulama sürümü gerekir. Cihazda başarılı kayıt sayısını ve son isteğin tarihini ve sürümünü tut. İsteğin gösterilip gösterilmeyeceğini StoreKit belirler.
- **Klasörler ve kategoriler.** Standart iPhone’da ve iPhone Duo’nun dış ekranında Genel ve özel klasörler tek sütunda görünür. iPad, Mac ve iPhone Duo’nun geniş iç ekranında klasörler solda ve seçili klasörün kayıtları sağda görünür. İlk açılışta Genel seçilir. Kayıt detayı sağ sütunda açılır. Geri dönüldüğünde seçili klasörün kayıtları görünür. iPad penceresi daraldığında veya iPhone Duo dış ekrana geçtiğinde düzen tek sütuna iner ve seçili klasör korunur. Arama, iPad ve Mac’te üst araç çubuğunda yer alır. iPhone Duo’nun dikey araç çubuğunda, iki ekranda da aynı biçimde, Kayıt Seç, Arama ve kobalt Yeni Kayıt yukarıdan aşağı çubuğun altında, başparmağın yetiştiği yerde durur. İç ekran dik tutulduğunda araç çubuğu alt kenardadır: Arama, Kayıt Seç ile Yeni Kayıt arasında açık bir arama alanı olarak görünür, büyütece küçülmez. Kenar çubuğunda seçim vurgusu belirginleştiğinde klasör adı, simgesi ve kayıt sayısı zeminle kontrast oluşturan renge geçer. Klasör satırları standart yazı boyutunda kenar çubuğunda 44 punto yüksekliğindedir. Erişilebilirlik yazı boyutlarında satırlar arasında boşluk bırakılır, iki satıra taşan klasör adı simgenin yanında kendi hizasında kalır. Tek sütunlu iPhone listesi için önerilen ölçüler aşağıdaki görsel önizleme tasarımında yer alır. Kenar çubuğunun tercih edilen genişliği 280 puntodur. iPhone Duo’da sistem bu genişliği menteşeye göre uyarlayabilir. Klasör simgesini, adı ve kayıt sayısını göster. Tek sütunlu listede klasör satırları tek bir grup oluşturur: düz kobalt zemin, yalnızca grubun iki ucunda yuvarlatılmış köşe ve satırlar arasında klasör adından başlayan ince ayırıcı. Her satır grubun kendi parçasını çizer, böylece sıralamak için kaldırılan klasör zeminini de taşır. Klasör simgelerinde aydınlık modda kobalt `#3456D1`, koyu modda `#E0E8FF` kullan. Uygulamanın asıl işi hızlı kayıt olduğundan, tek sütunlu iPhone düzeninde **Yeni Kayıt** alt araç çubuğunda, Arama’nın sağında, başparmağın yetiştiği yerde kobalt vurgulu cam düğme olarak durur. Seçim açıkken gizlenir. Yeni Klasör, ana ekrandaki Klasörler başlığının sağında ikincil eylem olarak durur. iPad’in bölünmüş görünümünde Yeni Kayıt üst araç çubuğundadır. Bölünmüş görünümde Ayarlar solda, Yeni Klasör ve kenar çubuğunu açıp kapatan düğme sağda yer alır. iPhone ve iPad’de tek dokunuş özel klasörü açar, uzun basınca satırın tamamı kayıt kartlarıyla aynı sistem menüsünü açar. Özel klasörün menüsünde Yeniden Adlandır eylemini Klasörü Sil’in üstünde göster. Mac’te bu eylemlere sağ tıklamayla erişilir. Yeniden Adlandır, Yeni Klasör formunu mevcut ad seçili ve giriş alanı odaklanmış olarak açar. Kaydet yalnızca klasörün adını günceller. Onay ekranında klasörün adını ve içindeki kayıtların Son Silinenler’e taşınacağını belirt. Silinmiş kayıt olduğunda Son Silinenler klasör grubunun son satırı olarak, çöp kutusu simgesiyle görünür. iPhone ve iPad’de bu satıra uzun basınca, Mac’te sağ tıklayınca Çöp Kutusunu Boşalt eylemini göster. Eylem, klasör içindeki kalıcı silme onayını açar. Mevcut kayıtlar Genel’de açılır. Klasör içindeki kayıtları kategori başlıkları altında iPhone ve iPad’de kart ızgarasında, Mac’te sistem listesinde göster. iPad’de az kayıtlı kategoriler başlıklarıyla birlikte yan yana dizilir: her kategori kartları kadar geniş bir blok olur ve bloklar okuma sırasıyla satırları doldurur. Bir satıra sığmayan kategori tam genişliğe yayılır. Böylece tek kartlı kategoriler sütunları boş bırakmaz. iPad’de kartın asgari genişliği standart yazı boyutunda 210 pt, iPhone’da 160 pt. Klasör, Yığın ve Son Silinenler başlıkları büyük başlık olarak görünür. iPhone’da klasörden geri gidildiğinde klasör listesine dön. Çok kayıt olduğunda kategori başlıklarının, ikonların, anahtar kelimelerin ve değerlerin taranabilirliğini değerlendir. Kısa kodları, uzun bağlantıları ve gizli değerleri aynı tasarımda dene. Kategoriyi renk ile birlikte ad veya ikonla da belli et. [Klasör kararları](FOLDERS-AND-WIDGETS.md#otomatik-kategoriler-ve-klasörler)
- **Aşağı çekme.** iPhone’da klasörler ekranında, iPhone ve iPad’de klasör içindeki kayıt ızgarası, Yığın ve Son Silinenler en üstteyken aşağı çekiş, içeriğin üzerinde uçları saydamlaşan kobalt bir yay gösterir. Çekiş arttıkça ortası aşağı inip sivrilir ve uçları birbirine yaklaşır. iPhone Duo’nun iç ekranında yay çekilen içeriğin ortasında kalır; kenar çubuğu kapalıyken bu, katlanma yerinin üstüdür. Yay eşikte belirginleşir. Eşikten sonra her ek çekiş yayı biraz daha gerer ve bu değişim gitgide küçülür. Bırakıldığında yay, listenin geri sekmesinden bağımsız olarak toparlanır. Daha yüksek gerginlik, dönüş süresini 95 milisaniyeden 35 milisaniyeye doğru kısaltır. Eşik 156 puntoya kadar çıkar ve kısa pencerelerde kaydırma alanının yüksekliğine uyarlanır. Destekleyen cihazlarda parmak ekrandayken geçilen her tam yüzde adımı tok ve hafif bir haptik darbe verir. Sıfır sessizdir. Darbe şiddeti yüzde 100’e kadar artar ve daha derin çekişte üst sınırda devam eder. Eşik her geçildiğinde daha keskin bir tık gelir ve yakın adımlar kısa süreliğine hafifler. Eşiğin üzerinde parmak kaldırıldığında güçlü, kısa bir fırlatma darbesi gelir. Şiddeti, yüzde 100’ün üzeri dahil, bırakma anındaki çekişten hesaplanır. Eşik üzerinde bırakış ana ekranda Genel’e, klasör içinde o klasöre kayıt eklemek için Yeni Kayıt ekranını açar. Son Silinenler’de kalıcı silme onayı, Yığın’da Kayıt Seç açılır. Son Silinenler boşken bırakış yalnızca geri bildirim verir.
- **Klasör içinde çoklu seçim.** iPhone’da Kayıt Seç eylemini sağ altta, Arama’nın solunda göster. iPad’de tüm kontroller üst araç çubuğundadır: Kayıt Seç, Yeni Kayıt ve Arama ile aynı grupta yer alır. Kategori filtresi araç çubuğunda değil, ızgaranın üstündeki çiplerdedir. iPhone’da arama düğmesini sabit bir boşlukla ayır. Seçim açıkken Kayıt Seç’in yerinde Bitti eylemini göster. Mac’te Kayıt Seç klasör araç çubuğunda yer alır. Seçim işaretini kartın ölçüsünü etkilemeden göster. Arama yaparken veya kategori filtresini değiştirirken seçimi koru. iPhone ve iPad’de seçim açıkken üst araç çubuğundaki Yeni Kayıt düğmesinin yerine seçili kayıt sayısını gösteren işlem menüsünü koy. Klasöre Taşı, Yığına Ekle ve Sil eylemlerini aynı menüde topla. Yığına Ekle’nin yanında Yığın simgesini kullan. Silmeden önce onay iste ve kayıtları Son Silinenler’e taşı.
- **Kayıt menüleri.** iPhone ve iPad’de klasör, arama, süresi dolmuş kayıtlar ve Yığın’da kayıt kartının tamamını Son Silinenler’deki gibi sistem menüsünün açıldığı yüzey olarak kullan. Uzun basınca eylemleri, tek dokunuşta kayıt detayını aç. Mac’te kayıt eylemlerini satır sonundaki üç nokta menüsünde ve sağ tıklamada göster.
- **Detay.** Değeri öne çıkar ve ona uygun eylemi kolay buldur. Wi‑Fi için QR kodu, tek başına bir web adresi için varsayılan tarayıcıda açma, uygun adres ve telefon kayıtları için yol tarifi veya arama gibi mevcut davranışları esas al. Değerin okunması, kopyalanması ve paylaşılması anlaşılır olsun. Kopyala ve Kopyalandı etiketlerinde belirgin biçimde açık düğme zeminlerinde siyah, orta ve koyu tonlarda beyaz kullan. Bölünmüş görünümde alan yeterliyse Kopyala, Paylaş ve kayda özgü eylem birlikte detay sütununun yaklaşık yarısını kaplar. Eylemler değer kartının altındadır. Uzun bir değer onları ekrandan çıkardığında aynı eylemler ekranın altına sabitlenir ve kaydırılan içerik altlarında sistemin kenar efektiyle solar. Değer eylemlerin göründüğü yere kadar kaydırılınca sabit çubuk kaybolur. Kısa değerler, göz atılan bir kod gibi, ekran boyutunda büyük punto kullanır. 120 karakteri aşan veya 60 karakteri aşıp birden çok satıra yayılan değerler okunan bir metindir: talimat ve not gibi metinlerde `title3` normal ağırlık ve 4 pt satır aralığı, kodlarda gövde boyutunda eş aralıklı yazı kullanılır. Yığında Göster satırını aynı genişliğe hizala. Dar pencerelerde ve büyük yazı boyutlarında kontroller için yeterli alan ayır. iPad ve Mac’te detay içeriği en fazla 680 pt genişliğinde ortalanır; uzun metinlerde satırlar okunabilir uzunlukta kalır. Alta sabitlenen eylemler de aynı sütuna hizalanır. Geçici kayıtların kesin bitiş tarihini anahtar kelimenin altında, değer kartından önce göster. Alt satıra süre dolumuna veya kalıcı silmeye kalan zamanı koy. Hassas değerlerin ve QR kodlarının görünürlüğünü mevcut kilit açma davranışına bağla.
- **Ana ekran (iPhone).** Satır içi başlığın altında üç bölüm, üçü birlikte ilk ekrana sığar: Yığın, Son Kaydedilenler ve Klasörler. Bölüm başlıkları `headline` boyutundadır. **Yığın şeridi** widget mozaiğinin yalnızca ilk satırıdır: widget gibi zeminsiz, hücre çizgileri ve açık kobalt çerçeveyle, ama yüksekliği metne göre. Erişilebilirlik yazı boyutlarında her kayıt tam satırdır, en fazla iki. Başlığa (sağında kayıt sayısı ve ok) dokunmak Yığın ekranını, bir hücreye dokunmak o kaydı açar. Uzun basınca Kopyala ve Yığın’dan Çıkar gelir. Yığın boşken şeridin yerinde **Kayıt Seç** satırı durur. **Son Kaydedilenler**, kaydedildiği ana göre (düzenlemeye göre değil) en yeni canlı kayıtların en fazla iki mozaik satırıdır, kopyala düğmeleriyle. Yığın’daki kayıtlar da burada görünür; yoksa Yığın’a eklenerek kaydedilen yeni kayıt ana ekranda görünmezdi. En az üç kayıt olduğunda başlığın sağındaki **Tümü** tüm kütüphaneyi, arama alanı kapalı olarak açar. Kaydedilen kayıt göründüğü yerde 1,6 saniye açık kobalt bir çerçeveyle belirtilir; formun kapanması tek geri bildirim olmaz. **Klasörler** gruptur (yukarıda). Hiç kayıt yokken Yığın ve Son Kaydedilenler yerine Spotlight tanıtımı (`SpotlightGuide`) görünür. Ana ekranda widget’ı gerçek boyunda gösteren önizleme denendi: ekranın %40’ını kaplıyor, klasörleri ekranın altına itiyor ve büyük yazıda metni hücre çizgilerinin üstüne taşırıyordu.
- **Yığın.** Yığın ekranındaki önizleme gerçek widget’ın bu iPhone’daki boyunda çizilir ve Ana Ekran’daki gibi ortalanır, böylece widget’ın keseceği bir değer burada da kesilir. Widget boyları iPhone’dan iPhone’a değişir (iPhone 17’de büyük boy 349,67 × 365, iPhone Air’de 366,67 × 382 pt) ve Apple yeni modeller için tablo yayımlamaz; widget çizildiği her boyu kaydeder, galerideki önizlemeleri de. Henüz çizilmemiş bir boy tahmin edilir. Boyu Yığın ekranındaki seçimle aynıdır; seçim yoksa Ana Ekran’daki Yığın widget’ının boyunu, o da yoksa önerilen boyu alır (aşağıda). Boy değiştiğinde önizleme yumuşak bir geçişle büyür ya da küçülür. Önizlemenin zemini yoktur: sadece hücre çizgileri, yazılar ve açık kobalt `#B9CAFF` %24 opaklıkta 1 pt’lik bir çerçeve. Widget’ın renkli ve saydam Ana Ekran görünümündeki hali budur. Dolu klasör satırları ve kartlar arasında çizgiyle çizilmiş ızgara, kendine ait bir renk olmadan ayrılır; renkli bir blok ekrana yamanmış gibi durdu. Çerçeve, önizlemenin asıl gösterdiği şeyi, boyu okunur tutar. Küçük kobalt anahtar kelimenin altında değer, hücre genişliğine göre büyük ve kalın görünür. Ana ekranda Yığın boşken doğrudan kayıt seçiciyi açan **Kayıt Seç** eylemini göster. iPad ve Mac’te Yığın kenar çubuğunda kayıt sayısıyla görünür. Yığın ekranı widget’ın düzenlendiği yerdir: en üstte seçili boydaki canlı önizleme, hemen altında boy seçici (Küçük, Orta, Büyük; iPad’de Çok Büyük de) ve boyun neden seçildiğini söyleyen not, onların altında Yığın’ın kartları. Önizleme boya göre uzayıp kısaldığı için seçici de onunla birlikte yer değiştirir. Widget’ın o boyda göstermediği kartlar soluk (%40) görünür ve VoiceOver bunu söyler; kart sıralandıkça ya da boy değiştikçe soluk kartlar anında güncellenir. Soluk kartlar her zaman sonda toplanmaz: mozaik, uzun bir kaydın sığmadığı boşluğu ondan sonraki kısa bir kayıtla doldurur. Önizlemenin altındaki not boyun neden seçildiğini söyler: “Ana Ekranında”, “Bu Yığın için önerilen” ya da “Önerilen: Büyük”.
  - **Varsayılan boy.** Kullanıcı bir boy seçmediyse önizleme Ana Ekran’daki Yığın widget’larının en büyüğünün boyunu alır (WidgetKit hangi boyların yüklü olduğunu söyler, hangi sayfada olduğunu söylemez); hiç widget yoksa önerilen boyu. Önerilen boyu seçmek seçimi unutturur: önizleme yeniden Ana Ekran’ı ve Yığın’ı izler. Seçim cihazda saklanır.
  - **Önerilen boy.** Yığın’ın tamamını hiçbir değeri kesmeden gösteren en küçük iPhone boyu; hiçbiri göstermiyorsa büyük boy. Kayıt sayısı tek başına karar vermez: kısa tek kayıt küçük boya, uzun tek kayıt (ör. bir kahve öğütücü notu) orta ya da büyük boya önerilir. Kesilme, mozaiğin kullandığı karakter ve satır sayılarından tahmin edilir. [Boy kuralı](MindropCore/Sources/MindropWidgetData/StackWidgetSize.swift) Yığın’a kayıt seçme eylemi `rectangle.stack.badge.plus` simgesini kullanır; artı simgesi yalnızca yeni kayıt oluşturmak içindir. Uygun kayıtların bağlam menüsünde Kopyala’nın hemen altında Yığına Ekle eylemini göster. Yığın ekranında kayıt seçme, sıralama ve Yığın’dan çıkarma eylemlerini sun. iPhone ve iPad’de Yığın satırını tam sola kaydırmak üyeliği hemen kaldırır ve kayıt kendi klasöründe kalır. [Yığın akışı](FOLDERS-AND-WIDGETS.md#yığın-ve-widgetlar)
- **Ana Ekran widget’ı.** Amaç, değerin bir bakışta okunması. Orta ve daha büyük boylarda kayıtları mozaikte göster: 1–4 karakterlik değer satırın üçte birini, 9 karaktere kadar olan yarısını, daha uzun veya çok satırlı değer tamamını alır. Değer yazısı hücreyle büyür: üçte birde `largeTitle`, yarımda `title`, tam satırda `title3` kalın ve tabular rakamlarla. Anahtar kelime `caption` boyutunda ve kobalt. Satırlar Yığın sırasıyla dolar, boşluğu sıradaki ilk sığan kayıt doldurur ve kalan genişlik hücrelere paylaştırılır. Widget’ta yalnızca dolu satırlar çizilir ve yüksekliği paylaşır: kısa değerli satır 1 pay, tam satırdaki değer tahmini her ek satırı için 0,6 pay daha alır (satır başına yaklaşık 32 karakter, en fazla beş satır). Tek kayıt varsa orta ve büyük boy küçük boyun tek kayıt görünümünü kullanır; kısa değer 60 pt’yi geçmez, uzun değer alan boyunca satırlara yayılır. Uzun değeri kesmek yerine daha az kayıt göster. Küçük boyda Yığın’ın ilk uygun kaydını göster: kısa değer widget’ın izin verdiği en büyük yazıyla, çok satırlı değerin ilk satırı büyük ve devamı altında küçük. Orta boy iki, büyük boy dört satırdır. iPad’de çok büyük boy iki sütunda dörder satır kullanır. Tam renkli görünümde zemin tek tondur: açık modda beyaz `#FFFFFF`, koyu modda `#172033`. Gradient kullanılmaz: iOS widget’ın üstüne kendi parlaklığını zaten koyar ve düz, biraz koyu bir zemin değerleri öne çıkarır. Öne çıkan kayıtların anahtar kelimelerinde açık modda kobalt `#3456D1`, koyu modda açık kobalt `#B9CAFF` kullan. Renkli ve saydam sistem görünümlerinde zemini sisteme bırak. Tüm boylar dokunulduğunda Yığın’ı açar. Sağ üst köşedeki artı Yeni Kayıt ekranını açar: anahtar kelimelerin renginde (koyu modda açık kobalt `#B9CAFF`, açık modda kobalt `#3456D1`) 13 pt kalın bir artı, aynı rengin %20’sindeki 26 pt’lik dairenin içinde. Dokunma alanı 44 pt’dir. Değerlerden önce göze çarpmayacak kadar küçük, devre dışı gibi okunmayacak kadar parlaktır: 30 pt’lik opak daire widget’ın en yüksek sesli öğesiydi, koyu zeminde koyu kobalt artı ise sönük kaldı. İlk satırın son kutusu düğmeye sağdan 32 pt yer bırakır. Sütunları çizgi değil 8 pt boşluk ayırır, yalnız satırlar arasında çizgi vardır. Renkli ve saydam görünümlerde artı ve daire sistem rengine geçer. [Ana Ekran düzenleri](FOLDERS-AND-WIDGETS.md#ana-ekran-widgetı-ve-uygulama-önizlemesi)
- **Kilit ekranı widget’ı.** Saatin altındaki dikdörtgen alanda yalnızca değerleri göster; anahtar kelime yazılmaz, yalnızca VoiceOver’da okunur. Widget’ın rengi kilit ekranına uyum sağlar. Varsayılan düzen Otomatik: Ana Ekran’daki mozaik kuralıyla en fazla iki satır, kayıtlar tek satıra sığıyorsa tek satırda daha büyük yazı. Altı düzen arasından kilit ekranında seçim yapılabilir. Dörtlü ızgarada ilk değer 9 karakterden uzunsa tam genişlikte göster ve altta iki kayda yer ver. Widget’a dokununca Yığın’ı aç. Kilit ekranı ve Ana Ekran widget’ları için kaynak, Mindrop’un Yığın’dan ürettiği salt okunur veri kopyasıdır. [Kilit ekranı düzenleri](FOLDERS-AND-WIDGETS.md#kilit-ekranı-düzenleri)
- **Apple Watch widget’ı.** Uygun saat kadranlarında dikdörtgen komplikasyon ilk uygun kaydı gösterir. Akıllı Gruplama’da ilk iki uygun kayıt alt alta, anahtar kelimeler küçük ve değerler belirgin görünür. Akıllı Gruplama’nın zemini Yığın gradient’ini, komplikasyon kadranın sistem görünümünü kullanır. Widget’a dokunulduğunda saatte tam değerlerin okunabildiği Yığın ekranını aç. [Apple Watch düzenleri](FOLDERS-AND-WIDGETS.md#apple-watch)

### Temalar

Mindrop’un ekranları ve Ana Ekran widget’ı beş paletten birini kullanır. **Kobalt** markanın ve herkesin varsayılanıdır. Diğer dördü Mindrop Destekçisi’ne teşekkürdür ve destekçi özelliği yayınlanana kadar kapalıdır; açıldığında seçim destek ekranında yapılır. Hepsi koyudur, çünkü ekranlar her zaman koyu kalır. Yüzeyler kısık doygunlukta tutulur: kategori simgeleri sistem renklerini kullanır ve hiçbiri zeminde kaybolmamalı.

| Tema | Karakter | Gradyan başı | Zemin | Yüzey | Vurgu | Anahtar kelime | Klasör simgesi |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Kobalt | Marka | `#263554` | `#101522` | `#25324A` | `#3456D1` | `#B9CAFF` | `#E0E8FF` |
| Grafit | Nötr, OLED’de neredeyse siyah; kobalt vurgu | `#2B2D33` | `#0E0F12` | `#24262C` | `#3456D1` | `#B9CAFF` | `#E3E5EA` |
| Okyanus | Serin, petrol mavisi | `#1C4049` | `#08191D` | `#1A3A42` | `#0E7480` | `#9BE4EA` | `#D6F6F8` |
| Erik | Derin mor | `#3B2A55` | `#150E21` | `#30244A` | `#6E45C9` | `#D5C4FF` | `#EEE6FF` |
| Kehribar | Sıcak; setteki tek sıcak ton | `#4A3020` | `#1B110A` | `#3D281B` | `#A8501A` | `#FFCFA6` | `#FFEBDA` |

Ana Ekran widget’ı sistemin görünümünü izler. Zemini tek tondur, gradient yoktur. Açık görünümde her temada beyazdır ve anahtar kelimeler vurgu rengindedir. Koyu görünümde temanın kartlarından biraz koyu bir tondur (Kobalt `#172033`, Grafit `#191A1E`, Okyanus `#11282E`, Erik `#211732`, Kehribar `#291C12`) ve anahtar kelimeler temanın açık anahtar kelime rengindedir. Yeni Kayıt düğmesinin artısı anahtar kelimelerin rengindedir: açıkta vurgu, koyuda açık anahtar kelime rengi. Kilit Ekranı widget’ı, Mac paneli, uzantılar ve saat Kobalt’ta kalır.

Her tema şu eşikleri sağlar ve testler bunu denetler: vurgu üzerindeki beyaz yazı en az 4,5:1; anahtar kelime ve klasör simgesi her yüzeyde en az 7:1; kart üzerindeki ikincil yazı en az 4,5:1; vurgu, zemine karşı Kobalt’ınkinden soluk değil; widget’ın anahtar kelimeleri açık ve koyu görünümde en az 4,5:1. Yeni bir tema da aynı eşikleri sağlamalı; Orman (yeşil) Okyanus’a fazla yakın olduğu ve Finans ile Bağlantı kategorilerinin simgeleriyle çakıştığı için elendi.

### Alternatif ikonlar

iPhone ve iPad’de beş destekçi ikonu var; temalar gibi destekçi özelliği yayınlanana kadar kapalıdır. Hepsi varsayılan ikonun büyüteç ve imleç işaretini aynı çizim ve oranlarla kullanır; yalnızca zemin ve işaret rengi değişir, böylece ikon her renkte Mindrop olarak tanınır. Tek renkli ve gece laciverti ikon yoktur: tek renkliyi iOS’un renkli görünümü, gece lacivertini varsayılan ikonun koyu görünümü zaten verir.

| İkon | Açık: zemin (üst → alt) · işaret | Koyu: zemin (üst → alt) · işaret |
| --- | --- | --- |
| Kobalt (varsayılan) | `#4466DD` → `#3456D1` · `#FCFAF5` | `#263554` → `#101522` · `#B9CAFF` |
| Fildişi | `#FFFDF8` → `#EFEADF` · `#3456D1` | `#263554` → `#101522` · `#FCFAF5` |
| Grafit | `#4A4D55` → `#2B2D33` · `#FCFAF5` | `#2B2D33` → `#0E0F12` · `#E3E5EA` |
| Okyanus | `#1A8D99` → `#0E7480` · `#FCFAF5` | `#1C4049` → `#08191D` · `#9BE4EA` |
| Erik | `#8462D9` → `#6E45C9` · `#FCFAF5` | `#3B2A55` → `#150E21` · `#D5C4FF` |
| Kehribar | `#C4672B` → `#A8501A` · `#FCFAF5` | `#4A3020` → `#1B110A` · `#FFCFA6` |

Grafit, Okyanus, Erik ve Kehribar temalarla aynı adı ve rengi taşır, ama tema ve ikon ayrı seçilir. İşaret zemine karşı açık görünümde en az 5:1, koyu görünümde en az 11:1’dir.

### Destek ekranı

Ayarlar’daki **Destekçi Ol** satırı (destekçi olunca **Mindrop Destekçisi**, dolu kalp) destek ekranını açar; uygulama bu ekranı kendiliğinden hiç açmaz. Ekran bir satış sayfası değil, bir tanışmadır: en üstte, ortada ikimizin yuvarlak fotoğrafı (132 pt). Arkasında, iki yana eğilerek taşan iki yumuşak kart durur (150 × 104 pt, 44 pt köşe, −11° ve 9°): soldaki vurgudan gradyan başına, sağdaki açık anahtar kelime renginden yüzeye iner, böylece tema değişince onlar da değişir. Altında Mindrop’un eşimle birlikte bulduğumuz bir fikirden doğduğunu anlatan kısa metin ve ikimizin adıyla imza. Sonra tema seçimi (temanın gradyanı ve ortasında vurgu rengi olan daireler, seçilen açık anahtar kelime rengiyle halkalanır) ve ikon seçimi (gerçek ikonların küçük görüntüleri). Satın almadan önce ikisi de önizlemedir: başlığın altında ne verdiğini söyleyen bir satır vardır, renkler %85 opaklıkta canlı kalır ve dokunuş bir şey yapmaz; görmek, anlatmaktan iyi tanıtır. Altta fiyatı içinde taşıyan tam genişlikte vurgu düğmesi, altında “tek seferlik, ailenle paylaşılır” notu ve Satın Alımı Geri Yükle. Destekçi için davet cümlesi ve satın alma kalkar, seçimlerin üstüne teşekkür kartı gelir ve seçimler çalışır. Tema seçimi ekranı anında boyar. Suçluluk ya da aciliyet yok; kilit simgesi de yok.

### Bağlantı önizlemeleri — ilk uygulama için alınan kararlar

İlk test sürümü, değeri tek bir URL olan kayıtların **detay ekranında** harita, YouTube ve genel web kartlarını kapsar. Üç örnek de **Bağlantı** kategorisinde kalır. Kullanıcının verdiği anahtar kelime üstte, bağlantının götürdüğü içeriğin önizlemesi mevcut değer kartında görünür. Kartın altında bağlantıya uygun, metni görünür bir açma eylemi yer alır. Kart ve kontroller için uygulamanın mevcut kategori rengini, cam yüzeylerini ve kapsül düğmelerini kullan. Taslaklar içerik yerleşimini örnekler. Renk, düğme biçimi ve kontrast için kaynak çalışan uygulamadır. [Harita taslağı](Design/LinkPreviews/map.jpg) · [YouTube taslağı](Design/LinkPreviews/youtube.jpg) · [Web taslağı](Design/LinkPreviews/web.jpg)

| Kaydedilen bağlantı | Detay kartı | Ana eylem |
| --- | --- | --- |
| Konum · `Pazar buluşması` | Bağlantıdaki hedefin veya bölgenin Apple Haritalar’dan geniş uydu önizlemesi. Yer işareti görüntünün merkezinde, harita etiketleri mümkünse kapalı. Yer adı ve varsa adres veya semt bilgisi haritanın altında okunur. | Harita servisi hedefe yol tarifi açabiliyorsa **Yol tarifi al**. Diğer harita paylaşımları **Haritada aç** ile açılır. |
| YouTube videosu · `Öğütücü ayarı` | Videonun kendi küçük resmi, başlığı, kanal adı ve varsa süresi. | **YouTube’da izle**. URL’de başlangıç zamanı varsa örneğin **03:42’den itibaren izle** yaz ve videoyu kaydedilen andan başlat. İlk aşamada oynatma YouTube’da açılır. |
| Web sayfası · `Yaz tatili rotası` | Alan adı ve sayfa başlığı önde. Sayfanın sunduğu kısa açıklamayı ve küçük önizleme görselini varsa ekle. | **Sayfayı aç** ile kaydedilen URL’yi varsayılan tarayıcıda aç. |

**Tasarım ilkesi.** Kartı seçerken URL’nin işaret ettiği içeriği ve kullanıcının o içeriğe döndüğünde yapmak isteyeceği işi birlikte düşün. Aynı alışveriş sitesindeki bir ürün sayfası ile bir rehber yazısı farklı kartlara karşılık gelebilir. İçerik türü belirlenemediğinde genel web kartını kullan.

**Kart seçimi**

1. Kısa bağlantıda yönlendirme sonrası hedefi incele. Bilinen sağlayıcılarda alan adıyla birlikte yol ve içerik kimliğine bak. YouTube video kimliği video kartını, mağazadaki uygulama kimliği uygulama kartını destekler. Harita bağlantısında belirli bir yer, rota veya sadece görüntülenen bölge arasındaki ayrımı koru. IMDb yapım kimliğinde film, dizi veya bölüm ayrımını sağlayıcı verisiyle doğrula.
2. Diğer sitelerde sayfanın kendi tanımladığı ana içeriği kullan. Örneğin yapılandırılmış veride sayfaya bağlı bir `Product` ve o ürüne ait satış teklifi, ürün kartını destekler. Bir rehberin altında önerilen ürünler veya bir makalenin içine gömülmüş harita, sayfanın ana içeriğini değiştirmez. [Schema.org ana içerik tanımı](https://schema.org/mainEntity)
3. Başlık, görsel veya kullanıcının anahtar kelimesi tek başına özel kart seçtirmez. Kanıt zayıfsa, çelişiyorsa ya da o türe ait kart henüz uygulanmadıysa genel web kartını göster. Bu akış için Apple Intelligence gerekmez. Kayıt kategorisi ve özgün URL, kart seçiminden bağımsızdır.

**Ayrıca tasarlanacak senaryolar.** Uygulama ve ürün bağlantıları da değerlendirilecek. Aşağıdaki yerleşimler tasarım önerisidir.

- **Uygulama bağlantısı.** Mağaza sayfasında uygulama simgesi, ad ve geliştirici öne çıkabilir. Eylem **Mağazada aç** olabilir. Doğrudan bir uygulamanın içeriğine giden bağlantıda eylem o içeriği açmalı.
- **Alışveriş sitesindeki ürün.** Ürün fotoğrafı, ürün adı ve satıcı öne çıkabilir. Eylem **Ürünü aç** olabilir. Fiyat gösterimi ayrıca kararlaştırılmalı; kaydedildiği anda alınan fiyatın güncel fiyat gibi okunması önlenmeli.

**Kopyala** ve **Paylaş** kaydedilen özgün URL’yi, zaman damgası ve diğer parametreleriyle birlikte kullanır. Önizleme alınamazsa kartta okunabilir URL ve açma eylemi görünür. Hassas kayıtlarda mevcut kilit davranışı geçerlidir.

**Önizlemenin hazırlanması.** Kayıt hemen kaydedilir. Mindrop, kayıt kaydedildikten veya bağlantısı değiştirildikten sonra önizlemeyi arka planda hazırlar. Paylaşım menüsünden veya Kestirmeler’den gelen ve önizlemesi eksik olan kayıtlar, uygulama onları gördüğünde hazırlanır. Sonuç beklenirken detayda URL görünür ve açma, kopyalama, paylaşma eylemleri kullanılabilir. Görsel veya açıklama gelmezse mevcut alanlarla daha küçük bir kart göster. Hassas kayıtlarda otomatik dış sorguyu atla. Kullanıcının özgün bağlantısını dışarıda açması mevcut kilit açma akışını izler.

Başlık, açıklama, görsel URL’si ve varsa video süresi ya da harita konumu, kaydın isteğe bağlı önizleme alanında yerel diske yazılır. Uygulama yeniden başlasa da kaydın değeri değişene kadar bu bilgiler kullanılır. Hassas olarak işaretlenen kaydın önizlemesi silinir. Görseller mevcut önbellek kurallarına göre saklanır. Açık olan klasörler önizleme hazırlandıkça güncellenir. Aynı kayıt için süren bir meta veri isteği varsa detay onu kullanır. Başarısız istek, bir dakikalık bekleme süresinin ardından detay açıldığında veya uygulama yeniden etkin olduğunda tekrar denenebilir.

Meta veri hazır olduğunda görsel ayrı yüklenir. Görsel beklenirken kendi boyutunda bir yer tutucu görünür. Sonuç geldiğinde görsel aynı alanda yumuşakça belirir. Hareketi Azalt açıkken görsel doğrudan gösterilir. Görsel alınamazsa kart kalan bilgilerle küçülür.

Apple Haritalar, Google Maps, Waze, Yandex Haritalar, HERE WeGo, OsmAnd ve OpenStreetMap bağlantılarında önizleme, paylaşımda belirtilen hedefi veya bölgeyi temel alır. Yer bağlantısında pinin koordinatı, rota bağlantısında hedefin koordinatı kullanılır. Bölgede kaydedilen harita görünümü esas alınır. Harita görseli, YouTube küçük resmiyle aynı genişlikte ve 16:9 oranında gösterilir. Hedef veya bölge belirlenemediğinde **Haritada aç** kullanılabilir.

**Uygulamada başlangıç noktaları.** Değer kartı, dokunarak kopyalama, kategori rengi ve kapsül eylem grubu detay görünümündedir. Tek başına web adresini algılama ve açma davranışı mevcut eylem kodundadır. Yeni kartı aynı detay akışına bağla. [MemoryDetailView.swift](Mindrop/Features/MemoryDetail/MemoryDetailView.swift) · [MemoryAction.swift](Mindrop/Features/MemoryDetail/MemoryAction.swift)

#### İlk uygulamadan sonra denenecekler

| Deneme | Beklenen sonuç |
| --- | --- |
| Apple Haritalar’dan önce belirli bir yeri, sonra yalnızca bir harita bölgesini kaydet. | Yer kaydında uydu görüntüsü üzerinde ortalanmış pin görünür ve **Yol tarifi al** doğru hedefe gider. Bölge kaydında **Haritada aç** kaydedilen görünümü açar. |
| Aynı YouTube videosunu önce düz bağlantıyla, sonra paylaş menüsünden 3 dakika 42 saniye başlangıç zamanıyla kaydet. | İkisinde de aynı video görseli ve başlık görünür. İkinci kayıtta düğme **03:42’den itibaren izle** der ve videoyu o anda açar. Kopyalanan ve paylaşılan değerler her kaydın özgün URL’sidir. |
| Bir yazıyı görselli ve görselsiz sayfa örnekleriyle dene. İçinde harita veya video bulunan bir yazı da seç. | Kartın odağı kaydedilen sayfanın başlığıdır. Küçük görsel mevcutsa görünür. **Sayfayı aç** yazıya gider. |
| Anahtar kelimeyi `film önerisi` yapıp bir YouTube fragmanı ve ayrı bir IMDb yapım sayfası kaydet. | Fragman video kartını açar. İlk sürümde IMDb sayfası genel web kartıyla kullanılabilir. Aynı fallback, özel kartı henüz uygulanmamış ürün ve uygulama bağlantıları için de geçerlidir. |
| Çevrimdışıyken bir kaydı aç. Bağlantıyı düzenle. Hassas bir URL kaydını kilitliyken aç. | İlk iki durumda güncel URL okunup kopyalanabilir. Hassas kayıtta kilitliyken URL veya önizleme görünmez ve otomatik dış istek yapılmaz. |
| Eski bir kaydı ve paylaşım menüsünden yeni kaydedilmiş bir URL’yi aç. Dar iPhone ekranında, büyük yazıda ve geniş detay sütununda kontrol et. | Her iki kayıt aynı kart kurallarını kullanır. Koyu ve açık görünümde kategori rengi okunur, uzun eylem etiketi erişilebilir ve kapsül düğmeler mevcut yerleşime uyar. |

**Film ve dizi eşleştirmesi.** Beklemede: `TMDBClient.isEnabled` kapalı, uygulama TMDB’ye, görsel sunucularına veya proxy’ye istek göndermez. Aşağıdaki kurallar özellik yeniden açıldığında geçerlidir. Kayıt hemen kullanılabilir. Mindrop yerelde başlık biçimini, varsa yılı ve anahtar kelimedeki film veya dizi ipuçlarını değerlendirir. Ayırt edici uzun başlıklar ipucu olmadan da aranabilir. Tek bir sonuç IMDb kimliğiyle veya başlık ve yılın birlikte tam eşleşmesiyle doğrulanırsa otomatik uygula. IMDb bağlantısının özgün URL’sini koru. `Lord of the Rings Two Towers` gibi kısaltılmış başlıkları onaya sun. Bağlamı açık birden fazla aday varsa en fazla üç sonuç göster ve adayları yıl ve afişle ayırt et. İlk arama boşsa Apple Intelligence, desteklenen cihazlarda başlığı yerelde düzeltebilir. TMDB’de doğrulanan düzeltilmiş sorgular da seçim gerektirir. Hassas kayıtları sorgulama ve sonucu yalnızca aranan kayıt hâlâ güncelse uygula.

İlk sürümde film detayında yapım adını ve süreyi, dizi detayında yapım adını ve toplam bölüm sayısını göster. Sezon ve bölüm listeleri, bölüm adları ve bunlara ait ayrıntılar sonraki bir sürüme bırakılır.

Yatay TMDB görseli detay sayfasında tam genişlikte 4:3 alanı doldurur. Yatay görsel eksikse veya yüklenemezse dikey afiş kare alanı doldurur. Apple Vision cihaz üzerinde öne çıkan yüzleri, yüz bulunamazsa görselde dikkat çeken bölgeyi belirler. Kırpım alanını bu odağa göre kaydır. Odak bulunamazsa yatay görseli ortala ve dikey afişi üst kenara hizala. Dikey afişte odak yeterince yukarıdaysa üst hizalamayı koru. İki görsel de araç çubuğunun arkasından başlar, aşağı çekildiğinde büyür ve alt bölümünde sayfa zeminine doğru kademeli olarak saydamlaşır. Başlık ile süre veya bölüm bilgisi görselin alt kenarına kısmen biner. Uygun şeffaf logo varsa yapım adının yerini alır, yıl ve süre ya da bölüm bilgisi metin olarak kalır. Geçerli önbellek kopyası doğrudan gösterilir. Yeni indirilen logo metin başlığından yumuşak bir geçişle görünür.

Eşleşme ve ayrıntılar kayıt metadatasında saklanır. Afiş, logo ve yatay görsel URL’ye göre ortak görsel önbelleğinde tutulur. [TMDB kurulumu, önbellek ve Xcode Preview](README.md#film-and-tv-lookup)

Görseli olan film ve dizi kayıtları **Action First** düzenini kullanır. Başlığın hemen altında **Fragmanı İzle** ana eylemi yer alır. Kullanılabilir fragman bağlantısı yoksa bu düğme TMDB’de yapım sayfasını açar. Kopyala ve Paylaş aynı sırada ikincil eylemler olarak görünür ve dar alanda bir alt sıraya iner. Ardından anahtar kelime, düzenlenebilir kategori ve uygun kayıtlarda **Yığında Göster** gelir. TMDB’nin sağladığı türleri, yönetmeni veya yaratıcıları ve konu özetini bu kontrollerin altında göster.

**Öneriyi kaldırma.** Tüm öneri türleri bölümün sağ ucundaki ortak Liquid Glass düğmesini kullanır. Öneri görünürken düğmede bir çarpı göster. Kullanıcı kaldırdığında öneriyi hemen gizle ve düğmeyi aynı yerde geri alma okuna dönüştür. Geri alma düğmesi beş saniye görünür. Basılırsa kaldırılan öneri aynen geri gelir, süre dolarsa düğme kaybolur. Kaldırma kaydın değerini veya kategorisini değiştirmez. [Ortak öneri düğmesi](Mindrop/App/SuggestionDismissButton.swift)

Öneri başlığı, düğme ve aday satırları, değer kartıyla aynı 32 pt köşe yarıçapına sahip tek bir cam panelde yer alır. Adayları ince ayırıcılarla böl. Öneri kaldırıldığında sağdaki geri alma düğmesi kendi yüzeyiyle görünür. **Yığında Göster** satırında yalnızca başlık ve anahtar bulunur.

Xcode Canvas’ta **Action First** uygulamanın kullandığı düzeni örnek verilerle gösterir. **Trailer available** anahtarıyla fragman ve TMDB bağlantısı durumlarını karşılaştır. [Action First önizlemesi](Mindrop/Features/MemoryDetail/MediaActionFirstPreview.swift)

### Klasör içindeki kayıt kartları

Klasör içi, arama sonuçları ve süresi dolmuş kayıtlar tek bir **mozaikte** görünür; Ana Ekran widget’ının dilini kullanır. Bölüm başlığı yoktur. Kart genişliği gösterdiği değere göre belirlenir: 5 karaktere kadar olan değer iPhone satırının üçte birini, 16 karaktere kadar olan yarısını, daha uzun veya çok satırlı değer tamamını alır. Kilitli hassas değer, uzunluğu ne olursa olsun yarım genişliktedir; böylece kart değerin uzunluğunu belli etmez. Görselli kart en az yarım genişliktedir. Satır sıradaki kayıtla başlar; boşluğu, widget’taki gibi, sonraki birkaç kayıttan ilk sığan doldurur. Daha ileride kalan kayıt yerinden oynamaz. Dolmayan satır kalan genişliği kartlarına paylaştırır, son satır kartların kendi genişliğini korur. iPad’de bir satıra daha çok üçte bir sığar; erişilebilirlik yazı boyutlarında her kart tam satırdır. iPhone Duo’nun iç ekranında satırlar ikişer ikişer, katlanma yerinin iki yanındaki sayfalara yerleşir; her satır kendi sayfasının genişliğine göre dizilir, böylece katlanma yerindeki boşluk yalnızca menteşe payıdır. Kenar çubuğu açıkken soldaki sayfa dardır ve her satırda tek kart durur; kenar çubuğunu sol sayfa kadar genişletmek denendi, ama sistem bu durumda kenar çubuğunu klasörün üstüne bindiriyor. Kartlar arası boşluk 12 pt. [Mozaik kuralı](MindropCore/Sources/MindropFeatures/MemoryMosaic.swift)

Kartın üstünde kategori simgesi kendi renginde ve anahtar kelime açık kobalt `#B9CAFF` ile `footnote` kalın yazılır; Diğer ve kategorisiz kayıtlarda ve üçte birlik kartta simge gösterilmez, böylece anahtar kelime köşedeki düğmenin yanında yer bulur. Değer altta durur ve yazısı kartla büyür: üçte birde `title` kalın, yarımda `title3` kalın, tam satırda `body` yarı kalın, rakamlar tabular. Hassas kayıtta anahtar kelimenin hemen ardından çizgili göz simgesi gelir; kilit simgesi kullanılmaz, çünkü Kodlar ve PIN’ler kategorisinin simgesiyle karışıyordu. Kodlar ve PIN’ler `#` simgesini kullanır. Süre bilgisi dar kartta yalnızca simge ve süreyle (“3 sa içinde”) gösterilir, VoiceOver tam cümleyi okur. Başlığı olmayan bağlantı, kırpılmış adres yerine sitenin adını ve yolun son parçasını kelimelerle gösterir. Kartın asgari yüksekliği standart yazı boyutunda 92 pt; bir satırdaki kartlar en uzununun boyundadır.

Kartın sağ üst köşesindeki **Kopyala** düğmesi değeri detayı açmadan kopyalar: 28 pt’lik daire, açık kobalt simge ve %16 açık kobalt zemin; görselli kartta %42 siyah zemin ve beyaz simge. Dokunma alanı 44 pt’dir. Kopyalayınca simge 1,5 saniye onay işaretine döner ve başarı haptiği gelir. Kopyalama menüdeki Kopyala’nın kurallarını izler: bağlantıda adres kopyalanır, hassas değer yalnızca bu cihazda ve 90 saniye kalır. Seçim açıkken köşe onay işaretinindir; kilitli hassas değerde ve süresi dolmuş kartta düğme yoktur. VoiceOver düğmeyi okumaz, kartın Kopyala eylemini sunar.

**Yığın’daki kartlar.** Yığın aynı kartı kullanır, ama mozaik yerine her kart tam satırdır: Yığın’ın tek bir sırası vardır ve boşluk dolduran bir mozaik bu sırayı karıştırır, sürükleyerek sıralamayı anlaşılmaz kılardı. Değerin yazı boyu yine uzunluğuna göre seçilir: kısa bir kod büyük, uzun not küçük yazılır. Tam satırda yer olduğundan kategori simgesi kısa değerde de görünür, süre bilgisi de tam yazılır. Yığın’a hassas kayıt girmediğinden Kopyala düğmesi her kartta vardır. Satır sonundaki ok yoktur; klasör kartlarında olduğu gibi kartın tamamı detayı açar. Uzun basınca menü Kopyala ile başlar, ardından Yukarı Taşı, Aşağı Taşı ve Yığın’dan Çıkar gelir.

Izgaranın üstünde kategori çipleri yer alır: Tümü ve klasördeki her kategori, aramanın o kategoride bulduğu kayıt sayısıyla. Seçili çip açık kobalt zeminde gece laciverti yazıyla, diğerleri kayıt kartı zemininde görünür. Çip satırı yana kayar ve ekran kenarına kadar uzanır. Klasördeki kayıtlar iki kategoriye ayrılana kadar çipler görünmez: tek kategoride çipi Tümü’nü tekrarlar. Bir kategori seçiliyken ikinci kategori boşalırsa filtre de kalkar, çünkü onu gösterecek ya da kaldıracak çip yoktur. Kategoriye göre gruplama ayarı kaldırıldı.

Klasör içindeki görselli kartlarda **Edge to Edge** düzenini kullan. Film ve dizilerde önce yatay görseli, gerekirse afişi göster. Web, YouTube ve harita görselleri de kartı kenardan kenara doldurur. Görselsiz ve yükleme bekleyen kartlarda kobalt yüzey kullanılır. Görselin alt bölümünü koyu bir gradyanla yumuşat; görsel üzerinde anahtar kelime %85, site adı %80 beyazdır. Film veya dizi adını, varsa bağlantı başlığını, yoksa kayıt değerini göster. [Edge to Edge önizlemesi](Mindrop/Features/MemoryList/FolderRecordCardsPreview.swift)

### Klasör satırında görsel önizlemeler

Tek sütunlu iPhone klasör listesinde, standart yazı boyutunda satır yüksekliği 52 pt. Klasör simgesi, adı, görsel şeridi ve kayıt sayısı tek satırda durur: simge solda, ad simgenin yanında, sayı ve yön oku satırın sonunda, sistemin ikincil metin seviyesinde. Görsel şeridi ad ile sayı arasındaki boşluğu doldurur ve 36 pt yüksekliğindedir. Döndürülmüş görselleri bu şeride sığdır. Önceki tasarımda simge adın üstündeydi ve satır 68 pt idi; görseli olmayan klasörlerde satırın sağı boş kalıyor, üç klasör ekranın dörtte birini kaplıyordu.

Görsel şeridini kayıt sayısının hemen soluna sabitle ve sola doğru uzat. En yeni küçük resmi en sağa yerleştir. 30 × 30 pt kare görsellerin merkezleri aynı yatay çizgide olsun. Her kart kendi merkezi etrafında sırayla sağa ve sola yatar. Hafif yuvarlatılmış köşeler, içe çizilen 1 pt açık renkli çerçeve ve yumuşak gölge kullan. Klasör adı ve kayıt sayısından kalan alana en fazla on görsel sığdır. Kartlar yaklaşık ±8° eğilir ve komşu görseller 9 pt örtüşür.

Klasör adına öncelik ver. Görseller başlığa yaklaşınca şeridin yalnızca sol ucunu saydamlaştır, başlığı tam opak ve önde tut. Dar alanda veya büyük yazıda görsel sayısını azalt. Hazır önizleme meta verisi olan en yeni kayıtlardan küçük resimleri seç ve hassas kayıtları şeridin dışında tut. Görselsiz klasör aynı başlık yerleşimini boş şeritle kullanır. Tüm satıra dokunmak klasörü açar.

Klasör listesi, gerekli küçük resmi önce RAM’den veya yerel görsel önbelleğinden yükler. Görünür satırda kaynak URL’si bilinen eksik bir görsel indirilir. Film ve diziler önce yatay görseli, gerekirse afişi kullanır. Satır açıldıktan en erken bir saniye sonra kartlar soldan sağa, 100 ms ile başlayan ve her adımda 8 ms kısalarak en az 45 ms’ye inen aralıklarla, konumları sabit kalırken %135 ölçekten normal boyuta küçülerek belirir. Hareketi Azalt açıkken doğrudan göster. Uzak görsellerin 132 × 132 px kopyaları, HTTP yanıtı önbelleğe izin verdiği sürece uygulamanın önbellek dizininde saklanır. Harita görüntüleri kare üretilir ve RAM’de geçici olarak tutulur.

### Mac: yalnızca menü çubuğunda

**Karar.** Mac’te Mindrop pencereli bir uygulama değil, yalnızca menü çubuğunda yaşayan bir araçtır. Dock’ta simgesi yoktur, ⌘Tab’da görünmez ve kütüphane penceresi açmaz. Mindrop menü çubuğu simgesinden veya genel klavye kısayolundan açılan tek bir panelden kullanılır. Mac kullanıcısı çoğunlukla teknik bir kullanıcıdır; klavyeyle yönetilen, arka planda hep hazır duran araçlara alışıktır. Mac’in işi iki şeydir: bilgi aklındayken **yeni kayıt eklemek** ve **Yığın’daki kayıtları görüp kopyalamak**. Kayıtları bulmak Mac’te de Spotlight’ın işidir; kütüphaneyi düzenlemek iPhone ve iPad’in, iCloud senkronizasyonu üzerinden.

**İlk sürüm: Yeni Kayıt ve Yığın.** Panel küçük başlar.

- **Açılış.** Panel menü çubuğu simgesine tıklayınca simgenin altında, genel kısayolla ekranın üst ortasında açılır. Uygulamayı öne getirmeden açılır, dışarı tıklayınca veya esc ile kapanır. Simge her zaman menü çubuğundadır; görünürlüğü bir ayar değildir. Çentikli ekranlarda kaybolmaması için tek ve küçük bir simge kullanılır; kısayol bu yüzden birinci erişim yoludur.
- **Yeni Kayıt.** Panelin en üstünde, açılır açılmaz odakta duran bir kayıt kartı vardır; kısayola basıp hiçbir yere tıklamadan yazmaya başlanır. Kart web’deki indeks kartı motifini kullanır: üstte anahtar kelime, ince bir çizgi, altta değer. Tab değere geçer, ⌘↩ kaydeder ve kart boşalır; esc önce kartı temizler, sonra paneli kapatır. Yazmaya başlanınca kartın altında seçenekler açılır: panoda metin varsa “Panodan değere koy” önerisi (⇧⌘V), Kategori (Otomatik) ve Sakla (Süresiz) menüleri, Hassas ve Yığın’a ekle anahtarları. Mac’in işi Yığın olduğundan Yığın’a ekle Mac’te varsayılan olarak açıktır. Kaydetmeden önce kaydın Spotlight’ta nasıl görüneceği ve hangi kelimeyle bulunacağı küçük bir önizlemede gösterilir. Sağ tık Hizmetler menüsünden kaydetme korunur.
- **Yığın.** Kayıt kartının altında Yığın’daki kayıtlar numaralı satırlarda listelenir: anahtar kelime küçük, değer belirgin; kodlar eş aralıklı yazıyla. Bir satıra tıklamak, ↑ ↓ ile seçip ↩’ye basmak veya ⌘1–9 değeri kopyalar; satırda kısa bir “Kopyalandı” onayı görünür. Süreli kayıtlarda kalan süre turuncu bir rozetle gösterilir. Hassas kayıtlar Yığın’a girmediği için panelde de görünmez. Yığın boşken kesik çizgili bir alan Yığın’ın ne işe yaradığını ve nasıl doldurulacağını anlatır: kaydederken Yığın’a ekle, ya da iPhone’da bir kayda uzun basıp Yığın’a Ekle.
- **Ayarlar ve çıkış.** Panelin altında iCloud durumu, Ayarlar (⌘,) ve Çık (⌘Q) eylemleri yer alır. Ayarlar iCloud senkronizasyonunu, kısayolu ve “Mac açılınca başlat” seçeneğini içerir.
- **Hep açık.** Mindrop Mac’te sürekli çalışır; iCloud senkronizasyonu ve Spotlight indeksi bu sayede güncel kalır. İlk açılışta panel bir kez tanıtım olarak açılır: kısayolu tuşlarıyla ve “Değiştir” bağlantısıyla gösterir, açık gelen “Mac açılınca başlat” anahtarını ve boş Yığın açıklamasını içerir; “İlk kaydını ekle” kayıt kartına geçer. Paylaşım menüsünden Mac’te kaydedilen kayıtlar, uygulamanın öne gelmesini beklemeden alınır.
- **Kısayol.** Varsayılan genel kısayol **⌃⌘M**’dir (M: Mindrop). Genel kısayol bütün sistemde geçerli olduğundan, varsayılanın asıl işi yaygın araçlarla çakışmamaktır: ⌥Space Raycast, Alfred, ChatGPT ve Claude’un; ⇧⌘Space 1Password Quick Access’in; ⌃⌥Space birden çok klavye düzeninde giriş kaynağı değiştirmenin; ⌥⌘M çoğu uygulamada tüm pencereleri küçültmenin kısayoludur. Kullanıcı kısayolu Ayarlar’da ve ilk açılış tanıtımında değiştirebilir. Kısayol kaydedilemezse tanıtım bunu söyler ve başka bir kısayol ister.

- **Klavye.** Anahtar kelimede ↩ değere geçer, değerde ↩ kaydeder; ⌘↩ her yerden kaydeder. ↑ ↓ ile bir Yığın satırı seçiliyken ↩ o satırı kopyalar. Kopyalamak paneli açık bırakır; esc önce yazılanı temizler, sonra paneli kapatır.
- **Spotlight sonucu.** Mac’te Spotlight’ta bir Mindrop sonucuna tıklamak paneli açar ve kaydı Yığın’ın üstünde, kopyalanmaya hazır bir kartta gösterir. Hassas kayıt kilitli gelir ve Touch ID ile açılır.
- **Görünüm.** Panel 360 pt genişliğinde, 14 pt köşeli, gece laciverti zeminli ve ince açık çerçevelidir. Kayıt kartının çerçevesi ve birincil düğmeler kobalt `#3456D1`, Yığın başlığı açık kobalt `#B9CAFF`, satır üzeri ve seçili satır mavi-gri `#25324A`’dır. Küçük etiketler büyük harfle ve hafif aralıklı yazılır. [Tasarım tuvali](https://claude.ai/artifact/HXwjrpetXQnrBbemwvQDGn)

**Sonraki aşamalar.** İlk sürüm kullanıldıktan sonra değerlendirilecek: panelde arama ve sonuçtan kopyalama, son kullanılan kayıtlar, klasörlerde gezinme, kayıt detayı ve düzenleme, Son Silinenler.

Panel uygulandı. Yukarıdaki Mac pencere kuralları (kenar çubuğu, Mac’te sistem listesi, klasör araç çubuğu, 680 pt detay sütunu) artık açılmayan Mac kütüphane görünümünü anlatır; o görünümle birlikte kaldırılacak. App Store’daki Mac görselleri panelin bileşenleriyle yenilendi (aşağıda, İngilizce Mac serisi); web sitesindeki Mac görselleri de panelle yenilenmeli.

## Cihazlar arasında erişim

iCloud senkronizasyonu açık ve kullanılabilir olduğunda, aynı iCloud hesabındaki desteklenen iPhone, iPad ve Mac’ler arasında güncel kayıtlara erişilebilir. Bir cihazda kaydedip diğerinde bulmayı gösterirken tamamlanmış senkronizasyon durumunu ve o cihazdaki gerçek sonuç görünümünü kullan. Yedekleri iCloud Drive’a kendiliğinden giden şifreli yedekler olarak anlat; 30 gün Son Silinenler yanlışlıkla silineni geri getirir.

## Web sitesi

Uygulama tasarımı ve yeni ekran görüntüleri netleşince web’i ayrı bir çalışma olarak ele al. Mevcut açılış yerleşimini ve standart Spotlight animasyonunu koru. Açılış metni, hızlı kayıt ile sonradan Spotlight’ta bulmayı aynı hikâyede bağlayabilir.

Uygulamadaki ince ayrıntılara web’de görünür yer ver. Her ayrıntıyı bir ihtiyaç, kullanıcının yaptığı eylem ve elde ettiği sonuç üzerinden anlat. Örneğin misafir Wi‑Fi bilgisini isterse QR kodunu gösterebilir, kaydettiği bir bağlantıyı varsayılan tarayıcıda açabilir veya iPhone’da kaydettiği bir bilgiyi Mac’te bulabilir. Kısa metni gerçek ekranla eşleştir ki kullanıcı hem neyi düşündüğümüzü hem de bunu kendi hayatında nerede kullanabileceğini görsün.

Yukarıdaki üç gerçek kullanım örneğini web’de ayrıntılandır. Okuyucu bilginin nerede karşısına çıktığını, hangi kelimeyle kaydettiğini, ne zaman tekrar ihtiyaç duyduğunu ve o anda ne gördüğünü anlayabilmeli. Ekran görüntüleriyle pazarlama metninde aynı örnek kelimeyi ve değeri kullan.

İndeks kartı hissini açılışın altındaki statik bölümlerde kullan. Onaylanan taslakta açık zemindeki üç adımı başlık, açıklama ve aralık ayırır. Altındaki lacivert bölümde küçük bir örnek kart, ince bir kobalt çizgi veya ufak bir ayraçla kâğıdı çağrıştırır. Bu taslağı yeni uygulama ekranlarıyla birlikte yeniden değerlendir.

### Sitenin kurgusu (Aralık 2026)

[docs/index.html](docs/index.html) ana cümleyi anlatır. Bölümler koyu ve kâğıt zeminle sırayla gelir:

| Bölüm | Başlık (fırçalı kelime kalın) | Görsel |
| --- | --- | --- |
| Açılış (koyu) | **Capture** it now. / Find it when you need it. Altında “Free to use. No subscription.” | Spotlight animasyonu: `gate` → C24, `gift idea`, `film recommendation`, `water shutoff` ([demo.js](docs/assets/demo.js)) |
| Capture (kâğıt) | Save it while it’s on your mind. | Yeni Kayıt formu ve Spotlight “film” sonucu, vektör bileşen |
| Ideas (koyu) | **Ideas** don’t wait for a keyword. | Fikirler kartları (iPad 3. karedeki kartlar), vektör bileşen |
| Find & use (kâğıt) | Find it. Put it to use. | Bakım adımları ve misafir Wi‑Fi QR çekimleri |
| Stack (koyu) | Today’s details, at a **glance.** | Aşağıdaki üç cihaz çekimi |
| Folders (kâğıt) | Keep related details **together.** (“together.” her genişlikte kendi satırında) | iPad Paris trip penceresi, vektör bileşen |
| Sync (koyu) | Save it here. Find it there. | iPad çekimi ve Mac menü çubuğu paneli |
| Kapanış (kâğıt) | Some things are too **valuable** to lose. Rozet, “Free to use. No subscription.” ve gizlilik metni | — |
| Biz (koyu) | “An app for recalling ideas and info instantly.” — Gamze & Fatih. “Made with love by a **couple**, not a company.” | Çember fotoğraf ve arkasında iki blob, uygulamadaki Destekçi ekranı gibi |

- **Vektör bileşenler.** Yeni görseller cihaz çerçevesiz, şeffaf PNG’dir: uygulamanın parçaları SwiftUI kodundan ölçülerek HTML ile çizilir, App Store görsellerindeki dille aynı. Kaynaklar [AppStore/Web/source](AppStore/Web/source/), üretim `sh AppStore/Web/render.sh`, çıktı `docs/assets/art/`. Eski çerçeveli çekimler (Stack, Find & use, iPad) güncel ekranla eşleştikleri sürece kalır.
- **Fırça.** Her bölümde en fazla bir kelime. [docs/assets/brush.js](docs/assets/brush.js), App Store görsellerindeki yuvarlak fırçanın (C) kopyasıdır; `<span class="brush">` her yüklemede aynı şekli çizer. Satır başındaki kelime `brush lead` sınıfıyla satırın sol kenarını korur.
- **Biz bölümü.** Fotoğraf sahiplerin kendi fotoğrafıdır ([gamze-fatih.jpg](docs/assets/gamze-fatih.jpg), uygulamadaki `SupporterPhoto` ile aynı, 396 px’ten büyütülmez). İsimler her yerde “Gamze & Fatih” sırasıyla yazılır.
- **Ücretsiz.** “Free to use. No subscription.” açılışta ve kapanışta. Mindrop Destekçisi web’de öne çıkarılmaz.

### Stack bölümündeki cihaz görselleri

Stack’i Spotlight açılışının hemen altında **Today’s details, at a glance.** başlığıyla göster. Masaüstü kompozisyonunda üç gerçek ekran görüntüsünün her biri kendi cihaz çerçevesi içinde yer alır.

- **Solda** 9° sola yatık iPhone. Ana Ekran’da orta boy Stack widget’ı.
- **Ortada** dik iPhone. Kilit Ekranı’nda saatin altında, alt alta yerleşimli Stack widget’ı.
- **Sağ önde** 9° sağa yatık Apple Watch. Akıllı Gruplama’da Stack widget’ı.

Cihazları kenarlarından hafifçe üst üste bindir. Apple Watch’u ortadaki iPhone’un sağ alt köşesine al. Üç ekranda da `gate` ve `seat` kayıtlarının `C24` ve `18A` değerleri görünür kalsın. Mobilde Kilit Ekranı ile Apple Watch’u birlikte göster ve sola yatık Ana Ekran iPhone’unu bu çiftin altına yerleştir.

### Web’de iCloud senkronizasyonu

Kapanıştan önceki **Save it here. Find it there.** bölümü iCloud senkronizasyonunu ve yedekleri anlatır. iPhone’da `Paris trip` klasörüne kaydedilen `hotel address` kaydı iPad’de ve Mac’te `9 rue des Gobelins, 75013 Paris` değeriyle görünür. Metindeki adres ve görseldeki adres aynıdır.

- **iPad.** `Paris trip` klasörü açık, adres kartı görünür ([çekim](docs/assets/devices/ipad-paris-trip-folder-02.webp)).
- **Mac.** Mac’te Mindrop yalnızca menü çubuğunda yaşar; pencere çekimi kullanılmaz. Yanında menü çubuğu paneli vektör bileşen olarak durur: boş kayıt kartı, açılmış `hotel address` kaydı ve Kopyala, üç kayıtlı Yığın, yeşil noktalı iCloud Sync satırı ([kaynak](AppStore/Web/source/mac-panel.html)).

Metin, iCloud Sync açıkken kayıtların, klasörlerin ve Yığın’ın güncel kaldığını ve uçtan uca şifrelendiğini; ikinci paragraf şifreli yedeklerin iCloud Drive’a kendiliğinden gittiğini ve Son Silinenler’in 30 gün sakladığını söyler. Adres mobil genişlikte de okunur.

### Günlük hayattan sahneler

Açılışın altında gerçek kullanım hikâyelerine ayrı bölümler ayır. Her bölüm tek bir tanıdık sahneyi anlatır. Fotoğraf, ihtiyacın doğduğu yeri ve nesneyi gösterir. Başlık o anda neye ihtiyaç duyulduğunu söyler. Gerçek Spotlight sonucu veya uygulama ekranı, Mindrop’la bilginin nasıl geri bulunduğunu ve kullanıldığını gösterir.

Kahve makinesi, otopark ve havaalanı, uygulama tasarımı tamamlandıktan sonra web aşamasında değerlendirilecek sahne fikirleridir. Aşağıdaki fotoğraflar sahne ve kadraj referansı olarak saklanır. Başlıklar ve kayıt değerleri örnektir.

| Sahne | Fotoğraf ve anlatım | Yanında gösterilecek gerçek ekran |
| --- | --- | --- |
| **Kahve makinesinin bakım günü** | Güneş alan mutfak tezgâhında espresso makinesi. Haftalar önce not ettiğin adımlara şimdi, makinenin başındayken ihtiyacın var. [Tim Schmidbauer · Unsplash](https://unsplash.com/photos/shiny-espresso-machine-on-a-kitchen-counter-65xj-7EuW3U) | Mindrop’ta `kahve makinesi bakımı` detay ekranı. Filtre sepetini durulama, damlama tepsisini temizleme ve su haznesini temizleme gibi örnek adımları ayrı satırlarda okunur göster. |
| **Arabayı nereye park etmiştim?** | Katlı otoparkta birbirine benzeyen sıralar ve mavi A kolonları. Arabaya dönerken aradığın ipucu fotoğrafta da okunur. [Declan Sun · Unsplash](https://unsplash.com/photos/an-empty-parking-garage-with-lettered-columns-OMLhHXm9eJg) | iPhone Spotlight’ta `parking` araması ve fotoğrafla eşleşen `Blue zone A` sonucu. |
| **Kapı kaçtı?** | Terminalde yürürken önce kaydettiğin kapı numarasına bakarsın. Aday fotoğrafta tabeladaki `21` okunuyor. [Celine Ly · Unsplash](https://unsplash.com/photos/airport-departure-gate-with-digital-display-showing-number-21-saf9QuAcjIk) | iPhone Spotlight’ta `gate` araması ve `21` sonucu. Kullanıcı kaydettiği numarayı geri bulur. |
| **Videoda önerilen film neydi?** | Evde koltuktan video izlerken bir film adı duyarsın. Adı hemen kaydedersin, birkaç gün sonra izleyecek bir şey ararken hatırlarsın. [Thirdman · Pexels](https://www.pexels.com/photo/photo-of-a-man-and-a-woman-watching-on-a-laptop-while-sitting-on-a-sofa-7237083/) | Mindrop kayıt ekranında `film önerisi` ve `Arrival`. Geri bulma anı da gösterilirse Spotlight’ta aynı anahtar kelimeyi ve film adını kullan. |
| **Misafir Wi‑Fi’a nasıl bağlanır?** | Evde yan yana oturup telefona bakan iki arkadaş. Misafir ağı sorduğunda QR kodunu açarsın. [RDNE Stock project · Pexels](https://www.pexels.com/photo/photograph-of-friends-looking-at-a-cell-phone-5921967/) | Mindrop’ta `misafir wifi` kaydının QR kodu. Örnek ağ verisiyle, kodun mevcut kilit açma akışından sonra göründüğü durum. |
| **Bu lambanın ampulü hangisiydi?** | Evde ampulü değiştirirken ambalajdaki küçük bilgiyi kaydedersin. Bir dahaki alışverişte duy tipini ve ışık rengini hatırlamak için ararsın. [cottonbro studio · Pexels](https://www.pexels.com/photo/person-holding-white-light-bulb-4107180/) | Spotlight’ta `ampul` araması ve `E27 · 2700 K` sonucu. |

Fotoğrafı ve ekranı yan yana dene. Mobilde birbirine yakın tut ve ekrandaki değerin büyütmeden okunabildiğini kontrol et. Fotoğrafta görünen bir bölüm harfi veya kapı numarası varsa aynı değeri kayıt örneğinde kullan. Kullanılacak son kadrajı yeni ekran görüntüleriyle birlikte seç. Havaalanı adayında havayolu ve mağaza yazıları bulunuyor. Kadrajda kapı numarası görünürken bu yazıların ne kadar öne çıktığına bak. [Unsplash lisansı](https://unsplash.com/license) · [Pexels lisansı](https://www.pexels.com/license/)

Fotoğrafı, başlığı ve ekrandaki örneği aynı ana bağla. Kullanıcı sahneyi görünce **“Ben de bunu yaşıyorum”**, sonucu görünce de **“Mindrop burada işime yarar”** diyebilmeli. Bu tanıdıklığı web tasarımını değerlendirirken ölçüt olarak kullan.

#### Nano Banana için fotoğraf tarifleri

Yukarıdaki fotoğraflar ışık ve kadraj referansı olarak kullanılabilir. Ortak tarifi aşağıdaki sahnelerden biriyle birleştir ve her sahneyi ayrı üret. Ekran fotoğrafın yanında ayrı yerleştirilecekse yalnızca sahneyi üret. Bölüm başlığını web’de Bricolage Grotesque ile diz.

**Ortak tarif**

> Mindrop web sitesi için gündelik hayattan tek bir fotogerçekçi fotoğraf üret. Sahne gerçek bir anda, göz hizasından çekilmiş gibi dursun. Yumuşak ortam ışığı, doğal gölgeler, hafif gren ve mat renkler kullan. Sıcak kırık beyaz, doğal ahşap ve nötr tonlar mekâna uyduğu yerde görünsün. Kobalt, varsa bir tabela veya gündelik eşya üzerinde küçük bir vurgu olarak kalsın. Yatay 4:3 kadrajla başla ve sahnenin ana ipucunu daha dar bir mobil kırpımda da görülecek yerde tut. Fotoğrafı tam kadraj ver. Logo, pazarlama yazısı, filigran, uygulama arayüzü veya cihaz maketi ekleme. Yalnızca sahne tarifinde istenen tabela karakterleri görünsün.

**Sahne tarifleri**

- **Kahve makinesi.** Yaşanmış bir ev mutfağında, ahşap tezgâhta kompakt paslanmaz çelik espresso makinesi. Filtre sepeti makinenin önünde, yanında katlanmış bir bez. Pencereden gelen sabah ışığı tezgâha düşüyor. Makinenin önü ve temizliğe hazırlanan parçalar kadrajın odağında.
- **Otopark.** Katlı otoparkta yürüyen birinin göz hizasından tekrar eden beton kolonlar ve park etmiş birkaç araç. Öndeki kolonda mavi bir bant ve üzerinde tek, okunaklı beyaz `A`. Plakalar seçilmiyor. Kadraja baktığında hangi bölüme döneceğini anlamalısın.
- **Havaalanı.** Gündüz, terminal koridorunda kapıya doğru yürüyen yolcular. Ön planda kadraja kısmen giren bir kabin valizi, biraz ileride tek ve net `21` numaralı kapı tabelası. Büyük camlardan doğal ışık geliyor. Tabela üzerinde havayolu adı veya logo bulunmuyor.
- **Film önerisi.** Akşam evde koltukta oturup dizüstü bilgisayardan bir video izleyen kişi. Omuz üzerinden çekilmiş anlık bir kare. Dizde bilgisayar, yanda koltuk lambası. Videonun içeriği ve ekrandaki yazılar seçilmiyor.
- **Misafir Wi‑Fi.** Evde mutfak masasında iki kahve fincanı. Ev sahibi kendi telefonunu misafirine doğru çeviriyor. Fotoğraf masaya ve ellere yakın. Telefon ekranı arayüzü okunmayacak açıdan görülüyor.
- **Ampul.** Evde masa lambasının yanında, bir el eski ampulü duyundan tutuyor. Işık kapalı. Ampul ve lamba aynı kadrajda görünüyor. Ampulün tipi ve renk sıcaklığı daha sonra gerçek Spotlight sonucunda okunacak.

**Telefon ekranını fotoğrafın içinde denemek**

Sahne fotoğrafını ve örnek verilerle alınmış gerçek ekran görüntüsünü iki ayrı referans olarak yükle. Örneğin kahve makinesi için şu düzenleme tarifini dene.

> Birinci görsel ev mutfağındaki kahve makinesi sahnesi. İkinci görsel gerçek Mindrop ekran görüntüsü. Makinenin önünde bakım yapan kişinin iPhone’u tek eliyle tuttuğu, omuz üzerinden çekilmiş doğal bir kare oluştur. Makine ve iPhone ekranı aynı kadrajda net görünsün. Ekran kameraya yakın bir açıyla dönük olsun. İkinci görseli telefonun ekranına yerleştir. Ekran görüntüsündeki yazıları, ikonları, renkleri ve yerleşimi aynen koru. Yalnızca ekran yüzeyine oturması için ölçeği ve perspektifi uyarla. Yansımalar yazıları örtmesin. Parmaklar cihazın kenarlarında kalsın. Sahnenin ışığını ve renklerini koru.

Çıktıda metni, ikonları ve kayıt değerini orijinal ekran görüntüsüyle karşılaştır. Yerleşim iyi görünüyorsa fakat arayüzde değişiklik varsa, son görselde gerçek ekran görüntüsünü telefonun ekran yüzeyine perspektifle oturt. Fotoğraf mobil boyutta okunduğunda uzun bakım metni küçülüyorsa ayrı Mindrop detay ekranını da değerlendir. Kısa Spotlight değerleri için fotoğraf içindeki ekran düzenini `Blue zone A` ve `21` ile dene.

### Web tipografisi

[Sofa ana sayfası](https://www.sofahq.com/) ve [Organize sayfasında](https://www.sofahq.com/organize) marka sesi ile okuma tipografisi farklı roller üstleniyor. 1280 px genişlikte yapılan incelemede **New Kansas 600**, ana manşette ve “Organize” gibi büyük bölüm manşetlerinde 60 px, iç sayfa bölüm manşetlerinde 48 px kullanılıyor. **Inter Variable** giriş açıklamasında 20 px, uzun özellik açıklamalarında 16–18 px. Küçük bölüm etiketleri, menü, düğmeler, bağlantılar, form alanları ve altbilgi de Inter ile diziliyor. Görsel hiyerarşiyi metnin rolü belirliyor. Örneğin küçük bir bölüm etiketi Inter ile dizilirken hemen altındaki büyük manşet New Kansas kullanabiliyor.

Mindrop için bu ayrımı aşağıdaki rollerle uygula. İkincil web fontu için başlangıç önerisi, mevcut sistem sans-serif ailesi.

| Web metni | Font ve kullanım |
| --- | --- |
| Ana manşet, bölümün ana vaadi ve anlatıyı taşıyan adım başlıkları | **Bricolage Grotesque 700**. “Capture it now.” ve “Save it while it’s on your mind.” gibi cümleler marka sesini taşır. |
| Kısa marka açıklaması | **Bricolage Grotesque 400**. Açılıştaki veya bölüm başlığındaki kısa destek metninde kullan. |
| Ayrıntılı kullanım hikâyesi ve açıklamalar | **Sistem fontu 400**. Havaalanı, YouTube önerisi ve bakım gibi örneklerin birkaç cümlelik anlatımlarında 16–18 px rahat bir başlangıç ölçüsüdür. |
| Bölüm etiketi, menü ve eylem metni | **Sistem fontu 500–600**. Menü, metin düğmeleri ve yönlendirme bağlantıları için 14–16 px aralığından başla. |
| Altbilgi, yardımcı ve yasal metin | **Sistem fontu 400**. Metni okunaklı tut ve ikincil önemini ağırlık ve aralıkla göster. |

Harf aralığı her yerde fontun kendi aralığıdır (`letter-spacing: 0`); başlıkları sıkıştırma (sahibin kararı, 7 Aralık 2026). Bir bölümde kısa ve güçlü bir ana başlık, onu açan bir açıklama ve varsa bu faydayı gösteren gerçek ekran yeterli. Küçük bir bölüm etiketi ancak bağlam ekliyorsa kullan. Başlık etiketlerini sayfanın anlam sırasına göre seç ve fontu metnin görsel rolüne göre uygula. Masaüstü ve mobilde satır kırılımlarını kendi metinlerimizle kontrol et.

## App Store görselleri

Görseller ana cümlenin hikâyesini anlatır: bir fikir not edilir ve aylar sonra Spotlight’tan geri gelir; biri bir tarif verir, saklanır ve yeniden yapılır; bir seyahatin küçük bilgileri telefonda ve bilekte el altındadır; hepsi eşzamanlanır ve yedeklenir; uygulamayı iki kişi yaptı. Hediye fikri, Paris seyahati ve tiramisu bütün serilerde aynı veridir (yukarıdaki örnekler). Her görselin pazarlama başlığını bileşenin dışında Bricolage Grotesque ile diz.

App Store görsellerinin üstüne uygulama adı veya logo içeren ayrı bir marka satırı ekleme. Görseli, faydayı anlatan başlıkla aç.

**Ana cümle.** Mağaza, web ve görsellerin anlatısı tek bir cümlenin etrafında kurulur (onaylandı, 6 Aralık 2026):

> **Capture ideas and info, then find them when you need them. Some things are too valuable to lose.**
> **Fikirleri ve bilgileri yakala, gerektiğinde bul. Bazı şeyler kaybedilmeyecek kadar değerli.**

İlk yarı ne yaptığını (yakala, bul), ikinci yarı nedenini söyler. Her yüzey önce bu ikisini söyler. İlk kare iki yarıyı birlikte söyler; sonraki kareler önce yakalamayı, sonra bulmayı, ardından ikisini kolaylaştıran ayrıntıları ve kaybetmemeyi anlatır. Promosyon metni ve açıklama da aynı cümleyle açılır. “Kaybetmemek” yalnızca gerçek özelliklerle karşılanır: her yerden hızlı kayıt, Spotlight’ta bulma, Yığın ve widget’lar; uçtan uca şifreli iCloud eşzamanlama, şifreli iCloud Drive yedekleri ve 30 gün Son Silinenler. “Güvende”, “asla kaybolmaz”, “kasa” gibi vaatler yok; Mindrop parola yöneticisi değildir ve gerektiğinde bu sınır açıkça söylenir.

**Ad.** App Store adı ve alt başlığı (onaylandı, 6 Aralık 2026; yeni sürümle birlikte yayına girer):

| Liste | Ad | Alt başlık |
| --- | --- | --- |
| İngilizce (ana) | Mindrop: Quick Notes & Ideas | Found in Spotlight when needed |
| Türkçe | Mindrop: Hızlı Not ve Fikir | Gerektiğinde Spotlight’ta bul |

Ana ekrandaki ad (`CFBundleDisplayName`) Mindrop kalır. Uygulama kimliği `id6830335852` değişmez; ad yayına girince App Store adresindeki ad kısmı değişir, `docs/index.html`’deki rozet bağlantıları ve `AppStore/website.md` güncellenir.

**Cihaz çerçevesi ve kırpılmış ekran yok.** Arkada telefon, Mac veya pencere görüntüsü kullanma; bir uygulama ekranından bir bölümü kırpıp büyütme. Öne çıkarılacak bir parça varsa onu uygulamadan bağımsız, tek başına duran bir bileşen olarak çiz: kendi yüzeyiyle (örneğin Mac panelinin `#101522` zemini, 14 pt köşesi ve ince açık kenarı), gerçek renkleri, ölçüleri ve yazı tipiyle. Bileşenleri uygulamadaki SwiftUI kodundan nokta nokta aktar, büyütmeyi bitmap ölçekleyerek değil vektör olarak yap ve kod değiştiğinde görselleri de güncelle. Aynı karede iki bileşen hikâyedeki sırayı gösterecek biçimde hafifçe kaydırılarak alt alta durabilir. Bu kural bütün seriler için geçerlidir; istisnalar aşağıda.

Her kare için önce kullanıcının göreceği faydayı ve onu gösteren gerçek ekranı seç. Başlığı, satır kırılımını, yerleşimi ve vurgulanacak kelimeyi veya kısa ifadeyi birlikte kararlaştır. Vurgu biçimini ve rengini Mindrop paletine göre belirle. Başlığı ve odak bölgesini yaklaşık 160 px genişlikte de kontrol et. [Parth Jadhav’ın başlık rehberi](https://github.com/ParthJadhav/app-store-screenshots/blob/main/skills/app-store-screenshots/copy-ideas.md) · [Görsel tasarım ilkeleri](https://github.com/ParthJadhav/app-store-screenshots/blob/main/skills/app-store-screenshots/SKILL.md#visual-design-principles)

**Görsel dil (7 Aralık 2026, sahibin kararları).** Bütün seriler için:

- **Başlık.** Bricolage Grotesque 700, harf aralığı 0, satır satır orta büyüklükte; her şey ortalı, hiçbir yazı sola yaslı ya da eğik değil. Bazı karelerde yazı altta, bileşen üstte; ardışık kareler aynı kalıbı tekrar etmez.
- **Fırça.** Vurgulanan tek kelimenin arkasında kırmızı `#E5412D` yuvarlak fırça darbesi (C), üstünde fildişi yazı. Çizen betik [AppStore/iPhone/source/brush.js](AppStore/iPhone/source/brush.js): her kelimeye sabit bir tohumla aynı şekli verir; üç fırça örneği [brush.html](AppStore/iPhone/source/brush.html) sayfasında. Kobalt çember ve kobalt vurgu kullanılmaz.
- **Bileşenler.** Uygulamanın parçaları (form, kart, Spotlight satırı, widget) tek başına, büyük ve yaklaşık ±2–3° açılı durur. Açık karelerde bile koyu görünümdedir. Açı yalnızca bileşene verilir, yazıya ve Apple’ın cihaz çerçevesine verilmez.
- **Zemin.** Açık kare kırık beyaz `#F7F4EC`, gece laciverti yazı; koyu kare `#263554` → `#101522`, fildişi yazı. Sırayla gelir; sessiz sayfa koyudur.
- **Sessiz sayfa.** Her serinin son karesi: Gamze ile Fatih’in sözü “An app for recalling ideas and info **instantly.**”, çember fotoğraf (`SupporterPhoto`, 396 px’ten büyütülmez) ve arkasında uygulamadaki Destekçi ekranı gibi iki blob, “— Gamze & Fatih” ve “Made with love by a **couple**, not a company.”. Arayüz içermez; App Review 2.3.3 nedeniyle reddedilirse kare çıkarılır.
- **Üretim.** Her seri `AppStore/<Seri>/source/screens.html` içinde HTML/CSS ile çizilir; `sh AppStore/<Seri>/render.sh` Mac serisinin [RenderPage.swift](AppStore/Mac/source/RenderPage.swift) aracıyla alfa kanalı olmayan PNG’leri `en-US/` klasörüne yazar. Ortak stiller [components.css](AppStore/iPhone/source/components.css) ve [symbols.css](AppStore/iPhone/source/symbols.css); Mac panelinin stilleri [panel.css](AppStore/Mac/source/panel.css). Önizleme görselleri her serinin `review/` klasöründe yerelde kalır, depoya girmez.

**Cihaz çerçevesi istisnaları.** Apple Watch’un gerçek kadranı ve Watch serisi vektör değil, simülatörden alınmış gerçek görüntüdür:

- iPhone 7. karede saat, Apple’ın kendi çerçevesiyle durur: Apple Design Resources, Apple Watch Series 11 46 mm, Space Gray alüminyum, Anchor Blue Sport Band. Apple’ın koşulları gereği çerçeve olduğu gibi kullanılır: dik, kırpılmadan, gölgesiz, üstüne hiçbir şey binmeden. Lisanslı olduğu için depoya girmez ve dağıtılmaz ([.gitignore](AppStore/iPhone/source/apple-bezels/.gitignore)); render öncesi developer.apple.com/design/resources adresinden indirilip `AppStore/iPhone/source/apple-bezels/` klasörüne konur. Altındaki yatay bilek bizim çizimimizdir, bir Apple ürünü değildir. Kadrandaki görüntü simülatörden alınır ([watch-face.png](AppStore/iPhone/source/watch-face.png)); yerleşim [canvas.html](AppStore/iPhone/source/canvas.html) tuvalinde sahibin ayarladığı değerlerdir.
- Watch serisi çerçevesiz gerçek ekran görüntüleridir; ekranın kendi yuvarlak köşeleriyle durur.

### İngilizce iPhone serisi

Sekiz kare, 6,9 inç, `1320 × 2868 px`. Kaynak [AppStore/iPhone/source/screens.html](AppStore/iPhone/source/screens.html).

| # | Zemin | Başlık (fırça kalın) | Alt metin | Bileşen |
| --- | --- | --- | --- | --- |
| 1 | Açık | **Note** / it now to / Find it later. | Ideas are too valuable to lose. | Yeni Kayıt formu: Ayrıntılar üstte (`Linen scarf from the Lisbon market`), Anahtar kelime (isteğe bağlı) altta (`gift idea`) |
| 2 | Koyu, yazı altta | Remember it / **instantly** / when it matters. | Months later, the birthday comes around. Type “gift” in Spotlight. | Spotlight alanı “gift” ve Fikirler ampullü sonuç satırı |
| 3 | Açık | Note your ideas. / before they’re gone. | No keyword needed. Its own words find it. | Fikirler kartları ve “lighthouse” aramasıyla gelen Spotlight satırı |
| 4 | Koyu, yazı altta | Save it / from / anywhere. | Share sheet, Siri, Control Center, Action button / or even from **Apple Watch** | Paylaş sayfasındaki kayıt formu (`film recommendation` → Arrival (2016)) ve Denetim Merkezi Yeni Kayıt kontrolü |
| 5 | Açık | Save the / **recipe** / to make it again. | Recipes, steps and advice, a search away. | Detay: çok satırlı `tiramisu` değeri, Kopyala · Paylaş |
| 6 | Koyu, yazı altta | Your trip, / at a / glance. | Gate, seat and hotel on your Home Screen and Lock Screen. | Orta boy Ana Ekran Yığın widget’ı ve Kilit Ekranı widget’ı, Paris trip verisi |
| 7 | Açık | **Backed** up / & synced. | On your iPhone and on your wrist. Dipnot: end-to-end encrypted iCloud Sync, encrypted backups in iCloud Drive; *Requires Apple Watch with watchOS 9 or later. | Koyu küçük Yığın widget’ı (`gate` / `C24`) ve bilekteki Apple Watch (yukarıdaki istisna) |
| 8 | Koyu | Sessiz sayfa | — | — |

Saatteki widget’a Yığın’ı iCloud değil iPhone gönderir; bu yüzden 7. karenin alt metni saati iCloud’a bağlamaz.

### İngilizce iPad serisi

Yedi kare, 13 inç dikey, `2064 × 2752 px`. Kaynak [AppStore/iPad/source/screens.html](AppStore/iPad/source/screens.html). Başlıklar iPhone’la aynı dilde.

| # | Zemin | Başlık (fırça kalın) | Bileşen |
| --- | --- | --- | --- |
| 1 | Açık | **Note** / it now to / Find it later. | iPad Yeni Kayıt formu, `gift idea` |
| 2 | Koyu, yazı altta | Remember it / **instantly** / when it matters. | Spotlight alanı ve sonuç satırı |
| 3 | Açık | **Ideas,** / in one place. | General klasörü, Ideas çipi seçili, dört fikir kartı |
| 4 | Koyu, yazı altta | One trip. / **One folder.** | Kenar çubuğu (Paris trip seçili) ve kart ızgarası |
| 5 | Açık | Save the / **recipe** / to make it again. | 680 pt detay sütunu, `tiramisu`, Kopyala |
| 6 | Koyu | **Backed** up / & synced. | Ayarlar: iCloud ile eşzamanla ve iCloud Drive Yedekleri (Back Up Now, Restore from File); iPad’de saat yok |
| 7 | Koyu | Sessiz sayfa | — |

### İngilizce iPhone Duo serisi

Yedi kare, yatay iç ekran, `2853 × 2007 px`. Kaynak [AppStore/Duo/source/screens.html](AppStore/Duo/source/screens.html). Katlanma çizgisi ortadadır (x 475,5 pt); yazı bir sayfada ortalanır, bileşen öbür sayfada durur ve kareden kareye yer değiştirir. Okunan hiçbir şey katlanma çizgisine gelmez.

| # | Zemin | Başlık (fırça kalın) | Bileşen |
| --- | --- | --- | --- |
| 1 | Açık | **Note** / it now to / Find it later. | Yeni Kayıt formu |
| 2 | Koyu | Remember it / **instantly** / when it matters. | Spotlight satırı |
| 3 | Açık | Note your ideas. / before they’re gone. | Fikirler kartları, iki sayfada eşit |
| 4 | Koyu, başlık üstte | One trip. **One folder.** | Kütüphane iki sayfaya yayılır: kenar çubuğu, kart ızgarası, sağ kenarda dikey araç çubuğu |
| 5 | Açık | Save the / **recipe** / to make it again. | Detay ekranı, `tiramisu` |
| 6 | Koyu | **Backed** up / & synced. | iPad’deki Ayarlar ve yedekleme |
| 7 | Koyu | Sessiz sayfa: fotoğraf sol sayfada, söz sağ sayfada | — |

### İngilizce Mac serisi

Sekiz kare, `2880 × 1800 px` (16:10). Kaynak, render betiği ve mağaza metinleri [AppStore/Mac](AppStore/Mac/copy.md) klasöründedir. Kare iki 720 pt’lik yarıdan oluşur: yazı birinde ortalı, bileşen öbüründe; kareden kareye yer değiştirir. Bileşenler menü çubuğu panelinin parçalarıdır ve [MenuBarPanelView.swift](Mindrop/App/MenuBar/MenuBarPanelView.swift) ile birebir çizilir: Value üstte, Keyword (Optional) altta. Seri, iPhone serisinin hikâyesini kare kare izler (sahibin kararı, 7 Aralık 2026): aynı başlıklar, aynı örnekler, aynı açık-koyu sırası; iPhone’a özgü parçaların yerine Mac’in karşılığı gelir. Spotlight araması panelin yüzeyinde çizilir ki seri tek görünümde kalsın.

| # | Zemin | Başlık (fırça kalın) | Alt metin | Bileşen |
| --- | --- | --- | --- | --- |
| 1 | Açık | **Note** / it now to / Find it later. | Ideas are too valuable to lose. | Kayıt kartı `Linen scarf from the Lisbon market` / `gift idea` ve Spotlight satırı |
| 2 | Koyu | Remember it / **instantly** / when it / matters. | Months later, the birthday comes around. Type “gift” in Spotlight. | Spotlight’ta “gift” ve Mindrop sonucu; panelde açılmış kayıt ve Kopyala |
| 3 | Açık | Note your / ideas. / before they’re / gone. | No keyword needed. Its own words find it. | Anahtar kelimesiz kayıt kartı (`Story: the lighthouse keeper’s log`, boş alanda ipucu) ve Spotlight’ta “lighthouse” |
| 4 | Koyu | Capture it / in a / **keystroke.** | Press ⌃⌘M in any app, or save from the Share menu. | ⌃ ⌘ M tuş kapakları ve `Arrival (2016)` / `film recommendation` kartı (iPhone’daki “Save it from anywhere”ın Mac karşılığı) |
| 5 | Açık | Save the / **recipe** / to make it again. | Recipes, steps and advice, a search away. | Panelde açılmış `tiramisu`: panel gibi en fazla dört satır, Kopyala |
| 6 | Koyu | Your trip, / at a / glance. | Gate, seat and hotel in your Stack. Copy one with a click or ⌘1–9. | Paris trip verisiyle beş satırlı Yığın: biri kopyalanmış, biri süreli |
| 7 | Açık | **Backed** up / & synced. | On your Mac, iPhone and iPad. End-to-end encrypted iCloud Sync, encrypted backups in iCloud Drive. | Ayarlar’daki iCloud ile eşzamanla ve iCloud Drive Yedekleri satırları; panelin yeşil noktalı iCloud Sync altlığı |
| 8 | Koyu | Sessiz sayfa: fotoğraf solda, söz sağda | — | — |

1.0’ın Keep (“Keep it a day. Or for good.”), Hassas (“Private things stay private.”) ve düz Spotlight listesi kareleri iPhone’da da olmadığı için çıkarıldı; ikisi de açıklamada anlatılır. Panelin değer alanı tek satırdır, bu yüzden 3. karedeki fikir iPhone’dakinden (`…keeper’s last log entry`) kısadır; 5. karedeki tarif de dört satıra sığacak kadar kısaltıldı.

### İngilizce Apple Watch serisi

Üç kare, `416 × 496 px` (Series 10 ve sonrası 46 mm; App Store Connect diğer saatlere ölçekler). Kaynak [AppStore/Watch/source/screens.html](AppStore/Watch/source/screens.html). Ekranlar vektör değil, Apple Watch Series 12 46 mm simülatöründen (watchOS 27.2) alınmış gerçek görüntülerdir; çerçevesiz, yaklaşık ±2° açılı.

| # | Zemin | Başlık (fırça kalın) | Ekran |
| --- | --- | --- | --- |
| 1 | Açık | Say it. / **Save it.** | Kayıt ekranı: Details’ta *Story: the lighthouse keeper’s last log entry*, anahtar kelime boş |
| 2 | Koyu | Find it in / **Spotlight.** | Hassas, Kaydet ve “Your iPhone takes it from here and adds it to Spotlight.” |
| 3 | Açık | Your trip, / on your **wrist.** | Gerçek kadran ve Mindrop widget’ı, `gate` / `C24` |

Saatteki Yığın ekranı yanıltıcı bulunduğu için kullanılmaz. watchOS simülatörü durum çubuğundaki saati sabitlemeye izin vermez; üç ekrandaki saatler farklıdır (açık iş).

### App Store arama sonucu görseli

iOS 27 ile App Store’un Arama sekmesinde, ürün sayfasından önce, ekran görüntülerinin yerine tek bir görsel gösterilebilir. Mindrop’unki 3:2, `3840 × 2560 px`, alfa kanalı olmayan PNG. Apple’ın güvenli alanı `2168 × 1030 px` (x 836, y 765), tam ortada; önemli her şey onun içinde durur, dışı kırpılabilecek atmosferdir. Fiyat, URL ve © yazılmaz. Kaynak [AppStore/Search/source/search-result.html](AppStore/Search/source/search-result.html) (`#safe` güvenli alanı çizer), üretim `sh AppStore/Search/render.sh`.

- **Başlık** (sahip, 7 Aralık 2026): “Quick note taking. **Idea** capture. Easy retrieval.” Fırça “Idea” kelimesinde, son ifade açık kobalt; güvenli alanın sol yarısında ortalı.
- **Örnek:** bir fikir anahtar kelimesiz kaydedilir ve sonra Spotlight’tan geri gelir. Sağ yarıda Yeni Kayıt formunun üstü (başlık, Kaydet, “Story: the lighthouse keeper’s last log entry”) ve altında Spotlight kartı (“lighthouse” → aynı kayıt, Fikirler ampulü). Arama sonucunda küçük görüneceği için bileşenler güvenli alanın izin verdiği en büyük ölçüde çizilir.
- **Zemin:** koyu gradyan; güvenli alanın dışında bulanık fikir kartları.

## Çalışma sırası ve kaynaklar

Uygulamada görünen bir şey değişince önce uygulamayı, sonra o parçayı çizen kaynağı güncelle ve seriyi yeniden üret. Bileşenler SwiftUI kodundan ölçülerek çizildiği için kod değişince görseller de güncellenmelidir.

- Bileşenlerin kaynağı: [kayıt ekleme ekranı](Mindrop/Features/MemoryEditor/MemoryEditorView.swift), [iPhone ana ekranı](Mindrop/Features/MemoryList/MemoryListView.swift), [detay ekranı](Mindrop/Features/MemoryDetail/MemoryDetailView.swift) ve Mac’in [menü çubuğu paneli](Mindrop/App/MenuBar/MenuBarPanelView.swift). Mac kütüphane penceresi artık açılmaz; görsellerde kullanılmaz.
- Görseller: `AppStore/<Seri>/source/` ve `sh AppStore/<Seri>/render.sh` (iPhone, iPad, Duo, Mac, Watch); web görselleri `AppStore/Web/`.
- Web için [sayfa kaynağını](docs/index.html), [stilleri](docs/assets/site.css), [Spotlight demosunu](docs/assets/demo.js) ve [fırçayı](docs/assets/brush.js) kullan. Pazarlama metinlerini [gerçek font dosyasıyla](docs/assets/bricolage-grotesque.ttf) diz ve [lisansını](docs/assets/bricolage-grotesque-OFL.txt) fontla birlikte sakla.
- Mağaza metinleri: [iPhone](AppStore/copy.md), [Mac](AppStore/Mac/copy.md), [web sitesi notları](AppStore/website.md).
- Pazarlama iddialarını [proje belgeleri](README.md), [gizlilik açıklaması](docs/privacy.html) ve gösterilecek uygulama sürümünün gerçek cihaz davranışıyla eşleştir.

**Görsel kaynakları ve lisanslar.**

| Kaynak | Nerede | Lisans |
| --- | --- | --- |
| Gamze ile Fatih’in fotoğrafı | Sessiz sayfalar, web’deki “Biz” bölümü, uygulamadaki Destekçi ekranı | Sahiplerin kendi fotoğrafı |
| Apple Watch Series 11 çerçevesi | iPhone 7. kare | Apple Design Resources; depoya girmez, dağıtılmaz, değiştirilmeden kullanılır |
| Saat kadranı ve Watch ekranları | iPhone 7. kare, Watch serisi | Mindrop’un kendi simülatör görüntüleri |
| Bilek çizimi | iPhone 7. kare | Kendi çizimimiz |
| Bricolage Grotesque | Bütün başlıklar | SIL Open Font License |

Günlük hayattan sahnelerdeki Unsplash ve Pexels fotoğrafları yalnızca referanstır; bu yenilemede yeni fotoğraf ya da yapay zekâ görseli kullanılmadı.
