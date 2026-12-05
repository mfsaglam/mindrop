# Mindrop tasarım dili

## Ürün vaadi

**Mindrop, günlük hayatta karşına çıkan küçük bir bilgiyi aklındayken kaydetmek ve gerektiğinde geri bulmak için var.** Bu bilgi duyduğun bir isim, gördüğün bir kod, bir film adı veya o anda verdiğin bir karar olabilir. İhtiyaç beş dakika sonra da, bir yıl sonra da ortaya çıkabilir.

- **Kaydet.** Kullanıcı, bilgi hâlâ aklındayken birkaç saniye içinde onu kendi seçeceği, sonradan hatırlayabileceği bir anahtar kelimeyle kaydedebilmeli.
- **Geri bul.** Spotlight ana erişim yüzeyi. Kullanıcı gerektiğinde o kelimeyi arar ve gösterilebilen değeri doğrudan sonuçtan okur. Hassas kayıt Spotlight’ta kilitli anahtar kelime olarak bulunur. Değeri görmek için uygulamadaki mevcut kilit açma akışı kullanılır.
- **Kullan.** Uygulamada kayıt oluşturmak, kategorilere göz atmak, detayları okumak ve kaydın türüne uygun eylemi yapmak kolay olmalı.

Bir kullanım hikâyesi anlatırken kayıt anını, daha sonra hatırlanan kelimeyi ve bulunan değeri birbirine bağla. `parking` → `Level B2 blue zone 147`, `printer ink` → `305XL black` ve `shoe size` → `EU 42` örnekleri uygulamada, web’de ve mağazada aynı anlamı taşıyabilir. Ekran çekimlerinde gerçek kullanım senaryolarını örnek değerlerle göster.

## Gerçek kullanım örnekleri

Bu senaryolar geliştiricinin kendi kullanımından geliyor. Bunları uygulama ekran görüntülerinde, pazarlama metinlerinde ve “Böyle de kullanabilirsin” anlatımında kullan.

- **Havaalanındaki kapı numarası.** Kalkış kapısını gördüğünde `gate` anahtar kelimesiyle `C24` gibi bir değer kaydet. Terminalde yürürken kapıyı hatırlamak istediğinde Spotlight’a `gate` yaz ve kaydettiğin numarayı gör. Bu örnek, birkaç dakika sonra işe yarayan kısa bir bilgiyi anlatır. Görselde anahtar kelimeyi ve kapı numarasını gerçek Spotlight sonucunda göster.
- **YouTube’da duyulan film veya dizi önerisi.** Video oynarken duyduğun adı `film önerisi` ya da `dizi önerisi` gibi aklına gelecek bir kelimeyle kaydet. İzleyecek bir şey aradığında, videoyu hangi gün izlediğini hatırlaman gerekmeden kaydettiğin adı bul. Hızlı kayıt ekranı ile günler sonra çıkan Spotlight sonucunu aynı film veya dizi adıyla bağla.
- **Eşyaların periyodik bakım talimatları.** Kahve makinesi ya da robot süpürge gibi bir eşyanın bakım adımlarını, kılavuz elinin altındayken `kahve makinesi bakımı` gibi bir anahtar kelimeyle kaydet. Haftalar veya aylar sonra bakım yaparken kelimeyi ara ve kaydı açıp adımları oku. Bu örnekte detay ekranı, birden fazla satırı olan bir bilginin nasıl okunup kullanıldığını gösterir.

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

İlk tasarım çalışması uygulamada yapılacak. Klasör içi ızgara için karar verildi: Ana Ekran widget’ının mozaik dili (aşağıda, “Klasör içindeki kayıt kartları”). Açık kararlar, ana ekranın yoğunluğu ve yerleşimi, kategori renginin ağırlığı, kobaltın uygulamadaki rolü ve detay eylemlerinin konumudur. Bunları mevcut davranışları göz önünde bulundurarak değerlendir. iPad ve Mac’te yerleşimi kendi ekran alanına ve platform davranışına göre ele al.

iPhone, iPad ve Mac’te Mindrop’un ana ekranları sistem görünümü açıkken de koyu kobalt paletini kullanır. Klasör içi ve kayıt detayı sol üstte `#263554` ile başlayan ve sağ alta doğru gece laciverti `#101522` tonuna inen gradyanı kullanır. iPhone’un klasör listesi de aynı gradyanı kullanır. Ayarların ve formların zemini gece lacivertidir. Form satırları mavi-gri `#25324A` kullanır. Koyu zemindeki metin, simgeler ve kontroller koyu görünümün kontrast renklerini kullanır. Kayıt kartları ile klasör, Yığın ve Son Silinenler yüzeyleri ortak düz kobalt zemin bileşenini kullanır. Opaklık yüzeye göre ayarlanabilir. Köşe yarıçapları tek bir ölçekten seçilir: küçük resim ve rozetlerde **6 pt**, kartın içindeki görsel ve panellerde **12 pt**, kayıt kartı, klasör satırı, Yığın önizlemesi ve Son Silinenler satırında **22 pt**, detaydaki değer kartı ve yanındaki panellerde **32 pt**. Sistem form satırları ve metin alanları platformun kendi köşesini, ikon çizimleri kendi oranını kullanır. [Ölçek](Mindrop/App/PlatformUI.swift) Kategori simgeleri kategori rengini kullanır.

