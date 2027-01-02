import 'package:flutter/material.dart';
import 'ambient.dart';
import 'strings.dart';
import 'ui.dart';
import 'version.dart';

// ---------------------------------------------------------------
// YENİLİKLER: güncelleme sonrası ilk açılışta bir kez gösterilir;
// Ayarlar > Yenilikler ile tekrar açılabilir.
// Her sürümde aşağıdaki liste yeni sürümün maddeleriyle değiştirilir.
// ---------------------------------------------------------------
List<String> whatsNew() => [
      tx('Ayarlar: Uygulamalar ve araçlar artık Aktif / Araç / Ana Ekran sütunlu aç-kapa listesi; widget bölümleri ve söz türleri de düğme listesi.'),
      tx('Uzun açıklamalar başlığın yanındaki "?" simgesinin arkasına alındı; dokununca açılır.'),
      tx('Ana ekran arka planı: Ayarlar > Ana ekran > "Hava durumu arka planı" ile Hava durumu sayfasındaki hareketli sahne (ayın evresi dahil) ana ekranda oynar.'),
      tx('Namaz vakitleri: uyarı süresi ve "kıldın mı?" sorusu ayrı kartlar. Soru bildirimi artık sayaçsız gelir ve kapatılana kadar durur.'),
      tx('"İstatistik" adı "Rapor" oldu (sol menü, Günlük ve Rutinler raporu).'),
      tx('Google ile giriş ve Google Drive yedeği: Ayarlar > Yedekleme. Elle ya da otomatik yedekle birlikte Drive\'ın gizli uygulama alanına yüklenir, oradan geri yüklenir (en yeni 3 yedek tutulur). Önce Google Cloud kurulumu gerekir: GOOGLE_KURULUM.txt.'),
      tx('İngilizce ek konulara (relative clauses, gerund/infinitive, zarflar, bağlaçlar, fiiller, zamirler, edatlar, zamanlar) örnek sorular eklendi.'),
      tx('Çalışma kartları: konu sayfasında sol üstteki "Çalışma kartları" ile kelime, kalıp, örnek ve soru kartları; yukarı kaydırarak sonraki karta geçilir, dokununca anlam/cevap görünür.'),
      tx('İngilizce kalıp cümleleri ayrı kartlar olarak, Türkçe karşılıklarıyla çalışılabilir. Ünite ve gramer konularına örnek sorular eklendi.'),
      tx('Karta özel örnekler: Türkçe (neden-sonuç, amaç-sonuç, koşul, karşılaştırma) ve Matematik (EBOB, EKOK, asal çarpan, bölünebilme) için çok sayıda çözümlü örnek.'),
      tx('Hava widget\'ında gece ayın gerçek evresi gösterilir.'),
      tx('Ana widget için arka plan seçeneği: tema ya da hava durumu sahnesi (Ayarlar > widget; sahne widget\'ta sabit görünür).'),
      tx('Din Kültürü konularına örnek cümleler / sorular eklendi (9 konu, cevaplı). İngilizce örnekleri sonraki sürümde.'),
      tx('Türkçe: yeni konular "Vurgu, tonlama ve durak" ve "Arasöz ve ara cümle" (bilgi kartları ve örnek sorular).'),
      tx('İnkılap Tarihi konularına örnek cümleler / sorular eklendi (cevaplı, "Cevabı göster" ile).'),
      tx('Fen konularında bazı örneklerin iki kez görünmesi düzeltildi.'),
      tx('Örnek cümleler: derslerde her bilginin sol altında "Örnek cümleler" bağlantısı. Önce cevapsız sorular, "Cevabı göster" ve "Hepsinin cevabını göster", her örnekte sesli okuma. Bu sürümde Türkçe, Matematik ve Fen konuları var; İnkılap, Din ve İngilizce sonraki sürümde.'),
      tx('Kayıt penceresi artık kendiliğinden başlamaz: mikrofona dokununca kayıt başlar, tekrar dokununca duraklar.'),
      tx('Okuma ayarları: hoparlöre uzun bas ya da Ayarlar > Sesli okuma. Hız, okuma motoru, Türkçe ve İngilizce ses seçilir; "Dinle" ile denenir.'),
      tx('İngilizce ünite sayfaları Konular, Gramer ve Kelimeler açılır bölümlerine ayrıldı; kelimeler 10\'arlı gruplar.'),
      tx('İngilizce (LGS) "Genel tekrar" grubu (Ünite özetleri, Kelime) kaldırıldı.'),
      tx('Sol menü: "Kategoriler" yerine "İstatistik" (Günlük ve Rutinler). Rutinler sayfasında sol üstte istatistik simgesi.'),
      tx('Ajanda > Günlük sadece yazma yeri oldu: metin, ses ve fotoğraf eklenir; üstteki simgeden günlük istatistiği açılır. O gün girilen veriler istatistik sayfasına taşındı.'),
      tx('Namaz bildirimi tek satır: "X vaktine kalan süre" + büyük kırmızı sayaç; vakit girince kesin kalkar (eksi sayaç yok); çift bildirim temizlenir.'),
      tx('Ses kayıtlarına ad verilir (kayıt penceresinde ya da kalem düğmesiyle); satırda ad, tarih ve toplam süre görünür; kayda devam edince sayaç eski süreden başlar.'),
      tx('Kayıt penceresinde tek simge: dalgalanan mikrofon (dokununca duraklat / devam).'),
      tx('Ders konu başlıkları (Anlam bilgisi, Dil bilgisi...) açılır grup kartı oldu.'),
      tx('İngilizce ünite: kelimeler 10\'arlı gruplar ("Grubu oku" ile sesli), kalıplar ve gramer ayrı bölümde rozetli satırlarla.'),
      tx('Kayıtlı sesin üzerine devam: kayıt satırındaki mikrofon düğmesiyle yeni kısım eskisinin sonuna eklenir (tek dosya).'),
      tx('Sesli okuma kendi dilinde: İngilizce kısımlar İngilizce, Türkçe kısımlar Türkçe okunur. Bilgi kartı, soru kalıpları, örnek sorular, ifade tablosu, not ve tekrar kartlarının yanında hoparlör var; uzun basınca okuma hızı ayarlanır.'),
      tx('Namaz geri sayım bildirimi: artık tek bildirim; başlık beyaz (temaya uyar), sayaç büyük kırmızı. Eski sürümlerden kalan çift bildirim temizlenir.'),
      tx('Kısayollar: ders, konu, Borsa ve medya sekmeleri için üst çubukta raptiye; uygulamanın ana ekranına ya da telefonun ana ekranına eklenebilir.'),
      tx('Günlük sayfasında seçilen günün girilen verileri (kayıtlar, yapılacaklar, diğer kayıtlar) görünür; verisi olan günler takvimde işaretlidir.'),
      tx('İngilizce soru kalıpları: şıklı örnek sorular (dokununca cevap ve Türkçe açıklama), soru kökü / kalıp tablosu, ipuçları ve 5 yeni kalıp.'),
      tx('İngilizce bilgi kartları: her ünite ve gramer konusuna yeni parçalar; 4 yeni gramer konusu.'),
      tx('Borsa grafiği yenilendi: 1G (5 dk), 5G (saatlik), 1A, 6A, 1Y, Tümü; dolgulu alan veya mum; fiyat/tarih eksenleri, dokunup kaydırınca çapraz çizgi ve değer; hatalı sıfır noktalar elenir.'),
      tx('Notlara başlık, kapalı kart (oka basınca açılır) ve sesli okuma; bilgi kartlarında da sesli okuma.'),
      tx('Ders içeriklerinde arama (konu adına göre); Türkçe, Fen, İnkılap, Din bilgi kartları çok genişletildi.'),
      tx('Ses kaydı penceresi: ortada büyük Duraklat, solda Vazgeç, sağda Kaydet.'),
      tx('Ekle ekranında rutinler için “Hedef yok” anahtarı.'),
      tx('Yedek: açma/kapama anahtarı ve ◀ ▶ ile gün sayısı; medya sekmeleri tek ekrana sığar.'),
      tx('Rutinlerde “Hedef yok” seçeneği: sayı girmeden daireye dokunarak sadece “yapıldı” işaretlenir (ilaç al, oruç tut...).'),
      tx('Ses kaydında Duraklat / Devam: Kaydet’e basana kadar tek dosya (tüm kayıtlarda geçerli).'),
      tx('Otomatik yedek artık .zip (ses ve ders kayıtları dahil); gün aralığı seçilebilir (1/3/7/10/15/30).'),
      tx('İngilizce kelime ve kalıplar: ilk bakışta sadece İngilizce, anlam göz simgesiyle açılır; her kelimeye örnek cümle ve Türkçesi eklendi.'),
      tx('Kelime kartı: daraltıldı, dokununca çevrilir (ön yüz İngilizce + örnek cümle, arka yüz Türkçe).'),
      tx('Borsa: 3 harfle hisse arama, ana bölümler düzenlenebilir (ekle/sil/sırala), sınırsız izleme listesi.'),
      tx('Ses kaydı uyarı yazısı düzeltildi.'),
      tx('Açılış ekranı: hareketli su dairesi (yüzde = bugünkü hedef), 5 sn sabit süre, “Devam” yazısı ve ipucu kaldırıldı.'),
      tx('Açılış ekranında hadis ve ayet yazıları ekranın altına kaydırıldı.'),
      tx('Açılış ekranına sabit hadis (Buhârî, Müslim) ve ayet (Kehf 18/46) eklendi.'),
      tx('Namaz geri sayım bildirimi: büyük ve kırmızı geri sayım sayacı (başlık küçük kırmızı, alt satır gri).'),
      tx('Borsa: Medya sayfasında yeni "Borsa" sekmesi (BIST endeksleri, döviz, altın, kendi hisse listen; grafik için satıra dokun).'),
      tx('Ders sayfalarına genel not ve ses kaydı; LGS sayfasında "Not ve kayıtlar" sekmesi (hepsi tek yerde, aramalı).'),
      tx('Namaz geri sayım bildirimi yenilendi: kırmızı büyük başlık, altında büyük geri sayım sayacı.'),
      tx('Rüzgâr listesi: saatlik tam liste, hız ve hamle aynı kaynaktan.'),
      tx('Medya widget: yuvarlak oynat / duraklat düğmeleri. Widget hava yenileme: aşama kaydı ve "Şimdi dene" düğmesi (Ayarlar > Ana ekran).'),
      tx('Widget: namaz vaktinde geri sayım negatife düşmesin diye her vakte özel ayrı yenileme alarmı eklendi.'),
      tx('Widget her 10 dakikada bir yenilenir; kapalıyken gece/gündüz sahnesi artık namaz vakitlerine göre doğru seçilir (kışın akşam erken kararınca gündüz kalmıyor).'),
      tx('Widget hava durumu: kapalıyken yenilemenin son durumu Ayarlar > Ana ekran araçları altında görünür; yenileme 10 dk\'da bir denenir ve zincir koparsa yedek alarm devreye girer.'),
      tx('Açılış ekranı 5 saniye sonra kendiliğinden geçer; "Geç" düğmesi kalktı, yüzdeli halkadaki "Devam" yazısına basınca da geçer.'),
      tx('Namaz sayfası yenilendi: Vakitler (gün yayı, sonraki vakte canlı geri sayım), İmsakiye (aylık tablo), Takvim (Hicrî / Miladî) ve Dinî günler. Uyarı süresi tüm vakitler için ortak tek ayar.'),
      tx('Ders programı: tablo altına program notu; saat penceresinde ders dışı serbest yazı ve ders için konu yazma. Konu tabloda dersin altında küçük görünür.'),
      tx('Meditasyon: üstte sadece semboller (seçilenler altında sıralanır), daire sayfanın ortasında, süre üstte. Dairenin içinde küçük kelime ve büyük nefes yazısı. 4 tam ekran stil (Göl, Aura, Yağmur, Akış) ve 8 renk.'),
      tx('Namaz bildirimi başlığı büyük ve kırmızı.'),
      tx('Ders programı: yatayda üst katmanlar tek satıra iner (program menüsü başlıkta, Günlük / Haftalık düğmesi çubukta) ve ekran tam ekran olur.'),
      tx('Programa özel saat aralığı ve gün kapsamı: program menüsü > Saat ve gün ayarı (tüm hafta / hafta içi / hafta sonu).'),
      tx('Namaz uyarısı: "Kalan süre" yazısı büyük ve beyaz. Bir sonraki vakte 1 saat kala "namazı kıldın mı?" bildirimi gelir, 5 dakika geri sayıp kalkar (Vakitler ve uyarılar sayfasından kapatılır).'),
      tx('Meditasyon: ortadaki daireye dokun başlat / durdur, uzun bas sıfırla. Seans sırasında sadece nefesle büyüyen tam ekran dalga, daire ve süre görünür. Dairedeki kelime seçilen frekansa göre değişir (Şifa, Dönüşüm, Huzur...). Nefes, ses, titreşim, Hz ve müzik dairenin üstünde; kayda ekle, rutine kaydet ve kayıtlar altında.'),
      tx('Bir şey çalıyorsan tüm sayfaların altında mini oynatıcı çubuğu görünür (oynat / duraklat, dokununca Medya, x ile gizle).'),
      tx('Haftalık program tablosu: saat başı satırları (20:00-21:00), dersi olmayan saatler ince; ders adları 3 harfe kısalır (Mat). Saate dokununca ders seçme penceresi (isim sıralı, Ekle); dersi basılı tutup başka saate sürükleyerek taşırsın.'),
      tx('Ders ekle: dersler isim sıralı ve küçük puntolu; önce dersler, sonra günler, sonra saatler seçilir, Ekle ile hepsi eklenir. Altta seçili günlerin programı görünür, dokununca ders kalkar.'),
      tx('Meditasyon: süre tek yerde; sayı girişi ve − / + (1 dk), 0 yazarsan süresiz. Ortadaki balona dokununca seans başlar (yazısı Başlat).'),
      tx('Ders ekleme ekranı yenilendi: üstte gün çipleri (çoklu), her saat satırında tüm dersler; programdaki dersler mavi, dokununca eklenir / kalkar. Saatler 15 dakikalık listeden seçilir, bitiş otomatik +40 dk. Kendi dersini ekleyebilirsin.'),
      tx('Ders programı Araçlar > Ajanda altına taşındı (ana ekrana kısayol eklenebilir). Ders çalışma içinde sadece görüntüleme: Günlük / Haftalık, tam ekran.'),
      tx('Meditasyon ve nefes sayfası sadeleşti: nefes düzenleri tek menüde, seçince Hazır olur ve Başlat ile başlar; ses / titreşim / frekans / müzik tek satırda; kayıtlar altta kapalı. Titreşim animasyon ve sesle aynı zamandan yürür.'),
      tx('Yapılacak listesi maddesi düzenlenirken metnin tamamı görünür (çok satırlı).'),
      tx('Notlar, Hatırlatıcılar, Günlük ve Medya sayfalarında Ana ekrana ekle artık Rutinler\'deki gibi üst çubukta ev düğmesi.'),
      tx('Namaz bildirimi: vakte kalan süre geri sayar ve vakit girince kalkar (bildirim metninden sabit dakika kaldırıldı).'),
      tx('Ana ekranda yaklaşan milli / dini gün kartı sola kaydırınca gizlenir; ekran yenilenince geri gelir.'),
      tx('Yapılacak maddesi yazarken uzun metin alt satıra kayar ve Enter yeni satır açar (Ekle düğmesi kaydeder).'),
      tx('Namaz vakti bildirimi (ör. \'Akşama 5 dk kaldı\') geriye doğru sayar ve vakit girince kendiliğinden kalkar.'),
      tx('Pomodoro: hazır sürelerin yanında Süre ekle ile kendi çalışma / mola sürelerini kaydedersin; eklenenler çip olarak durur, x ile silinir.'),
      tx('İstatistik sayfasında gün gün listede rutinler tıklanır (işaretle, değeri değiştir, tiki kaldır); geri dönünce menü kaldığın yerde açılır.'),
      tx('Meditasyon sırasında ekran kapanınca da titreşim sürer (titreşim telefonun titreşim servisinde çalışır).'),
      tx('Nefes ve Meditasyon tek sayfada birleşti: nefes al-tut-ver düzenleri, kendi eklediğin süreler ve Süresiz seçeneği Meditasyon ve nefes sayfasında.'),
      tx('Haftalık ders programı: tablo ve gün gün görünüm; birden fazla program eklenir, kopyalanır, adı değişir, silinir.'),
      tx('Frekanslarda amaç bilgisi: her sesin altında ne için kullanıldığı yazar, (i) düğmesi ayrıntı gösterir. Bunlar yaygın inanışlardır; bilimsel kanıtı sınırlıdır.'),
      tx('Medya widget\'ında oynat / duraklat düğmeleri büyüdü; çalmıyorken oynatınca uygulama ekranı açık kalmadan çalmaya başlar.'),
      tx('Rutini üst üste günlerde yapınca \'2 günlük seri yaptın\' bilgisi çıkar.'),
      tx('Hava widget\'ında bulutlar havaya göre gri tonlarında ve soluk; açık havada bulut yok.'),
      tx('Rutine bağlarken öneri: rutin adına göre uygun araçlar ve telefondaki uygulamalar (ör. dini içerik: Zikirmatik, Sebat). Uygulama içindeki belirli bir yere adres (derin bağlantı) ile bağlanabilir.'),
      tx('Ekle penceresi: Kategori ve Alt kategori tek çerçevede, Serbest satır en altta (Kaydet\'in altında). Klavye açılınca pencere uzar ve içerik üstte sıkışmaz.'),
      tx('Rutinler ve Yapılacaklar: üst çubukta Araçlar düğmesi geri okun yanında; raptiye ve ev düğmeleri (basınca yeşil), Rutinler\'de en sağda ayarlar (Rutinleri düzenle). Alttaki Ana ekrana ekle anahtarı ve Rutinleri düzenle satırı kalktı. Bildirimler: Ana ekrana satır eklendi, Ana ekrana kısayol eklendi.'),
      tx('Takvim şeridi küçüldü: yazılar daha küçük, aralıklar daha dar.'),
      tx('Sayfa arka planları sakinleştirildi: tüm renkler mavi, yeşil ve gri-mavi tonlarında; şekiller ve zemin geçişi eskisinden çok daha saydam ve hafif. Ayarlar\'daki belirginlik seçeneği aynen çalışır.'),
      tx('Hava durumu widget\'ı uygulama kapalıyken de yenilenir: telefon yarım saatte bir kısa süre uyanıp güncel havayı alır (sıcaklık, açıklama, saatlik şerit, arka plan sahnesi). Xiaomi gibi telefonlarda uygulamaya Pil tasarrufu > Kısıtlama yok izni vermek gerekebilir.'),
      tx('Kısayollar: Uygulama ekle penceresinde birden fazla uygulama işaretleyip Ekle ile hepsini tek seferde ekleyebilirsin.'),
      tx('Araçlar\'a Kıble pusulası eklendi: konumundan Kabe\'ye yönü bulur, kadran telefonu çevirdikçe döner ve Kabe simgesi kıble yönünü gösterir; tam karşıya gelince yeşile döner ve titrer. Hava durumu ile Kıble yeni Konum başlığı altında toplandı.'),
      tx('Kısayollar sayfası yenilendi: yalnız uygulama simgeleri (kendi amblemleriyle) ızgarada durur. Dokununca açılır, uzun basıp sürükleyince yeri değişir. Alarm kur, Alarmlarım ve Kısayol sil sağ üstteki üç noktadadır; alarmı olan simgenin köşesinde saat rozeti görünür.'),
      tx('Hava durumu widget\'ında bulutlar yeniden düzenlendi: büyük bulutlar boş yerlerde, yazıların arkasında küçük ve soluk bulutlar var. Üç widget türünün (hava ve imsak, yalnız hava, yalnız imsakiye) her biri kendi yerleşimini kullanır.'),
      tx('Namaz vakti geri sayımı saniyeli gösterilir (Yatsıya 1:25:30 kaldı); her telefonda aynı görünür ve uygulama kapalıyken de işler.'),
      tx('Hava durumu ve imsakiye widget\'ları uygulama kapalıyken de kendini günceller: sıradaki vakte kalan süre (örn. Yatsıya 1:25) kendiliğinden işler, vakit gelince ve saat başında şeritler kayar. Hava kutusunda verinin son alındığı saat görünür.'),
      tx('Açılış ekranı yenilendi: kapak görselinin altından açık yeşilden maviye geçen sabit zemin, Araçlar simgeleri, sağ altta küçük Geç düğmesi.'),
      tx('TV küçük penceresi: pencereyi yalnız görüntü doldurur ve çift dokunuşla Android\'in büyük boyutuna geçer. Penceredeki geniş ekran simgesine basınca TV tam ekran oynatıcıda açılır.'),
      tx('Rutinler ve Yapılacaklar sayfalarında hafta şeridi ve takvim: gün seçip o günün listesine bakar, geçmiş günleri düzenlersin. Günün altındaki nokta durumu gösterir (yeşil hepsi tamam, turuncu kısmen, gri hiç).'),
      tx('Rutinler sayfasına geri geldi: + Rutin ekle düğmesi, kategori çipleri, Diğer kayıtlar ve serbest satırlar. Yapılacaklar artık Araçlar > Ajanda menüsünde.'),
      tx('Telefondan arka plan resmi artık kırpılmadan, tamamı ve oranı bozulmadan görünür; açıkta kalan yerler standart arka plan ya da sabit gri ile dolar. Varsayılan saydamlık ve bulanıklık sıfır.'),
      tx('Telefondan seçilen arka plan resmi küçük ya da kare olsa bile ekranı tamamen kaplar.'),
      tx('Radyo ve müzik bildirimindeki ■ düğmesine basınca bildirim hemen kapanır; uygulamadan çıkmak gerekmez.'),
      tx('Ayarlar > Arka plan: Standart / Telefondan seçimi ve diğer ayarlar anında görünür.'),
      tx('Ayarlar: süre kutuları (özlü söz sıklığı vb.) artık sabit yükseklikte; sonsuz uzayan kutu sorunu giderildi.'),
      tx('Ana ekran arka planı yenilendi: kalp kalktı; büyük baloncuklar, uzun S, çift S, baloncuk kümesi, yarım daireler, dalga katmanları ve spiral eklendi (toplam 10 şekil). Şekiller daha belirgin, yumuşak ton geçişli ve kavisli çizgili.'),
      tx('Ayarlar > Ana ekran > Arka plan: şekli sabitleyebilir, belirginliği seçebilir ya da Telefondan istediğin kadar resim ekleyebilirsin. Resimler seçtiğin sürede (elle yazılır) ya da her açılışta değişir; saydamlık ve bulanıklık şerit çubukla ayarlanır.'),
      tx('Hava widget\'ı: yağmur şiddeti yağış ihtimaline göre 3 kademe (hafif, orta, sağanak); bulutlar seyreltildi. Tek hava widget\'ı 4×2\'ye sığar, yarına geçişte dikey çizgi, şimdiki saatin altı çizili. Medya widget\'ı sığacak şekilde küçüldü.'),
      tx('Araçlar\'daki "Kişisel" grubunun adı "Ajanda" oldu.'),
      tx('Hava durumu widget\'ında yağışlı havada olasılık da yazılır: "Yağmurlu %43".'),
      tx('Ana ekran kısayolları uzun basıp sürükleyerek yeniden sıralanır; "Ekle" kutusu kaldırıldı.'),
      tx('Widget\'lar: \'Hepsi bir arada\' kalktı. Rutinler ve Yapılacaklar ayrı iki widget oldu. Medya widget\'ı yenilendi: üstte çalan yayın ve duraklat düğmesi, her sayfada 2 radyo ve 2 TV kanalı (oklarla diğerleri), sabit boyutlu kutular. Hava durumu widget\'ı 4×2\'ye sığar.'),
      tx('Titreşim artık telefonun gerçek titreşim motoruyla veriliyor (Meditasyon, Nefes, Zikir, Pomodoro, Sayaç, Kaza): sistemin dokunma geri bildirimi ayarı kapalı olsa bile çalışır.'),
      tx('Yeni widget\'lar: yalnız Hava durumu ve yalnız İmsakiye (Ayarlar > Ana ekran araçları ya da ana ekranda uzun basıp Widget\'lar\'dan). Bildirimler widget\'ı kaldırıldı; hava + imsak widget\'ında yazılar bir tık büyüdü.'),
      tx('Rutinler widget\'ında hedefi tamamlananlar en alta iner ve sıra uygulamadaki Rutinler ile aynıdır. Widget\'taki bir rutine dokununca uygulama ana ekranı değil Rutinler sayfası, Yapılacaklar maddesine dokununca Notlar sayfası açılır.'),
      tx('Ana ekrandaki kısayollar uzun basıp sürüklenerek sıralanır. Kısayol ızgarasındaki \'Ekle\' kutusu kalktı; kısayolları araç sayfalarındaki raptiyeyle ya da Ayarlar > Uygulamalar ve araçlar\'dan eklersin.'),
      tx('Hava ve imsak widget\'ında şu anki saatin ve sıradaki vaktin altında kalın, yuvarlak beyaz bir çizgi görünür.'),
      tx('Araçlar menüsünden ayrı \'Hatırlatıcılar\' satırı kalktı; hatırlatıcılar Notlar\'ın içinde (Hatırlatıcılar çipi ve kutular).'),
      tx('Notlar\'da hatırlatıcı kutuları ve not kartları artık tek ortak sırada: hepsi birbirinin yerine uzun basıp sürüklenebilir. Sabitli notlar da serbestçe taşınır; \'Yeni başlık\' kutusu hep sonda kalır.'),
      tx('Hava ve imsak widget\'ında kutular kalktı: yalnız şu anki saat ve sıradaki vakit kalın ve altı çizili. Yazılar (yağmurlu saatler dahil) beyaz, gölgesi güçlendi; saat ve vakit kutuları yazıya göre büyütüldü, \'Yarın\' etiketli saat artık kesilmiyor.'),
      tx('Hatırlatıcı başlıklarının simgesi başlıktaki kelimeye göre kendiliğinden seçilir (doğum günü → pasta, kasko/muayene → araba, fatura, ilaç, tatil...). Paletten seçtiğin simge her zaman önceliklidir.'),
      tx('Notlar sayfasında Tümü seçiliyken Milli günler ve Dini günler kutuları da görünür. Hatırlatıcı kutularına ve not kartlarına uzun basıp sürükleyerek yerlerini değiştirebilirsin; not kartının menüsü artık sağ alttaki ⋮ düğmesinde.'),
      tx('Ana ekranda bölüm başlıklarına (Rutinler, Yapılacaklar, Notlar...) uzun basıp sürükleyerek sıralarını değiştirebilirsin.'),
      tx('Araç simgesi (raptiye ve çekiç-anahtar) Rutinler, Notlar ve Günlük sayfalarında da var; sağdan Araçlar menüsü açılır.'),
      tx('Hava ve imsak widget\'ında saat ve namaz kutuları büyütüldü, yazılar artık kesilmiyor; alttaki boşluk kullanıldı. Büyük widget\'taki Hatırlatıcı kartı kaldırıldı.'),
      tx('Ana ekranda Notlar, Rutinler, Yapılacaklar ya da Günlük açılınca kısayollar artık kaybolmaz; yalnız klavye açıkken (yazarken) gizlenir.'),
      tx('Rutinler: "Ana ekrana ekle" anahtarı ve sola kaydırıp kaldırma düzeldi. Araçlar > Rutinler sayfasında biten rutinler en alta iner ve ≡ ile sürüklenerek sıralanır; sıra ana ekranla ortaktır.'),
      tx('Hatırlatıcılar artık Notlar\'ın içinde: + düğmesinden "Hatırlatıcı" ekle, her başlık (Doğum günü, Araba...) bir kutu olur, kayıtlar kutunun içinde görünür. Kayıt başına 3 hatırlatma (kaç gün önce ve saat) yazılır; başlık simgesini sen seçersin. Milli ve Dini günler kutularında bayram hatırlatma günleri ayarlanır. Eski Hatırlatıcılar sistemi kaldırıldı.'),
      tx('Süre girilen yerlerde hazır düğmeler kalktı; saat, dakika (ve gerekirse saniye) kutularına istediğin süreyi yazarsın: giriş hatırlatması, hızlı alarm, aralıklı alarm, uyku zamanlayıcısı, sayaç, namaz uyarısı, söz sıklığı.'),
      tx('Ayarlar > Uygulamalar ve araçlar tek listede: her satırda Göster, Araçlar\'da ve Ana ekranda düğmeleri. Özlü sözler, söz kartı ve ipucu kartı tek bölümde. Rutinler ve Yapılacaklar\'ın ana ekran anahtarı yalnız kendi sayfasında.'),
      tx('Sol menü ve Ayarlar bölümleri tonlu renkli kartlara dönüştü: her biri kendi renginde gradyan, ince çerçeve ve yuvarlak simge taşır. Koyu temada tonlar otomatik koyulaşır.'),
      tx('Ana ekranda yenileyince (aşağı çekince) "Son N saattir rutin girişi yok" satırı geri gelmez; uygulama yeniden açılınca görünür.'),
      tx('Sol menüden "Kategorileri düzenle" kalktı (Araçlar > Rutinler > Rutinleri düzenle). Ayarlar > Güvenlik ve yedek\'ten eski metin yedeği (kopyala/yapıştır) kaldırıldı; dosya yedeği ve otomatik yedek duruyor.'),
      tx('Hava ve imsak widget\'ında "Şimdi" ve sıradaki namaz kutusunun içi koyu, çerçevesi beyaz oldu; beyaz yazı artık net okunur.'),
      tx('Zamanlama > Alarm: aralıklı alarm eklendi (örn. 13:15\'te başla, 1 saat arayla, 22:00\'de bitir). Tek satırda görünür, tek anahtarla açılıp kapanır. Üstte "15 dk / 30 dk / 1 saat sonra" hızlı alarm düğmeleri var.'),
      tx('Hava ve imsak widget\'ında yağmur damlaları azaldı. Okla kaydırılan şeritler 15 saniye sonra kendiliğinden Şimdi\'ye döner.'),
      tx('Meditasyon sesleri artık baştan başlarken duraksamıyor (kesintisiz döngü). Ses seçim sayfasındaki "Kesintisiz döngü" anahtarıyla kapatabilirsin. Gürültüler 24 saniyelik, birleşimi yumuşatılmış yeni kayıtlarla değişti.'),
      tx('Meditasyona çok sayıda yeni ses eklendi: Delta, Theta, Alfa, Beta ritimleri ve Schumann 7,8 Hz, yeni saf frekanslar (111, Om 136,1, 417, 480 Hz), mavi ve mor gürültü, hafif yağmur, sağanak, okyanus dalgaları, dere, şelale, rüzgâr, kütüphane, şömine ve cırcır böceği. Liste gruplara ayrıldı. Doğa sesleri bilgisayarla üretilmiştir.'),
      tx('Açık havada gündüz ışıltılı güneş, gece ay ve yıldızlar görünür: hava sayfasında canlı (dönen ışınlar, göz kırpan yıldızlar, ara sıra kayan yıldız), widget\'ta yüksek çözünürlüklü resim olarak.'),
      tx('Hava durumu sayfasında kartlar daha saydam, yağmur çizgileri kalın ve belirgin, yağmurlu havada gökyüzü rengi daha koyu; arkadaki efekt artık görünür. Bulutlar da kabarık şekle geçti.'),
      tx('Hava ve imsak widget\'ında bulutlar gerçek bulut gibi kabarık, gölgeli ve farklı boylarda. Alt satır ("İmsaka … kaldı") ve imsak kutusu kesilmez: boşluklar daraltıldı, yarının vakti "Sal 06:26" diye tek satırda yazılır.'),
      tx('Ana ekranda yeni kısayol ızgarası: yuvarlak köşeli kare simgeler. Her araç sayfasının üst çubuğundaki raptiyeyle o aracı ana ekrana ekler ya da kaldırırsın (Meditasyon, Su, Namaz dahil hepsi). Rutinler simgesinde 0/14 rozeti var; üstteki Rutinler satırı kalktı.'),
      tx('Araçlar: Hava durumu "Sağlık ve denge" grubuna, Cüzdan "Kişisel" grubuna taşındı.'),
      tx('Hava ve imsak widget\'ında sıradaki namaz vakti belirgin halkayla, şu anki saat "Şimdi" yazısı ve halkayla vurgulanır. İmsak kutusu artık kesilmez. Şeritler ~2 dakika dokunulmayınca başa döner.'),
      tx('Ayarlar sadeleşti: 13 bölüm 7\'ye indi (Profil ve hatırlatma, Ana ekran, Görünüm ve dil, Uygulamalar ve araçlar, Sesli komut, Güvenlik ve yedek, Hakkında). Hiçbir ayar silinmedi, sadece yerleri birleşti.'),
      tx('İpucu ve soz kartlarında da gizle artık diğer satırlardaki gibi sola kaydırınca sağ tarafta çıkar; sağa kaydırınca yenisi gelir.'),
      tx('Hava ve imsak widget damlaları gerçekçi hâle geldi ve widget büyüyünce bozulmaz. Yazılar daha beyaz ve net, saatlik şerit ile imsak kutuları kesilmez.'),
      tx('Hava ve imsak widget\'ı yenilendi: arka plan anlık havaya göre değişir (yağmurda cam damlaları, güneş, bulut, kar, fırtına, sis; geceleri yıldız ve ay). Üstte kompakt Anlık ve Günlük bölümleri, altında saatlik şerit, namaz şeridi ve \'İkindiye … kaldı\' satırı var.'),
      tx('Saatlik şeritte gün değişen saatin üstünde "Yarın" etiketi çıkar. Oklar 2-3 saat birden kaydırır, baştaki/sondaki ok sönük olur. Şeride dokununca uygulama açılır.'),
      tx('Uygulamadaki hava kartında üst satır "en yüksek, en düşük, yağış" ve yağış özetini birlikte gösterir, sığmazsa kendiliğinden kayar; alttaki ayrı satır kalktı.'),
      tx('Hava durumu sayfasında üst çubuk ve sekmeler şeffaf, kartlar yarı saydam: arka plan görünür.'),
      tx('Ayarlar > Ana ekran > Ambiyans arka plan altında yeni \'Sade gradyan\' seçeneği. Medya, Rutinler ve Bildirimler widget\'larında pastel gradyan arka plan.'),
    ];