- **Kayıt ekleme.** Anahtar kelime ve değeri girişin odağı yap. iPhone ve iPad’de kayıt formunda anahtar kelime alanının klavyesindeki İleri tuşu odağı değer alanına taşır. Dört karakterden kısa bir anahtar kelimeyle kaydetmeye çalışıldığında Spotlight açıklamasını 1,5 saniye sistem pembesiyle vurgula. Değer boşsa yuvarlatılmış satırın tamamını pembe çerçeveyle işaretle ve kullanıcı bilgi girene kadar çerçeveyi göster. Her geçersiz kaydetme denemesinde uyarı metni ve boş değer alanı kısa süre sağa sola sallanır. Odağı ilk düzeltilmesi gereken alana taşı. Hareketi Azalt açıkken yalnızca renk vurgusu uygulanır. Kullanıcı daha sonra neyi arayacağını kayıt anında anlayabilmeli. Uygulama içinden ve paylaşım menüsünden kaydetme akışlarını göz önünde bulundur. Mevcut otomatik kategorileştirme ve sonradan düzenleme, hızlı kaydın bir parçasıdır.
- **App Store puanlaması.** Uygulamanın Yeni Kayıt ekranında beş başarılı kayıttan sonra, form kapandığında ve uygulama ön plandaysa StoreKit puanlama isteğini planla. Son istekten sonra en az beş yeni kayıt, 120 gün ve yeni bir uygulama sürümü gerekir. Cihazda başarılı kayıt sayısını ve son isteğin tarihini ve sürümünü tut. İsteğin gösterilip gösterilmeyeceğini StoreKit belirler.
- **Klasörler ve kategoriler.** Standart iPhone’da ve iPhone Duo’nun dış ekranında Genel ve özel klasörler tek sütunda görünür. iPad, Mac ve iPhone Duo’nun geniş iç ekranında klasörler solda ve seçili klasörün kayıtları sağda görünür. İlk açılışta Genel seçilir. Kayıt detayı sağ sütunda açılır. Geri dönüldüğünde seçili klasörün kayıtları görünür. iPad penceresi daraldığında veya iPhone Duo dış ekrana geçtiğinde düzen tek sütuna iner ve seçili klasör korunur. Arama, iPad, Mac ve iPhone Duo’nun geniş iç ekranında üst araç çubuğunda yer alır. iPhone Duo’nun dikey araç çubuğunda Arama, Yeni Kayıt’ın üstündedir. Kenar çubuğunda seçim vurgusu belirginleştiğinde klasör adı, simgesi ve kayıt sayısı zeminle kontrast oluşturan renge geçer. Klasör satırları standart yazı boyutunda kenar çubuğunda 44 punto yüksekliğindedir. Erişilebilirlik yazı boyutlarında satırlar arasında boşluk bırakılır, iki satıra taşan klasör adı simgenin yanında kendi hizasında kalır. Tek sütunlu iPhone listesi için önerilen ölçüler aşağıdaki görsel önizleme tasarımında yer alır. Kenar çubuğunun tercih edilen genişliği 280 puntodur. iPhone Duo’da sistem bu genişliği menteşeye göre uyarlayabilir. Klasör simgesini, adı ve kayıt sayısını göster. Tek sütunlu listede klasör satırları düz kobalt zeminli ve yuvarlatılmış köşeli dikdörtgenlerdir. Klasör simgelerinde aydınlık modda kobalt `#3456D1`, koyu modda `#E0E8FF` kullan. Uygulamanın asıl işi hızlı kayıt olduğundan, tek sütunlu iPhone düzeninde **Yeni Kayıt** alt araç çubuğunda, Arama’nın sağında, başparmağın yetiştiği yerde kobalt vurgulu cam düğme olarak durur. Seçim açıkken gizlenir. Yeni Klasör üst araç çubuğunda ikincil eylem olarak kalır. Bölünmüş görünümde Yeni Kayıt üst araç çubuğundadır. Bölünmüş görünümde Ayarlar solda, Yeni Klasör ve kenar çubuğunu açıp kapatan düğme sağda yer alır. iPhone ve iPad’de tek dokunuş özel klasörü açar, uzun basınca satırın tamamı kayıt kartlarıyla aynı sistem menüsünü açar. Özel klasörün menüsünde Yeniden Adlandır eylemini Klasörü Sil’in üstünde göster. Mac’te bu eylemlere sağ tıklamayla erişilir. Yeniden Adlandır, Yeni Klasör formunu mevcut ad seçili ve giriş alanı odaklanmış olarak açar. Kaydet yalnızca klasörün adını günceller. Onay ekranında klasörün adını ve içindeki kayıtların Son Silinenler’e taşınacağını belirt. Silinmiş kayıt olduğunda Son Silinenler klasör listesinin sonunda sistem satırı olarak görünür. iPhone ve iPad’de bu satıra uzun basınca, Mac’te sağ tıklayınca Çöp Kutusunu Boşalt eylemini göster. Eylem, klasör içindeki kalıcı silme onayını açar. Mevcut kayıtlar Genel’de açılır. Klasör içindeki kayıtları kategori başlıkları altında iPhone ve iPad’de kart ızgarasında, Mac’te sistem listesinde göster. iPad’de az kayıtlı kategoriler başlıklarıyla birlikte yan yana dizilir: her kategori kartları kadar geniş bir blok olur ve bloklar okuma sırasıyla satırları doldurur. Bir satıra sığmayan kategori tam genişliğe yayılır. Böylece tek kartlı kategoriler sütunları boş bırakmaz. iPad’de kartın asgari genişliği standart yazı boyutunda 210 pt, iPhone’da 160 pt. Klasör, Yığın ve Son Silinenler başlıkları büyük başlık olarak görünür. iPhone’da klasörden geri gidildiğinde klasör listesine dön. Çok kayıt olduğunda kategori başlıklarının, ikonların, anahtar kelimelerin ve değerlerin taranabilirliğini değerlendir. Kısa kodları, uzun bağlantıları ve gizli değerleri aynı tasarımda dene. Kategoriyi renk ile birlikte ad veya ikonla da belli et. [Klasör kararları](FOLDERS-AND-WIDGETS.md#otomatik-kategoriler-ve-klasörler)
- **Aşağı çekme.** iPhone’da klasörler ekranında, iPhone ve iPad’de klasör içindeki kayıt ızgarası, Yığın ve Son Silinenler en üstteyken aşağı çekiş, içeriğin üzerinde uçları saydamlaşan kobalt bir yay gösterir. Çekiş arttıkça ortası aşağı inip sivrilir ve uçları birbirine yaklaşır. Yay eşikte belirginleşir. Eşikten sonra her ek çekiş yayı biraz daha gerer ve bu değişim gitgide küçülür. Bırakıldığında yay, listenin geri sekmesinden bağımsız olarak toparlanır. Daha yüksek gerginlik, dönüş süresini 95 milisaniyeden 35 milisaniyeye doğru kısaltır. Eşik 156 puntoya kadar çıkar ve kısa pencerelerde kaydırma alanının yüksekliğine uyarlanır. Destekleyen cihazlarda parmak ekrandayken geçilen her tam yüzde adımı tok ve hafif bir haptik darbe verir. Sıfır sessizdir. Darbe şiddeti yüzde 100’e kadar artar ve daha derin çekişte üst sınırda devam eder. Eşik her geçildiğinde daha keskin bir tık gelir ve yakın adımlar kısa süreliğine hafifler. Eşiğin üzerinde parmak kaldırıldığında güçlü, kısa bir fırlatma darbesi gelir. Şiddeti, yüzde 100’ün üzeri dahil, bırakma anındaki çekişten hesaplanır. Eşik üzerinde bırakış ana ekranda Genel’e, klasör içinde o klasöre kayıt eklemek için Yeni Kayıt ekranını açar. Son Silinenler’de kalıcı silme onayı, Yığın’da Kayıt Seç açılır. Son Silinenler boşken bırakış yalnızca geri bildirim verir.
- **Klasör içinde çoklu seçim.** iPhone’da Kayıt Seç eylemini sağ altta, Arama’nın solunda göster. iPad’de tüm kontroller üst araç çubuğundadır: Kayıt Seç, Yeni Kayıt ve Arama ile aynı grupta yer alır. Kategori filtresi araç çubuğunda değil, ızgaranın üstündeki çiplerdedir. iPhone’da arama düğmesini sabit bir boşlukla ayır. Seçim açıkken Kayıt Seç’in yerinde Bitti eylemini göster. Mac’te Kayıt Seç klasör araç çubuğunda yer alır. Seçim işaretini kartın ölçüsünü etkilemeden göster. Arama yaparken veya kategori filtresini değiştirirken seçimi koru. iPhone ve iPad’de seçim açıkken üst araç çubuğundaki Yeni Kayıt düğmesinin yerine seçili kayıt sayısını gösteren işlem menüsünü koy. Klasöre Taşı, Yığına Ekle ve Sil eylemlerini aynı menüde topla. Yığına Ekle’nin yanında Yığın simgesini kullan. Silmeden önce onay iste ve kayıtları Son Silinenler’e taşı.
- **Kayıt menüleri.** iPhone ve iPad’de klasör, arama, süresi dolmuş kayıtlar ve Yığın’da kayıt kartının tamamını Son Silinenler’deki gibi sistem menüsünün açıldığı yüzey olarak kullan. Uzun basınca eylemleri, tek dokunuşta kayıt detayını aç. Mac’te kayıt eylemlerini satır sonundaki üç nokta menüsünde ve sağ tıklamada göster.
- **Detay.** Değeri öne çıkar ve ona uygun eylemi kolay buldur. Wi‑Fi için QR kodu, tek başına bir web adresi için varsayılan tarayıcıda açma, uygun adres ve telefon kayıtları için yol tarifi veya arama gibi mevcut davranışları esas al. Değerin okunması, kopyalanması ve paylaşılması anlaşılır olsun. Kopyala ve Kopyalandı etiketlerinde belirgin biçimde açık düğme zeminlerinde siyah, orta ve koyu tonlarda beyaz kullan. Bölünmüş görünümde alan yeterliyse Kopyala, Paylaş ve kayda özgü eylem birlikte detay sütununun yaklaşık yarısını kaplar. Eylemler değer kartının altındadır. Uzun bir değer onları ekrandan çıkardığında aynı eylemler ekranın altına sabitlenir ve kaydırılan içerik altlarında sistemin kenar efektiyle solar. Değer eylemlerin göründüğü yere kadar kaydırılınca sabit çubuk kaybolur. Kısa değerler, göz atılan bir kod gibi, ekran boyutunda büyük punto kullanır. 120 karakteri aşan veya 60 karakteri aşıp birden çok satıra yayılan değerler okunan bir metindir: talimat ve not gibi metinlerde `title3` normal ağırlık ve 4 pt satır aralığı, kodlarda gövde boyutunda eş aralıklı yazı kullanılır. Yığında Göster satırını aynı genişliğe hizala. Dar pencerelerde ve büyük yazı boyutlarında kontroller için yeterli alan ayır. iPad ve Mac’te detay içeriği en fazla 680 pt genişliğinde ortalanır; uzun metinlerde satırlar okunabilir uzunlukta kalır. Alta sabitlenen eylemler de aynı sütuna hizalanır. Geçici kayıtların kesin bitiş tarihini anahtar kelimenin altında, değer kartından önce göster. Alt satıra süre dolumuna veya kalıcı silmeye kalan zamanı koy. Hassas değerlerin ve QR kodlarının görünürlüğünü mevcut kilit açma davranışına bağla.
- **Yığın.** iPhone ana ekranında Genel’in hemen üstünde Ana Ekran widget’ının önizlemesi görünür. Önizleme, Yığın’daki kayıtların tamamını gösteren en küçük widget boyunu alır: tek kayıtta küçük boy gibi tek büyük değer, iki satırlık mozaik hepsini gösterebildiği sürece orta boy, daha fazlasında dört satırlık büyük boy. Boy değiştiğinde önizleme yumuşak bir geçişle büyür ya da küçülür. Yalnızca kayıt içeren mozaik satırları çizilir. Küçük kobalt anahtar kelimenin altında değer, hücre genişliğine göre büyük ve kalın görünür. Önizlemeye dokununca Yığın açılır. Yığın boşken aynı konumda doğrudan kayıt seçiciyi açan **Kayıt Seç** eylemini göster. iPad ve Mac’te Yığın kenar çubuğunda kayıt sayısıyla görünür. iPad’de Yığın ekranında listenin üstünde, iPhone ana ekranındakiyle aynı widget önizlemesi yer alır. Yığın’a kayıt seçme eylemi `rectangle.stack.badge.plus` simgesini kullanır; artı simgesi yalnızca yeni kayıt oluşturmak içindir. Uygun kayıtların bağlam menüsünde Kopyala’nın hemen altında Yığına Ekle eylemini göster. Yığın ekranında kayıt seçme, sıralama ve Yığın’dan çıkarma eylemlerini sun. iPhone ve iPad’de Yığın satırını tam sola kaydırmak üyeliği hemen kaldırır ve kayıt kendi klasöründe kalır. [Yığın akışı](FOLDERS-AND-WIDGETS.md#yığın-ve-widgetlar)
- **Ana Ekran widget’ı.** Amaç, değerin bir bakışta okunması. Orta ve daha büyük boylarda kayıtları mozaikte göster: 1–4 karakterlik değer satırın üçte birini, 9 karaktere kadar olan yarısını, daha uzun veya çok satırlı değer tamamını alır. Değer yazısı hücreyle büyür: üçte birde `largeTitle`, yarımda `title`, tam satırda `title3` kalın ve tabular rakamlarla. Anahtar kelime `caption` boyutunda ve kobalt. Satırlar Yığın sırasıyla dolar, boşluğu sıradaki ilk sığan kayıt doldurur ve kalan genişlik hücrelere paylaştırılır. Widget’ta yalnızca dolu satırlar çizilir ve yüksekliği paylaşır: kısa değerli satır 1 pay, tam satırdaki değer tahmini her ek satırı için 0,6 pay daha alır (satır başına yaklaşık 32 karakter, en fazla beş satır). Tek kayıt varsa orta ve büyük boy küçük boyun tek kayıt görünümünü kullanır; kısa değer 60 pt’yi geçmez, uzun değer alan boyunca satırlara yayılır. Uzun değeri kesmek yerine daha az kayıt göster. Küçük boyda Yığın’ın ilk uygun kaydını göster: kısa değer widget’ın izin verdiği en büyük yazıyla, çok satırlı değerin ilk satırı büyük ve devamı altında küçük. Orta boy iki, büyük boy dört satırdır. iPad’de çok büyük boy iki sütunda dörder satır kullanır. Tam renkli görünümde açık modda `#FFFFFF` → `#F1F4FF`, koyu modda `#2A3956` → `#192438` gradient’ini kullan. Öne çıkan kayıtların anahtar kelimelerinde açık modda kobalt `#3456D1`, koyu modda açık kobalt `#B9CAFF` kullan. Renkli ve saydam sistem görünümlerinde zemini sisteme bırak. Tüm boylar dokunulduğunda Yığın’ı açar. Sağ üst köşedeki 30 pt’lik kobalt `#3456D1` daire ve beyaz artı, Yeni Kayıt ekranını açar. Dokunma alanı 44 pt’dir. Artı, ilk satırın köşesinin üstünde durur ve mozaikten yer almaz; altındaki hücrenin anahtar kelimesi sağdan 34 pt boşluk bırakarak artıdan önce biter. Artı opaktır: soluk bir düğme devre dışı gibi okunur. Renkli ve saydam görünümlerde daire sistem rengine geçer. [Ana Ekran düzenleri](FOLDERS-AND-WIDGETS.md#ana-ekran-widgetı-ve-uygulama-önizlemesi)
- **Kilit ekranı widget’ı.** Saatin altındaki dikdörtgen alanda yalnızca değerleri göster; anahtar kelime yazılmaz, yalnızca VoiceOver’da okunur. Widget’ın rengi kilit ekranına uyum sağlar. Varsayılan düzen Otomatik: Ana Ekran’daki mozaik kuralıyla en fazla iki satır, kayıtlar tek satıra sığıyorsa tek satırda daha büyük yazı. Altı düzen arasından kilit ekranında seçim yapılabilir. Dörtlü ızgarada ilk değer 9 karakterden uzunsa tam genişlikte göster ve altta iki kayda yer ver. Widget’a dokununca Yığın’ı aç. Kilit ekranı ve Ana Ekran widget’ları için kaynak, Mindrop’un Yığın’dan ürettiği salt okunur veri kopyasıdır. [Kilit ekranı düzenleri](FOLDERS-AND-WIDGETS.md#kilit-ekranı-düzenleri)
- **Apple Watch widget’ı.** Uygun saat kadranlarında dikdörtgen komplikasyon ilk uygun kaydı gösterir. Akıllı Gruplama’da ilk iki uygun kayıt alt alta, anahtar kelimeler küçük ve değerler belirgin görünür. Akıllı Gruplama’nın zemini Yığın gradient’ini, komplikasyon kadranın sistem görünümünü kullanır. Widget’a dokunulduğunda saatte tam değerlerin okunabildiği Yığın ekranını aç. [Apple Watch düzenleri](FOLDERS-AND-WIDGETS.md#apple-watch)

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

**Film ve dizi eşleştirmesi.** Kayıt hemen kullanılabilir. Mindrop yerelde başlık biçimini, varsa yılı ve anahtar kelimedeki film veya dizi ipuçlarını değerlendirir. Ayırt edici uzun başlıklar ipucu olmadan da aranabilir. Tek bir sonuç IMDb kimliğiyle veya başlık ve yılın birlikte tam eşleşmesiyle doğrulanırsa otomatik uygula. IMDb bağlantısının özgün URL’sini koru. `Lord of the Rings Two Towers` gibi kısaltılmış başlıkları onaya sun. Bağlamı açık birden fazla aday varsa en fazla üç sonuç göster ve adayları yıl ve afişle ayırt et. İlk arama boşsa Apple Intelligence, desteklenen cihazlarda başlığı yerelde düzeltebilir. TMDB’de doğrulanan düzeltilmiş sorgular da seçim gerektirir. Hassas kayıtları sorgulama ve sonucu yalnızca aranan kayıt hâlâ güncelse uygula.

İlk sürümde film detayında yapım adını ve süreyi, dizi detayında yapım adını ve toplam bölüm sayısını göster. Sezon ve bölüm listeleri, bölüm adları ve bunlara ait ayrıntılar sonraki bir sürüme bırakılır.

Yatay TMDB görseli detay sayfasında tam genişlikte 4:3 alanı doldurur. Yatay görsel eksikse veya yüklenemezse dikey afiş kare alanı doldurur. Apple Vision cihaz üzerinde öne çıkan yüzleri, yüz bulunamazsa görselde dikkat çeken bölgeyi belirler. Kırpım alanını bu odağa göre kaydır. Odak bulunamazsa yatay görseli ortala ve dikey afişi üst kenara hizala. Dikey afişte odak yeterince yukarıdaysa üst hizalamayı koru. İki görsel de araç çubuğunun arkasından başlar, aşağı çekildiğinde büyür ve alt bölümünde sayfa zeminine doğru kademeli olarak saydamlaşır. Başlık ile süre veya bölüm bilgisi görselin alt kenarına kısmen biner. Uygun şeffaf logo varsa yapım adının yerini alır, yıl ve süre ya da bölüm bilgisi metin olarak kalır. Geçerli önbellek kopyası doğrudan gösterilir. Yeni indirilen logo metin başlığından yumuşak bir geçişle görünür.

Eşleşme ve ayrıntılar kayıt metadatasında saklanır. Afiş, logo ve yatay görsel URL’ye göre ortak görsel önbelleğinde tutulur. [TMDB kurulumu, önbellek ve Xcode Preview](README.md#film-and-tv-lookup)

Görseli olan film ve dizi kayıtları **Action First** düzenini kullanır. Başlığın hemen altında **Fragmanı İzle** ana eylemi yer alır. Kullanılabilir fragman bağlantısı yoksa bu düğme TMDB’de yapım sayfasını açar. Kopyala ve Paylaş aynı sırada ikincil eylemler olarak görünür ve dar alanda bir alt sıraya iner. Ardından anahtar kelime, düzenlenebilir kategori ve uygun kayıtlarda **Yığında Göster** gelir. TMDB’nin sağladığı türleri, yönetmeni veya yaratıcıları ve konu özetini bu kontrollerin altında göster.

**Öneriyi kaldırma.** Tüm öneri türleri bölümün sağ ucundaki ortak Liquid Glass düğmesini kullanır. Öneri görünürken düğmede bir çarpı göster. Kullanıcı kaldırdığında öneriyi hemen gizle ve düğmeyi aynı yerde geri alma okuna dönüştür. Geri alma düğmesi beş saniye görünür. Basılırsa kaldırılan öneri aynen geri gelir, süre dolarsa düğme kaybolur. Kaldırma kaydın değerini veya kategorisini değiştirmez. [Ortak öneri düğmesi](Mindrop/App/SuggestionDismissButton.swift)

Öneri başlığı, düğme ve aday satırları, değer kartıyla aynı 32 pt köşe yarıçapına sahip tek bir cam panelde yer alır. Adayları ince ayırıcılarla böl. Öneri kaldırıldığında sağdaki geri alma düğmesi kendi yüzeyiyle görünür. **Yığında Göster** satırında yalnızca başlık ve anahtar bulunur.

Xcode Canvas’ta **Action First** uygulamanın kullandığı düzeni örnek verilerle gösterir. **Trailer available** anahtarıyla fragman ve TMDB bağlantısı durumlarını karşılaştır. [Action First önizlemesi](Mindrop/Features/MemoryDetail/MediaActionFirstPreview.swift)

### Klasör içindeki kayıt kartları

Klasör içi, arama sonuçları ve süresi dolmuş kayıtlar tek bir **mozaikte** görünür; Ana Ekran widget’ının dilini kullanır. Bölüm başlığı yoktur. Kart genişliği gösterdiği değere göre belirlenir: 5 karaktere kadar olan değer iPhone satırının üçte birini, 16 karaktere kadar olan yarısını, daha uzun veya çok satırlı değer tamamını alır. Kilitli hassas değer, uzunluğu ne olursa olsun yarım genişliktedir; böylece kart değerin uzunluğunu belli etmez. Görselli kart en az yarım genişliktedir. Satır sıradaki kayıtla başlar; boşluğu, widget’taki gibi, sonraki birkaç kayıttan ilk sığan doldurur. Daha ileride kalan kayıt yerinden oynamaz. Dolmayan satır kalan genişliği kartlarına paylaştırır, son satır kartların kendi genişliğini korur. iPad’de bir satıra daha çok üçte bir sığar; erişilebilirlik yazı boyutlarında her kart tam satırdır. iPhone Duo’nun iç ekranında satırlar ikişer ikişer, katlanma yerinin iki yanındaki sayfalara yerleşir. Kartlar arası boşluk 12 pt. [Mozaik kuralı](MindropCore/Sources/MindropFeatures/MemoryMosaic.swift)

Kartın üstünde kategori simgesi kendi renginde ve anahtar kelime açık kobalt `#B9CAFF` ile `footnote` kalın yazılır; Diğer ve kategorisiz kayıtlarda ve üçte birlik kartta simge gösterilmez, böylece anahtar kelime köşedeki düğmenin yanında yer bulur. Değer altta durur ve yazısı kartla büyür: üçte birde `title` kalın, yarımda `title3` kalın, tam satırda `body` yarı kalın, rakamlar tabular. Hassas kayıtta anahtar kelimenin hemen ardından çizgili göz simgesi gelir; kilit simgesi kullanılmaz, çünkü Kodlar ve PIN’ler kategorisinin simgesiyle karışıyordu. Kodlar ve PIN’ler `#` simgesini kullanır. Süre bilgisi dar kartta yalnızca simge ve süreyle (“3 sa içinde”) gösterilir, VoiceOver tam cümleyi okur. Başlığı olmayan bağlantı, kırpılmış adres yerine sitenin adını ve yolun son parçasını kelimelerle gösterir. Kartın asgari yüksekliği standart yazı boyutunda 92 pt; bir satırdaki kartlar en uzununun boyundadır.

Kartın sağ üst köşesindeki **Kopyala** düğmesi değeri detayı açmadan kopyalar: 28 pt’lik daire, açık kobalt simge ve %16 açık kobalt zemin; görselli kartta %42 siyah zemin ve beyaz simge. Dokunma alanı 44 pt’dir. Kopyalayınca simge 1,5 saniye onay işaretine döner ve başarı haptiği gelir. Kopyalama menüdeki Kopyala’nın kurallarını izler: bağlantıda adres kopyalanır, hassas değer yalnızca bu cihazda ve 90 saniye kalır. Seçim açıkken köşe onay işaretinindir; kilitli hassas değerde ve süresi dolmuş kartta düğme yoktur. VoiceOver düğmeyi okumaz, kartın Kopyala eylemini sunar.

Izgaranın üstünde kategori çipleri yer alır: Tümü ve klasördeki her kategori, aramanın o kategoride bulduğu kayıt sayısıyla. Seçili çip açık kobalt zeminde gece laciverti yazıyla, diğerleri kayıt kartı zemininde görünür. Çip satırı yana kayar ve ekran kenarına kadar uzanır. Hiçbir kayıt kategorilenmemişken çipler görünmez. Kategoriye göre gruplama ayarı kaldırıldı.

Klasör içindeki görselli kartlarda **Edge to Edge** düzenini kullan. Film ve dizilerde önce yatay görseli, gerekirse afişi göster. Web, YouTube ve harita görselleri de kartı kenardan kenara doldurur. Görselsiz ve yükleme bekleyen kartlarda kobalt yüzey kullanılır. Görselin alt bölümünü koyu bir gradyanla yumuşat; görsel üzerinde anahtar kelime %85, site adı %80 beyazdır. Film veya dizi adını, varsa bağlantı başlığını, yoksa kayıt değerini göster. [Edge to Edge önizlemesi](Mindrop/Features/MemoryList/FolderRecordCardsPreview.swift)

### Klasör satırında görsel önizlemeler

Tek sütunlu iPhone klasör listesinde, standart yazı boyutunda önerilen satır yüksekliği 68 pt. Ortalanmış görsel şeridine 44 pt, üst ve alt boşluğa 12’şer pt ayır. Döndürülmüş görselleri bu şeride sığdır. Solda klasör simgesi ile altındaki klasör adı arasında 8 pt dikey boşluk bırak. İkisini aynı başlangıç kenarına hizala ve bu grubu satırda dikey olarak ortala. Kayıt sayısını ve yön okunu klasör adının hemen ardından aynı satırda, sistemin ikincil metin seviyesinde göster. [Sayı ve ok taslağı](Design/LinkPreviews/folder-row-inline-count.jpg)

Görsel şeridini satırın sağ iç kenarına sabitle ve sola doğru uzat. Sağda 8 pt iç boşluk bırak. En yeni küçük resmi en sağa yerleştir. 38 × 38 pt kare görsellerin merkezleri aynı yatay çizgide olsun. Her kart kendi merkezi etrafında sırayla sağa ve sola yatar. Hafif yuvarlatılmış köşeler, içe çizilen 1 pt açık renkli çerçeve ve yumuşak gölge kullan. Klasör adı ve kayıt sayısından kalan alana en fazla on görsel sığdır. Kartlar yaklaşık ±8° eğilir ve komşu görseller 11 pt örtüşür.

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

iCloud senkronizasyonu açık ve kullanılabilir olduğunda, aynı iCloud hesabındaki desteklenen iPhone, iPad ve Mac’ler arasında güncel kayıtlara erişilebilir. Bir cihazda kaydedip diğerinde bulmayı gösterirken tamamlanmış senkronizasyon durumunu ve o cihazdaki gerçek sonuç görünümünü kullan. iCloud yedeklemesini geri yüklenebilen tarihli bir kopya olarak anlat.

## Web sitesi

Uygulama tasarımı ve yeni ekran görüntüleri netleşince web’i ayrı bir çalışma olarak ele al. Mevcut açılış yerleşimini ve standart Spotlight animasyonunu koru. Açılış metni, hızlı kayıt ile sonradan Spotlight’ta bulmayı aynı hikâyede bağlayabilir.

Uygulamadaki ince ayrıntılara web’de görünür yer ver. Her ayrıntıyı bir ihtiyaç, kullanıcının yaptığı eylem ve elde ettiği sonuç üzerinden anlat. Örneğin misafir Wi‑Fi bilgisini isterse QR kodunu gösterebilir, kaydettiği bir bağlantıyı varsayılan tarayıcıda açabilir veya iPhone’da kaydettiği bir bilgiyi Mac’te bulabilir. Kısa metni gerçek ekranla eşleştir ki kullanıcı hem neyi düşündüğümüzü hem de bunu kendi hayatında nerede kullanabileceğini görsün.

Yukarıdaki üç gerçek kullanım örneğini web’de ayrıntılandır. Okuyucu bilginin nerede karşısına çıktığını, hangi kelimeyle kaydettiğini, ne zaman tekrar ihtiyaç duyduğunu ve o anda ne gördüğünü anlayabilmeli. Ekran görüntüleriyle pazarlama metninde aynı örnek kelimeyi ve değeri kullan.

İndeks kartı hissini açılışın altındaki statik bölümlerde kullan. Onaylanan taslakta açık zemindeki üç adımı başlık, açıklama ve aralık ayırır. Altındaki lacivert bölümde küçük bir örnek kart, ince bir kobalt çizgi veya ufak bir ayraçla kâğıdı çağrıştırır. Bu taslağı yeni uygulama ekranlarıyla birlikte yeniden değerlendir.

### Stack bölümündeki cihaz görselleri

Stack’i Spotlight açılışının hemen altında **Today’s details, at a glance.** başlığıyla göster. Masaüstü kompozisyonunda üç gerçek ekran görüntüsünün her biri kendi cihaz çerçevesi içinde yer alır.

- **Solda** 9° sola yatık iPhone. Ana Ekran’da orta boy Stack widget’ı.
- **Ortada** dik iPhone. Kilit Ekranı’nda saatin altında, alt alta yerleşimli Stack widget’ı.
- **Sağ önde** 9° sağa yatık Apple Watch. Akıllı Gruplama’da Stack widget’ı.

Cihazları kenarlarından hafifçe üst üste bindir. Apple Watch’u ortadaki iPhone’un sağ alt köşesine al. Üç ekranda da `gate` ve `seat` kayıtlarının `C24` ve `18A` değerleri görünür kalsın. Mobilde Kilit Ekranı ile Apple Watch’u birlikte göster ve sola yatık Ana Ekran iPhone’unu bu çiftin altına yerleştir.

### Web’de iCloud senkronizasyonu

Ana sayfanın altbilgiden önceki son bölümünde **Save it here. Find it there.** başlığıyla iCloud senkronizasyonunu anlat. iPhone’da `Lisbon trip` klasörüne kaydedilen `hotel address` kaydını iPad ve Mac’te `12 Rua Exemplo, Lisbon` değeriyle göster.

- **iPad.** `Lisbon trip` klasörü açık ve adres kartı görünür. iPad’i dikey, düz karşıdan çekilmiş bir kadrajla Mac’in sol önüne yerleştir.
- **macOS.** Mindrop kenar çubuğunda `Lisbon trip` seçili, adresin detay ekranı açık. Mac’i yatay, düz karşıdan çekilmiş bir kadrajla arkaya yerleştir. İki cihazın çerçevesi kenarlarından hafifçe örtüşür.

Gerçek çekimleri aynı iCloud hesabındaki desteklenen cihazlar senkronizasyonu tamamladıktan sonra al. Kısa metin, isteğe bağlı iCloud Sync açıkken kayıtların, klasörlerin ve Stack’in cihazlar arasında güncel kaldığını söyler. Adres iki görselde de mobil genişlikte okunabilmeli.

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
| Ana manşet, bölümün ana vaadi ve anlatıyı taşıyan adım başlıkları | **Bricolage Grotesque 700**. “Find it faster.” ve “Give it a keyword.” gibi cümleler marka sesini taşır. |
| Kısa marka açıklaması | **Bricolage Grotesque 400**. Açılıştaki veya bölüm başlığındaki kısa destek metninde kullan. |
| Ayrıntılı kullanım hikâyesi ve açıklamalar | **Sistem fontu 400**. Havaalanı, YouTube önerisi ve bakım gibi örneklerin birkaç cümlelik anlatımlarında 16–18 px rahat bir başlangıç ölçüsüdür. |
| Bölüm etiketi, menü ve eylem metni | **Sistem fontu 500–600**. Menü, metin düğmeleri ve yönlendirme bağlantıları için 14–16 px aralığından başla. |
| Altbilgi, yardımcı ve yasal metin | **Sistem fontu 400**. Metni okunaklı tut ve ikincil önemini ağırlık ve aralıkla göster. |

Bir bölümde kısa ve güçlü bir ana başlık, onu açan bir açıklama ve varsa bu faydayı gösteren gerçek ekran yeterli. Küçük bir bölüm etiketi ancak bağlam ekliyorsa kullan. Başlık etiketlerini sayfanın anlam sırasına göre seç ve fontu metnin görsel rolüne göre uygula. Masaüstü ve mobilde satır kırılımlarını kendi metinlerimizle kontrol et.

## App Store görselleri

Yeni uygulamadan gerçek ekran görüntüleri al. İlk görsel için kullanıcının kendi bilgisini Spotlight’ta bulduğu an mevcut serinin temelidir. Devamında hızlı kayıt, kategorili kütüphane ve QR kodu veya tarayıcıda açma gibi türüne özel eylemlerle hikâyeyi tamamla. Cihazlar arası erişim önemliyse aynı kaydı iki cihazda gerçek ekranlarla göster. Her görselin pazarlama başlığını ekranın dışında Bricolage Grotesque ile diz.

App Store görsellerinin üstüne uygulama adı veya logo içeren ayrı bir marka satırı ekleme. Görseli, faydayı anlatan başlıkla aç.

**Ana cümle.** Mağaza anlatısı tek bir cümlenin etrafında kurulur: *fikirleri ve bilgileri yakala, gerektiğinde bul* (İngilizcesi “capture ideas and info, then find them when you need them”). İlk kare bu iki yarıyı birlikte söyler; sonraki kareler önce yakalamayı, sonra bulmayı, ardından ikisini kolaylaştıran ayrıntıları anlatır. Promosyon metni ve açıklama da aynı cümleyle açılır.

**Cihaz çerçevesi ve kırpılmış ekran yok.** Arkada telefon, Mac veya pencere görüntüsü kullanma; bir uygulama ekranından bir bölümü kırpıp büyütme. Öne çıkarılacak bir parça varsa onu uygulamadan bağımsız, tek başına duran bir bileşen olarak çiz: kendi yüzeyiyle (örneğin Mac panelinin `#101522` zemini, 14 pt köşesi ve ince açık kenarı), gerçek renkleri, ölçüleri ve yazı tipiyle. Bileşenleri uygulamadaki SwiftUI kodundan nokta nokta aktar, büyütmeyi bitmap ölçekleyerek değil vektör olarak yap ve kod değiştiğinde görselleri de güncelle. Aynı karede iki bileşen hikâyedeki sırayı gösterecek biçimde hafifçe kaydırılarak alt alta durabilir. Bu kural yeni serilerin hepsi için geçerlidir; aşağıdaki iPhone, iPad, Duo ve Watch serilerindeki “büyüt” ve cihaz çerçevesi tarifleri o setler yenilenirken bu kurala göre yeniden yazılmalı.

Her kare için önce kullanıcının göreceği faydayı ve onu gösteren gerçek ekranı seç. Başlığı, satır kırılımını, yerleşimi ve vurgulanacak kelimeyi veya kısa ifadeyi birlikte kararlaştır. Vurgu biçimini ve rengini Mindrop paletine göre belirle. Başlığı ve odak bölgesini yaklaşık 160 px genişlikte de kontrol et. [Parth Jadhav’ın başlık rehberi](https://github.com/ParthJadhav/app-store-screenshots/blob/main/skills/app-store-screenshots/copy-ideas.md) · [Görsel tasarım ilkeleri](https://github.com/ParthJadhav/app-store-screenshots/blob/main/skills/app-store-screenshots/SKILL.md#visual-design-principles)

Onaylanan kompozisyonu `$app-store-screenshots` becerisiyle yerelde HTML/CSS olarak hazırla ve hedef cihaz ölçüsünde PNG’ye aktar.

### İngilizce iPhone serisi

Sekiz karelik taslak, Spotlight’ta bir bilgiyi geri bulma anıyla açılır. Ardından nelerin kaydedilebildiğini, kaydın nasıl eklendiğini, klasörde nasıl düzenlendiğini ve Wi‑Fi örneğinde nasıl kullanıldığını gösterir. Son üç kare, sık gereken bilgileri Yığın’da seçmeyi, widget’ta bir bakışta görmeyi ve iCloud ile başka bir cihazdan açmayı anlatır. `gate → C24` ilk dört kareyi Yığın ve widget karelerine bağlayan örnektir.

1. **Find it in Spotlight.** Alt metin “Search the keyword. See what you saved.” Başlığı sol üstte iki satırda diz ve ikinci satırdaki **Spotlight** sözcüğünü kırık beyaz zeminde kobalt `#3456D1` metinle ve ince bir çemberle vurgula. Gerçek Spotlight sonucundaki `gate → C24` satırını büyüt. [Spotlight çekimi](docs/assets/devices/iphone-spotlight-gate-result.webp)
2. **Save the little things.** Alt metin “Give each one a keyword.” Başlığı aynı hizada iki satırda diz ve ikinci satırdaki **little things** ifadesini gece laciverti zeminde açık kobalt `#B9CAFF` metinle vurgula. `gate`, `parking` ve `printer ink` hücrelerini ana ekrandaki Yığın önizlemesinden alıp alt alta diz. [Mindrop ana ekran çekimi](docs/assets/screens/library.jpg)
3. **Two fields. You’re done.** İlk satırdaki **Two fields** ifadesini kırık beyaz zeminde kobalt `#3456D1` ile vurgula. Yeni Kayıt ekranını `gate` ve `C24` girilmiş halde yeniden çek. İki alanı birlikte öne çıkar ve Kaydet işaretini görünür bırak. [Yeni Kayıt yerleşim referansı](docs/assets/devices/iphone-new-memory-arrival.webp)
4. **One trip. One folder.** İkinci satırdaki **One folder** ifadesini gece laciverti zeminde açık kobalt `#B9CAFF` ile vurgula. Paris trip klasörünü açık göster. `gate → C24`, otel adresi ve müze bağlantısı farklı türde ayrıntıların bir arada olduğunu kanıtlar. Yeni çekimde `parking` değeri ikinci karedeki `B2 · Blue zone` ile eşleşsin. [Paris trip çekim referansı](docs/assets/devices/iphone-paris-trip-folder.webp)
5. **Share Wi‑Fi with a scan.** İkinci satırdaki **with a scan** ifadesini kırık beyaz zeminde kobalt `#3456D1` ile vurgula. Kilidi açılmış örnek misafir Wi‑Fi kaydının detay ekranını kullan. Ağa katılma QR kodunu boş kenarlarıyla birlikte büyüt. [Misafir Wi‑Fi çekimi](docs/assets/devices/iphone-guest-wifi-qr.webp)
6. **Keep it in your Stack.** Alt metin “Pick the details you reach for most.” İkinci satırdaki **Stack** sözcüğünü gece laciverti zeminde açık kobalt `#B9CAFF` ile vurgula. Yığın ekranını açık çek. `gate → C24` ve kullanıcı tarafından seçilmiş diğer kayıtları göster. Ana ekrandaki önizleme, kayıtların görünümü için referans. [Yığın önizlemesi](docs/assets/devices/iphone-library-stack-preview.webp)
7. **See it at a glance.** Alt metin “On your Home Screen or Lock Screen.” İkinci satırdaki **at a glance** ifadesini kırık beyaz zeminde kobalt `#3456D1` ile vurgula. Orta boy Ana Ekran widget’ını öne al ve Kilit Ekranı widget’ını yanında göster. Yığın karesindeki aynı demo kayıtlarını ve sıralamayı kullan. [Ana Ekran widget’ı](docs/assets/devices/iphone-home-screen-stack-widget.webp) · [Kilit Ekranı widget’ı](docs/assets/devices/iphone-lock-screen-stack-widget.webp)
8. **In sync with iCloud.** İkinci satırdaki **iCloud** sözcüğünü gece laciverti zeminde açık kobalt `#B9CAFF` ile vurgula. `Lisbon trip` içindeki `hotel address → 12 Rua Exemplo, Lisbon` kaydını iPhone ve Mac’te birlikte göster. iCloud Sync açıkken ve iki cihazda senkronizasyon tamamlandıktan sonra iPhone çekimini al. Her iki ekrandaki adres okunabilmeli. [Mac çekim referansı](docs/assets/devices/mac-paris-trip-address.webp)

Sekiz karelik inceleme seti mevcut çekimlerle üretildi. Üçüncü kare `film recommendation → Arrival (2016)` örneğini kullanır. Dördüncü kare park yerinin daha ayrıntılı değerini gösterir. Altıncı karede Yığın’ın ana ekran önizlemesi öne çıkar. Sekizinci karede aynı Paris otel adresini gösteren iPhone ve iPad çekimleri kullanıldı. [iPad çekimi](docs/assets/devices/ipad-paris-trip-folder-02.webp)

### İngilizce iPad serisi

Altı kareyi mevcut iPad çekimleriyle 13 inç dikey, `2064 × 2752 px` hazırla. Kayıt bulma anıyla aç, ardından hızlı kayıt ve kaydedilen bilgiyi kullanma örneklerini göster. Stack ve widget’ları tek karede birleştir. Aynı kaydın iki cihazda görünmesiyle bitir. Başlıklarda açık zeminde kobalt `#3456D1`, koyu zeminde açık kobalt `#B9CAFF` kullan. [Apple ekran görüntüsü ölçüleri](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

1. **Find what you saved.** Alt metin “Open a folder and spot the detail you need.” **you saved** ifadesini ince çemberle vurgula. Paris trip klasörü ve kenar çubuğu aynı yatay iPad çekiminde görünsün. `gate → C24` kartını büyüt. [Paris trip iPad çekimi](docs/assets/devices/ipad-paris-trip-folder-02.webp)
2. **Two fields. You’re done.** **Two fields** ifadesini vurgula. Yeni Kayıt penceresinde `film recommendation → Arrival (2016)` alanlarını ve kaydetme işaretini birlikte öne çıkar.
3. **Keep the steps handy.** **steps handy** ifadesini vurgula. Kahve makinesi bakım kaydını, adımların tamamı ve Kopyala eylemi görünür halde göster.
4. **Share Wi‑Fi with a scan.** **with a scan** ifadesini vurgula. Misafir Wi‑Fi kaydından ağa katılma QR kodunu boş kenarlarıyla büyüt.
5. **Your Stack, at a glance.** Alt metin “On your Home Screen or Lock Screen.” **at a glance** ifadesini vurgula. iPad Ana Ekran widget’ını öne al ve aynı `gate → C24` ile `seat → 18A · Window` kayıtlarını gösteren Kilit Ekranı widget’ına yer ver.
6. **In sync with iCloud.** **iCloud** sözcüğünü vurgula. Paris trip klasörünün iPad ve iPhone çekimlerini eşleştir ve aynı otel adresini iki cihazda öne çıkar. [Paris trip iPad çekimi](docs/assets/devices/ipad-paris-trip-folder-02.webp) · [Paris trip iPhone çekimi](docs/assets/devices/iphone-paris-trip-folder.webp)

### İngilizce iPhone Duo serisi

Mindrop V2’deki sekiz yatay iç ekran çekimini Night Sky cihaz çerçevesine yerleştir. İngilizce mağaza serisini `2853 × 2007 px` hazırla. Geniş iç ekranın klasör kenar çubuğunu ve dikey araç çubuğunu, akışın parçası oldukları karelerde görünür tut. [Apple ekran görüntüsü ölçüleri](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

1. **Find it in Spotlight.** “Search the keyword. See what you saved.” alt metniyle aç ve `gate → C24` sonucunu büyüt.
2. **Two fields. You’re done.** Yeni Kayıt ekranındaki `film recommendation → Arrival (2016)` alanlarını öne çıkar.
3. **One trip. One folder.** Paris trip klasörünü kenar çubuğuyla göster ve `gate → C24` kartını büyüt.
4. **Keep the steps handy.** Kahve makinesi bakım adımlarını geniş detay ekranında göster.
5. **Share Wi‑Fi with a scan.** Misafir ağının gerçek QR kodunu boş kenarlarıyla büyüt.
6. **Keep it in your Stack.** Açık Stack ekranında seçilmiş altı kaydı kenar çubuğuyla birlikte göster.
7. **See it at a glance.** `gate → C24` örneğini Ana Ekran ve Kilit Ekranı widget’larında göster.
8. **In sync with iCloud.** Aynı Paris otel adresini Duo ve iPad çekimlerinde öne çıkar.

### İngilizce Mac serisi

Altı kare, `2880 × 1800 px` (16:10), alfa kanalı olmayan PNG. Başlık ve alt metin solda, bileşenler sağda. Açık kareler kırık beyaz `#F7F4EC` zeminde gece laciverti metin ve kobalt `#3456D1` vurgu, koyu kareler `#263554` → `#101522` gradyanında fildişi metin ve açık kobalt `#B9CAFF` vurgu kullanır; ikisi sırayla gelir. Bileşenler menü çubuğu panelinin parçalarıdır ve [MenuBarPanelView.swift](Mindrop/App/MenuBar/MenuBarPanelView.swift) ile birebir çizilir. Kaynak, render betiği ve mağaza metinleri [AppStore/Mac](AppStore/Mac/copy.md) klasöründedir.

1. **Capture it now. Find it later.** İkinci satır kobalt. `film recommendation → Arrival (2016)` yazılmış kayıt kartı ve altında aynı kaydın Spotlight satırı.
2. **Capture it in a keystroke.** İkinci satır açık kobalt. Tanıtımdaki ⌃ ⌘ M tuş kapakları ve `gate → C24` yazılmış kayıt kartı.
3. **Find it in Spotlight.** **Spotlight** ince çemberle. `gate`, `film recommendation` ve `printer ink` için üç Spotlight satırı.
4. **Keep it at hand.** İkinci satır açık kobalt. Beş satırlı Yığın: biri kopyalanmış, biri süreli.
5. **Keep it a day. Or for good.** İkinci satır kobalt. Kategori, Sakla, Hassas ve Yığın’a ekle seçenekleri.
6. **Private things stay private.** İkinci satır açık kobalt. `door code · 🔒` Spotlight satırı ve kilitli kayıt.

### İngilizce Apple Watch serisi

Mindrop V2’deki üç Apple Watch çekimini `422 × 514 px` mağaza görseli olarak hazırla. Arayüzü yalnızca saat çerçevesinin içindeki özgün tam çekimde göster. Üç karede aynı Watch Ultra çerçevesini ve ölçeği kullan. [Apple ekran görüntüsü ölçüleri](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

1. **Two fields. You’re done.** `Gate → C24` girilmiş kayıt formunu göster. Açık zeminde **Two fields** ifadesini kobaltla vurgula.
2. **Save here. Find it in Spotlight.** Kaydet düğmesini ve iPhone’un kaydı Spotlight’a eklediğini açıklayan ekranı göster. Koyu zeminde **Find it in Spotlight** ifadesini açık kobaltla vurgula.
3. **See it at a glance.** `gate → C24` örneğini saat kadranındaki Mindrop komplikasyonunda göster. Açık zeminde **at a glance** ifadesini kobaltla vurgula.

## Çalışma sırası ve kaynaklar

Önce uygulama tasarımını güncelle ve yeni sürümden gerçek ekran görüntülerini al. App Store görsellerini bu ekranlarla hazırla. Web aşamasında günlük hayat sahnelerinden uygun olanları seç, görselleri Gemini’da yeni ekran görüntüleriyle hazırla ve ardından web sitesini güncelle.

- Uygulama tasarımı için [kayıt ekleme ekranını](Mindrop/Features/MemoryEditor/MemoryEditorView.swift), [iPhone ana ekranını](Mindrop/Features/MemoryList/MemoryListView.swift), [Mac kütüphanesini](Mindrop/Features/MemoryList/MacLibraryView.swift) ve [detay ekranını](Mindrop/Features/MemoryDetail/MemoryDetailView.swift) incele. İlk görsel referanslar masaüstündeki `Mindrop App Store Screenshots/01-iPhone-Dynamic-Island/en-US` klasöründedir.
- Web için [sayfa kaynağını](docs/index.html), [stilleri](docs/assets/site.css) ve [Spotlight demosunu](docs/assets/demo.js) kullan. Pazarlama metinlerini [gerçek font dosyasıyla](docs/assets/bricolage-grotesque.ttf) diz ve [lisansını](docs/assets/bricolage-grotesque-OFL.txt) fontla birlikte sakla.
- Pazarlama iddialarını [proje belgeleri](README.md), [gizlilik açıklaması](docs/privacy.html) ve gösterilecek uygulama sürümünün gerçek cihaz davranışıyla eşleştir. [Eski mağaza taslağını](AppStore/copy.md) önceki örnekleri ve ekran sırasını görmek için kullan. İçindeki gizlilik ve güvenlik metinleri eski ürün davranışını anlatır.