Future<void> showWhatsNew(BuildContext context, {bool updated = false}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final p = palOf(ctx);
      return AlertDialog(
        title: Text(updated ? tx('Uygulama güncellendi') : tx('Yenilikler')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tx('Sürüm {0}', ['$appVersion ($appBuild)']),
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: p.ink, fontSize: 16)),
              const SizedBox(height: 12),
              for (final line in whatsNew())
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: p.soft)),
                      Expanded(
                          child: Text(line, style: TextStyle(height: 1.35))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tx('Tamam'))),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------
// NELER YAPABİLİR?: Ayarlar > Hakkında > açılır özellik kartları
// ---------------------------------------------------------------
class FeaturesPage extends StatelessWidget {
  const FeaturesPage({super.key});

  static List<(IconData, Color, String, List<String>)> _items() => [
        (
          Icons.checklist_rounded,
          const Color(0xFF2E9E6B),
          tx('Rutin ve kayıtlar'),
          [
            tx('Günlük rutinlerini kategorilere ayırıp her gün işaretle.'),
            tx('Hedeflerini takip et; hepsi bitince küçük bir kutlama görürsün.'),
            tx('Geçmiş günlere bakıp istatistiklerini gör.'),
            tx('Ana sayfada sağa/sola kaydırarak günler arasında gez; aşağı çekince bugüne dön.'),
          ]
        ),
        (
          Icons.edit_note_rounded,
          const Color(0xFF8A6FD1),
          tx('Yapılacaklar ve Günlük'),
          [
            tx('Yapılacaklar listesi: hatırlatıcı ekle, bitmeyenler bugüne taşınır.'),
            tx('Günlüğüne not yaz; takvimden geçmiş notlara ulaş.'),
            tx('Hatırlatıcılar bildirimle gelir.'),
          ]
        ),
        (
          Icons.play_circle_rounded,
          const Color(0xFFE8883A),
          tx('Müzik, radyo, podcast'),
          [
            tx('Telefondaki müziği çal; arka planda ve kilit ekranından kontrol et.'),
            tx('Online müzik: Audius ve Jamendo\'da ara, favorilere ekle.'),
            tx('Radyo ve podcast dinle.'),
            tx('Direksiyon / kulaklık tuşlarıyla sonraki - önceki parçaya geç.'),
          ]
        ),
        (
          Icons.newspaper_rounded,
          const Color(0xFFD1495B),
          tx('Haberler'),
          [
            tx('RSS kaynaklarından haber oku; kendi kaynağını ekle veya Hazır kaynaklardan seç.'),
            tx('Haberleri sesli oku: hızı ve sesi ayarla, kaç haber okunacağını seç.'),
          ]
        ),
        (
          Icons.wb_sunny_rounded,
          const Color(0xFF3E9FD6),
          tx('Hava durumu'),
          [
            tx('Saatlik ve günlük tahmin tek sayfada; bölümleri sıralayabilirsin.'),
            tx('Konumunu ve favori yerlerini seç; ana ekran seçili yeri gösterir.'),
            tx('Deniz durumunda dalga ve rüzgara göre tahmini bayrak rengi görürsün.'),
            tx('Ana ekranda hava durumunun altında namaz vakitleri gösterilebilir.'),
            tx('Bugün / yarın için yoğun yağış, fırtına, aşırı sıcak-soğuk gibi uyarılar.'),
          ]
        ),
        (
          Icons.handyman_rounded,
          const Color(0xFF4F8FA0),
          tx('Araçlar'),
          [
            tx('Sağlık ve denge: meditasyon, nefes, su sayacı.'),
            tx('Zaman ve sayaçlar: sayaç, pomodoro, kronometre, zamanlama (alarm ve başlatıcı).'),
            tx('Dini: zikirmatik ve kaza namazı sayaçları.'),
            tx('Ayarlar\'dan hangi araçların görüneceğini seçebilirsin.'),
            tx('Grupları açıp kapatabilir, sıralayabilirsin.'),
          ]
        ),
        (
          Icons.menu_book_rounded,
          const Color(0xFFC9A227),
          tx('Ders çalışma'),
          [
            tx('Haftalık ders programı ve çalışma planı.'),
            tx('Konu özetleri ve Tekrar et kartları: soruyu gör, cevabı aç.'),
            tx('Soru kalıpları: LGS derslerinde sık çıkan soru tipleri ve çözüm yolları.'),
            tx('Bilmediklerin tekrar karşına çıkar.'),
          ]
        ),
        (
          Icons.account_balance_wallet_rounded,
          const Color(0xFF2E9E6B),
          tx('Cüzdan'),
          [
            tx('Birden fazla cüzdan: Murat, Eymen gibi.'),
            tx('Harcama ve gelirleri kategori ve ödeme şekliyle kaydet (peşin, kredi kartı, banka kartı).'),
            tx('Günlük, haftalık, aylık, yıllık özet ve dağılım.'),
            tx('Borç ve alacakları kısmi ödemeler ve vade hatırlatmasıyla takip et.'),
          ]
        ),
        (
          Icons.shield_rounded,
          const Color(0xFF7A7F88),
          tx('Yedek ve veriler'),
          [
            tx('Tüm verilerini yedekleyip geri yükle.'),
            tx('Uygulama kilidi, tema ve dil seçenekleri.'),
            tx('Verilerin telefonunda saklanır.'),
          ]
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return AmbScaffold(kind: 'settings', 
      backgroundColor: ambBg(p),
      appBar: AppBar(
        backgroundColor: ambBg(p),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(tx('Neler yapabilir?')),
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          for (final it in _items())
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: PageStorageKey('feat_${it.$3}'),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: it.$2,
                    child: Icon(it.$1, color: Colors.white, size: 24),
                  ),
                  title: Text(it.$3,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: p.ink)),
                  children: [
                    for (final line in it.$4)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 7, right: 10),
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                    color: it.$2, shape: BoxShape.circle),
                              ),
                            ),
                            Expanded(
                              child: Text(line,
                                  style: TextStyle(
                                      color: p.ink, fontSize: 14.5, height: 1.4)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
