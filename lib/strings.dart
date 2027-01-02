// ---------------------------------------------------------------
// ÇEVİRİLER: Türkçe metin anahtardır. Dil Türkçeyse metin aynen
// gösterilir; English ise aşağıdaki tablodan karşılığı alınır
// (tabloda olmayan metin Türkçe kalır).
// Parametreli metinlerde {0}, {1} yer tutucu olarak kullanılır.
// ---------------------------------------------------------------

/// Geçerli uygulama dili: 'tr' veya 'en' (AppStore günceller)
String appLang = 'tr';

String tx(String tr, [List<Object> args = const []]) {
  var s = appLang == 'en' ? (_en[tr] ?? tr) : tr;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', args[i].toString());
  }
  return s;
}

const _wdTr = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];
const _wdEn = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _monTr = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];
const _monEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Gün adı (1 = pazartesi ... 7 = pazar)
String wdName(int weekday) =>
    (appLang == 'en' ? _wdEn : _wdTr)[weekday - 1];

const _wdShortTr = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const _wdShortEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Kısa gün adı (1 = pazartesi ... 7 = pazar)
String wdShort(int weekday) =>
    (appLang == 'en' ? _wdShortEn : _wdShortTr)[weekday - 1];

/// Ay adı (1 = ocak ... 12 = aralık)
String monName(int month) => (appLang == 'en' ? _monEn : _monTr)[month - 1];

/// "19 Ekim Pazartesi" / "Monday, 19 October"
String dateLabel(DateTime d) => appLang == 'en'
    ? '${wdName(d.weekday)}, ${d.day} ${monName(d.month)}'
    : '${d.day} ${monName(d.month)} ${wdName(d.weekday)}';

const _en = <String, String>{
  'Hava durumu widget\'ında bulutlar yeniden düzenlendi: büyük bulutlar boş yerlerde, yazıların arkasında küçük ve soluk bulutlar var. Üç widget türünün (hava ve imsak, yalnız hava, yalnız imsakiye) her biri kendi yerleşimini kullanır.':
      'Weather widget clouds rearranged: large clouds sit in the empty areas and only small, faint ones are behind the text. Each widget type (weather and prayer, weather only, prayer only) has its own layout.',
  'Namaz vakti geri sayımı saniyeli gösterilir (Yatsıya 1:25:30 kaldı); her telefonda aynı görünür ve uygulama kapalıyken de işler.':
      'The prayer countdown now shows seconds (Isha in 1:25:30) so it looks the same on every phone and keeps running while the app is closed.',
  'Hava durumu ve imsakiye widget\'ları uygulama kapalıyken de kendini günceller: sıradaki vakte kalan süre (örn. Yatsıya 1:25) kendiliğinden işler, vakit gelince ve saat başında şeritler kayar. Hava kutusunda verinin son alındığı saat görünür.':
      'The weather and prayer-times widgets now keep themselves up to date even when the app is closed: the time left to the next prayer (e.g. Isha in 1:25) counts down by itself, and the strips advance at each prayer time and on the hour. The weather block shows when its data was last fetched.',
  'kaldı': 'left',
  'dk kaldı': 'min left',
  'Açılış ekranı yenilendi: kapak görselinin altından açık yeşilden maviye geçen sabit zemin, Araçlar simgeleri, sağ altta küçük Geç düğmesi.':
      'Splash screen redesigned: a fixed light green-to-blue background starting below the cover image, the Tools icons, and a small Continue button at the bottom right.',
  'TV küçük penceresi: pencereyi yalnız görüntü doldurur ve çift dokunuşla Android\'in büyük boyutuna geçer. Penceredeki geniş ekran simgesine basınca TV tam ekran oynatıcıda açılır.':
      'TV small window: the window is filled by the picture only and double-tap switches to Android\'s larger size. The expand icon on the window opens the TV in the full-screen player.',
  'Bu gün için rutin yok':
      'No routines for this day',
  'Rutin ekle':
      'Add routine',
  'Takvim':
      'Calendar',
  'Rutinler ve Yapılacaklar sayfalarında hafta şeridi ve takvim: gün seçip o günün listesine bakar, geçmiş günleri düzenlersin. Günün altındaki nokta durumu gösterir (yeşil hepsi tamam, turuncu kısmen, gri hiç).':
      'Routines and To-dos now have a week strip and calendar: pick a day, see its list and edit past days. The dot under a day shows progress (green all done, orange partly, gray none).',
  'Rutinler sayfasına geri geldi: + Rutin ekle düğmesi, kategori çipleri, Diğer kayıtlar ve serbest satırlar. Yapılacaklar artık Araçlar > Ajanda menüsünde.':
      'Back on the Routines page: the + Add routine button, category chips, Other entries and free rows. To-dos is now in Tools > Agenda.',
  'Telefondan arka plan resmi artık kırpılmadan, tamamı ve oranı bozulmadan görünür; açıkta kalan yerler standart arka plan ya da sabit gri ile dolar. Varsayılan saydamlık ve bulanıklık sıfır.':
      'A phone background picture is now shown whole, uncropped and undistorted; uncovered areas are filled with the standard background or a fixed gray. Default transparency and blur are zero.',
  'Resmin kapatmadığı yerler':
      'Areas the picture doesn\'t cover',
  'Standart arka plan':
      'Standard background',
  'Sabit gri':
      'Fixed gray',
  'Resim kırpılmaz ve bozulmaz; tamamı görünür. Ekranda boş kalan yerler seçtiğin dolguyla kapanır.':
      'The picture is never cropped or distorted; all of it shows. Empty areas are filled with the fill you pick.',
  'Telefondan seçilen arka plan resmi küçük ya da kare olsa bile ekranı tamamen kaplar.':
      'A background picture from your phone now fills the whole screen even if it is small or square.',
  'Radyo ve müzik bildirimindeki ■ düğmesine basınca bildirim hemen kapanır; uygulamadan çıkmak gerekmez.':
      'Pressing ■ on the radio and music notification now closes it right away; no need to quit the app.',
  'Ayarlar > Arka plan: Standart / Telefondan seçimi ve diğer ayarlar anında görünür.':
      'Settings > Background: the Standard / From phone choice and other options now update instantly.',
  'Ayarlar: süre kutuları (özlü söz sıklığı vb.) artık sabit yükseklikte; sonsuz uzayan kutu sorunu giderildi.':
      'Settings: duration boxes (quote interval etc.) now have a fixed height; the endlessly growing box is fixed.',
  'Arka plan':
      'Background',
  'Standart':
      'Standard',
  'Telefondan':
      'From phone',
  'Rastgele':
      'Random',
  'Belirginlik':
      'Intensity',
  'Normal':
      'Normal',
  'Belirgin':
      'Strong',
  'Rastgele: her açılışta farklı şekil. Bir şekle dokunursan ana ekranda hep o görünür.':
      'Random: a different shape each time. Tap a shape to always show it on the home screen.',
  'Resim ekle: telefondan istediğin kadar resim seçebilirsin. Resim yokken standart şekiller görünür.':
      'Add pictures: pick as many as you like from your phone. With no pictures, standard shapes are shown.',
  'Resmi değiştir':
      'Change picture every',
  'Boş ya da 0: uygulama her açıldığında sonraki resme geçer.':
      'Empty or 0: the next picture shows each time the app opens.',
  'Saydamlık':
      'Transparency',
  'Bulanıklık':
      'Blur',
  'Tüm sayfalarda da kullan':
      'Use on all pages too',
  'Kapalıyken resim yalnız ana ekranda görünür.':
      'When off, the picture shows only on the home screen.',
  'Ana ekran arka planı yenilendi: kalp kalktı; büyük baloncuklar, uzun S, çift S, baloncuk kümesi, yarım daireler, dalga katmanları ve spiral eklendi (toplam 10 şekil). Şekiller daha belirgin, yumuşak ton geçişli ve kavisli çizgili.':
      'Home background redesigned: the heart is gone; big bubbles, long S, double S, bubble cluster, half circles, wave layers and a spiral were added (10 shapes in all). Shapes are bolder, with soft tone transitions and curved lines.',
  'Ayarlar > Ana ekran > Arka plan: şekli sabitleyebilir, belirginliği seçebilir ya da Telefondan istediğin kadar resim ekleyebilirsin. Resimler seçtiğin sürede (elle yazılır) ya da her açılışta değişir; saydamlık ve bulanıklık şerit çubukla ayarlanır.':
      'Settings > Home > Background: pin a shape, pick the intensity, or add as many pictures from your phone as you like. Pictures change on the interval you type or at each launch; transparency and blur are set with sliders.',
  'Hava widget\'ı: yağmur şiddeti yağış ihtimaline göre 3 kademe (hafif, orta, sağanak); bulutlar seyreltildi. Tek hava widget\'ı 4×2\'ye sığar, yarına geçişte dikey çizgi, şimdiki saatin altı çizili. Medya widget\'ı sığacak şekilde küçüldü.':
      'Weather widget: rain intensity has 3 levels by chance of rain (light, medium, heavy); clouds were thinned. The single weather widget fits 4×2, a vertical line marks the next day, and the current hour is underlined. The Media widget was compacted to fit.',
  'Araçlar\'daki "Kişisel" grubunun adı "Ajanda" oldu.':
      'The "Personal" group in Tools is now called "Agenda".',
  'Hava durumu widget\'ında yağışlı havada olasılık da yazılır: "Yağmurlu %43".':
      'The weather widget now shows the chance of precipitation next to wet weather: "Rainy 43%".',
  'Ana ekran kısayolları uzun basıp sürükleyerek yeniden sıralanır; "Ekle" kutusu kaldırıldı.':
      'Home shortcuts can be reordered by long-press and drag; the "Add" tile was removed.',
  'Ajanda': 'Agenda',
  'Widget\'lar: \'Hepsi bir arada\' kalktı. Rutinler ve Yapılacaklar ayrı iki widget oldu. Medya widget\'ı yenilendi: üstte çalan yayın ve duraklat düğmesi, her sayfada 2 radyo ve 2 TV kanalı (oklarla diğerleri), sabit boyutlu kutular. Hava durumu widget\'ı 4×2\'ye sığar.':
      'Widgets: \'All in one\' is gone. Routines and To-do are now two separate widgets. The Media widget was redone: now playing with a pause button on top, 2 radio and 2 TV channels per page (arrows for the rest), fixed-size boxes. The Weather widget fits 4×2.',
  'Titreşim artık telefonun gerçek titreşim motoruyla veriliyor (Meditasyon, Nefes, Zikir, Pomodoro, Sayaç, Kaza): sistemin dokunma geri bildirimi ayarı kapalı olsa bile çalışır.':
      'Vibration now uses the phone\'s real vibration motor (Meditation, Breathing, Dhikr, Pomodoro, Timer, Qada): it works even when the system touch feedback setting is off.',
  'Son çalan': 'Last played',
  'Çalıyor': 'Playing',
  'Yeni widget\'lar: yalnız Hava durumu ve yalnız İmsakiye (Ayarlar > Ana ekran araçları ya da ana ekranda uzun basıp Widget\'lar\'dan). Bildirimler widget\'ı kaldırıldı; hava + imsak widget\'ında yazılar bir tık büyüdü.':
      'New widgets: Weather only and Prayer times only (Settings > Home screen tools, or long-press the home screen > Widgets). The Notifications widget was removed; text in the weather + prayer widget is one step larger.',
  'İmsakiye': 'Prayer times',
  'Rutinler widget\'ında hedefi tamamlananlar en alta iner ve sıra uygulamadaki Rutinler ile aynıdır. Widget\'taki bir rutine dokununca uygulama ana ekranı değil Rutinler sayfası, Yapılacaklar maddesine dokununca Notlar sayfası açılır.':
      'In the Routines widget finished routines sink to the bottom and the order matches the app. Tapping a routine opens the Routines page instead of the home screen; tapping a to-do item opens Notes.',
  'Ana ekrandaki kısayollar uzun basıp sürüklenerek sıralanır. Kısayol ızgarasındaki \'Ekle\' kutusu kalktı; kısayolları araç sayfalarındaki raptiyeyle ya da Ayarlar > Uygulamalar ve araçlar\'dan eklersin.':
      'Home screen shortcuts can be reordered by long-press and drag. The \'Add\' tile in the shortcut grid is gone; add shortcuts with the pin on tool pages or from Settings > Apps and tools.',
  'Hava ve imsak widget\'ında şu anki saatin ve sıradaki vaktin altında kalın, yuvarlak beyaz bir çizgi görünür.':
      'In the weather and prayer widget a thick rounded white line now sits under the current hour and the next prayer.',
  'Araçlar menüsünden ayrı \'Hatırlatıcılar\' satırı kalktı; hatırlatıcılar Notlar\'ın içinde (Hatırlatıcılar çipi ve kutular).':
      'The separate \'Reminders\' row in the Tools menu is gone; reminders live inside Notes (Reminders chip and boxes).',
  'Notlar\'da hatırlatıcı kutuları ve not kartları artık tek ortak sırada: hepsi birbirinin yerine uzun basıp sürüklenebilir. Sabitli notlar da serbestçe taşınır; \'Yeni başlık\' kutusu hep sonda kalır.':
      'In Notes, reminder boxes and note cards now share one order: long-press and drag any of them onto any other. Pinned notes move freely too; the \'New title\' box always stays last.',
  'Hava ve imsak widget\'ında kutular kalktı: yalnız şu anki saat ve sıradaki vakit kalın ve altı çizili. Yazılar (yağmurlu saatler dahil) beyaz, gölgesi güçlendi; saat ve vakit kutuları yazıya göre büyütüldü, \'Yarın\' etiketli saat artık kesilmiyor.':
      'In the weather and prayer widget the boxes are gone: only the current hour and the next prayer are bold and underlined. All text (rainy hours included) is white with a stronger shadow; hour and prayer cells are taller so the \'Tomorrow\' hour is no longer cut off.',
  'Hatırlatıcı başlıklarının simgesi başlıktaki kelimeye göre kendiliğinden seçilir (doğum günü → pasta, kasko/muayene → araba, fatura, ilaç, tatil...). Paletten seçtiğin simge her zaman önceliklidir.':
      'Reminder group icons are picked automatically from words in the title (birthday → cake, insurance/inspection → car, bill, medicine, holiday...). An icon you pick yourself always wins.',
  'Notlar sayfasında Tümü seçiliyken Milli günler ve Dini günler kutuları da görünür. Hatırlatıcı kutularına ve not kartlarına uzun basıp sürükleyerek yerlerini değiştirebilirsin; not kartının menüsü artık sağ alttaki ⋮ düğmesinde.':
      'On the Notes page the National and Religious days boxes now also show under All. Long-press and drag reminder boxes and note cards to reorder them; a note card\'s menu is now the ⋮ button at its bottom right.',
  'Ana ekranda bölüm başlıklarına (Rutinler, Yapılacaklar, Notlar...) uzun basıp sürükleyerek sıralarını değiştirebilirsin.':
      'On the home screen, long-press and drag section headers (Routines, To-do, Notes...) to reorder them.',
  'Araç simgesi (raptiye ve çekiç-anahtar) Rutinler, Notlar ve Günlük sayfalarında da var; sağdan Araçlar menüsü açılır.':
      'The tools icon (pin and hammer-wrench) is now on the Routines, Notes and Diary pages too; it opens the Tools menu from the right.',
  'Hava ve imsak widget\'ında saat ve namaz kutuları büyütüldü, yazılar artık kesilmiyor; alttaki boşluk kullanıldı. Büyük widget\'taki Hatırlatıcı kartı kaldırıldı.':
      'In the weather and prayer widget the hour and prayer boxes are taller so text is no longer cut off. The Reminder card in the large widget was removed.',
  'Ana ekranda Notlar, Rutinler, Yapılacaklar ya da Günlük açılınca kısayollar artık kaybolmaz; yalnız klavye açıkken (yazarken) gizlenir.':
      'Shortcuts no longer disappear when Notes, Routines, To-dos or Diary is opened on the home screen; they hide only while the keyboard is open.',
  'Rutinler: "Ana ekrana ekle" anahtarı ve sola kaydırıp kaldırma düzeldi. Araçlar > Rutinler sayfasında biten rutinler en alta iner ve ≡ ile sürüklenerek sıralanır; sıra ana ekranla ortaktır.':
      'Routines: the "Add to home" switch and swipe-left removal now work. On the Tools > Routines page finished routines sink to the bottom and can be reordered with ≡; the order is shared with the home screen.',
  '+ {0} tane daha':
      '+ {0} more',
  '0 = gününde. Boş bırakırsan o hatırlatma kapalı.':
      '0 = on the day. Leave empty to turn that reminder off.',
  '0 = gününde. Boş bırakırsan o hatırlatma kapalı. Saat boşsa 09:00 (gününde 08:00).':
      '0 = on the day. Leave empty to turn that reminder off. Empty time means 09:00 (08:00 on the day).',
  'Ana ekranda':
      'On home',
  'Aralık':
      'Interval',
  'Araçlar\'da':
      'In Tools',
  'Bu başlıkta kayıt yok. + ile ekle.':
      'No entries in this heading. Add with +.',
  'Dini günleri göster':
      'Show religious days',
  'Doğum günü, kasko gibi tarihler; 3 hatırlatmaya kadar':
      'Dates like birthdays or insurance; up to 3 reminders',
  'En az 10 dakika. Mesai saatinde süre 2 katı olur.':
      'At least 10 minutes. During work hours the time doubles.',
  'Göster':
      'Show',
  'Hatırlatma (kaç gün önce · saat)':
      'Reminder (days before · time)',
  'Hatırlatma (kaç gün önce)':
      'Reminder (days before)',
  'Hatırlatıcıları Notlar > Hatırlatıcılar bölümünden ekleyebilirsin.':
      'You can add reminders in Notes > Reminders.',
  'Rapor':
      'Report',
  'Aktif':
      'Active',
  'Araç':
      'Tool',
  'Ana\nEkran':
      'Home',
  'Günlük raporu':
      'Diary report',
  'Rutin raporu':
      'Routine report',
  'Her':
      'Every',
  'Her satırda: Göster (kapatırsan bölüm ekrandan kalkar, veri silinmez), Araçlar\'da (Araçlar menüsünde görünsün) ve Ana ekranda (kısayol).':
      'On each row: Show (turn off and the section disappears; data is kept), In Tools (appears in the Tools menu) and On home (shortcut).',
  'Kaç dakika önce?':
      'How many minutes before?',
  'Kur':
      'Set',
  'Milli günleri göster':
      'Show national days',
  'Milli ve dini günlerin ikisi için de geçerli':
      'Applies to both national and religious days',
  'Ne sıklıkla değişsin? (saat · dakika; boş = her açılışta)':
      'How often to change? (hours · minutes; empty = every launch)',
  'Simgeyi değiştir':
      'Change icon',
  'Süre (saat · dakika)':
      'Time (hours · minutes)',
  'Tekrarla':
      'Repeat',
  'dakika':
      'minutes',
  'gün önce':
      'days before',
  'sa':
      'h',
  'saniye':
      'seconds',
  '{0}. Hatırlatma':
      'Reminder {0}',
  'Özlü sözler ve ipuçları':
      'Quotes and tips',
  'Şu kadar sonra çal':
      'Ring after',
  'Hatırlatıcılar artık Notlar\'ın içinde: + düğmesinden "Hatırlatıcı" ekle, her başlık (Doğum günü, Araba...) bir kutu olur, kayıtlar kutunun içinde görünür. Kayıt başına 3 hatırlatma (kaç gün önce ve saat) yazılır; başlık simgesini sen seçersin. Milli ve Dini günler kutularında bayram hatırlatma günleri ayarlanır. Eski Hatırlatıcılar sistemi kaldırıldı.':
      'Reminders now live inside Notes: add a "Reminder" with +, each heading (Birthday, Car...) becomes a box with its entries inside. Each entry takes up to 3 reminders (days before and time); you pick the heading icon. Holiday reminder days are set in the National and Religious days boxes. The old Reminders system was removed.',
  'Süre girilen yerlerde hazır düğmeler kalktı; saat, dakika (ve gerekirse saniye) kutularına istediğin süreyi yazarsın: giriş hatırlatması, hızlı alarm, aralıklı alarm, uyku zamanlayıcısı, sayaç, namaz uyarısı, söz sıklığı.':
      'Preset time buttons are gone; type any time in hour, minute (and second where needed) boxes: entry reminder, quick alarm, interval alarm, sleep timer, timer, prayer alert, quote frequency.',
  'Ayarlar > Uygulamalar ve araçlar tek listede: her satırda Göster, Araçlar\'da ve Ana ekranda düğmeleri. Özlü sözler, söz kartı ve ipucu kartı tek bölümde. Rutinler ve Yapılacaklar\'ın ana ekran anahtarı yalnız kendi sayfasında.':
      'Settings > Apps and tools in one list: Show, In Tools and On home on each row. Quotes, quote card and tip card in one section. The home switch for Routines and To-dos is only on their own pages.',
  'Sol menü ve Ayarlar bölümleri tonlu renkli kartlara dönüştü: her biri kendi renginde gradyan, ince çerçeve ve yuvarlak simge taşır. Koyu temada tonlar otomatik koyulaşır.':
      'The left menu and Settings sections are now tonal gradient cards: each has its own color, a thin border and a round icon. Tones darken automatically in dark theme.',
  'Ana ekranda yenileyince (aşağı çekince) "Son N saattir rutin girişi yok" satırı geri gelmez; uygulama yeniden açılınca görünür.':
      'Pull-to-refresh no longer brings back the "no routine entry for N hours" line; it returns after the app is restarted.',
  'Sol menüden "Kategorileri düzenle" kalktı (Araçlar > Rutinler > Rutinleri düzenle). Ayarlar > Güvenlik ve yedek\'ten eski metin yedeği (kopyala/yapıştır) kaldırıldı; dosya yedeği ve otomatik yedek duruyor.':
      '"Edit categories" was removed from the left menu (use Tools > Routines > Edit routines). The old text backup (copy/paste) was removed from Settings > Security and backup; file backup and auto backup remain.',
  'İpucu ve soz kartlarında da gizle artık diğer satırlardaki gibi sola kaydırınca sağ tarafta çıkar; sağa kaydırınca yenisi gelir.':
      'On tip and quote cards, hide now appears on the right when you swipe left, like on other rows; swiping right brings a new one.',
  'Hava ve imsak widget damlaları gerçekçi hâle geldi ve widget büyüyünce bozulmaz. Yazılar daha beyaz ve net, saatlik şerit ile imsak kutuları kesilmez.':
      'The Weather and prayer widget drops look more realistic and no longer distort when the widget is resized. Texts are whiter and clearer; the hourly strip and prayer boxes are no longer cut off.',
  'Anlık':
      'Now',
  'Konum':
      'Location',
  'Ana ekrana kısayol':
      'Add shortcut to home',
  'Ana ekrandan kaldırıldı':
      'Removed from home',
  'Ana ekrana eklendi':
      'Added to home',
  'Görünüm ve dil':
      'Appearance & language',
  'Uygulamalar ve araçlar':
      'Apps & tools',
  'Güvenlik ve yedek':
      'Security & backup',
  'Ana ekranda yeni kısayol ızgarası: yuvarlak köşeli kare simgeler. Her araç sayfasının üst çubuğundaki raptiyeyle o aracı ana ekrana ekler ya da kaldırırsın (Meditasyon, Su, Namaz dahil hepsi). Rutinler simgesinde 0/14 rozeti var; üstteki Rutinler satırı kalktı.':
      'New home shortcut grid: rounded-square icons. Use the pin in the top bar of any tool page to add or remove that tool on the home screen (Meditation, Water, Prayer and all others). The Routines icon shows a 0/14 badge; the top Routines row is gone.',
  'Araçlar: Hava durumu "Sağlık ve denge" grubuna, Cüzdan "Kişisel" grubuna taşındı.':
      'Tools: Weather moved to the "Health & balance" group and Wallet to "Personal".',
  'Hava ve imsak widget\'ında sıradaki namaz vakti belirgin halkayla, şu anki saat "Şimdi" yazısı ve halkayla vurgulanır. İmsak kutusu artık kesilmez. Şeritler ~2 dakika dokunulmayınca başa döner.':
      'In the weather and prayer widget the next prayer time is shown with a clear ring and the current hour with a "Now" label and ring. The Imsak box is no longer clipped. The strips return to the start after ~2 minutes without a tap.',
  'Ayarlar sadeleşti: 13 bölüm 7\'ye indi (Profil ve hatırlatma, Ana ekran, Görünüm ve dil, Uygulamalar ve araçlar, Sesli komut, Güvenlik ve yedek, Hakkında). Hiçbir ayar silinmedi, sadece yerleri birleşti.':
      'Settings simplified: 13 sections became 7 (Profile & reminders, Home screen, Appearance & language, Apps & tools, Voice command, Security & backup, About). No setting was removed, only merged.',
  'Hava durumu sayfasında kartlar daha saydam, yağmur çizgileri kalın ve belirgin, yağmurlu havada gökyüzü rengi daha koyu; arkadaki efekt artık görünür. Bulutlar da kabarık şekle geçti.':
      'On the weather page the cards are more transparent, rain streaks are thicker and clearer, and the sky is darker in rainy weather, so the background effect is visible. Clouds are now fluffy.',
  'Hava ve imsak widget\'ında bulutlar gerçek bulut gibi kabarık, gölgeli ve farklı boylarda. Alt satır ("İmsaka … kaldı") ve imsak kutusu kesilmez: boşluklar daraltıldı, yarının vakti "Sal 06:26" diye tek satırda yazılır.':
      'In the weather and prayer widget the clouds are fluffy, shaded and varied in size. The bottom line ("Imsak in ...") and the Imsak box are no longer cut off: spacing is tighter and tomorrow\'s time is written on one line as "Tue 06:26".',
  'çok derin dinlenme · kulaklık':
      'very deep rest · headphones',
  'derin uyku · kulaklık':
      'deep sleep · headphones',
  'derin gevşeme · kulaklık':
      'deep relaxation · headphones',
  'hayal gücü · kulaklık':
      'imagination · headphones',
  'sakin farkındalık · kulaklık':
      'calm awareness · headphones',
  'Schumann 7,8 Hz':
      'Schumann 7.8 Hz',
  'doğa ritmi · kulaklık':
      'nature rhythm · headphones',
  'yumuşak odak · kulaklık':
      'soft focus · headphones',
  'rahat dikkat · kulaklık':
      'easy attention · headphones',
  'hafif uyanıklık · kulaklık':
      'light alertness · headphones',
  'yüksek tempo · kulaklık':
      'high tempo · headphones',
  'Om 136,1 Hz':
      'Om 136.1 Hz',
  'Mavi gürültü':
      'Blue noise',
  'ince, hafif tiz':
      'thin, slightly bright',
  'Mor gürültü':
      'Violet noise',
  'çok ince, tiz':
      'very thin, bright',
  'Hafif yağmur':
      'Light rain',
  'üretilmiş doğa sesi':
      'generated nature sound',
  'Sağanak yağmur':
      'Heavy rain',
  'Okyanus dalgaları':
      'Ocean waves',
  'Dere suyu':
      'Stream',
  'Şelale':
      'Waterfall',
  'Rüzgâr':
      'Wind',
  'Kütüphane':
      'Library',
  'sessiz oda, sayfa hışırtısı':
      'quiet room, rustling pages',
  'Şömine ateşi':
      'Fireplace',
  'çıtırdayan odun':
      'crackling wood',
  'Gece ve cırcır böcekleri':
      'Night and crickets',
  'Binaural ritimler':
      'Binaural beats',
  'Saf frekanslar':
      'Pure frequencies',
  'Gürültüler':
      'Noises',
  'Doğa ve ortam':
      'Nature & ambience',
  'Kesintisiz döngü':
      'Gapless loop',
  'Ses baştan başlarken duraksamaz. Ses gelmezse ya da bozuksa kapat.':
      'The sound does not pause when it restarts. Turn off if there is no sound or it is distorted.',
  'Meditasyon sesleri artık baştan başlarken duraksamıyor (kesintisiz döngü). Ses seçim sayfasındaki "Kesintisiz döngü" anahtarıyla kapatabilirsin. Gürültüler 24 saniyelik, birleşimi yumuşatılmış yeni kayıtlarla değişti.':
      'Meditation sounds no longer pause when they restart (gapless loop). You can turn it off with the "Gapless loop" switch on the sound picker. The noises were replaced with new 24-second recordings whose loop point is smoothed.',
  'Meditasyona çok sayıda yeni ses eklendi: Delta, Theta, Alfa, Beta ritimleri ve Schumann 7,8 Hz, yeni saf frekanslar (111, Om 136,1, 417, 480 Hz), mavi ve mor gürültü, hafif yağmur, sağanak, okyanus dalgaları, dere, şelale, rüzgâr, kütüphane, şömine ve cırcır böceği. Liste gruplara ayrıldı. Doğa sesleri bilgisayarla üretilmiştir.':
      'Many new meditation sounds: Delta, Theta, Alpha and Beta beats and Schumann 7.8 Hz, new pure frequencies (111, Om 136.1, 417, 480 Hz), blue and violet noise, light rain, downpour, ocean waves, stream, waterfall, wind, library, fireplace and crickets. The list is now grouped. Nature sounds are computer-generated.',
  'Açık havada gündüz ışıltılı güneş, gece ay ve yıldızlar görünür: hava sayfasında canlı (dönen ışınlar, göz kırpan yıldızlar, ara sıra kayan yıldız), widget\'ta yüksek çözünürlüklü resim olarak.':
      'In clear weather a sparkling sun shows by day and the moon and stars by night: live on the weather page (rotating rays, twinkling stars, an occasional shooting star) and as a high-resolution image in the widget.',
  'Aralıklı alarm':
      'Interval alarm',
  'Aralıklı tekrar':
      'Repeat at intervals',
  'Başlangıçtan bitişe belli aralıkla çalar':
      'Rings at a set interval from start to end',
  'Aralık (dakika)':
      'Interval (minutes)',
  'Bitiş: {0}':
      'End: {0}',
  '{0} alarm: {1}':
      '{0} alarms: {1}',
  'Aralık en az 5 dakika, bitiş başlangıçtan sonra olmalı.':
      'Interval must be at least 5 minutes and the end after the start.',
  'Hızlı alarm':
      'Quick alarm',
  '{0} için alarm kuruldu':
      'Alarm set for {0}',
  'her {0}':
      'every {0}',
  '{0} alarm':
      '{0} alarms',
  '1 saat sonra':
      'In 1 hour',
  '{0} dk sonra':
      'In {0} min',
  'Zamanlama > Alarm: aralıklı alarm eklendi (örn. 13:15\'te başla, 1 saat arayla, 22:00\'de bitir). Tek satırda görünür, tek anahtarla açılıp kapanır. Üstte "15 dk / 30 dk / 1 saat sonra" hızlı alarm düğmeleri var.':
      'Time > Alarm: interval alarms added (e.g. start at 13:15, every hour, end at 22:00). Shown as one row with a single switch. Quick alarm buttons "15 min / 30 min / 1 hour from now" are at the top.',
  'Hava ve imsak widget\'ında yağmur damlaları azaldı. Okla kaydırılan şeritler 15 saniye sonra kendiliğinden Şimdi\'ye döner.':
      'Fewer rain drops in the weather and prayer widget. Strips you scroll with the arrows return to Now by themselves after 15 seconds.',
  'Hava ve imsak widget\'ında "Şimdi" ve sıradaki namaz kutusunun içi koyu, çerçevesi beyaz oldu; beyaz yazı artık net okunur.':
      'In the weather and prayer widget the "Now" box and the next prayer box now have a dark fill and a white outline, so the white text is easy to read.',
  'Sade gradyan':
      'Plain gradient',
  'Şekil yok; yukarıdan aşağı gittikçe açılan sade renk geçişi.':
      'No shapes; a plain color fade that gets lighter from top to bottom.',
  'Hava ve imsak widget\'ı yenilendi: arka plan anlık havaya göre değişir (yağmurda cam damlaları, güneş, bulut, kar, fırtına, sis; geceleri yıldız ve ay). Üstte kompakt Anlık ve Günlük bölümleri, altında saatlik şerit, namaz şeridi ve \'İkindiye … kaldı\' satırı var.':
      'The Weather and prayer widget is redesigned: the background follows the current weather (rain drops on glass, sun, clouds, snow, storm, fog; stars and moon at night). Compact Now and Daily sections on top, then the hourly strip, the prayer strip and the \'time to next prayer\' line.',
  'Saatlik şeritte gün değişen saatin üstünde "Yarın" etiketi çıkar. Oklar 2-3 saat birden kaydırır, baştaki/sondaki ok sönük olur. Şeride dokununca uygulama açılır.':
      'In the hourly strip the first hour of a new day gets a "Tomorrow" tag. The arrows move 2-3 hours at a time and the arrow at the start/end dims. Tapping the strip opens the app.',
  'Uygulamadaki hava kartında üst satır "en yüksek, en düşük, yağış" ve yağış özetini birlikte gösterir, sığmazsa kendiliğinden kayar; alttaki ayrı satır kalktı.':
      'In the app\'s weather card the top line shows high, low, rain chance and the rain summary together and slides by itself when too long; the separate line below is gone.',
  'Hava durumu sayfasında üst çubuk ve sekmeler şeffaf, kartlar yarı saydam: arka plan görünür.':
      'On the Weather page the app bar and tabs are transparent and the cards semi-transparent, so the background shows.',
  'Ayarlar > Ana ekran > Ambiyans arka plan altında yeni \'Sade gradyan\' seçeneği. Medya, Rutinler ve Bildirimler widget\'larında pastel gradyan arka plan.':
      'New \'Plain gradient\' option under Settings > Home > Ambience background. Pastel gradient backgrounds on the Media, Routines and Notifications widgets.',
  'Yeni kategori':
      'New category',
  'Kategori adı':
      'Category name',
  '“{0}” altına yeni alt kategori':
      'New subcategory under “{0}”',
  '{0} verisi zaten var':
      '{0} already has an entry',
  'Bu gün için {0} {1} girilmiş. Aynı alt kategoriye günde tek veri girilebilir.':
      '{0} {1} is already entered for this day. Only one entry per day is allowed for a subcategory.',
  'Tamam':
      'OK',
  'Düzenle':
      'Edit',
  '{0} verisi':
      '{0} entry',
  'Ekle':
      'Add',
  'Kategori':
      'Category',
  'Yeni':
      'New',
  'Alt kategori':
      'Subcategory',
  'Rutin olsun':
      'Make it a routine',
  'Her gün ana ekranda listelenir':
      'Listed on the home screen every day',
  'Hedef değer (isteğe bağlı)':
      'Target value (optional)',
  'Günlük üst sınır (isteğe bağlı)':
      'Daily limit (optional)',
  'Günlük hedef (isteğe bağlı)':
      'Daily goal (optional)',
  'Günün verisi (isteğe bağlı)':
      'Value for this day (optional)',
  'Veri':
      'Value',
  'Kaydet':
      'Save',
  'Kayıt alanı açılamadı; veriler şimdilik sadece bu oturumda tutulacak. ({0})':
      'Storage could not be opened; data will only be kept for this session. ({0})',
  'Bugün':
      'Today',
  'Yapılacaklar':
      'To-do',
  'Kategoriler':
      'Categories',
  'Alt kategori yok':
      'No subcategories',
  'Henüz kategori yok. Ekle ile veya Araçlar > Rutinler > Rutinleri düzenle ile oluşturabilirsin.':
      'No categories yet. Create one with Add or Tools > Routines > Edit routines.',
  'Kategorileri düzenle':
      'Edit categories',
  'Ayarlar':
      'Settings',
  'Bugün • {0}':
      'Today • {0}',
  'Dün • {0}':
      'Yesterday • {0}',
  'Yarın • {0}':
      'Tomorrow • {0}',
  'Bu gün için silinecek veri yok':
      'No entry to delete for this day',
  '{0} verisi silindi':
      '{0} entry deleted',
  'Geri al':
      'Undo',
  'Diğer kayıtlar':
      'Other entries',
  'Geçerli bir sayı gir':
      'Enter a valid number',
  'hedef':
      'goal',
  'en fazla':
      'max',
  '{0} {1} kaldı':
      '{0} {1} left',
  '{0} {1} aşıldı':
      '{0} {1} over',
  'Hedef tamam':
      'Goal reached',
  'Rutinlerin, hedeflerin, günlerin':
      'Your routines, goals, days',
  'Günün tek ekranda':
      'Your day on one screen',
  'Su, adım, çözülen soru, satılan ürün... Takip etmek istediğin her şeyi günlük olarak kaydet. Geçmiş günlere de veri girebilir, günün notunu yazabilirsin.':
      'Water, steps, solved questions, products sold... Record everything you want to track, every day. You can also add entries for past days and write a note for the day.',
  'Rutin oluştur, hedef koy':
      'Create routines, set goals',
  'İstatistikler soldaki menüde':
      'Statistics are in the left menu',
  'Atla':
      'Skip',
  'Başla':
      'Start',
  'İleri':
      'Next',
  '“{0}” silinsin mi?':
      'Delete “{0}”?',
  'Bu kategorideki {0} alt kategori ve {1} kayıt kalıcı olarak silinecek.':
      '{0} subcategories and {1} entries in this category will be permanently deleted.',
  'Sil':
      'Delete',
  '“{0}” altına alt kategori':
      'Subcategory under “{0}”',
  'Alt kategoriyi düzenle':
      'Edit subcategory',
  'Birim değişiyor':
      'Unit is changing',
  'Eski kayıtlar çevrilmez. Örneğin “3 lt” olarak girilmiş bir kayıt, yeni birimle “3 {0}” olarak görünür. Devam edilsin mi?':
      'Old entries are not converted. For example, an entry saved as “3 L” will appear as “3 {0}” with the new unit. Continue?',
  'Devam':
      'Continue',
  '{0} kayıt da kalıcı olarak silinecek.':
      '{0} entries will also be permanently deleted.',
  'rutin':
      'routine',
  'hedef değer {0}':
      'target value {0}',
  'üst sınır {0}':
      'limit {0}',
  'hedef {0}':
      'goal {0}',
  'toplanmaz':
      'not summed',
  'Ek ayar yok':
      'No extra settings',
  'Hiç kategori yok. Aşağıdan yeni kategori ekleyebilirsin.':
      'No categories. You can add a new category below.',
  'Adını değiştir':
      'Rename',
  'Kategoriyi sil':
      'Delete category',
  'Alt kategori ekle':
      'Add subcategory',
  'Kategori ekle':
      'Add category',
  'Bitti':
      'Done',
  'Bu gün neler oldu? Önemli olayları buraya yazabilirsin.':
      'What happened on this day? Write the important events here.',
  'Yazdıkların otomatik kaydedilir':
      'Your text is saved automatically',
  'Dil':
      'Language',
  'Kendi eklediğin kategori ve alt kategori adları çevrilmez. Adını değiştirmediğin hazır kategoriler yeni dile çevrilir.':
      'Category and subcategory names you add yourself are not translated. Preset categories you have not renamed are translated to the new language.',
  'Tema':
      'Theme',
  'Görünüm':
      'Appearance',
  'Telefona uy':
      'Follow phone',
  'Açık':
      'Light',
  'Koyu':
      'Dark',
  'Vurgu rengi':
      'Accent color',
  'Tanıtım':
      'Intro',
  'Tanıtımı göster':
      'Show intro',
  'Dün':
      'Yesterday',
  'Bu hafta':
      'This week',
  'Geçen hafta':
      'Last week',
  'Bu ay':
      'This month',
  'Geçen ay':
      'Last month',
  'Bu alt kategori bulunamadı':
      'This subcategory was not found',
  'Toplam':
      'Total',
  'Veri girilen gün':
      'Days with data',
  'Ortalama':
      'Average',
  'Hedefe ulaşıldı':
      'Goal reached',
  'Üst sınır':
      'Limit',
  'Hedef':
      'Goal',
  'Durum':
      'Status',
  'Son değer':
      'Latest value',
  'Değişim':
      'Change',
  'En düşük':
      'Lowest',
  'En yüksek':
      'Highest',
  'Hedefe kalan':
      'To goal',
  'Gün':
      'Day',
  'Hafta':
      'Week',
  'Ay':
      'Month',
  'Gün gün':
      'Day by day',
  'Bu dönemde veri yok':
      'No data in this period',
  'Tamamlananlar silinsin mi?':
      'Delete completed items?',
  '{0} madde silinecek.':
      '{0} items will be deleted.',
  'Madde silindi':
      'Item deleted',
  'Tamamlananları temizle':
      'Clear completed',
  'Yeni madde ekle':
      'Add a new item',
  'Henüz madde yok. Yukarıdan ekleyebilirsin.':
      'No items yet. You can add one above.',
  'Vazgeç':
      'Cancel',
  'Evet':
      'Yes',
  'Ad boş olamaz':
      'Name cannot be empty',
  'Hedef geçerli bir sayı olmalı':
      'Goal must be a valid number',
  'Ad (ör. Su)':
      'Name (e.g. Water)',
  'Birim (ör. lt, adım, soru)':
      'Unit (e.g. L, steps, questions)',
  'Rutin (her gün listede)':
      'Routine (listed every day)',
  'Değerler toplanır':
      'Values are summed',
  'Su, adım gibi. Kilo gibi veriler için kapat.':
      'For water, steps and similar. Turn off for data like body weight.',
  'Günlük hedef':
      'Daily goal',
  'Hedef değer':
      'Target value',
  'Hedef üst sınırdır':
      'Goal is an upper limit',
  'Kalori gibi aşılmaması gereken veriler için.':
      'For data that should not be exceeded, like calories.',
  'Mavi':
      'Blue',
  'Yeşil':
      'Green',
  'Lavanta':
      'Lavender',
  'Pembe':
      'Pink',
  'Şeftali':
      'Peach',
  'Kapat':
      'Close',
  'Kayıt dosyası okunamadı; eski dosya yedeklendi ve yeni liste açıldı. ({0})':
      'The data file could not be read; the old file was backed up and a fresh list was opened. ({0})',
  'Günlük':
      'Diary',
  'Sırala':
      'Reorder',
  'Sıralamak için tutamacı sürükle':
      'Drag the handle to reorder',
  'Özlü sözler':
      'Quotes',
  'Ana ekranda özlü söz göster':
      'Show a quote on the home screen',
  'Türler':
      'Types',
  'Motivasyon':
      'Motivation',
  'Ayet':
      'Ayah',
  'Hadis':
      'Hadith',
  'Kendi sözlerim':
      'My own quotes',
  'Ne sıklıkla değişsin?':
      'How often should it change?',
  'Her açılışta':
      'Every time I open',
  'Saatte bir':
      'Every hour',
  '3 saatte bir':
      'Every 3 hours',
  '6 saatte bir':
      'Every 6 hours',
  '12 saatte bir':
      'Every 12 hours',
  'Günde bir':
      'Once a day',
  'Kendi sözlerimi yönet':
      'Manage my quotes',
  'Yeni söz yaz':
      'Write a new quote',
  'Henüz kendi sözün yok. Yukarıdan ekleyebilirsin.':
      'You have no quotes of your own yet. You can add one above.',
  'Ayet ve hadisler kısa meâl / anlam özetleridir; kaynak numaraları baskıya göre değişebilir. Önemli bir yerde kullanmadan önce kaynağından doğrulamanı öneririz.':
      'Ayahs and hadiths are short translations / summaries of the meaning; source numbers may differ between editions. We recommend checking the original source before using them anywhere important.',
  'Bu gün için kayıt yok.\nSağ alttaki DR düğmesine dokunarak rutin veya kayıt ekleyebilirsin.':
      'No entries for this day.\nTap the DR button at the bottom right to add a routine or an entry.',
  'Bu bir Daily Routine yedeği gibi görünmüyor.':
      'This does not look like a Daily Routine backup.',
  'Yedek okunamadı: {0}':
      'The backup could not be read: {0}',
  'Yedek panoya kopyalandı. Güvenli bir yere yapıştırıp sakla.':
      'The backup was copied to the clipboard. Paste it somewhere safe and keep it.',
  'Geri yüklensin mi?':
      'Restore the backup?',
  'Mevcut verilerin yedekteki verilerle değiştirilecek. Devam edilsin mi?':
      'Your current data will be replaced with the data in the backup. Continue?',
  'Geri yükle':
      'Restore',
  'Yedek geri yüklendi.':
      'The backup was restored.',
  'Yedek':
      'Backup',
  'Uygulamayı kaldırırsan tüm verilerin silinir. Kaldırmadan önce yedek al: yedek metin olarak panoya kopyalanır; bir not uygulamasına ya da kendine mesaj olarak yapıştırıp sakla. Yedek, günlük notların dahil tüm verini içerir; sakladığın yeri başkalarıyla paylaşma.':
      'If you uninstall the app, all your data is deleted. Back up before uninstalling: the backup is copied to the clipboard as text; paste it into a notes app or a message to yourself and keep it. The backup includes all your data, diary notes too; do not share the place where you keep it.',
  'Yedeği kopyala':
      'Copy backup',
  'Yedeği geri yükle':
      'Restore backup',
  'Yedek metni boş':
      'The backup text is empty',
  'Yedek metnini buraya yapıştır':
      'Paste the backup text here',
  'Panodan yapıştır':
      'Paste from clipboard',
  'Uygulama güncellendi':
      'App updated',
  'Yenilikler':
      'What’s new',
  'Sürüm {0}':
      'Version {0}',
  'Sürüm':
      'Version',
  'Hakkında':
      'About',
  'Verilerin korundu.':
      'Your data was kept.',
  'Bugünün yanında şimdiki hava görünür; simgeye basınca saatlik hava aşağı açılır.':
      'Today shows the current weather; tap the icon to open the hourly forecast downward.',
  'Diğer günlerde tarihin yanında o günün hava simgesi görünür.':
      'On other days a weather icon for that day appears next to the date.',
  'En yüksek {0} • en düşük {1} • yağış %{2}':
      'High {0} • low {1} • rain {2}%',
  'Hava durumu':
      'Weather',
  'Hava durumu alınamadı. Dokun, yeniden dene.':
      'Could not load weather. Tap to retry.',
  'Hava durumu internetten (Open-Meteo) alınır. Bugünde şimdiki durum, tarihin yanındaki simgeye basınca saatlik hava açılır.':
      'Weather comes from the internet (Open-Meteo). Today shows the current conditions; tap the icon next to the date to open the hourly forecast.',
  'Hava durumunu göster':
      'Show weather',
  'Yeni: Hava durumu. Ayarlar > Hava durumu bölümünden şehrini seç.':
      'New: Weather. Choose your city in Settings > Weather.',
  'Önce bir şehir seç':
      'Choose a city first',
  'Şehir adı (ör. Ankara)':
      'City name (e.g. Ankara)',
  'Şehir aranamadı. İnternetini kontrol et.':
      'Could not search cities. Check your internet.',
  'Şehir seç':
      'Choose city',
  'Açılış ekranı 2 saniyeye indi; özlü sözler 100 oldu ve art arda tekrar etmez.':
      'The splash screen is now 2 seconds; there are 100 quotes and they do not repeat back to back.',
  'Rutin satırında sola kısa kaydırma sadece o günü, uzun kaydırma tüm günleri kaldırır (düzeltildi).':
      'In a routine row, a short left swipe removes only that day and a long swipe removes all days (fixed).',
  'Yarın':
      'Tomorrow',
  'Üstte tarih: Dün, Bugün, Yarın; bu haftanın günleri gün adıyla; diğerleri 07.04.2026 biçiminde.':
      'Date at the top: Yesterday, Today, Tomorrow; days of this week by name; others as 07.04.2026.',
  '"{0}" eklendi.':
      '"{0}" added.',
  '"{0}" silinir; içindeki radyolar ilk kategoriye geçer.':
      '"{0}" will be deleted; its radios move to the first category.',
  '"{0}" takip ediliyor.':
      'Following "{0}".',
  '"{0}" ve içindeki {1} şarkı silinecek.':
      '"{0}" and its {1} songs will be deleted.',
  '10 sn geri':
      'Back 10 s',
  '30 sn ileri':
      'Forward 30 s',
  'Ara':
      'Search',
  'Aramak istediğin podcast adını veya konuyu yaz.':
      'Type the podcast name or topic you want to find.',
  'Bu kategoride radyo yok.':
      'No radios in this category.',
  'Bu listede şarkı yok.':
      'No songs in this list.',
  'Bu podcast için bölüm bulunamadı.':
      'No episodes found for this podcast.',
  'Bölümler alınamadı. İnternetini kontrol et.':
      'Could not load episodes. Check your internet.',
  'Daha fazla':
      'Load more',
  'Dinle':
      'Listen',
  'Dinlendi olarak işaretle':
      'Mark as played',
  'Dinlenmedi olarak işaretle':
      'Mark as unplayed',
  'Dünya':
      'World',
  'Eklendi.':
      'Added.',
  'Eklenecek kategori:':
      'Add to category:',
  'Elle ekle':
      'Add manually',
  'En az bir kategori kalmalı.':
      'At least one category must remain.',
  'Genel':
      'General',
  'Haber':
      'News',
  'Henüz oynatma listesi yok. "Oynatma listesi ekle" ile başla, sonra listeye telefonundan şarkı ekle.':
      'No playlists yet. Start with "Add playlist", then add songs from your phone.',
  'Henüz takip ettiğin podcast yok. "Podcast ara" ile bul ve takip et; haber özeti, sohbet, eğitim gibi sesli yayınlar burada listelenir.':
      'You are not following any podcast yet. Use "Search podcast" to find and follow; audio shows like news summaries, talks and lessons are listed here.',
  'Hepsi':
      'All',
  'Kaldığın yer: {0}':
      'Resume at: {0}',
  'Kategori silinsin mi?':
      'Delete this category?',
  'Listem':
      'My list',
  'Müzik: birden fazla oynatma listesi; listeler aşağı açılır, şarkılar ≡ ile sıralanır.':
      'Music: multiple playlists; lists open downward and songs are reordered with the handle.',
  'Oynatma listesi adı':
      'Playlist name',
  'Oynatma listesi ekle':
      'Add playlist',
  'Oynatma listesi silinsin mi?':
      'Delete this playlist?',
  'Podcast':
      'Podcast',
  'Podcast adı veya konu (ör. haber özeti)':
      'Podcast name or topic (e.g. news summary)',
  'Podcast ara':
      'Search podcast',
  'Podcast rehberine bağlanılamadı. İnternetini kontrol et.':
      'Could not reach the podcast directory. Check your internet.',
  'Radyo adı (ör. TRT, Kral, Power)':
      'Radio name (e.g. TRT, Kral, Power)',
  'Radyo rehberine bağlanılamadı. İnternetini kontrol et veya "Elle ekle"yi kullan.':
      'Could not reach the radio directory. Check your internet or use "Add manually".',
  'Radyo: kategoriler, ≡ ile sıralama; ada, ülkeye ve türe göre radyo bulup dinleyerek ekle.':
      'Radio: categories and drag sorting; find stations by name, country and genre and add them after listening.',
  'Sonuç bulunamadı.':
      'No results found.',
  'Sırayla':
      'In order',
  'Takip et':
      'Follow',
  'Takipten çık':
      'Unfollow',
  'Takipten çıkılsın mı?':
      'Unfollow this podcast?',
  'Tek şarkı tekrar':
      'Repeat one song',
  'Türkiye':
      'Turkey',
  'Yeni: Podcast sekmesi. Ara, takip et, kaldığın yerden dinle.':
      'New: Podcast tab. Search, follow and resume where you left off.',
  'Yenile':
      'Refresh',
  'Çalma çubuğundaki düğme çalma stilini değiştirir: sırayla, tekrar, tek şarkı tekrar, karışık.':
      'The button on the player bar changes the play style: in order, repeat, repeat one, shuffle.',
  'Çık':
      'Unfollow',
  'Ülke ara':
      'Search country',
  'Ülke listesi alınamadı. İnternetini kontrol et.':
      'Could not load countries. Check your internet.',
  'Konuşma':
      'Talk',
  'Pop':
      'Pop',
  'Rock':
      'Rock',
  'Klasik':
      'Classical',
  'Caz':
      'Jazz',
  'Halk müziği':
      'Folk',
  'Elektronik':
      'Electronic',
  'Hit':
      'Hits',
  'Nostalji':
      'Oldies',
  'Dini':
      'Religious',
  'İslami':
      'Islamic',
  'Spor':
      'Sports',
  '"{0}" listeden çıkarılır.':
      '"{0}" will be removed from the list.',
  'Adres http:// veya https:// ile başlamalı.':
      'The address must start with http:// or https://',
  'Adı değiştir':
      'Rename',
  'Dosya bulunamadı; şarkıyı silip yeniden ekle.':
      'File not found; delete the song and add it again.',
  'Duraklat':
      'Pause',
  'Durdur':
      'Stop',
  'Henüz şarkı yok. "Şarkı ekle" ile telefonundan seç; seçtiklerin bu listeye girer.':
      'No songs yet. Use "Add song" to pick from your phone; they will appear in this list.',
  'Karışık':
      'Shuffle',
  'Müzik':
      'Music',
  'Müzik ve Radyo':
      'Music and Radio',
  'Müzik: telefondan şarkı seçip listene ekle; uygulama kapalıyken de çalar.':
      'Music: pick songs from your phone and add them to your list; they keep playing when the app is closed.',
  'Radyo':
      'Radio',
  'Radyo adı':
      'Radio name',
  'Radyo adı yaz.':
      'Enter a radio name.',
  'Radyo ekle':
      'Add radio',
  'Radyo internetten çalar. Adresler zamanla değişebilir; çalmazsa menüden adresi güncelle.':
      'Radio plays over the internet. Addresses can change over time; if one does not play, update its address from the menu.',
  'Radyo silinsin mi?':
      'Delete this radio?',
  'Radyo: istediğin radyonun adını ve yayın adresini ekleyip internetten dinle.':
      'Radio: add the name and stream address of any station and listen online.',
  'Radyoyu düzenle':
      'Edit radio',
  'Sonraki':
      'Next',
  'Yayın adresi':
      'Stream address',
  'Yayın adresi geçersiz.':
      'The stream address is not valid.',
  'Yeni: sağ üstteki kulaklık simgesiyle Müzik ve Radyo sayfası açılır.':
      'New: the headphones icon at the top right opens the Music and Radio page.',
  '{0} şarkı eklendi.':
      '{0} songs added.',
  'Çal':
      'Play',
  'Çalınamadı: {0}':
      'Could not play: {0}',
  'Önceki':
      'Previous',
  'Şarkı adı':
      'Song name',
  'Şarkı ekle':
      'Add song',
  'Şarkı eklenemedi: {0}':
      'Could not add song: {0}',
  'Şarkı silinsin mi?':
      'Delete this song?',
  'Yeni kurulumda hazır liste güncellendi: Spor, Yaşam, Din, Kişisel gelişim, Eğitim, Eğlence.':
      'The starter list for new installs was updated: Sports, Life, Faith, Personal growth, Education, Entertainment.',
  'Boş yere sağa veya sola kaydırarak günler arasında geçebilirsin.':
      'Swipe left or right on an empty spot to move between days.',
  'Soldaki menüden kategorilerin istatistiklerine ulaşabilirsin.':
      'Use the left menu to see statistics for your categories.',
  'Soldaki menüde Günlük’e dokunarak notlarını takvimden görebilirsin.':
      'Tap Diary in the left menu to see your notes on a calendar.',
  'Rutin oluştururken hangi günlerde görüneceğini seçebilirsin.':
      'When you create a routine you can choose the days it appears on.',
  'Uygulamayı kaldırmadan önce Ayarlar’dan yedek almayı unutma.':
      'Do not forget to make a backup in Settings before uninstalling the app.',
  'İpucu':
      'Tip',
  'Çıkış':
      'Exit',
  'Programdan çıkmak istediğinize emin misiniz?':
      'Are you sure you want to exit?',
  'Hayır':
      'No',
  'Hangi günler?':
      'Which days?',
  'Bu gün için not yok':
      'No note for this day',
  'Not yaz':
      'Write a note',
  'Ayarlar’dan tema, dil, özlü sözler ve uygulama kilidini ayarlayabilirsin.':
      'You can set the theme, language, quotes and app lock in Settings.',
  'Uygulama kilidi: Ayarlar’dan kendi şifreni belirleyebilirsin; uygulama açılırken ve arka plandan dönünce sorulur.':
      'App lock: you can set your own password in Settings; it is asked when the app opens and when you return from the background.',
  'Açılış ve kurulum görselleri artık ekrana tam sığıyor.':
      'The launch and intro images now fit the screen completely.',
  'Güvenlik':
      'Security',
  'Uygulama kilidi':
      'App lock',
  'Açıkken uygulama açılırken ve arka plandan 5 saniyeden uzun kaldıktan sonra dönünce şifre sorulur.':
      'When on, a password is asked when the app opens and when you return after more than 5 seconds in the background.',
  'Şifreyi değiştir':
      'Change password',
  'Bu kilit uygulamanın ekranını korur. Veri telefonda şifrelenmeden durur; “son uygulamalar” ekranındaki önizleme de korunmaz.':
      'This lock protects the app screen. Data is stored unencrypted on the phone; the preview in the recent apps screen is not protected either.',
  'Uygulama kilidi açıldı.':
      'App lock turned on.',
  'Uygulama kilidi kapatıldı.':
      'App lock turned off.',
  'Şifre değiştirildi.':
      'Password changed.',
  'Şifre yanlış':
      'Wrong password',
  'Uygulama kilitli':
      'The app is locked',
  'Şifre':
      'Password',
  'İpucu: {0}':
      'Hint: {0}',
  'Aç':
      'Unlock',
  '{0} sn bekle':
      'Wait {0} s',
  'Şifreni belirle':
      'Set your password',
  'Yeni şifre':
      'New password',
  'Şifreyi tekrar yaz':
      'Repeat the password',
  'Şifre ipucu (isteğe bağlı)':
      'Password hint (optional)',
  'Şifre en az 4 karakter olmalı':
      'The password must be at least 4 characters',
  'Şifreler aynı değil':
      'The passwords do not match',
  'Şifreni unutursan sıfırlamanın tek yolu uygulamayı kaldırıp yeniden kurmaktır; bu da tüm verilerini siler. Önce Ayarlar’dan yedek al.':
      'If you forget your password, the only way to reset it is to uninstall and reinstall the app, which deletes all your data. Back up from Settings first.',
  'Mevcut şifre':
      'Current password',
  '1) Telefon Ayarlar > Uygulamalar > Daily Routine > Bildirimler açık olsun.\n2) "Alarmlar ve hatırlatıcılar" iznini aç.\n3) Pil ayarında Daily Routine için "Kısıtlama yok" seç.\n4) Xiaomi / Redmi: Ayarlar > Uygulamalar > Daily Routine > Otomatik başlat\'ı aç ve pil tasarrufunu "Kısıtlama yok" yap.\n5) Ayarlar menüsündeki "Deneme bildirimi" ile test et.':
      '1) In phone Settings > Apps > Daily Routine, make sure Notifications are on.\n2) Turn on the "Alarms and reminders" permission.\n3) In battery settings choose "No restrictions" for Daily Routine.\n4) Xiaomi / Redmi: Settings > Apps > Daily Routine > turn on Autostart and set battery saver to "No restrictions".\n5) Test with "Test notification" in the app Settings.',
  'Ana ekran satırları küçüldü; hedefi tamamlanan yeşil satırlar en alta iner.':
      'Home rows are smaller; green rows with a completed goal move to the bottom.',
  'Aralıklı':
      'Repeating',
  'Başlangıç':
      'Start',
  'Başlık':
      'Title',
  'Bildirim':
      'Notification',
  'Bildirim gelmiyorsa':
      'If notifications do not arrive',
  'Bildirim izni verilmedi. Telefon ayarlarından Daily Routine için bildirimleri aç.':
      'Notification permission was not granted. Turn on notifications for Daily Routine in phone settings.',
  'Deneme bildirimi':
      'Test notification',
  'Deneme bildirimi: çalışıyor!':
      'Test notification: it works!',
  'Ekle ekranında “Serbest satır”: başlığı ve verisi serbest bir satır ekle.':
      'Free row in the Add screen: add a row with a free title and free data.',
  'Günlük’e Kaydet düğmesi eklendi.':
      'A Save button was added to the Diary.',
  'Hatırlatma':
      'Reminder',
  'Hatırlatıcı':
      'Reminder',
  'Hatırlatıcı bildirimleri':
      'Reminder notifications',
  'Hatırlatıcı silindi':
      'Reminder deleted',
  'Hatırlatıcı: alttaki yeni sekmeden tek seferlik, aralıklı veya her gün bildirim kur.':
      'Reminder: from the new bottom tab, set one-time, repeating or daily notifications.',
  'Hatırlatıcılar':
      'Reminders',
  'Hatırlatıcıyı düzenle':
      'Edit reminder',
  'Henüz hatırlatıcı yok. Yukarıdan ekleyebilirsin.':
      'No reminders yet. You can add one above.',
  'Her gün':
      'Every day',
  'Her gün {0}':
      'Every day at {0}',
  'Kaldır':
      'Remove',
  'Kaydedildi':
      'Saved',
  'Maddeyi düzenle':
      'Edit item',
  'Ne hatırlatılsın?':
      'What should be reminded?',
  'Saat':
      'Time',
  'Satır silindi':
      'Row deleted',
  'Satırı düzenle':
      'Edit row',
  'Sağa kaydır: düzenle • Sola kaydır: sil. Bildirim gelmezse sağ üstteki ? simgesine bak.':
      'Swipe right: edit - Swipe left: delete. If notifications do not arrive, tap the ? icon at the top right.',
  'Serbest satır':
      'Free row',
  'Serbest veri':
      'Free data',
  'Tam zamanlı alarm':
      'Exact alarm',
  'Tam zamanlı alarm izni yok; bildirimler birkaç dakika gecikebilir. Ayarlardan "Alarmlar ve hatırlatıcılar" iznini açabilirsin.':
      'Exact alarm permission is missing; notifications may be delayed by a few minutes. You can turn on "Alarms and reminders" in settings.',
  'Tamamlandı':
      'Completed',
  'Tek sefer':
      'Once',
  'Tek seferlik':
      'One-time',
  'Tekrar':
      'Repeat',
  'Tekrar aralığı':
      'Repeat interval',
  'Toplam kaç kez':
      'How many times in total',
  'Yapılacaklar: sağa kaydırıp düzenle, ≡ ile sürükleyip sırala, zil ile hatırlatma koy.':
      'To-do: swipe right to edit, drag with the handle to reorder, use the bell to set a reminder.',
  'Yeni hatırlatıcı':
      'New reminder',
  'açık':
      'on',
  'kapalı':
      'off',
  '{0} dk':
      '{0} min',
  '{0} saat':
      '{0} h',
  '{0} • her {1} • {2} kez':
      '{0} - every {1} - {2} times',
  'Çalışmıyorsa ne yapmalı?':
      'What if it does not work?',
  'Önce hatırlatıcı metnini yaz.':
      'Write the reminder text first.',
  'İzin durumu':
      'Permission status',
  'İzin durumunu kontrol et':
      'Check permission status',
  'Şimdi':
      'Now',
  'Ana ekranda kategoriler ayrı ayrı süzülebilir: üstteki kategori düğmelerine dokun.':
      'Categories can be filtered on the home screen: tap the category buttons at the top.',
  'Serbest satıra hatırlatma ve gün seçimi eklendi; ileri bir güne not düşüp o gün bildirim alabilirsin.':
      'Free rows now have a reminder and a day picker; you can leave a note for a future day and get a notification then.',
  'Açılış ekranında resmin altında motivasyon sözü gösterilir.':
      'The launch screen shows a motivational quote under the picture.',
  'Tümü':
      'All',
  'Hangi günde görünsün?':
      'Which day should it appear on?',
  'Hatırlatma (isteğe bağlı)':
      'Reminder (optional)',
  'Hatırlatma ekle':
      'Add reminder',
  'Yeni uygulama simgesi.':
      'New app icon.',
  'Sol altta D: Yapılacaklar, Günlük ve Hatırlatıcı. Sağ altta R: Ekle.':
      'D at bottom left: To-do, Diary and Reminder. R at bottom right: Add.',
  'Tarih seçici en üste alındı; Daily yazısı ve sırala düğmesi kalktı.':
      'The date picker moved to the top; the Daily title and the sort button were removed.',
  'Ekle ekranında başlıklar belirginleşti; Kategori ekle / Alt kategori ekle.':
      'Headings in the Add screen are clearer; Add category / Add subcategory.',
  'Koyu temada satırlar zeminden daha belirgin.':
      'Rows stand out more from the background in the dark theme.',
  'Bu satır bu gün için bir rutin değil. Veriyi sağa kaydırıp silebilirsin.':
      'This row is not a routine for today. You can swipe right to delete its data.',
  'Günlük hatırlatma saati':
      'Daily reminder time',
  'Rutin kaldırılsın mı?':
      'Remove the routine?',
  'Rutinin görüneceği günlerde bu saatte bildirim gelir.':
      'A notification arrives at this time on the days the routine is shown.',
  'Sadece bu gün':
      'Only this day',
  'Satırlarda solda ≡ ile doğrudan sürükleyip sırala; sağda zil ile rutine günlük hatırlatma saati koy.':
      'Drag rows with the handle on the left to reorder; use the bell on the right to set a daily reminder time for a routine.',
  'Sağa kaydırınca veri, rutin günleri ve hatırlatma saati düzenlenir; veri de buradan silinir.':
      'Swipe right to edit the data, routine days and reminder time; data can be deleted there too.',
  'Sola kısa kaydır: rutin sadece o gün kalkar. Sola tamamen kaydır: rutin tüm günlerden kalkar (uyarı sorar).':
      'Short swipe left: the routine is removed for that day only. Full swipe left: the routine is removed from all days (asks first).',
  'Tüm günlerden':
      'From all days',
  'Veriyi sil':
      'Delete data',
  '{0} bu gün için kaldırıldı':
      '{0} removed for this day',
  '{0} hatırlatması':
      '{0} reminder',
  '{0} rutini kaldırıldı':
      '{0} routine removed',
  '“{0}” bugünden itibaren tüm günlerden kalkar ve hatırlatması silinir. Geçmiş veriler korunur. Tekrar eklemek için Ekle ekranında Rutin olsun anahtarını aç.':
      '“{0}” will be removed from today on and its reminder deleted. Past data is kept. To add it again, turn on the Routine switch in the Add screen.',
  'Ekle için sağ alttaki DR düğmesine dokun.':
      'For Add, tap the DR button at the bottom right.',
  'Bir satırı sağa kaydırınca düzenlenir; sola kısa kaydırınca rutin o gün kalkar, tamamen kaydırınca tüm günlerden kalkar.':
      'Swipe a row right to edit; swipe left a little to remove the routine for that day, or all the way to remove it from all days.',
  'Satırın solundaki ≡ simgesinden sürükleyerek rutinlerini sıralayabilirsin.':
      'Drag a row by the ≡ handle on its left to reorder your routines.',
  'Günün notunu yazmak için ana ekranda rutinlerin altındaki Günlük başlığını açabilirsin.':
      'To write the day’s note, open the Diary section under your routines on the home screen.',
  'Yapılacaklar, Günlük ve Hatırlatıcı ana ekranda rutinlerin altındaki açılır başlıklarda.':
      'To-do, Diary and Reminder are the expandable sections under your routines on the home screen.',
  'Sağ alttaki DR düğmesine dokun; kategori ve alt kategori seç, “Rutin olsun” anahtarını aç ve günlük hedefini yaz. Hedefe ulaşınca satır yeşile döner. Satırı sağa kaydırarak düzenle; sola kısa kaydırarak rutini o gün için, tamamen kaydırarak tüm günlerden kaldır; ≡ ile sürükleyip sırala. Boş yere sağa veya sola kaydırarak günler arasında geçebilirsin.':
      'Tap the DR button at the bottom right; pick a category and subcategory, turn on the “Routine” switch and enter a daily goal. The row turns green when you reach it. Swipe a row right to edit; swipe left a little to remove the routine for that day, or all the way to remove it from all days; drag with ≡ to reorder. Swipe left or right on empty space to move between days.',
  'Sol üstteki ≡ menüsüne dokun: kategori istatistiklerini ve notu olan günlerin takvimini (Günlük) görürsün. Yapılacaklar, Günlük ve Hatırlatıcı ana ekranda rutinlerin altındaki açılır başlıklarda; ayarlar menünün içinde. Tüm verilerin sadece telefonunda saklanır.':
      'Tap the ≡ menu at the top left: you will see category statistics and a calendar of days with notes (Diary). To-do, Diary and Reminder are the expandable sections under your routines on the home screen; settings are in the menu. All your data is stored only on your phone.',
  '"Podcast ara" ile bul ve takip et; haber özeti, sohbet, eğitim gibi sesli yayınlar kategorilerde listelenir.': 'Find and follow with "Search podcasts"; news summaries, talks and lessons are listed in categories.',
  '"{0}" silinir; içindeki podcast\'ler ilk kategoriye geçer.': '"{0}" will be deleted; its podcasts move to the first category.',
  'API anahtarı': 'API key',
  'Bu kategoride podcast yok.': 'No podcasts in this category.',
  'En yüksek {0} • en düşük {1}': 'High {0} • low {1}',
  'Girildi': 'Entered',
  'Girilmedi': 'Not entered',
  'Hava durumu internetten alınır. Bugünde şimdiki durum, tarihin yanındaki simgeye basınca saatlik hava açılır.': 'Weather is fetched online. Today shows the current conditions; tap the icon next to the date for the hourly forecast.',
  'Hava durumu için servis seçebilirsin (Open-Meteo, MET Norway, MGM, OpenWeatherMap...). Ayarlar > Hava durumu.': 'You can choose the weather service (Open-Meteo, MET Norway, MGM, OpenWeatherMap...). Settings > Weather.',
  'Hava durumu için şehir adı yerine telefonun konumunu kullanabilirsin.': 'You can use your phone location instead of a city name for the weather.',
  'Hava durumu servisi': 'Weather service',
  'Kategori değiştir': 'Change category',
  'Konum izni verilmedi.': 'Location permission was not granted.',
  'Konumum': 'My location',
  'Konumumu kullan': 'Use my location',
  'MGM verisi okunamadı. Başka bir servis seçebilirsin.': 'MGM data could not be read. You can choose another service.',
  'MGM verisi resmi olmayan yoldan alınır; çalışmazsa başka bir servis seç.': 'MGM data is obtained unofficially; if it fails, choose another service.',
  'OpenWeatherMap anahtarı': 'OpenWeatherMap key',
  'OpenWeatherMap anahtarı girilmemiş.': 'OpenWeatherMap key is missing.',
  'Podcast\'ler artık kategorilerde; sıralayabilir ve kategori değiştirebilirsin.': 'Podcasts are now in categories; you can reorder them and change category.',
  'Telefonun konum servisi kapalı.': 'Location service is turned off on the phone.',
  'Şehir adıyla seç': 'Choose by city name',
  '"{0}" silinir; içindeki kaynaklar ilk kategoriye geçer.': '"{0}" will be deleted; its sources move to the first category.',
  'Ad ve http ile başlayan RSS adresi gerekli.': 'A name and an RSS address starting with http are required.',
  'Bu kategoride kaynak yok.': 'No sources in this category.',
  'Bu kaynakta haber bulunamadı.': 'No news found in this source.',
  'Gündem': 'Headlines',
  'Günün özetini oku': 'Read the daily summary',
  'Haberler RSS adreslerinden okunur. Adresler değişebilir; çalışmazsa kaynağı düzenleyip yeni RSS adresini yaz. Kategori menüsünden "Günün özetini oku" ile telefon sesiyle dinle.': 'News is read from RSS addresses. Addresses may change; if one fails, edit the source and enter the new RSS address. Use "Read the daily summary" in the category menu to listen with the phone voice.',
  'Haberler alınamadı. İnternetini kontrol et.': 'News could not be loaded. Check your internet.',
  'Haberler alınamadı. İnternetini veya RSS adresini kontrol et.': 'News could not be loaded. Check your internet or the RSS address.',
  'Haberler alınıyor...': 'Loading news...',
  'Kategori menüsünden "Günün özetini oku" ile haberleri telefonun sesiyle dinleyebilirsin.': 'Use "Read the daily summary" in the category menu to listen to the news with the phone voice.',
  'Kaynak adreslerini sen ekleyip düzenleyebilirsin.': 'You can add and edit source addresses yourself.',
  'Kaynak adı': 'Source name',
  'Kaynak ekle': 'Add source',
  'Kaynak silinsin mi?': 'Delete source?',
  'Kaynağı düzenle': 'Edit source',
  'Oku': 'Read',
  'Okunuyor: {0}': 'Reading: {0}',
  'RSS adresi': 'RSS address',
  'Tarayıcıda aç': 'Open in browser',
  'Yeni: Haber sekmesi (Müzik ve Radyo içinde). RSS kaynakları kategorilerde, başlıklar ve özetler aşağı açılır.': 'New: News tab (inside Music and Radio). RSS sources in categories; headlines and summaries open downward.',
  'Özet yok.': 'No summary.',
  'Özeti oku': 'Read summary',
  'Ülke: {0}': 'Country: {0}',
  'Tür: {0}': 'Genre: {0}',
  'Radyo ekle ekranında seçimler "Ülke: Türkiye", "Tür: Hepsi" diye yazıyor.': 'On the Add radio screen, the selections now read "Country: Türkiye", "Genre: All".',
  'Bitir': 'Finish',
  'Kaydediliyor...': 'Recording...',
  'Kayıt başlatılamadı.': 'Could not start recording.',
  'Kayıt telefondan silinir.': 'The recording will be deleted from the phone.',
  'Madde başlığı': 'Item title',
  'Mikrofon izni verilmedi.': 'Microphone permission was not granted.',
  'Ses dosyası bulunamadı.': 'Audio file not found.',
  'Ses kaydı': 'Voice recording',
  'Ses kaydı ekle': 'Add voice recording',
  'Ses kaydı silinsin mi?': 'Delete voice recording?',
  'Ses kaydı • {0}': 'Voice recording • {0}',
  'Ses kayıtları sadece telefonda durur, yedek dosyasına girmez.': 'Voice recordings stay only on the phone and are not included in the backup file.',
  'Sesle ekle': 'Add by voice',
  'Yeni: Günlüğe ses kaydı ekleyebilirsin (Günlük sayfasında mikrofon düğmesi).': 'New: you can add a voice recording to the diary (microphone button on the Diary page).',
  'Yeni: Yapılacaklara sesle madde ekleyebilirsin; maddede başlık ve ses işareti görünür, dokununca dinlersin.': 'New: add to-do items by voice; the item shows a title and a mic mark, tap to listen.',
  'Bugün henüz bir hedefine ulaşmadın. Küçük bir adımla başla, hepsine ulaşman zor olmayacak.': 'You have not reached any goal yet today. Start with a small step; reaching them all will not be hard.',
  'Bugünkü tüm hedefler tamamlanınca havai fişek çıkar.': 'Fireworks appear when all of today\'s goals are completed.',
  'Geç': 'Continue',
  'Hedeflerinin %{0} kadarına ulaştın. Bitirmene çok az kaldı!': 'You have reached about {0}% of your goals. Almost there!',
  'Hedeflerinin %{0} kadarına ulaştın. Güzel bir başlangıç, hepsine ulaşman zor olmayacak.': 'You have reached about {0}% of your goals. A good start; reaching them all will not be hard.',
  'Hedeflerinin %{0} kadarına ulaştın. Yolun büyük kısmı geride, hepsine ulaşman zor olmayacak.': 'You have reached about {0}% of your goals. Most of the way is behind you; reaching them all will not be hard.',
  'Motivasyon sözü ana ekrandan kalktı, açılış ekranında görünür.': 'The motivation quote moved from the home screen to the opening screen.',
  'Tebrikler! Bugünkü hedeflerinin tamamına ulaştın.': 'Congratulations! You reached all of today\'s goals.',
  'Tebrikler! Bugünkü tüm hedeflerine ulaştın.': 'Congratulations! You reached all of today\'s goals.',
  'Yeni açılış ekranı: bugünkü hedeflerinin yüzdesi, açıklama ve motivasyon sözü. Kendiliğinden geçmez; "Geç" düğmesine bas.': 'New opening screen: today\'s goal percentage, a message and a motivation quote. It does not close by itself; tap "Continue".',
  '"{0}" silindi.': '"{0}" deleted.',
  '"{0}" takipten çıkarıldı.': 'Unfollowed "{0}".',
  'Alt kategori seç': 'Choose subcategory',
  'Araçlar': 'Tools',
  'Başlat': 'Start',
  'Bir bardak çıkar': 'Remove a glass',
  'Bu araç için hatırla': 'Remember for this tool',
  'Diğer kayıtlara (serbest satır)': 'To other records (free row)',
  'Diğer kayıtlara eklendi.': 'Added to other records.',
  'En az bir liste kalmalı.': 'At least one list must remain.',
  'Geçen süre: {0} dk': 'Elapsed: {0} min',
  'Hazır': 'Ready',
  'Hedef sayı': 'Target count',
  'Hedef: {0} {1}': 'Goal: {0} {1}',
  'Henüz bir su rutini seçilmedi': 'No water routine chosen yet',
  'Kalktım': 'I woke up',
  'Kategori seç': 'Choose category',
  'Kaç dakika?': 'How many minutes?',
  'Kronometre': 'Stopwatch',
  'Mola': 'Break',
  'Nefes': 'Breathing',
  'Nefes al': 'Breathe in',
  'Nefes ver': 'Breathe out',
  'Odaklanılan süre: {0} dk': 'Focused time: {0} min',
  'Podcast adı': 'Podcast name',
  'Pomodoro': 'Pomodoro',
  'Pomodoro: süre doldu.': 'Pomodoro: time is up.',
  'Rutin seç': 'Choose routine',
  'Rutine kaydet': 'Save to routine',
  'Sayaç': 'Timer',
  'Sayaç bitti.': 'Timer finished.',
  'Su': 'Water',
  'Su rutini': 'Water routine',
  'Su sayacı': 'Water counter',
  'Süre ve sayıları tek dokunuşla rutinlerine ekle.': 'Add times and counts to your routines with one tap.',
  'Sıfırla': 'Reset',
  'Tur': 'Lap',
  'Tut': 'Hold',
  'Uyku': 'Sleep',
  'Yatmadan önce "Yattım"a bas, kalkınca "Kalktım"a bas.': 'Tap "I went to bed" before sleeping and "I woke up" when you wake.',
  'Yattım': 'I went to bed',
  'Yattığın saat: {0}': 'Bedtime: {0}',
  'Zikirmatik': 'Tally counter',
  'dk': 'min',
  'lt': 'L',
  'saat': 'h',
  '{0}: API anahtarı girilmemiş.': '{0}: API key is missing.',
  '{0}: anahtar geçersiz veya henüz etkin değil (401). Yeni anahtarlar etkinleşmek için biraz bekleyebilir.': '{0}: the key is invalid or not active yet (401). New keys may take a while to activate.',
  '{0}: bağlantı hatası.': '{0}: connection error.',
  '{0}: {1} adımında hata ({2}).': '{0}: error at step {1} ({2}).',
  '{0}: {1} {2} eklendi.': '{0}: {1} {2} added.',
  'Çalışma • tur {0}/4': 'Work • round {0}/4',
  'Özel': 'Custom',
  'İptal': 'Cancel',
  'Yeni Araçlar menüsü (üstteki alet simgesi): kronometre, sayaç, pomodoro, nefes, zikirmatik, su sayacı, uyku. Sonuçlar rutinine yazılır.': 'New Tools menu (wrench icon on top): stopwatch, timer, pomodoro, breathing, tally counter, water counter, sleep. Results are written to your routine.',
  'Satır olan her yerde: sağa kaydır düzenle, sola kaydır sil, ≡ ile sırala.': 'On every row list: swipe right to edit, swipe left to delete, use ≡ to reorder.',
  'Ekle ekranında kategori ve alt kategori açılır liste; Kategorileri düzenle açılır listeli.': 'Category and subcategory are dropdowns in Add; Edit categories is now an accordion.',
  'Hava durumu hata mesajları daha açıklayıcı.': 'Weather error messages are clearer.',
  'Anahtar gir': 'Enter key',
  'Bir bölüme dokun, çalmaya başlar.': 'Tap an episode to start playing.',
  'Dosyadan seç': 'Pick from files',
  'Favoriler': 'Favorites',
  'Favorilerden çıkar': 'Remove from favorites',
  'Favorilere ekle': 'Add to favorites',
  'Henüz favori yok. Parçadaki kalbe dokun.': 'No favorites yet. Tap the heart on a track.',
  'Jamendo anahtarı': 'Jamendo key',
  'Jamendo anahtarı (client id)': 'Jamendo key (client id)',
  'Jamendo ücretsiz bir geliştirici anahtarı ister: devportal.jamendo.com adresinde hesap açıp bir uygulama oluştur, "Client ID" kodunu buraya yapıştır.': 'Jamendo needs a free developer key: create an account at devportal.jamendo.com, create an app and paste the "Client ID" here.',
  'Meditasyon': 'Meditation',
  'Meditasyon bitti.': 'Meditation finished.',
  'Online': 'Online',
  'Podcast listen boş.': 'Your podcast list is empty.',
  'Podcast\'lerimden': 'From my podcasts',
  'Ses': 'Sound',
  'Ses seçilemedi: {0}': 'Could not pick sound: {0}',
  'Ses yok': 'No sound',
  'Sesi kapat': 'Turn sound off',
  'Sonuç yok.': 'No results.',
  'Tebrikler!': 'Congratulations!',
  '{0}: {1}': '{0}: {1}',
  'Şarkı, sanatçı veya tür ara': 'Search song, artist or genre',
  'Hip-hop': 'Hip-hop',
  'Ambient': 'Ambient',
  'Lounge': 'Lounge',
  'Rahatça otur, gözlerini yavaşça kapat.': 'Sit comfortably and slowly close your eyes.',
  'Omuzlarını gevşet.': 'Relax your shoulders.',
  'Nefesini değiştirmeye çalışma, sadece izle.': 'Don\'t try to change your breath, just watch it.',
  'Aklına düşünceler gelirse onları fark et ve bırak.': 'If thoughts come, notice them and let them go.',
  'Karnının yükselip alçaldığını hisset.': 'Feel your belly rise and fall.',
  'Çeneni ve yüzünü gevşet.': 'Relax your jaw and face.',
  'Her nefes verişte biraz daha sakinleş.': 'Settle a little more with every exhale.',
  'Şu an burada olmanın tadını çıkar.': 'Enjoy being here, right now.',
  'MGM hava durumu düzeltildi: konumuna en yakın istasyon seçilir.': 'MGM weather fixed: the station nearest to you is chosen.',
  'Kutlama daha canlı: havai fişek, konfeti ve Tebrikler yazısı.': 'Livelier celebration: fireworks, confetti and a Congratulations message.',
  'Araçlar menüsüne Meditasyon eklendi; arka plan sesi podcast ya da dosyadan çalar.': 'Meditation added to Tools; background sound plays from a podcast or a file.',
  'Araçlar renkli ve animasyonlu; müzik, radyo, podcast ve haber kategorileri ayrı renklerde.': 'Tools are colorful and animated; music, radio, podcast and news categories have their own colors.',
  'Müzik bölümüne Online sekmesi: Jamendo ve Audius, favoriler.': 'New Online tab in Music: Jamendo and Audius, favorites.',
  'Bu gün için madde yok. Yukarıdan ekleyebilirsin.': 'No items for this day. You can add one above.',
  'Yarına': 'Tomorrow',
  'Yarına gönderildi': 'Sent to tomorrow',
  'Yapılacaklar, Günlük ve Hatırlatıcı artık ana ekranda rutinlerin altında açılır başlıklar.': 'To-do, Diary and Reminder are now expandable sections under your routines on the home screen.',
  'Yapılacaklar güne özel: sağa az kaydır düzenle, tam kaydır yarına gönder, sola kaydır sil. Bitmeyenler her gün bugüne taşınır.': 'To-dos are per day: short swipe right to edit, full swipe to send to tomorrow, swipe left to delete. Unfinished items roll over to today.',
  'Sağ altta yuvarlak DR düğmesi; Ekle paneli düğmeden büyüyerek açılır.': 'Round DR button at the bottom right; the Add panel grows from the button.',
  '10 sn ileri': '10 s forward',
  'Henüz kayıt yok. Biten seanslar buraya eklenir.': 'No records yet. Finished sessions are added here.',
  'Kayda ekle': 'Add to log',
  'Kayda eklendi': 'Added to log',
  'Kayıt silindi': 'Record deleted',
  'Meditasyon kayıtları': 'Meditation log',
  'Nefes sesi': 'Breath sounds',
  'Not': 'Note',
  'Not eklemek için dokun': 'Tap to add a note',
  'Online müzik': 'Online music',
  'Rutinler': 'Routines',
  'Tebrikler': 'Congratulations',
  'Titreşim': 'Vibration',
  'Bugünün hedeflerini bitirdin. Sen durdurulamazsın!': 'You finished today\'s goals. You\'re unstoppable!',
  'Söz verdin, tuttun. İşte bu!': 'You made a promise and kept it. That\'s it!',
  'Küçük adımlar büyük farkı yaratır. Bugün hepsini attın.': 'Small steps make a big difference. You took them all today.',
  'Bugün kendine kazandırdın. Devam!': 'You won today for yourself. Keep going!',
  'Disiplin sende. Yarın da aynısı.': 'Discipline is yours. Same again tomorrow.',
  'Meditasyon: nefes sesleri, gong, oynatıcı, online müzik, kayıt listesi ve notlar.': 'Meditation: breath sounds, gong, player, online music, log list and notes.',
  'Ana ekranda tek "Rutinler" başlığı; aşağı çekince ekran ilk haline döner.': 'A single "Routines" section on the home screen; pull down to reset the screen.',
  'Tebrikler ekranı daha sade; "Geri al" bildirimi kendiliğinden kapanır.': 'Simpler congratulations screen; the "Undo" notice now closes by itself.',
  '15 gün': '15 days',
  'Anahtar': 'Key',
  'Aynalı': 'Glassy',
  'Ayrıntılı hava': 'Detailed weather',
  'Basınç': 'Pressure',
  'Bu adreste podcast RSS\'i bulunamadı.': 'No podcast RSS found at this address.',
  'Bu görünüm için veri yok.': 'No data for this view.',
  'Bu konumda deniz verisi yok.': 'No sea data for this location.',
  'Bulut': 'Cloud cover',
  'Dalga (uzun)': 'Swell',
  'Dalga periyodu': 'Wave period',
  'Dalga yönü': 'Wave direction',
  'Dalga yüksekliği': 'Wave height',
  'Dalgalı': 'Rough',
  'Deniz durumu': 'Sea state',
  'Deniz suyu sıcaklığı': 'Sea temperature',
  'Doygunluk': 'Saturation',
  'Favori': 'Favorite',
  'Gong': 'Gong',
  'Görüş': 'Visibility',
  'Günlere göre en yüksek dalga': 'Highest wave by day',
  'Hafif dalgalı': 'Slight',
  'Haftalık': 'Weekly',
  'Henüz favori podcast yok. Podcast\'in yanındaki yıldıza dokun.': 'No favorite podcasts yet. Tap the star next to a podcast.',
  'Henüz favori radyo yok. Radyonun yanındaki yıldıza dokun.': 'No favorite stations yet. Tap the star next to a station.',
  'Hissedilen': 'Feels like',
  'Kaynak: {0}': 'Source: {0}',
  'Konum yok. Önce Ayarlar\'dan hava durumunu aç (konum ya da şehir seç).': 'No location. First turn on weather in Settings (pick location or city).',
  'Kısa mola': 'Short break',
  'Miktar': 'Amount',
  'Nefes sesi çalınamadı: {0}': 'Breath sound could not play: {0}',
  'Nem': 'Humidity',
  'Orta dalgalı': 'Moderate',
  'Parlaklık': 'Brightness',
  'Podcast Index API anahtarı': 'Podcast Index API key',
  'Podcast Index gizli anahtarı': 'Podcast Index secret',
  'Podcast Index için anahtar gerekli (podcastindex.org\'da ücretsiz kayıt).': 'Podcast Index needs a key (free signup at podcastindex.org).',
  'RSS adresi (https://...)': 'RSS address (https://...)',
  'Renk': 'Color',
  'Renk skalası': 'Color scale',
  'Rüzgar': 'Wind',
  'Sakin': 'Calm',
  'Seçili kaynak bu kadar gün veriyor.': 'The selected source provides this many days.',
  'Sürekli tekrar': 'Repeat all',
  'Süreleri ayarla': 'Set durations',
  'Tek parça tekrar': 'Repeat one',
  'Tekrar kapalı': 'Repeat off',
  'UV': 'UV',
  'Uygula': 'Apply',
  'Uzun mola (4 turda bir)': 'Long break (every 4 rounds)',
  'Veri alınamadı: {0}': 'Could not get data: {0}',
  'Yağış': 'Precipitation',
  'alınamayan': 'unavailable',
  'hamle': 'gust',
  'km/sa': 'km/h',
  'nem': 'humidity',
  'sn': 's',
  'yağış ihtimali': 'chance of rain',
  'Çalışma süresi': 'Work time',
  'Çok dalgalı': 'Very rough',
  'Üstü ekler, altı çıkarır': 'Top adds, bottom removes',
  'Podcast, Spreaker, Internet Archive ve RSS ile bul; radyo ve podcast için yıldızlı favoriler.': 'Find podcasts via Spreaker, Internet Archive and RSS; starred favorites for radio and podcasts.',
  'Ayrıntılı hava (Araçlar): günlük, haftalık, 15 günlük; nem, rüzgar, basınç, UV, görüş ve deniz durumu. Kaynak adı yazar.': 'Detailed weather (Tools): daily, weekly, 15-day; humidity, wind, pressure, UV, visibility and sea state. Shows the source.',
  'DR paneli ekranın yarısına kadar açılır; Ayarlar\'da renk skalası.': 'The DR panel opens up to half the screen; color scale in Settings.',
  'Pomodoro süreleri ayarlanır, gong ve titreşim uyarısı; su sayacında ml girişi.': 'Pomodoro durations are adjustable with gong and vibration alerts; ml input in the water tracker.',
  'Nefes sesi hava sesi oldu; Nefes aracında da ses ve titreşim. Müzikte Tekrar/Karışık.': 'Breath sound is now airy; sound and vibration in the Breath tool too. Repeat/Shuffle in music.',
  'Alınan kaynaklar: {0}': 'Sources used: {0}',
  'Ana ekrandaki hava durumu': 'Weather on the home screen',
  'Anladım, devam': 'Got it, next',
  'Açıklama': 'Explanation',
  'Biliyorum': 'I know it',
  'Bilmiyorum': 'I don\'t know it',
  'Bu konudaki tüm kartların da silinir.': 'All cards in this topic will be deleted too.',
  'Ders çalışma': 'Study',
  'Diğer başlıkların kaynağı': 'Source for the other sections',
  'Hazır içerikler yardımcı notlardır; kaynaklarla tek tek doğrulanmamıştır. Düzenleyebilir, silebilir ve kendi kartlarını ekleyebilirsin.': 'Ready-made content is a study aid and has not been verified against sources one by one. You can edit or delete it and add your own cards.',
  'Henüz kart yok. Kart ekle düğmesiyle başla.': 'No cards yet. Start with the Add card button.',
  'Hepsini yeniden çalış': 'Study all again',
  'Kalan: {0} / {1}': 'Left: {0} / {1}',
  'Kart ekle': 'Add card',
  'Kart silinsin mi?': 'Delete this card?',
  'Kartı düzenle': 'Edit card',
  'Kaynaklar ve ayarlar': 'Sources and settings',
  'Kelime / deyim': 'Word / idiom',
  'Konu adı': 'Topic name',
  'Konu başlığı': 'Topic title',
  'Konu ekle': 'Add topic',
  'Konu silinsin mi?': 'Delete this topic?',
  'Konum yok. Aşağıdaki Kaynaklar ve ayarlar bölümünden konum ya da şehir seç.': 'No location. Choose a location or city in Sources and settings below.',
  'LGS': 'LGS',
  'Seçili kaynakta bu veri yok.': 'This data is not available in the selected source.',
  'Silinen hazır kartları geri getir': 'Restore deleted ready-made cards',
  'Sıcaklık': 'Temperature',
  'Tekrar bitti': 'Review finished',
  'Tekrar et ({0})': 'Review ({0})',
  'Tekrar zamanı': 'Due for review',
  'Tüm konuları tekrar et ({0})': 'Review all topics ({0})',
  'Yabancı dil': 'Foreign language',
  'Yeni kart': 'New card',
  'Yeni konu': 'New topic',
  'hazır': 'ready-made',
  '{0} kart bilindi.': '{0} cards known.',
  '{0} kart • {1} tekrar bekliyor': '{0} cards • {1} due for review',
  'Örnek cümle': 'Example sentence',
  'Öğrenildi': 'Learned',
  'Şimdilik tekrar bekleyen kart yok.': 'No cards due for review right now.',
  'Yeni: Ders çalışma (üst çubukta sol). LGS dersleri ve İngilizce için hazır kartlar; kendi kartlarını ekle, Biliyorum/Bilmiyorum ile aralıklı tekrar yap.': 'New: Study (top bar, left). Ready-made cards for LGS subjects and English; add your own cards and use I know/I don\'t know for spaced repetition.',
  'Hava durumu sayfası yenilendi: kaynaklar yan yana, açılır başlıklar. Hava ayarları buraya taşındı.': 'Weather page redesigned: sources side by side, collapsible sections. Weather settings moved here.',
  'Ayarlar\'daki başlıklar açılır kapanır oldu.': 'Sections in Settings are now collapsible.',
  'Meditasyon ve Nefes\'te nefes al/ver için tek tını sesi.': 'A single chime for breathing in/out in Meditation and Breathing.',
  'Araç sayfalarının sağ üstünde Araçlar simgesi; sayfadan çıkınca süre sayan araçlar duraklar.': 'Tools icon at the top right of tool pages; timed tools pause when you leave the page.',
  'Su sayacında Geri al bildirimi kaldırıldı.': 'Undo notice removed from the water counter.',
  'Ders çalışmaya yeni içerik: Türkçe (anlam özellikleri, duygu durumları, söz sanatları, noktalama), İngilizce fiiller, zamanlar, zamirler, edatlar ve LGS İngilizce üniteleri.': 'New study content: Turkish (sentence meaning, emotions, figures of speech, punctuation), English verbs, tenses, pronouns, prepositions and LGS English units.',
  'Alarm': 'Alarm',
  'Alarm adı (isteğe bağlı)': 'Alarm name (optional)',
  'Alarm bildirimleri': 'Alarm notifications',
  'Alarm ekle': 'Add alarm',
  'Alarm silinsin mi?': 'Delete this alarm?',
  'Alarm, telefonun alarm sesiyle bildirim olarak çalar; kapatana kadar tekrarlar. Telefonun "Alarmlar ve hatırlatıcılar" iznini vermen gerekebilir.': 'The alarm rings as a notification with the phone\'s alarm sound and repeats until you dismiss it. You may need to allow "Alarms & reminders" for this app.',
  'Alarmı düzenle': 'Edit alarm',
  'Başlangıçta hatırlat': 'Remind at start',
  'Başlatıcı': 'Launcher',
  'Başlatıcı ekle': 'Add launcher',
  'Başlatıcı silinsin mi?': 'Delete this launcher?',
  'Başlatıcıyı düzenle': 'Edit launcher',
  'Bir seçim yap.': 'Pick one.',
  'Bu konuya henüz not yazılmadı.': 'No notes for this topic yet.',
  'Bu konuya henüz ses kaydı yok.': 'No voice recordings for this topic yet.',
  'Ders': 'Subject',
  'Ders ekle': 'Add lesson',
  'Ders çalış': 'Study',
  'Dersi düzenle': 'Edit lesson',
  'Dersi sil': 'Delete subject',
  'Haftalık çalışma programı': 'Weekly study schedule',
  'Hatırlatma isteğe bağlıdır; açık olan derslerin başlangıç saatinde bildirim gelir.': 'Reminders are optional; lessons with the switch on send a notification at their start time.',
  'Hazır dersler kaldırılır. Kendi kartların, notların ve ses kayıtların silinmez. İstediğin zaman yeniden yükleyebilirsin.': 'Built-in subjects are removed. Your own cards, notes and voice recordings are kept. You can reinstall any time.',
  'Hazır konular kaldırılır. Kendi kartların, notların ve ses kayıtların silinmez. İstediğin zaman yeniden yükleyebilirsin.': 'Built-in topics are removed. Your own cards, notes and voice recordings are kept. You can reinstall any time.',
  'Henüz alarm yok. Alarm ekle düğmesine bas.': 'No alarms yet. Tap Add alarm.',
  'Henüz başlatıcı yok.': 'No launchers yet.',
  'Henüz bilgi yok. Kart ekle düğmesiyle başla.': 'Nothing here yet. Start with the Add card button.',
  'Hepsini tekrar listesine ekle': 'Add all to review list',
  'Kayıt kalıcı olarak silinir.': 'The recording will be deleted permanently.',
  'Kendi kartın • tekrar listesinde': 'Your own card • in review list',
  'Konu özetleri ve kartlar yüklenir. İstediğin zaman dersleri silebilir ya da paketi yeniden yükleyebilirsin. Kendi kartların, notların ve ses kayıtların silinmez.': 'Topic summaries and cards will be installed. You can delete subjects or reinstall the package any time. Your own cards, notes and voice recordings are never deleted.',
  'Listeden çıkar': 'Remove from list',
  'Müzik, radyo ya da podcast durur': 'Music, radio or podcast stops',
  'Ne başlasın?': 'What should start?',
  'Not ekle': 'Add note',
  'Not silinsin mi?': 'Delete this note?',
  'Notlar': 'Notes',
  'Notu düzenle': 'Edit note',
  'Saati gelince bildirim gelir. Bildirime dokununca Daily Routine açılır ve seçtiğin şey başlar.': 'A notification arrives at the set time. Tap it and Daily Routine opens and starts what you chose.',
  'Sadece ses dursun': 'Only stop the sound',
  'Satır silinsin mi?': 'Delete this row?',
  'Ses dursun ve uygulama kapansın': 'Stop the sound and close the app',
  'Ses kayıtları': 'Voice recordings',
  'Ses kayıtları yedek .zip dosyasına ve otomatik yedeğe girer.': 'Voice recordings are included in the backup .zip and the automatic backup.',
  '{0} gündür yedek almadın. Ayarlar > Yedek\'ten kaydet.': 'You have not backed up for {0} days. Save from Settings > Backup.',
  'Süre': 'Duration',
  'Süre bitince ne olsun?': 'What happens when time is up?',
  'Süre bitince ses durur': 'Sound stops when time is up',
  'Süre bitince ses durur ve uygulama kapanır': 'Sound stops and the app closes when time is up',
  'Tekrar et': 'Review',
  'Tekrar listesi boş. Ders çalış bölümünde bir bilginin yanındaki Tekrar et düğmesine bas.': 'The review list is empty. In Study, tap Review next to a piece of information.',
  'Tekrar listesinde': 'In review list',
  'Uyku zamanlayıcısı': 'Sleep timer',
  'Yeni alarm': 'New alarm',
  'Yeni başlatıcı': 'New launcher',
  'Yeni not': 'New note',
  'Yükle': 'Install',
  'Zamanlama': 'Timing',
  'Zamanlayıcı uygulama açıkken ya da müzik arka planda çalarken işler. Son 10 saniyede ses yavaşça kısılır.': 'The timer runs while the app is open or music plays in the background. The sound fades out over the last 10 seconds.',
  'Zamanlayıcıyı iptal et': 'Cancel timer',
  'başlatmak için dokun': 'tap to start',
  '{0} bilgi • {1} tekrar listesinde': '{0} items • {1} in review list',
  '{0} ders saati': '{0} lessons',
  '{0} dersi silinsin mi?': 'Delete {0}?',
  '{0} dersini yükle': 'Install {0}',
  '{0} konu': '{0} topics',
  '{0} konu • {1} tekrar bekliyor': '{0} topics • {1} due for review',
  '{0} paketi silinsin mi?': 'Delete the {0} package?',
  '{0} paketi yüklü değil.': 'The {0} package is not installed.',
  '{0} paketini sil': 'Delete {0} package',
  '{0} paketini yükle': 'Install {0} package',
  '{0} paketini yükleyelim mi?': 'Shall we install the {0} package?',
  'Önce Müzik / Radyo / Podcast bölümünde bir şey ekle.': 'First add something in Music / Radio / Podcast.',
  'Şimdi değil': 'Not now',
  'Hava durumu sıcaklık tablosu yenilendi: kaynak adları bir kez en üstte, değerler alt alta; her değerin üstünde hava simgesi.': 'The weather temperature table was redesigned: source names appear once at the top, values are listed row by row, with a weather icon above each value.',
  'Meditasyon ve Nefes\'te nefes al/ver tınısı Tibet çanı sesi oldu.': 'The breath in/out tone in Meditation and Breath is now a Tibetan singing bowl sound.',
  'Rutini sağa çekince Hedef girilebiliyor ve Alt kategoriyi düzenle düğmesi çıkıyor.': 'Swipe a routine right to set its Goal; an Edit subcategory button is there too.',
  'Ders çalışma yenilendi: her derste Ders çalış ve Tekrar et. Ders çalış\'ta 8. sınıf konu özetleri (her bilgi ayrı, Tekrar et düğmesiyle tekrar listesine eklenir).': 'Study was redesigned: each subject has Study and Review. Study has 8th-grade topic summaries (each fact separate; the Review button adds it to your review list).',
  'Her konuda not yazabilir ve ses kaydı alabilirsin. LGS ve Yabancı dil paketleri isteğe bağlı yüklenir, dersler silinebilir.': 'You can write notes and record voice in every topic. LGS and Foreign language packages are optional and subjects can be deleted.',
  'Haftalık çalışma programı: gün + ders + saat aralığı, isteğe bağlı hatırlatma.': 'Weekly study schedule: day + subject + time range, with optional reminders.',
  'Araçlar\'a Zamanlama: Uyku zamanlayıcısı, Alarm ve Başlatıcı.': 'New Timing group in Tools: Sleep timer, Alarm and Launcher.',
  'Android sesin kadın mı erkek mi olduğunu bildirmez; dinleyerek seç.': 'Android doesn\'t tell whether a voice is female or male; choose by listening.',
  'Araçları tutup sürükle; grupları oklarla taşı.': 'Hold and drag the tools; move groups with the arrows.',
  'Aşağı': 'Down',
  'Yukarı': 'Up',
  'Çıkar': 'Remove',
  'Cevabı göster': 'Show answer',
  'Favoriden çıkarılsın mı?': 'Remove from favourites?',
  'Haber okuma': 'News reading',
  'Hava durumu: Günlük': 'Weather: Daily',
  'Hava durumu: Saatlik': 'Weather: Hourly',
  'Her kaynaktan kaç haber': 'News per source',
  'Okuma hızı: {0}x': 'Reading speed: {0}x',
  'Saat ve günlere göre çalar': 'Rings at set times and days',
  'Saati gelince seçtiğin şeyi başlat': 'Starts the chosen item at the set time',
  'Saatlik': 'Hourly',
  'Sağlık ve denge': 'Health and balance',
  'Ses ve hız': 'Voice and speed',
  'Ses {0}': 'Voice {0}',
  'Ses {0} ({1})': 'Voice {0} ({1})',
  'Sonraki haber': 'Next news',
  'Sonraki kaynak': 'Next source',
  'Önceki haber': 'Previous news',
  'Önceki kaynak': 'Previous source',
  'Süre bitince sesi durdur': 'Stop the sound when time is up',
  'Telefonda ek Türkçe ses bulunamadı. Ayarlar > Metin okuma bölümünden yeni ses indirebilirsin.': 'No extra Turkish voices found on the phone. You can download new voices in Settings > Text-to-speech.',
  'Tüm kaynaklar': 'All sources',
  'Varsayılan': 'Default',
  'Yer ekle': 'Add place',
  'Zaman ve sayaçlar': 'Time and counters',
  'erkek': 'male',
  'kadın': 'female',
  '{0} haber': '{0} news',
  'Şimdi {0}': 'Now: {0}',
  'Anlam bilgisi': 'Meaning',
  'Dil bilgisi': 'Grammar',
  'Yazım ve noktalama': 'Spelling and punctuation',
  'Anlatım ve metin': 'Expression and text',
  'Paragraf soruları ve okuma': 'Paragraph questions and reading',
  'Üniteler': 'Units',
  'Gramer ve kalıplar': 'Grammar and patterns',
  'Okuma parçaları · A1': 'Reading passages · A1',
  'Okuma parçaları · A2': 'Reading passages · A2',
  'Okuma parçaları · B1': 'Reading passages · B1',
  'Okuma parçaları · B2': 'Reading passages · B2',
  'Genel tekrar': 'General review',
  'LGS sınav dili': 'LGS exam language',
  'Diğer': 'Other',
  'Kendi konuların': 'Your own topics',
  'Kelime ve deyimler': 'Words and idioms',
  'Haber okuma: üstteki Oku düğmesi tüm kaynakları sırayla okur (her kaynaktan 3/5/10 haber); okuma hızı ve ses seçilebilir.': 'News reading: the Read button at the top reads all sources in order (3/5/10 items each); speed and voice are selectable.',
  'Direksiyon / kulaklık ileri-geri tuşları müzik, radyo, podcast ve haber okumada çalışacak şekilde düzenlendi (araca göre değişebilir).': 'Steering-wheel / headset next-previous buttons now work for music, radio, podcasts and news reading (may vary by car).',
  'Hava durumu: Saatlik ve Günlük ayrıldı; favori yerler üstte; günler siyah büyük başlık, çizgilerle ayrık.': 'Weather: Hourly and Daily are separate; favourite places on top; days have big black headings and separating lines.',
  'Araçlar gruplandı ve sıralanabilir; Uyku aracı menüden kalktı; Zamanlama tek kutuda.': 'Tools are grouped and reorderable; the Sleep tool left the menu; Timing is a single tile.',
  'LGS: dersler ünite ünite düzenlendi; İngilizce için Gramer ve kalıplar, 24 seviyeli okuma parçası; Türkçe için paragraf soru kalıpları ve 15 okuma parçası; Söz sanatları, Noktalama, Anlatım biçimleri, Yazı türleri.': 'LGS: subjects are organised unit by unit; English has Grammar and patterns and 24 leveled reading passages; Turkish has paragraph question patterns and 15 reading passages; Figures of speech, Punctuation, Modes of expression, Text types.',
  'Adet': 'Count',
  'Ana ekranda seçili yerin havası gösterilir.': 'The home screen shows the weather of the selected place.',
  'Hazır kaynaklar': 'Ready sources',
  'Hepsini seç': 'Select all',
  'Hızlandır': 'Faster',
  'Yavaşlat': 'Slower',
  'Kaynaklar deneniyor: {0}/{1}': 'Testing sources: {0}/{1}',
  'Konum alınamadı. Konum iznini aç ya da yukarıdan "Yer ekle" ile bir yer seç.': 'Location unavailable. Allow location access or pick a place above with "Add place".',
  'Seçilenleri ekle': 'Add selected',
  'Seçimi kaldır': 'Clear selection',
  '{0} çalışan kaynak bulundu.': '{0} working sources found.',
  'Çalışan yeni kaynak bulunamadı. İnternetini kontrol edip tekrar dene.': 'No new working sources found. Check your internet and try again.',
  'Ekonomi ve borsa': 'Economy and markets',
  'Teknoloji ve bilim': 'Technology and science',
  'Spor, kültür ve sağlık': 'Sports, culture and health',
  'Köşe yazıları': 'Columns',
  'Resmi duyurular': 'Official announcements',
  'Haber: okuma hızı − / + ile ayarlanır; sesler Erkek 1-2 ve Bayan 1-2; "Hepsi" seçeneği ve Hazır kaynaklar (çalışanları uygulama kendisi bulur).': 'News: reading speed is set with − / +; voices are Male 1-2 and Female 1-2; an "All" option and Ready sources (the app finds the working ones itself).',
  'Hava durumu tek sayfada: Saatlik / Günlük sekmeleri, bölümler sıralanabilir, yerler ilk kelimeyle; konum ayarı buraya taşındı ve ana ekran seçili yeri gösterir.': 'Weather on one page: Hourly / Daily tabs, sortable sections, places by first word; the location setting moved here and the home screen shows the selected place.',
  'Araçlar: büyük, açılıp kapanan grup başlıkları.': 'Tools: big collapsible group headings.',
  'Online müzik: Audius önde ve seçili, çalan parça listenin başında, sonuç sayısı elle girilebilir ve Daha fazla düğmesi.': 'Online music: Audius first and selected, the playing track at the top, result count can be typed and a More button.',
  'Ders çalışma: haftalık programda gün başlıkları büyük ve siyah.': 'Study: day headings in the weekly schedule are big and black.',
  'Alacak':
      'Receivable',
  'Alacak kaydı yok. Sağ alttaki + ile ekleyebilirsin.':
      'No receivables yet. Add one with the + button at the bottom right.',
  'Alacağı düzenle':
      'Edit receivable',
  'Ana sayfa için çek':
      'Pull for home',
  'Ana sayfada sağa/sola kaydırarak günler arasında gez; aşağı çekince bugüne dön.':
      'Swipe left/right on the home page to move between days; pull down to return to today.',
  'Araçlar: beyaz şeritli grup başlıkları, Para grubu.':
      'Tools: white strip group headers and a Money group.',
  'Ayarlar > Hakkında > Neler yapabilir? bölümü eklendi.':
      'Settings > About > What can it do? section added.',
  'Açık kayıt':
      'Open items',
  'Bilmediklerin tekrar karşına çıkar.':
      'Cards you did not know come back again.',
  'Birden fazla cüzdan: Murat, Eymen gibi.':
      'Several wallets, such as Murat, Eymen.',
  'Borcu düzenle':
      'Edit debt',
  'Borç':
      'Debt',
  'Borç kaydı yok. Sağ alttaki + ile ekleyebilirsin.':
      'No debts yet. Add one with the + button at the bottom right.',
  'Borç ve alacakları kısmi ödemeler ve vade hatırlatmasıyla takip et.':
      'Track debts and receivables with partial payments and due-date reminders.',
  'Bu dönemde kayıt yok.':
      'No records in this period.',
  'Bırak: ana sayfa':
      'Release: home',
  'Cüzdan':
      'Wallet',
  'Cüzdan adı':
      'Wallet name',
  'Cüzdan ekle':
      'Add wallet',
  'Cüzdan silinsin mi?':
      'Delete this wallet?',
  'Dalga ve rüzgâra göre tahmindir; resmi bayrak değildir. Yeşil: sakin, sarı: dikkat, kırmızı: yüzmek tehlikeli.':
      'This is an estimate from waves and wind, not an official flag. Green: calm, yellow: caution, red: swimming is dangerous.',
  'Deniz durumunda dalga ve rüzgara göre tahmini bayrak rengi görürsün.':
      'In sea conditions you see an estimated flag colour based on waves and wind.',
  'Direksiyon / kulaklık tuşlarıyla sonraki - önceki parçaya geç.':
      'Skip to the next or previous track with steering-wheel or headset buttons.',
  'Gelir':
      'Income',
  'Geçerli bir tutar gir':
      'Enter a valid amount',
  'Geçmiş günlere bakıp istatistiklerini gör.':
      'Look back at past days and see your statistics.',
  'Gider':
      'Expense',
  'Grupları açıp kapatabilir, sıralayabilirsin.':
      'Groups can be collapsed, expanded and reordered.',
  'Günlük rutinlerini kategorilere ayırıp her gün işaretle.':
      'Organise daily routines into categories and tick them off each day.',
  'Günlük, haftalık, aylık, yıllık özet ve dağılım.':
      'Daily, weekly, monthly and yearly summary and breakdown.',
  'Günlüğüne not yaz; takvimden geçmiş notlara ulaş.':
      'Write notes in your diary and reach past notes from the calendar.',
  'Haber: Hazır kaynaklar artık Kaynak ekle penceresinde.':
      'News: Ready sources are now inside the Add source window.',
  'Haberler':
      'News',
  'Haberleri sesli oku: hızı ve sesi ayarla, kaç haber okunacağını seç.':
      'Read news aloud: set speed and voice, choose how many items to read.',
  'Haftalık ders programı ve çalışma planı.':
      'Weekly lesson schedule and study plan.',
  'Harcama ve gelirleri kategori ve ödeme şekliyle kaydet (peşin, kredi kartı, banka kartı).':
      'Record expenses and income with category and payment method (cash, credit card, debit card).',
  'Harcama, borç ve alacaklarını takip etmek için önce bir cüzdan ekle (ör. Murat, Eymen).':
      'To track expenses, debts and receivables, first add a wallet (e.g. Murat, Eymen).',
  'Harcamalar':
      'Expenses',
  'Hatırlatıcılar bildirimle gelir.':
      'Reminders arrive as notifications.',
  'Hava durumu: her başlığın sağında güncel değer; deniz durumunda tahmini bayrak.':
      'Weather: the current value on the right of each heading; an estimated flag in sea conditions.',
  'Hazır kaynaklardan ekle':
      'Add from ready sources',
  'Hedeflerini takip et; hepsi bitince küçük bir kutlama görürsün.':
      'Track your goals; when all are done you get a small celebration.',
  'Henüz kayıt yok.':
      'No records yet.',
  'Her sayfada en üstteyken aşağı çekip bırakınca ana sayfaya dönersin (çekme mesafesi kısaldı).':
      'On any page, pull down at the top and release to return home (the pull distance is shorter).',
  'Kalan':
      'Remaining',
  'Kategoriye göre':
      'By category',
  'Kimden alacaklısın':
      'Owed to you by',
  'Kime borçlusun':
      'You owe',
  'Kişi adı gir':
      'Enter a name',
  'Konu özetleri ve Tekrar et kartları: soruyu gör, cevabı aç.':
      'Topic summaries and Review cards: see the question, reveal the answer.',
  'Konumunu ve favori yerlerini seç; ana ekran seçili yeri gösterir.':
      'Pick your location and favourite places; the home screen shows the selected one.',
  'Kırmızı':
      'Red',
  'Müzik, radyo, podcast':
      'Music, radio, podcasts',
  'Neler yapabilir?':
      'What can it do?',
  'Net':
      'Net',
  'Online müzik: Audius ve Jamendo\'da ara, favorilere ekle.':
      'Online music: search Audius and Jamendo and add favourites.',
  'Online müzik: varsayılan 100 sonuç, Daha fazla +50.':
      'Online music: 100 results by default, More adds 50.',
  'Para':
      'Money',
  'RSS kaynaklarından haber oku; kendi kaynağını ekle veya Hazır kaynaklardan seç.':
      'Read news from RSS sources; add your own or pick from ready sources.',
  'Radyo ve podcast dinle.':
      'Listen to radio and podcasts.',
  'Rutin ve kayıtlar':
      'Routines and records',
  'Saatlik ve günlük tahmin tek sayfada; bölümleri sıralayabilirsin.':
      'Hourly and daily forecast on one page; sections can be reordered.',
  'Sarı':
      'Yellow',
  'Sağlık ve denge: meditasyon, nefes, su sayacı.':
      'Health and balance: meditation, breathing, water counter.',
  'Tahmini bayrak: {0}':
      'Estimated flag: {0}',
  'Tahsil edildi':
      'Collected',
  'Tahsilat ekle':
      'Add collection',
  'Tahsilat tutarı':
      'Collected amount',
  'Tahsilatlar':
      'Collections',
  'Tamamı tahsil edildi':
      'Fully collected',
  'Tamamı ödendi':
      'Fully paid',
  'Tarih':
      'Date',
  'Tekrar et: soru-cevap kartlarında soru görünür; diğerlerinde içerik baştan görünür.':
      'Review: Q&A cards show the question; other cards show their content from the start.',
  'Telefondaki müziği çal; arka planda ve kilit ekranından kontrol et.':
      'Play music on your phone; control it in the background and from the lock screen.',
  'Toplam alacak':
      'Total receivable',
  'Toplam borç':
      'Total debt',
  'Toplam {0}':
      'Total {0}',
  'Tutar':
      'Amount',
  'Tüm verilerini yedekleyip geri yükle.':
      'Back up and restore all your data.',
  'Uygulama kilidi, tema ve dil seçenekleri.':
      'App lock, theme and language options.',
  'Vade (isteğe bağlı)':
      'Due date (optional)',
  'Vade geçti: {0}':
      'Overdue: {0}',
  'Vade gününde hatırlat':
      'Remind on the due date',
  'Vade yok':
      'No due date',
  'Vade: {0}':
      'Due: {0}',
  'Vadesi geçen':
      'Overdue',
  'Verilerin telefonunda saklanır.':
      'Your data is stored on your phone.',
  'Yapılacaklar listesi: hatırlatıcı ekle, bitmeyenler bugüne taşınır.':
      'To-do list: add reminders; unfinished items roll over to today.',
  'Yapılacaklar ve Günlük':
      'To-dos and Diary',
  'Yedek ve veriler':
      'Backup and data',
  'Yeni alacak':
      'New receivable',
  'Yeni borç':
      'New debt',
  'Yeni cüzdan':
      'New wallet',
  'Yeni: Cüzdan (Araçlar > Para). Birden fazla cüzdan; harcama, gelir, borç ve alacak takibi; günlük / haftalık / aylık / yıllık özet.':
      'New: Wallet (Tools > Money). Several wallets; track expenses, income, debts and receivables; daily / weekly / monthly / yearly summary.',
  'Yeniden adlandır':
      'Rename',
  'Yıl':
      'Year',
  'Zaman ve sayaçlar: sayaç, pomodoro, kronometre, zikirmatik, zamanlama (alarm ve başlatıcı).':
      'Time and timers: timer, pomodoro, stopwatch, dhikr counter, scheduling (alarm and launcher).',
  'kalan':
      'left',
  '{0}: alacak vadesi bugün':
      '{0}: receivable is due today',
  '{0}: borç vadesi bugün':
      '{0}: debt is due today',
  'Ödeme ekle':
      'Add payment',
  'Ödeme tutarı':
      'Payment amount',
  'Ödeme şekli':
      'Payment method',
  'Ödeme şekline göre':
      'By payment method',
  'Ödemeler':
      'Payments',
  'Ödendi':
      'Paid',
  'Ödenen {0}':
      'Paid {0}',
  '“{0}” cüzdanı ve içindeki tüm kayıtlar silinecek.':
      'The wallet “{0}” and all its records will be deleted.',
  '“{0}” listeden kaldırılacak. Eski kayıtlar etkilenmez.':
      '“{0}” will be removed from the list. Existing records are not affected.',
  'Sabah':
      'Fajr',
  'Öğle':
      'Dhuhr',
  'İkindi':
      'Asr',
  'Akşam':
      'Maghrib',
  'Yatsı':
      'Isha',
  'İmsak':
      'Imsak',
  'Güneş':
      'Sunrise',
  'Peşin':
      'Cash',
  'Kredi kartı':
      'Credit card',
  'Banka kartı':
      'Debit card',
  'Market':
      'Groceries',
  'Yemek-kafe':
      'Food and cafe',
  'Ulaşım':
      'Transport',
  'Akaryakıt':
      'Fuel',
  'Fatura':
      'Bills',
  'Kira':
      'Rent',
  'Sağlık':
      'Health',
  'Giyim':
      'Clothing',
  'Eğlence':
      'Entertainment',
  'Eğitim':
      'Education',
  'Maaş':
      'Salary',
  'Ek gelir':
      'Extra income',
  'Ana ekran':
      'Home screen',
  'Ana ekranda hava durumunun altında namaz vakitleri (Diyanet yöntemi, seçili yere göre). Ayarlar > Ana ekran bölümünden açılıp kapanır.':
      'Prayer times under the weather on the home screen (Diyanet method, for the selected place). Switch them on or off in Settings > Home screen.',
  'Ana ekranda hava durumunun altında namaz vakitleri gösterilebilir.':
      'Prayer times can be shown under the weather on the home screen.',
  'Ayarlar > Araçlar: hangi araçların Araçlar menüsünde görüneceğini seçebilirsin.':
      'Settings > Tools: choose which tools appear in the Tools menu.',
  'Ayarlar\'dan hangi araçların görüneceğini seçebilirsin.':
      'You can choose in Settings which tools are shown.',
  'Derleme hatalarına karşı kod taraması yapıldı.':
      'The code was reviewed for build errors.',
  'Dini: zikirmatik ve kaza namazı sayaçları.':
      'Religious: dhikr counter and missed-prayer (qada) counters.',
  'Haber okuma çubuğunda önceki / sonraki haber ve kaynak düğmeleri.':
      'Previous / next item and source buttons in the news reading bar.',
  'Hava durumunun altında; seçili yere göre (Diyanet yöntemi).':
      'Under the weather; for the selected place (Diyanet method).',
  'Kaza namazı':
      'Missed prayers (Qada)',
  'Kılmadığın namaz sayısını gir; kıldıkça − ile düş. Eksi sayı da girilebilir.':
      'Enter the number of prayers you have not performed; subtract with − as you pray. Negative numbers are allowed.',
  'Namaz vakitleri alınamadı. Dokun, yeniden dene.':
      'Prayer times could not be loaded. Tap to retry.',
  'Namaz vakitlerini göster':
      'Show prayer times',
  'Seçtiklerin Araçlar menüsünde görünür.':
      'The ones you pick appear in the Tools menu.',
  'Toplam kalan':
      'Total remaining',
  'Yeni: Dini grubu (Araçlar): Zikirmatik ve Kaza namazı. Kaza namazında her vakit için − / + ve elle sayı girişi; negatif değer de girilebilir.':
      'New: Religious group (Tools): Dhikr counter and Missed prayers. Each prayer has − / + and manual entry; negative values are allowed.',
  'Zaman ve sayaçlar: sayaç, pomodoro, kronometre, zamanlama (alarm ve başlatıcı).':
      'Time and timers: timer, pomodoro, stopwatch, scheduling (alarm and launcher).',
  'Araçlar: Para başlığı kalktı, Cüzdan tek araç. Ayarlar > Hakkında altında Kullanım şartları; Ayarlar\'daki Tanıtım bölümü kaldırıldı.':
      'Tools: the Money heading is gone and Wallet is a single tool. Terms of use added under Settings > About; the Intro section in Settings was removed.',
  'Ayarlar > Ana ekran: hava ve namaz vakitleri için ayrı ayrı Üst bar veya Sol sütun seçimi; kartlar yuvarlak ve aralıklar eşit.':
      'Settings > Home screen: choose Top bar or Left column separately for weather and prayer times; cards are rounded and spacing is even.',
  'Aşağı çekince ana sayfaya dönüşte yazı yerine dönen yuvarlak gösterge.':
      'Pulling down to go home now shows a spinning circle instead of text.',
  'Bu soru ne ölçüyor?':
      'What does this question measure?',
  'Bugün / yarın için yoğun yağış, fırtına, aşırı sıcak-soğuk gibi uyarılar.':
      'Warnings for today / tomorrow such as heavy rain, storms, extreme heat or cold.',
  'Bunlar tahmin verisinden çıkarılan işaretlerdir, resmî uyarı değildir.':
      'These are signs derived from forecast data, not official warnings.',
  'Cüzdan özeti':
      'Wallet summary',
  'Ders çalışma: her LGS dersinde Soru kalıpları (soru tipi, ne ölçtüğü, nelere bakılacağı, tuzaklar, çözüm adımları).':
      'Study: Question patterns in every LGS subject (question type, what it measures, what to look for, traps, solution steps).',
  'Dondurucu soğuk (en düşük {0})':
      'Freezing cold (low {0})',
  'Gök gürültülü fırtına bekleniyor':
      'Thunderstorm expected',
  'Hava durumu: hava simgesine dokununca bar açılır ve sabit kalır; ok kalktı. Bugün / yarın için sert hava uyarıları (tahmin verisinden).':
      'Weather: tapping the weather icon opens the bar and keeps it; the arrow is gone. Severe weather warnings for today / tomorrow (from forecast data).',
  'Hava uyarıları':
      'Weather warnings',
  'Kar yağışı bekleniyor':
      'Snowfall expected',
  'Kullanım şartları':
      'Terms of use',
  'LGS’de sık çıkan soru tipleri. Her kalıbın sorusunu, ne ölçtüğünü, nelere bakman gerektiğini, tuzaklarını ve çözüm adımlarını oku. Bu notlar genel bilgidir; resmî kaynaklarla tek tek doğrulanmamıştır.':
      'Question types that often appear in the LGS. Read each pattern: the question, what it measures, what to look for, its traps and solution steps. These notes are general information and have not been verified one by one against official sources.',
  'Maddi gelir sağlanmamaktadır.':
      'No financial income is made.',
  'Resmî uyarılar (MGM)':
      'Official warnings (MGM)',
  'Seçili yere göre (Diyanet yöntemi). Hava simgesine dokununca açılır.':
      'For the selected place (Diyanet method). Opens when you tap the weather icon.',
  'Sol sütun':
      'Left column',
  'Soldaki menüde Cüzdan (tüm harcamaların özeti) ve açılır Kategoriler.':
      'In the left menu: Wallet (summary of all expenses) and collapsible Categories.',
  'Soru kalıpları':
      'Question patterns',
  'Soru kalıpları: LGS derslerinde sık çıkan soru tipleri ve çözüm yolları.':
      'Question patterns: common question types in LGS subjects and how to solve them.',
  'Soru kökü':
      'Question stem',
  'Soruda ne aramalıyız?':
      'What should we look for in the question?',
  'Ticari amacı yoktur.':
      'It has no commercial purpose.',
  'Tuzaklar / olmaması gerekenler':
      'Traps / what should not be there',
  'Yoğun yağış bekleniyor':
      'Heavy rain expected',
  '{0} soru tipi ve nasıl çözülür':
      '{0} question types and how to solve them',
  'Çok sıcak (en yüksek {0})':
      'Very hot (high {0})',
  'Çözüm adımları':
      'Solution steps',
  'Örnek':
      'Example',
  'Üst bar':
      'Top bar',
  'İnsana fayda amaçlanmıştır.':
      'It is intended to benefit people.',
  '“Hayır duası” ya da “kamuya hayrı olan bir kuruma bağış” karşılığında helaldir.':
      'It is halal in return for a “prayer of goodwill” or a “donation to an institution that benefits the public”.',
  'Ana ekranda Rutinler ile Yapılacaklar arasındaki fazla boşluk giderildi.': 'The extra gap between Routines and To-dos on the home screen was removed.',
  'Ayarlar > Uygulamalar: Yapılacaklar, Günlük, Hatırlatıcı, Cüzdan, Ders, Araçlar, Müzik/Radyo/Podcast/Haber/Online tek tek açılıp kapanır (veriler silinmez).': 'Settings > Apps: To-dos, Diary, Reminders, Wallet, Study, Tools, Music/Radio/Podcast/News/Online can each be switched on or off (data is not deleted).',
  'Etkinlikler': 'Events',
  'Haber: yeni Etkinlikler başlığı; Hazır kaynaklardan belediye, valilik ve kültür kaynakları eklenir (çalışanlar listelenir).': 'News: new Events heading; municipality, governorate and culture sources can be added from Ready sources (working ones are listed).',
  'Hava durumu barı yalnız simgeyle açılıp kapanır; yenileyince veya gün değişince kapanmaz, uygulama kapanıp açılınca da kalır.': 'The weather bar opens and closes only with the icon; it does not close on refresh or day change, and stays after restarting the app.',
  'Her vakit için uyarıyı aç/kapat; − / + ile kaç dakika önce çalacağını istediğin kadar ayarla. Vakitler Aladhan (Diyanet yöntemi) ile hesaplanır.': 'Switch the alert on/off for each prayer time and set with − / + how many minutes early it rings. Times are calculated with Aladhan (Diyanet method).',
  'Kapattığın bölüm ekrandan kalkar; verilerin silinmez, tekrar açınca geri gelir.': 'A section you switch off disappears from the screen; your data is not deleted and returns when you switch it on again.',
  'Namaz vakitleri': 'Prayer times',
  'Namaz: ana ekrandaki vakit çubuğuna dokununca Namaz sayfası açılır. Araçlar > Dini altında Vakitler ve uyarılar, Zikirmatik ve Kaza namazı. Her vakit için uyarı aç/kapa ve kaç dakika önce (− / + ile istediğin kadar).': 'Prayer: tapping the prayer-time bar on the home screen opens the Prayer page. Under Tools > Religious: Times and alerts, Dhikr counter and Qada prayers. Switch an alert on/off for each time and choose how many minutes early (any number with − / +).',
  'Saatlik hava gece yarısından sonra da yarının saatleriyle devam eder; bugün şimdiki saatin 3 saat gerisinden başlar.': 'Hourly weather now continues past midnight into tomorrow; today it starts 3 hours before the current time.',
  'Tüm sekmeler Ayarlar > Uygulamalar bölümünden kapatılmış.': 'All tabs are switched off in Settings > Apps.',
  'Uygulamalar': 'Apps',
  'Vakitler ve uyarılar': 'Times and alerts',
  'Vaktinde': 'On time',
  '{0} dk önce': '{0} min early',
  '{0} vakti girdi': '{0} time has started',
  '{0} vaktine {1} dk kaldı': '{1} min until {0}',
  'Ana ekranda hava ve namaz tek satır yazı: "Şu an hava açık, 12°. Bugün yağmurlu." ve "Öğleye 20 dk kaldı." Dokununca saatlik hava / tüm vakitler açılır; ekranı yenileyince yalnız yazı kalır. Sol sütun seçeneği kalktı.': 'Weather and prayer on the home screen are now one line of text: "Right now clear, 12°. Today rainy." and "20 min until Dhuhr." Tap to open hourly weather / all times; refreshing leaves only the text. The left column option is gone.',
  'Ana ekranda tek satır hava yazısı; dokununca saatlik hava açılır.': 'One line of weather text on the home screen; tap to open the hourly forecast.',
  'Ayarlar > Uygulamalar: Ders çalışma içinde LGS ve Yabancı dil ile Kısayollar da açılıp kapanır.': 'Settings > Apps: LGS and Foreign language inside Study, and Shortcuts, can also be switched on or off.',
  'Bu gün için madde yok. Başlıktaki + ile ekleyebilirsin.': 'No items for this day. You can add one with the + in the heading.',
  'Bugün {0}.': 'Today {0}.',
  'Hatırlatıcı: aralık süresi ve kaç kez elle yazılır, Sınırsız seçeneği var. Yeni Tarihli tekrar: araç muayenesi (2 yılda bir), sigorta (her yıl) gibi; kaç gün önce de haber verir.': 'Reminders: the interval and the number of times are typed in, with an Unlimited option. New Dated repeat: car inspection (every 2 years), insurance (every year) and so on; it can also warn some days before.',
  'Hava durumu alınıyor…': 'Loading weather…',
  'Henüz hatırlatıcı yok. Başlıktaki + ile ekleyebilirsin.': 'No reminders yet. You can add one with the + in the heading.',
  'Henüz kısayol yok.': 'No shortcuts yet.',
  'Her kaç sürede bir?': 'How often?',
  'Kaç birimde bir olacağını yaz (en az 1).': 'Enter how many units apart (at least 1).',
  'Kaç gün önce de haber verilsin? (0 = yalnız o gün)': 'How many days before should it also warn? (0 = only on the day)',
  'Kaç kez olacağını yaz (en az 1) ya da Sınırsız seç.': 'Enter how many times (at least 1) or choose Unlimited.',
  'Kısayollar sayfası yenilendi: yalnız uygulama simgeleri (kendi amblemleriyle) ızgarada durur. Dokununca açılır, uzun basıp sürükleyince yeri değişir. Alarm kur, Alarmlarım ve Kısayol sil sağ üstteki üç noktadadır; alarmı olan simgenin köşesinde saat rozeti görünür.':
      'Shortcuts page redesigned: only app icons (their own emblems) in a grid. Tap to open, long-press and drag to reorder. Set alarm, My alarms and Delete shortcut are in the three-dot menu at the top right; an icon with an alarm shows a small clock badge.',
  'Simgeye dokun: uygulama açılır. Uzun basıp sürükle: yeri değişir. Alarm ve silme sağ üstteki üç noktada.':
      'Tap an icon to open the app. Long-press and drag to move it. Alarm and delete are in the three-dot menu at the top right.',
  'Alarm kur':
      'Set alarm',
  'Alarmlarım':
      'My alarms',
  'Kısayol sil':
      'Delete shortcut',
  'Henüz alarm yok. Üç noktadan Alarm kur.':
      'No alarms yet. Use Set alarm in the three-dot menu.',
  'Araçlar\'a Kıble pusulası eklendi: konumundan Kabe\'ye yönü bulur, kadran telefonu çevirdikçe döner ve Kabe simgesi kıble yönünü gösterir; tam karşıya gelince yeşile döner ve titrer. Hava durumu ile Kıble yeni Konum başlığı altında toplandı.':
      'A Qibla compass was added to Tools: it finds the direction to the Kaaba from your location, the dial turns as you rotate the phone and a Kaaba icon marks the qibla; it turns green and vibrates when you face it. Weather and Qibla are now grouped under the new Location heading.',
  'Kıble':
      'Qibla',
  'Konum alınamadı.':
      'Could not get the location.',
  'Telefonun konumu kapalı. Konumu açıp yeniden dene.':
      'Location is off. Turn it on and try again.',
  'Konum izni verilmedi. İzin verip yeniden dene.':
      'Location permission was not granted. Allow it and try again.',
  'Kabe\'ye {0} km':
      '{0} km to the Kaaba',
  'Bu telefonda pusula sensörü bulunamadı. Yalnız kıble yönü (derece) gösterilir; kuzeye göre kendin çevirebilirsin.':
      'No compass sensor found on this phone. Only the qibla direction (degrees) is shown; you can turn toward it from north yourself.',
  'Pusula sensörü bekleniyor...':
      'Waiting for the compass sensor...',
  'Pusula hassas değil: telefonu havada 8 şeklinde çevir.':
      'The compass is inaccurate: wave the phone in a figure 8.',
  'Telefonu düz tut; metal, mıknatıs ve kılıf kapağından uzak dur. Tam karşıya gelince kadran yeşile döner ve titrer.':
      'Hold the phone flat and keep away from metal, magnets and magnetic cases. The dial turns green and vibrates when you face the qibla.',
  'K':
      'N',
  'KD':
      'NE',
  'D':
      'E',
  'GD':
      'SE',
  'G':
      'S',
  'GB':
      'SW',
  'B':
      'W',
  'KB':
      'NW',
  'Kısayollar: Uygulama ekle penceresinde birden fazla uygulama işaretleyip Ekle ile hepsini tek seferde ekleyebilirsin.':
      'Shortcuts: in the Add app window you can tick several apps and add them all at once with Add.',
  'Hava durumu widget\'ı uygulama kapalıyken de yenilenir: telefon yarım saatte bir kısa süre uyanıp güncel havayı alır (sıcaklık, açıklama, saatlik şerit, arka plan sahnesi). Xiaomi gibi telefonlarda uygulamaya Pil tasarrufu > Kısıtlama yok izni vermek gerekebilir.':
      'The weather widget now refreshes while the app is closed: the phone wakes briefly every half hour and fetches the current weather (temperature, description, hourly strip, background scene). On Xiaomi and similar phones the app may need Battery saver > No restrictions.',
  'Sayfa arka planları sakinleştirildi: tüm renkler mavi, yeşil ve gri-mavi tonlarında; şekiller ve zemin geçişi eskisinden çok daha saydam ve hafif. Ayarlar\'daki belirginlik seçeneği aynen çalışır.':
      'Page backgrounds were calmed down: all colors are in blue, green and gray-blue tones, and the shapes and the gradient are much more transparent and light. The prominence option in Settings still works.',
  'Ekle penceresi: Kategori ve Alt kategori tek çerçevede, Serbest satır en altta (Kaydet\'in altında). Klavye açılınca pencere uzar ve içerik üstte sıkışmaz.':
      'Add window: Category and Subcategory in one frame, Free row at the very bottom (under Save). When the keyboard opens the window grows and the content is no longer squeezed at the top.',
  'Rutinler ve Yapılacaklar: üst çubukta Araçlar düğmesi geri okun yanında; raptiye ve ev düğmeleri (basınca yeşil), Rutinler\'de en sağda ayarlar (Rutinleri düzenle). Alttaki Ana ekrana ekle anahtarı ve Rutinleri düzenle satırı kalktı. Bildirimler: Ana ekrana satır eklendi, Ana ekrana kısayol eklendi.':
      'Routines and To-dos: the Tools button sits next to the back arrow in the top bar; pin and home buttons (green when on), and on Routines the settings button (Edit routines) at the far right. The Add to home screen switch and the Edit routines row at the bottom are gone. Notices: Row added to the home screen, Shortcut added to the home screen.',
  'Takvim şeridi küçüldü: yazılar daha küçük, aralıklar daha dar.':
      'The calendar strip is smaller: smaller text and tighter spacing.',
  'Ana ekrandan kısayol kaldırıldı':
      'Shortcut removed from the home screen',
  'Ana ekrana kısayol eklendi':
      'Shortcut added to the home screen',
  'Ana ekrandan satır kaldırıldı':
      'Row removed from the home screen',
  'Ana ekrana satır eklendi':
      'Row added to the home screen',
  'Kısayol silinsin mi?': 'Delete this shortcut?',
  'Kısayollar': 'Shortcuts',
  'Kısayollar: Ders ikonunun yanındaki yeni ikonla telefondaki uygulamaları ekle, dokununca aç. İstersen saat ayarla; o saatte bildirime dokununca uygulama açılır.': 'Shortcuts: with the new icon next to the Study icon, add apps from your phone and tap to open them. You can set a time; tapping the notification then opens the app.',
  'Namaz vakitleri alınıyor…': 'Loading prayer times…',
  'Otomatik başlat': 'Auto start',
  'Radyo ve podcast aramasında ✓ işaretine basınca kaldırır. Listeden kaldırdığın favoriler, Favoriler\'de kalır.': 'In radio and podcast search, tapping ✓ removes it. Favorites you remove from the list stay in Favorites.',
  'Seçili yere göre (Diyanet yöntemi). Ana ekranda tek satır yazı; dokununca tüm vakitler açılır.': 'For the selected place (Diyanet method). One line of text on the home screen; tap to open all times.',
  'Sonraki {0} • her {1}': 'Next {0} • every {1}',
  'Süreyi yaz (en az 1).': 'Enter the duration (at least 1).',
  'Sınırsız': 'Unlimited',
  'Sınırsızda önümüzdeki 24 tekrar kurulur; uygulama açıldıkça yenilenir.': 'With Unlimited the next 24 repeats are scheduled; they are renewed whenever the app opens.',
  'Takibi bırak': 'Unfollow',
  'Tarihli tekrar': 'Dated repeat',
  'Tekrar süresi (kendin yaz)': 'Repeat interval (type it yourself)',
  'Telefondaki bir uygulamayı ekle; dokununca açılır. Saat ayarlarsan o saatte bildirim gelir, bildirime dokununca uygulama açılır.': 'Add an app from your phone; tap to open it. If you set a time, a notification comes then, and tapping it opens the app.',
  'Tüm bölümler Ayarlar > Uygulamalar bölümünden kapatılmış.': 'All sections are switched off in Settings > Apps.',
  'Uyarılar ve kaza namazı': 'Alerts and qada prayers',
  'Uygulama': 'App',
  'Uygulama açılamadı. Silinmiş olabilir.': 'The app could not be opened. It may have been uninstalled.',
  'Uygulama bulunamadı.': 'No app found.',
  'Uygulama ekle': 'Add app',
  'Uygulama listesi alınamadı.': 'Could not get the app list.',
  'Uygulama seç': 'Choose app',
  'Yapılacaklar ve Hatırlatıcı başlıklarında + düğmesi; içteki ekleme kutusu kalktı.': 'To-dos and Reminders headings now have a + button; the add box inside is gone.',
  'Yeni madde': 'New item',
  'Yukarıdaki başlangıç, ilk tarihtir (örneğin muayene tarihi). Sonraki tarihler kendiliğinden hesaplanır.': 'The start above is the first date (for example the inspection date). Later dates are calculated automatically.',
  'hava açık': 'clear',
  'bulutlu': 'cloudy',
  'dondurucu yağmurlu': 'freezing rain',
  'gök gürültülü fırtınalı': 'thunderstorms',
  'kar sağanaklı': 'snow showers',
  'karlı': 'snowy',
  'parçalı bulutlu': 'partly cloudy',
  'sağanak yağışlı': 'showers',
  'sisli': 'foggy',
  'yağmurlu': 'rainy',
  'çisenti': 'drizzle',
  'çoğunlukla açık': 'mostly clear',
  '{0} ay': '{0} months',
  '{0} gün': '{0} days',
  '{0} hafta': '{0} weeks',
  '{0} sa': '{0} h',
  '{0} sa {1} dk': '{0} h {1} min',
  '{0} yıl': '{0} years',
  '{0} {1} kaldı.': '{1} until {0}.',
  '{0} {1}, {2} / {3}.': '{0} {1}, {2} / {3}.',
  '{0} • her {1} • sınırsız': '{0} • every {1} • unlimited',
  '{0}: otomatik başlat': '{0}: auto start',
  'Şu an {0}, {1}.': 'Right now {0}, {1}.',
  'gün': 'day',
  'hafta': 'week',
  'ay': 'month',
  'yıl': 'year',
  'İmsaka': 'Fajr',
  'Güneşe': 'Sunrise',
  'Öğleye': 'Dhuhr',
  'İkindiye': 'Asr',
  'Akşama': 'Maghrib',
  'Yatsıya': 'Isha',
  'Ana ekran: başlıktaki hava simgesi hava ve namaz yazılarını getirir/götürür; yazıya dokununca saatlik hava / tüm vakitler açılır. Saatlik bara dokununca hava ekranına gidilir.': 'Home: the weather icon in the header shows/hides the weather and prayer lines; tap a line to open hourly weather / all times. Tapping the hourly bar opens the weather screen.',
  'Ana sayfa teması': 'Home theme',
  'Ayarlar > Ana ekran > Ana sayfa teması: Tema 2 = üst barda yalnız programlar, altında "Bugün 18.11.2026 Perşembe" tarih satırı; iki bar sabit.': 'Settings > Home screen > Home theme: Theme 2 = only apps in the top bar and a "Today 18.11.2026 Thursday" date row below; both bars stay fixed.',
  'Bağla': 'Link',
  'Bağlantıyı kaldır': 'Remove link',
  'Bağlı yer': 'Linked place',
  'Başka güne geçince namaz da o günün vakitlerini gösterir (hava zaten öyleydi).': 'When you move to another day, prayer times also show that day (weather already did).',
  'Bu bölüm bulunamadı.': 'This section was not found.',
  'Bu bölüm kapalı.': 'This section is switched off.',
  'Değiştir': 'Change',
  'Hava yazısı yağış odaklı: "bulutlu, 15\'te yağmur %50", uyarı varsa sonuna eklenir. Hava ve namaz kutuları biraz küçüldü.': 'Weather text focuses on rain: "cloudy, rain 50% at 15:00"; a warning is added at the end if any. The weather and prayer boxes are a bit smaller.',
  'Koyu temada pastel renkler kalktı; gri-gümüş tonlar. Aşağı çekip yenileme yalnız ana ekranda çalışır ve hava/namaz verilerini de yeniler.': 'Pastel colors are gone in the dark theme; grey-silver tones instead. Pull-to-refresh works only on the home screen and also refreshes weather/prayer data.',
  'Rutine uygulama bağla: zile bas > Uygulama / araç bağla. Rutinin adına (veya bildirimine) dokununca Ders çalışma, bir araç, Müzik/Radyo ya da telefondaki bir uygulama açılır.': 'Link an app to a routine: tap the bell > Link app / tool. Tapping the routine name (or its notification) opens Study, a tool, Music/Radio or an app on your phone.',
  'Rutinin adına dokununca bağlı yer açılır.': 'Tapping the routine name opens the linked place.',
  'Telefondaki uygulama seç…': 'Choose an app on your phone…',
  'Tema 1': 'Theme 1',
  'Tema 2': 'Theme 2',
  'Tema 2: üst barda yalnız programlar, altında "Bugün 18.11.2026 Perşembe" tarih satırı; iki bar sabit durur.': 'Theme 2: only apps in the top bar and a "Today 18.11.2026 Thursday" date row below; both bars stay fixed.',
  'Uyarı: {0}.': 'Warning: {0}.',
  'Uygulama / araç bağla': 'Link app / tool',
  'Uygulama içi': 'In the app',
  'fırtına': 'storm',
  'kar': 'snow',
  'yağmur': 'rain',
  '{0}, yağış yok': '{0}, no precipitation',
  '{0}, {1} {2} %{3}': '{0}, {2} {3}% at {1}',
  '{0}, {1} {2} ({3} mm)': '{0}, {2} ({3} mm) at {1}',
  '{0}: {1} {2} • {3} {4} • {5} {6}': '{0}: {1} {2} • {3} {4} • {5} {6}',
  '{0}: {1}, {2} / {3}': '{0}: {1}, {2} / {3}',
  '{0}: {1}, {2} / {3}, yağış %{4}': '{0}: {1}, {2} / {3}, precipitation {4}%',
  'Sağ alttaki DR düğmesi kalktı. Rutin eklemek için Rutinler satırındaki + düğmesine bas (diğer başlıklardaki gibi).': 'The DR button at the bottom right is gone. To add a routine, tap the + on the Routines row (like the other headers).',
  'Rutinler satırı rutin yokken de görünür; böylece ilk rutini + ile ekleyebilirsin.': 'The Routines row is shown even when there are no routines, so you can add the first one with +.',
  'Ayarlar > Ana ekran > Tema 3: tarih, hava ve namaz satırları en altta sabit; paneller yukarı açılır. Tema 2 ve 3\'te üst bar simgeleri eşit aralıklı.': 'Settings > Home screen > Theme 3: the date, weather and prayer rows are fixed at the bottom; panels open upward. In Themes 2 and 3 the top bar icons are evenly spaced.',
  'Aşağı çekip yenileme için çekme mesafesi artırıldı (kazara tetiklenmesin).': 'The pull distance for pull-to-refresh was increased (so it is not triggered by accident).',
  'Bölümleri (hava, namaz, Rutinler, Yapılacaklar, Günlük, Hatırlatıcı, Diğer) sola itince geçici gizlenir; aşağı çekip yenileyince geri gelir. Boş ekranda kaydırma günü değiştirmeye devam eder.': 'Pushing a section (weather, prayer, Routines, To-dos, Diary, Reminders, Other) to the left hides it temporarily; pull down to refresh brings it back. Swiping on an empty area still changes the day.',
  'Ekle (+) panelleri ortada açılır: Rutinler, Yapılacaklar ve Hatırlatıcı + düğmesinden büyüyerek çıkar.': 'The add (+) panels open in the center: Routines, To-dos and Reminders grow out of their + button.',
  'Kısayollarım': 'My shortcuts',
  'Rutine uygulama bağlarken Kısayollar\'a eklediğin uygulamalar da görünür (en üstte).': 'When linking an app to a routine, the apps you added to Shortcuts are also shown (at the top).',
  'Tema 2: üst barda yalnız programlar, altında "Bugün 18.11.2026 Perşembe" tarih satırı; iki bar sabit durur. Tema 3: üstte programlar, en altta sabit namaz, hava ve tarih satırı; paneller yukarı açılır.': 'Theme 2: only the apps in the top bar, with a "Today 18.11.2026 Thursday" date row below it; both bars stay fixed. Theme 3: apps on top, with the prayer, weather and date rows fixed at the very bottom; panels open upward.',
  'Tema 3': 'Theme 3',
  'Anlayamadım': 'I didn\'t understand',
  'Ayarlar > Uygulamalar > Sesli komut ile mikrofon düğmesi kapatılabilir. Ses tanıma için telefonda Google ses tanıma gerekir.': 'The microphone button can be turned off in Settings > Apps > Voice command. Speech recognition needs Google speech recognition on the phone.',
  'Bugün için mevcut değer {0}; yenisi bunun yerine yazılır.': 'The current value for today is {0}; the new one replaces it.',
  'Cüzdana eklendi.': 'Added to the wallet.',
  'Cüzdana eklensin mi?': 'Add to the wallet?',
  'Değer girildi.': 'Value entered.',
  'Dinliyorum…': 'Listening…',
  'Durduruldu.': 'Stopped.',
  'Duyduğum': 'I heard',
  'Gir': 'Enter',
  'Haberler okunuyor…': 'Reading the news…',
  'Hatırlatıcı eklendi.': 'Reminder added.',
  'Hatırlatıcı eklensin mi?': 'Add a reminder?',
  'Hazırlanıyor…': 'Getting ready…',
  'Madde': 'Item',
  'Ne yapılsın?': 'What should be done?',
  'Radyo listesi boş. Radyo sayfasından istasyon ekle.': 'The radio list is empty. Add a station from the Radio page.',
  'Rutin değeri girilsin mi?': 'Enter the routine value?',
  'Ses anlaşılamadı. Tekrar dene.': 'Could not understand. Try again.',
  'Ses tanıma kullanılamıyor. Mikrofon iznini ve telefondaki Google ses tanımayı kontrol et.': 'Speech recognition is unavailable. Check the microphone permission and Google speech recognition on the phone.',
  'Sesle aç/çal: "radyo aç", "müzik aç", "WhatsApp\'ı aç", "haber oku", "radyo çal", "durdur". Kayıt ekleyen komutlar önce onay sorar.': 'Open/play by voice: "open radio", "open music", "open WhatsApp", "read the news", "play radio", "stop". Commands that add records ask for confirmation first.',
  'Sesli komut': 'Voice command',
  'Seç': 'Choose',
  'Tekrar dene': 'Try again',
  'Tekrar söyle': 'Say again',
  'Yapılacaklara ekle': 'Add to to-dos',
  'Yapılacaklara eklendi.': 'Added to to-dos.',
  'Yapılacaklara eklensin mi?': 'Add to to-dos?',
  'Zaman seçilmedi': 'No time chosen',
  'Çalıyor: {0}': 'Playing: {0}',
  'Önce Cüzdan\'da bir cüzdan oluştur.': 'First create a wallet in Wallet.',
  'Örnek: “Yarın saat 3\'te muayene hatırlat”': 'Example: “Remind me tomorrow at 3 about the check-up”',
  'Üst barda mikrofon: sesli komut. Örnekler: "Yarın saat 3\'te muayene hatırlat", "yapılacak süt al", "cüzdana bin iki yüz lira peşin market harcaması ekle", "rutin kitap 5 sayfa".': 'Microphone in the top bar: voice command. Examples: "Remind me tomorrow at 3 about the check-up", "to-do buy milk", "add a cash grocery expense of one thousand two hundred liras to the wallet", "routine book 5 pages".',
  '+{0} uyarı daha': '+{0} more alert(s)',
  'Ayarlar > Sesli komut: mikrofon düğmesi, Sürekli dinle (uygulama açıkken "Günlük, radyo aç" gibi), uyandırma kelimesi, sesli yanıt ve onay isteme seçenekleri.': 'Settings > Voice command: microphone button, Always listen (while the app is open, e.g. "Daily, open radio"), wake word, spoken reply and confirmation options.',
  'Bölüm başlığını sola itince bölüm gizlenir; satırların sil/düzenle kaydırması düzeltildi.': 'Pushing a section header to the left hides the section; the delete/edit swipe on rows was fixed.',
  'Dinliyor: "{0}" de': 'Listening: say "{0}"',
  'Günlük açıkken de aşağı çekip yenileme çalışır. Radyo çubuğundaki ✕ telefondaki medya bildirimini de kapatır.': 'Pull-to-refresh also works while the Diary is open. The ✕ on the radio bar also closes the media notification on the phone.',
  'Hava satırındaki uyarı artık gün ve saatiyle yazılır (örn. "Uyarı: yarın 14:00-16:00 gök gürültülü fırtına bekleniyor.").': 'The alert in the weather line now includes the day and time (e.g. "Alert: tomorrow 14:00-16:00 thunderstorm expected.").',
  'Kapalıysa komut eksiksiz anlaşılınca onay sormadan kaydeder.': 'When off, a fully understood command is saved without asking.',
  'Kayıttan önce onay iste': 'Ask for confirmation before saving',
  'Kelime': 'Word',
  'Komut anlaşılınca kısa sesli onay verir.': 'Gives a short spoken confirmation when a command is understood.',
  'Mikrofon düğmesi': 'Microphone button',
  'Rutin satırındaki zil kalktı. Satırı sağa çekince hatırlatma saati ve bağlı yer (uygulama/araç) menüsü açılır; veri girişi satırdan yapılır.': 'The bell on routine rows is gone. Swiping a row to the right opens the reminder time and linked place (app/tool) menu; data entry is done on the row.',
  'Rutinler, Yapılacaklar, Günlük veya Hatırlatıcı açıkken hava ve namaz satırları gizlenir (klavye sıkışmasın).': 'While Routines, To-dos, Diary or Reminders is open, the weather and prayer lines are hidden (so the keyboard is not cramped).',
  'Sesli yanıt': 'Spoken reply',
  'Sürekli dinle': 'Always listen',
  'Uyandırma kelimesi': 'Wake word',
  'Uygulama açıkken uyandırma kelimesini bekler (örn. "Günlük, radyo aç"). Pil harcar; uygulama arka plana geçince durur.': 'Waits for the wake word while the app is open (e.g. "Daily, open radio"). Uses battery; stops when the app goes to the background.',
  'yarın': 'tomorrow',
  'Üst barda mikrofon görünsün; basınca komutu söylersin.': 'Show the microphone in the top bar; tap it and say the command.',
  'Adres http veya https ile başlamalı.': 'The address must start with http or https.',
  'Ana ekran bölümleri': 'Home screen sections',
  'Ana ekran düzeni': 'Home screen layout',
  'Bölümlerin ve üst bar simgelerinin sırasını değiştir.': 'Change the order of the sections and top bar icons.',
  'Gizle': 'Hide',
  'Hazır kanalları ekle': 'Add preset channels',
  'Hazır kanalları ekleyebilir ya da kendi yayın adresini girebilirsin.': 'You can add preset channels or enter your own stream address.',
  'Hazır kanalların hepsi zaten listede.': 'All preset channels are already in the list.',
  'Henüz kanal yok.': 'No channels yet.',
  'Kanal adı': 'Channel name',
  'Kanal adını yaz.': 'Enter the channel name.',
  'Kanal ekle': 'Add channel',
  'Kanalı düzenle': 'Edit channel',
  'TV': 'TV',
  'Tutup sürükleyerek sırala. Hava ve namaz satırları sabit çubuktur: yalnız kendi aralarındaki sırası değişir (Tema 3\'te altta).': 'Hold and drag to reorder. Weather and prayer lines are fixed bars: only their order relative to each other changes (at the bottom in Theme 3).',
  'Yatay / dikey': 'Landscape / portrait',
  'Yayın adresi (.m3u8)': 'Stream address (.m3u8)',
  'Yayın açılamadı. İnterneti ya da adresi kontrol et.': 'Could not open the stream. Check your internet or the address.',
  '{0} kanal eklendi. Çalışmayan olursa adresini düzenle.': '{0} channels added. If one doesn\'t work, edit its address.',
  'Üst bar simgeleri': 'Top bar icons',
  'Müzik ve Radyo içinde yeni TV sekmesi: canlı kanal listesi, favori, kendi yayın adresini ekleme, hazır kanallar, yatay izleme. "TV aç" ya da kanal adıyla sesli de açılır.': 'Live TV tab in Music & Radio: channel list, favorites, add your own stream address, preset channels, landscape viewing. Also opens by voice ("open TV" or a channel name).',
  'Ayarlar > Ana ekran > Ana ekran düzeni: bölümleri ve üst bar simgelerini sürükleyip sırala, simgeleri aç/kapat.': 'Settings > Home screen > Home screen layout: drag to reorder sections and top bar icons, show or hide icons.',
  'Bölümleri, hava ve namaz çubuğunu sola çekince "Gizle" zemini görünür; ekranı yenileyince geri gelir.': 'Pulling sections and the weather/prayer bars to the left shows a "Hide" backdrop; refreshing the screen brings them back.',
  'Tüm bölüm başlıkları aynı yükseklikte. Tema 3\'te üst bardaki Araçlar simgesi kalktı (sağdaki ≡ ile açılır).': 'All section headers have the same height. In Theme 3 the Tools icon is gone from the top bar (use the ≡ on the right).',
  '"Spor" adlı rutine girdiğin günler sayılır.': 'Days you enter in a routine named "Spor" (sport) are counted.',
  '"{0}" rutini eklendi.': 'Routine "{0}" added.',
  'Ambiyans arka plan': 'Ambient background',
  'Ana ekranın arkasında tema renginin tonlarından yumuşak geçiş.': 'A soft blend of your theme color\'s shades behind the home screen.',
  'Beden kitle indeksi: {0}. Genel bir göstergedir, tıbbi tavsiye değildir.': 'Body mass index: {0}. A general indicator, not medical advice.',
  'Belirtmek istemiyorum': 'Prefer not to say',
  'Beni tanı': 'About me',
  'Bir süredir rutin girişi yapmadın. Birkaç dakikanı ayırır mısın?': 'You haven\'t logged a routine for a while. Got a minute?',
  'Bir süredir rutin girişi yok. Dokun, gir.': 'No routine entry for a while. Tap to enter.',
  'Boy': 'Height',
  'Bu bilgiler yalnız telefonunda durur, hiçbir yere gönderilmez. Hepsi isteğe bağlıdır; hatırlatmalar ve öneriler buna göre şekillenir.': 'This information stays only on your phone and is never sent anywhere. All of it is optional; reminders and suggestions are shaped by it.',
  'Bu hafta spor hedefine {0} gün kaldı.': '{0} days left to reach your sport goal this week.',
  'Cmt': 'Sat',
  'Cum': 'Fri',
  'Per': 'Thu',
  'Çar': 'Wed',
  'Sal': 'Tue',
  'Pzt': 'Mon',
  'Paz': 'Sun',
  'Doğum yılı': 'Birth year',
  'Ekli': 'Added',
  'Erkek': 'Male',
  'Kadın': 'Female',
  'Giriş yapılmazsa hatırlat': 'Remind if nothing is entered',
  'Günlük düzen': 'Daily schedule',
  'Haftada bir tartıl. Hedef kilon varsa hedef olarak girilir.': 'Weigh in once a week. Your target weight, if set, becomes the goal.',
  'Haftada kaç gün spor yapmak istiyorsun?': 'How many days a week do you want to do sport?',
  'Haftada {0} gün: seçilen günlere yayıldı.': '{0} days a week: spread over the chosen days.',
  'Hedef kilo': 'Target weight',
  'Hedef tutmayacaksa akşam hatırlat': 'Remind in the evening if the goal is at risk',
  'Kilo': 'Weight',
  'Kilona göre günlük su hedefi.': 'Daily water goal based on your weight.',
  'Kişisel bilgiler': 'Personal information',
  'Mesai başlangıcı': 'Work start',
  'Mesai bitişi': 'Work end',
  'Mesaim var': 'I have working hours',
  'Profil ve hatırlatma': 'Profile and reminders',
  'Rutin giriş hatırlatması': 'Routine entry reminder',
  'Rutin girişi yok': 'No routine entry',
  'Son {0} saattir rutin girişi yok. Dokun, gir.': 'No routine entry for {0} hours. Tap to enter.',
  'Spor günü': 'Sport day',
  'Süre:': 'Interval:',
  'Uyanma saati': 'Wake-up time',
  'Uyku saati': 'Bedtime',
  'Uyanık olduğun saatlerde, belirlenen süre veri girilmezse ana ekranda uyarı ve telefon bildirimi çıkar. Mesai saatinde süre 2 katı olur.': 'While you are awake, if nothing is entered within the set interval, a notice appears on the home screen and as a phone notification. During working hours the interval is doubled.',
  'Uyku ve uyanma saatine göre hedef.': 'Goal based on your bedtime and wake-up time.',
  'Uyku, mesai, boy, kilo, spor: hatırlatmalar ve öneriler buna göre şekillenir.': 'Sleep, work, height, weight, sport: reminders and suggestions are shaped by these.',
  'Yapmıyorum': 'I don\'t',
  'düşük': 'low',
  'fazla': 'high',
  'normal': 'normal',
  'yüksek': 'very high',
  'Önerilen rutinler': 'Suggested routines',
  'Ayarlar > Profil ve hatırlatma > Beni tanı: uyku, mesai, boy, kilo ve spor bilgilerini gir; hatırlatmalar ve rutin önerileri buna göre şekillenir.': 'Settings > Profile and reminders > About me: enter your sleep, work, height, weight and sport details; reminders and routine suggestions are shaped by them.',
  'Belirlenen süre rutin girişi yapılmazsa ana ekranda uyarı satırı ve telefon bildirimi çıkar (uyanık saatlerde).': 'If no routine is entered within the set time, a notice line appears on the home screen and as a phone notification (while you are awake).',
  'Haftalık spor hedefi tutmayacak gibiyse akşam hatırlatması.': 'An evening reminder when your weekly sport goal is at risk.',
  'Ana ekranın arkasında ambiyans arka plan (Ayarlar > Ana ekran\'dan kapatılır).': 'Ambient background behind the home screen (turn off in Settings > Home screen).',
  'Açma': 'Open',
  'Bu adımı atla': 'Skip this step',
  'Bu bilgiler yalnız telefonunda durur, hiçbir yere gönderilmez. Hepsi isteğe bağlı.': 'This information stays only on your phone and is never sent anywhere. All of it is optional.',
  'Cuma günü 14:30\'da doktor hatırlat': 'Remind me about the doctor on Friday at 14:30',
  'Cüzdana binikiyüz lira market harcaması ekle': 'Add 1,200 lira grocery spending to the wallet',
  'Cüzdanı aç': 'Open the wallet',
  'Dene': 'Try',
  'Dizinde ara': 'Search the directory',
  'Geri': 'Back',
  'Göz alıcı': 'Eye-catching',
  'Günlük düzen ve spor': 'Daily schedule and sport',
  'Haber oku': 'Read the news',
  'Haber ve durdurma': 'News and stop',
  'Hafif': 'Light',
  'Hangi programları kullanmak istiyorsun?': 'Which apps do you want to use?',
  'Hangi rutinler olsun?': 'Which routines do you want?',
  'Hatırlatmalar uyanık olduğun saatlere ve mesaine göre ayarlanır.': 'Reminders are adjusted to your waking hours and working hours.',
  'Hazır rutinlerden istediklerini işaretle. Hedefler profiline göre doldurulur; sonradan hepsi değiştirilebilir.': 'Tick the ready-made routines you want. Goals are filled in from your profile; everything can be changed later.',
  'Herkese açık topluluk listesi (iptv-org). Bazı yayınlar çalışmayabilir; eklemeden önce oynatıp deneyebilirsin.': 'A public community list (iptv-org). Some streams may not work; you can play one before adding it.',
  'Kanal adı ve yayın adresini kendin yaz.': 'Type the channel name and stream address yourself.',
  'Kanal adıyla: TRT Haber aç': 'By channel name: open TRT Haber',
  'Kanal ya da tür ara': 'Search channel or genre',
  'Kapalı': 'Off',
  'Kilo 82': 'Weight 82',
  'Komut listesi': 'Command list',
  'Komut listesini aç': 'Open the command list',
  'Kurulum sorularını baştan sor': 'Ask the setup questions again',
  'Kısayol uygulaması adıyla aç': 'Open a shortcut app by name',
  'Neler söyleyebileceğini örneklerle gör.': 'See what you can say, with examples.',
  'Radyo aç (son çalan istasyon)': 'Open radio (last played station)',
  'Radyo sayfasını aç': 'Open the radio page',
  'Rutin değeri': 'Routine value',
  'Rutin girişi yapmayı unutursan seni uyarsın mı?': 'Should it warn you if you forget to log a routine?',
  'Satır efektleri': 'Row effects',
  'Satırlarda ışık süzülmesi, hedef parlaması, dokunma dalgası ve kaydırırken dolan renk. Göz alıcı daha çok pil harcar.': 'Light sweep, goal glow, tap ripple and fill color while swiping. Eye-catching uses more battery.',
  'Seni tanıyalım': 'Let\'s get to know you',
  'Spor rutinlerine (koşu, bisiklet, yüzme, ağırlık...) girdiğin günler sayılır.': 'Days you enter in sport routines (running, cycling, swimming, weights...) are counted.',
  'Su 2 litre': 'Water 2 liters',
  'TV aç': 'Open TV',
  'TV rehberi': 'TV guide',
  'TV rehberine bağlanılamadı ya da bu ülke için liste yok. İnternetini kontrol et.': 'Could not reach the TV guide, or there is no list for this country. Check your internet.',
  'Tek heceli ya da çok yaygın kelimeler yanlışlıkla tetiklenebilir.': 'One-syllable or very common words may trigger by mistake.',
  'Uyandırma kelimesini ("{0}") söyleyip komutu ekle: "{0}, radyo aç". Yalnız kelimeyi söylersen komut ekranı açılır. Yanında ▶ olan örneklere dokununca denenir.': 'Say the wake word ("{0}") and add the command: "{0}, open radio". If you say only the word, the command screen opens. Examples marked ▶ can be tried by tapping.',
  'Yapılacak': 'To-do',
  'Yapılacaklara market alışverişi ekle': 'Add grocery shopping to the to-do list',
  'Yardım': 'Help',
  'Yarın saat 9\'a toplantı hatırlat': 'Remind me about the meeting tomorrow at 9',
  'Yeniden dene': 'Try again',
  'Ülkeye ve ada göre herkese açık kanalları bul.': 'Find publicly available channels by country and name.',
  'İstasyon adıyla: TRT FM çal': 'By station name: play TRT FM',
  'İşaretlemediklerin ekrandan kalkar. Verilerin silinmez, Ayarlar > Uygulamalar\'dan tekrar açabilirsin.': 'Unticked apps disappear from the screen. Your data is not deleted; turn them back on in Settings > Apps.',
  'Satır efektleri: ': 'Row effects: ',
  'Satırlara ışık süzülmesi, hedef parlaması, dokunma dalgası ve kaydırırken dolan renk efektleri (Ayarlar > Ana ekran > Satır efektleri).': 'Row effects: light sweep, goal glow, tap ripple and fill color while swiping (Settings > Home screen > Row effects).',
  'Ambiyans arka plan tüm sayfalarda; ana ekranda "D" ve "R" biçimli dalgalar, renkler belirginleşti.': 'Ambient background on every page; "D" and "R" shaped waves on the home screen, with stronger colors.',
  'TV rehberi: TV sekmesindeki + ile ülkeye ve ada göre kanal bul, dene, ekle.': 'TV guide: use + in the TV tab to find, try and add channels by country and name.',
  'İlk kurulumda "Seni tanıyalım" adımları: profil, program seçimi ve hazır rutinleri tikleme (Ayarlar > Beni tanı\'dan tekrar açılır).': '"Let\'s get to know you" steps on first setup: profile, app selection and ticking ready-made routines (reopen from Settings > About me).',
  'Sesli komut: uyandırma kelimesi duyulur duyulmaz komut ekranı açılır, konuşma durunca komut kendiliğinden çalışır, "radyo aç" son istasyonu çalar. "Komut listesini aç" diyerek tüm komutları görebilirsin.': 'Voice: the command screen opens as soon as the wake word is heard, the command runs by itself after you stop talking, and "open radio" plays the last station. Say "open the command list" to see all commands.',
  'Veri girilmiş satırda değere dokununca yeniden giriş yapabilirsin: mevcut değer seçili gelir, yazınca üzerine geçer.': 'In a row that already has a value, tap the value to enter it again: the current value comes selected and typing replaces it.',
  'Radyo, müzik ve diğer çalarlarda ✕ ile kapatınca telefondaki medya bildirimi de kalkar; duraklatılmış bildirim kaydırılıp kapatılabilir.': 'Closing radio, music and other players with ✕ now also removes the phone\'s media notification; a paused notification can be swiped away.',
  '"{0}" silinir; içindeki kanallar ilk kategoriye geçer.': '"{0}" will be deleted; its channels move to the first category.',
  'Ana ekran arka planı her açılışta değişir: R, D ya da çapraz kalp biçimli dalgalar. D\'nin içinde köşelerden farklı tonlar var.': 'The home background changes on every launch: waves shaped like an R, a D or a diagonal heart. The D has different tones coming from its corners.',
  'Belgesel': 'Documentary',
  'Bu kategoride kanal yok.': 'No channels in this category.',
  'Hangi kategoriye eklensin?': 'Which category should it go in?',
  'Hava durumu sayfasının arka planı güncel havaya göre değişir: güneş, bulut, yağmur, kar, sis, fırtına ve gece.': 'The weather page background follows the current weather: sun, clouds, rain, snow, fog, storm and night.',
  'Henüz favori kanal yok. Kanalın yanındaki yıldıza dokun.': 'No favorite channels yet. Tap the star next to a channel.',
  'Radyo ve TV dizinlerinde yazılı "Ekle" ve "Kaldır" düğmeleri; TV\'de eklerken kategori seçilir.': 'Radio and TV directories now have written "Add" and "Remove" buttons; when adding a TV channel you pick its category.',
  'Satır efektleri daha seyrek, dokunma halkası daha küçük.': 'Row effects are less frequent and the tap ripple is smaller.',
  'Soldaki menüden ve kilit ekranından "Your Book" yazısı kalktı. Ekle penceresinde Serbest satır, Kategori ile aynı çerçevede.': 'The "Your Book" label is gone from the side menu and the lock screen. In the Add window, Free row now sits in the same frame as Category.',
  'TV sekmesi radyo gibi oldu: kategoriler, favoriler, sürükleyerek sıralama ve kaydırarak düzenle/kaldır.': 'The TV tab now works like radio: categories, favorites, drag to reorder and swipe to edit/remove.',
  'Yayın adresleri zamanla değişebilir; çalışmayan kanalın adresini kaydırarak düzenle.': 'Stream addresses can change over time; swipe a channel that does not play to edit its address.',
  'Yeni kategori: {0}': 'New category: {0}',
  'Çocuk': 'Kids',
  'Önerilen': 'Suggested',
  'Dinleme durumu': 'Listening status',
  'Dinliyor. Uyandırma kelimesi: "{0}"': 'Listening. Wake word: "{0}"',
  'Dosya okunamadı.': 'Could not read the file.',
  'Dosyadan geri yükle': 'Restore from file',
  'Duraklatıldı': 'Paused',
  'Hata: {0}': 'Error: {0}',
  'Henüz yedek alınmadı.': 'No backup yet.',
  'Komut listesinde dinleme durumu paneli.': 'A listening status panel in the command list.',
  'Metin olarak (eski yöntem)': 'As text (old method)',
  'Model indiriliyor (~40 MB)...': 'Downloading model (~40 MB)...',
  'Motor: {0}': 'Engine: {0}',
  'Otomatik yedek': 'Automatic backup',
  'Otomatik yedek, verilerini telefonun İndirilenler/GunlukYedek klasörüne yazar (Android 10 ve üstü). Uygulamayı kaldırsan da dosya silinmez. Yeniden kurunca "Dosyadan geri yükle"yi seçip bu klasördeki en yeni dosyayı göster. Otomatik yedekte ses kayıtları yoktur; onlar için dosyaya kaydet.': 'Automatic backup writes your data to the Downloads/GunlukYedek folder (Android 10+). The file is kept even if you uninstall the app. After reinstalling, choose "Restore from file" and pick the newest file in that folder. Automatic backups do not include voice recordings; use "Save backup to file" for those.',
  'Radyo ve TV oynatıcıda önceki/sonraki tuşları; yukarı kaydırınca sonraki, aşağı kaydırınca önceki istasyon/kanal.': 'Previous/next buttons in the radio and TV players; swipe up for the next and down for the previous station/channel.',
  'Radyo çalarken ana ekranda çalan radyo satırı çıkar (önceki, durdur/oynat, sonraki).': 'While the radio plays, a now-playing row appears on the home screen (previous, pause/play, next).',
  'Sesli dinleme: isteğe bağlı çevrimdışı Türkçe model (Ayarlar > Sesli komut > Komut listesi). Bip sesi ve kesinti olmadan sürekli dinler. Komut sırasında radyo duraklar, sonra devam eder.': 'Voice listening: optional offline Turkish model (Settings > Voice command > Command list). Listens continuously without beeps or gaps. The radio pauses during a command and resumes afterwards.',
  'Son yedek: {0}': 'Last backup: {0}',
  'Sonraki istasyon': 'Next station',
  'Sonraki kanal': 'Next channel',
  'Sürekli dinleme kapalı (Ayarlar > Sesli komut).': 'Continuous listening is off (Settings > Voice command).',
  'Telefonun konuşma servisi (zaman zaman bip verir)': 'Phone speech service (may beep now and then)',
  'Uygulamayı kaldırırsan tüm verilerin silinir. Yedek dosyası günlük notların, yapılacakların ve ses kayıtların dahil tüm verini tek bir .zip dosyasında toplar. Sakladığın yeri başkalarıyla paylaşma.': 'If you uninstall the app, all your data is deleted. The backup file gathers all your data, including notes, to-dos and voice recordings, in a single .zip file. Do not share the place where you keep it.',
  'Yedek dosyası kaydedildi.': 'Backup file saved.',
  'Yedek kaydedilemedi: {0}': 'Could not save backup: {0}',
  'Yedek: ses kayıtlarıyla birlikte tek .zip dosyası olarak kaydet, dosyadan geri yükle. Otomatik yedek (haftalık/günlük) İndirilenler/GunlukYedek klasörüne yazar; 7 gün yedek almazsan ana ekranda ve bildirimde hatırlatır.': 'Backup: save as a single .zip file with voice recordings, restore from file. Automatic backup (weekly/daily) writes to Downloads/GunlukYedek; if you skip backups for 7 days you get a reminder on the home screen and as a notification.',
  'Yedeği dosyaya kaydet': 'Save backup to file',
  'Yedeği nereye kaydedeyim?': 'Where should I save the backup?',
  '{0} gündür yedek almadın. Dokun, yedekle.': 'No backup for {0} days. Tap to back up.',
  'Çevrimdışı modeli indir (~40 MB)': 'Download offline model (~40 MB)',
  'Çevrimdışı motor (bipsiz)': 'Offline engine (no beeps)',
  'Çevrimdışı motor başlatılamadı.': 'Offline engine could not start.',
  'Çevrimdışı motor dinlemeye başlayamadı.': 'Offline engine could not start listening.',
  'Çevrimdışı motor hazır.': 'Offline engine ready.',
  'Çevrimdışı motoru kullan': 'Use offline engine',
  'Önceki istasyon': 'Previous station',
  'Önceki kanal': 'Previous channel',
  'İndirme ya da kurulum başarısız.': 'Download or setup failed.',
  'Şu an dinlemiyor (arka planda, komut sırasında ya da yeniden başlıyor).': 'Not listening right now (in background, during a command, or restarting).',
  'Bir haftadır yedek almadın. Ayarlar > Yedek\'ten kaydet.': 'You have not backed up for a week. Save one from Settings > Backup.',
  'Bu şarkı zaten İsteklerimde.': 'This song is already in My Requests.',
  'Henüz şarkı yok. Radyoda ya da çalarda çalan şarkının yanındaki kalbe dokununca buraya eklenir.': 'No songs yet. Tap the heart next to the playing song on the radio or player to add it here.',
  'Kaldırıldı.': 'Removed.',
  'Radyoda çalan şarkı adı (yayın gönderiyorsa) çalma çubuğunda ve ana ekrandaki radyo satırında görünür; istasyon kapağı da gösterilir.': 'The song playing on the radio (if the station sends it) appears in the player bar and the home screen radio row; the station cover is shown too.',
  'Telefonda Shazam kuruluysa radyo ve müzik çalarda Shazam düğmesi çıkar.': 'If Shazam is installed on your phone, a Shazam button appears in the radio and music player.',
  'İsteklerim': 'My Requests',
  'İsteklerimde': 'In My Requests',
  'İsteklerime ekle': 'Add to My Requests',
  'İsteklerime eklendi.': 'Added to My Requests.',
  'Şarkı bilgisi yok': 'No song info',
  'Şarkının yanındaki kalple "İsteklerim" listesine ekle (Müzik ve Radyo sayfasının sağ üstü). Listede Çal, YouTube, Spotify ve Amazon Music düğmeleri var.': 'Add songs to the "My Requests" list with the heart next to them (top right of the Music and Radio page). The list has Play, YouTube, Spotify and Amazon Music buttons.',
  'Sesli komut sırasında çalan radyo duraklar, sonra kendiliğinden devam eder. Komut listesinde dinleme durumu paneli var.': 'The radio pauses during a voice command and resumes by itself afterwards. The command list has a listening status panel.',
  'Bir satırı sağa kaydırınca düzenlenir; sola kaydırınca rutin o gün kalkar. Tüm günlerden kaldırmak için düzenlemede “Rutin olsun” anahtarını kapat.': 'Swipe a row right to edit; swipe left to remove the routine for that day. To remove it from all days, turn off "Make it a routine" in the editor.',
  'Bu istasyon şarkı bilgisi göndermiyor': 'This station does not send song info',
  'Kulaklık simgesine uzun bas: Müzik, Radyo, TV, Podcast, Haber, Online menüsü ve "Kısayol çubuğunu sabitle". Seçtiğin ana ekrana gelir.': 'Long-press the headphones icon: a menu of Music, Radio, TV, Podcast, News, Online and "Pin shortcut bar". Your choice appears on the home screen.',
  'Kısayol çubuğunu kaldır': 'Remove shortcut bar',
  'Kısayol çubuğunu sabitle': 'Pin shortcut bar',
  'Radyo şarkı bilgisi artık yayından doğrudan okunur; Shazam düğmesi telefondaki gerçek Shazam simgesini kullanır.': 'Radio song info is now read directly from the stream; the Shazam button uses the real Shazam icon from your phone.',
  'Rutin satırını sola tam çekmek artık tüm günlerden kaldırmaz.': 'Swiping a routine row fully left no longer removes it from all days.',
  'Sağ alttaki DR düğmesine dokun; kategori ve alt kategori seç, “Rutin olsun” anahtarını aç ve günlük hedefini yaz. Hedefe ulaşınca satır yeşile döner. Satırı sağa kaydırarak düzenle; sola kaydırarak rutini o gün için kaldır (tüm günlerden kaldırmak için düzenlemede “Rutin olsun” anahtarını kapat); ≡ ile sürükleyip sırala. Boş yere sağa veya sola kaydırarak günler arasında geçebilirsin.': 'Tap the DR button at the bottom right; choose a category and subcategory, turn on "Make it a routine" and enter a daily goal. The row turns green when you reach it. Swipe a row right to edit; swipe left to remove the routine for that day (to remove it from all days, turn off "Make it a routine" in the editor); drag with ≡ to reorder. Swipe left or right on empty space to move between days.',
  'TV, ana ekranın üstünde yüzen küçük pencerede açılır; sürükle, tam ekran yap. Telefonu yan çevirince tam ekran olur.': 'TV opens in a small floating window over the home screen; drag it or go fullscreen. Rotating the phone makes it fullscreen.',
  'Tam ekran': 'Fullscreen',
  'Yedek dosyası (.zip) ve otomatik yedek; çalan radyo komut sırasında duraklar.': 'Backup file (.zip) and automatic backup; the playing radio pauses during a voice command.',
  'Çalan bir şey olunca üstteki simgelerin altında tam genişlikte çalma şeridi çıkar: solda ok (kontrolleri açar), sağda ✕. Radyoda yukarı/aşağı kaydırınca sonraki/önceki istasyon; dokununca Favoriler açılır.': 'When something plays, a full-width player strip appears under the top icons: an arrow on the left (opens controls), ✕ on the right. On radio, swipe up/down for next/previous station; tap to open Favorites.',
  'Çevrimdışı sesli dinleme yeniden denendi (Komut listesi sayfasından model indirilir).': 'Offline voice listening was tried again (download the model from the Command list page).',
  'Şarkı bilgisi aranıyor...': 'Looking for song info...',
  'Model hazırlanıyor...': 'Preparing the model...',
  'Çevrimdışı motor bu telefonda uygulamayı kapattı; devre dışı bırakıldı. Eski yöntem kullanılıyor.': 'The offline engine closed the app on this phone; it has been disabled. The old method is in use.',
  '"{0}" de':
      'say "{0}"',
  '(henüz yok)':
      '(nothing yet)',
  'A-Z sırala':
      'Sort A-Z',
  'Ana ekrana arayüz ekle':
      'Add player to home screen',
  'Ana ekranda özlü sözler ve uygulama ipuçları dönüşümlü görünür.':
      'Quotes and app tips appear in turn on the home screen.',
  'Ana sayfaya git':
      'Go to home',
  'Bilgi':
      'Info',
  'Bu hafta henüz veri yok.':
      'No data yet this week.',
  'Bu hafta ne yaptım':
      'What did I do this week',
  'Bu hafta: {0}':
      'This week: {0}',
  'Bu şarkıyı isteklerime ekle':
      'Add this song to my wishes',
  'Bugün günlerden ne':
      'What day is it today',
  'Bugün henüz veri girmedin.':
      'You have not entered any data today.',
  'Bugün ne yaptım':
      'What did I do today',
  'Bugün: {0}':
      'Today: {0}',
  'Devam edecek bir şey yok.':
      'Nothing to resume.',
  'Devam ediyor.':
      'Resuming.',
  'Devam et':
      'Resume',
  'Dinleme':
      'Listening',
  'Duraklatıldı.':
      'Paused.',
  'Evet, bunu yap':
      'Yes, do that',
  'Favori radyo çal':
      'Play favorite radio',
  'Favori yok, {0}':
      'No favorites, {0}',
  'Mikrofon açılıyor…':
      'Starting microphone…',
  'Müzik aç (son şarkı)':
      'Open music (last song)',
  'Müzik kapat':
      'Stop music',
  'Müzik ve podcast':
      'Music and podcast',
  'Podcast sayfasını aç':
      'Open podcast page',
  'Radyo kapat':
      'Stop radio',
  'Saat kaç':
      'What time is it',
  'Saat {0}':
      'The time is {0}',
  'Ses kapatıldı.':
      'Muted.',
  'Ses: %{0}':
      'Volume: {0}%',
  'Sesi aç':
      'Volume up',
  'Sesi kıs':
      'Volume down',
  'Sessize al':
      'Mute',
  'Son duyulan: {0}':
      'Last heard: {0}',
  'Son çalanı aç':
      'Open last played',
  'Söz ve ipucu satırı':
      'Quote and tip line',
  'Sürekli dinleme aktif':
      'Continuous listening is on',
  'Sürekli dinleme kapatıldı.':
      'Continuous listening turned off.',
  'Sürekli dinlemeyi kapat':
      'Turn off continuous listening',
  'TV aç (son izlenen kanal, pop-up)':
      'Open TV (last channel, pop-up)',
  'TV açık değil.':
      'TV is not open.',
  'TV kapat':
      'Stop TV',
  'TV sayfasını aç':
      'Open TV page',
  'Yayında şarkı adı yok':
      'No song title in the broadcast',
  'istasyonun yanındaki yıldıza bas':
      'tap the star next to a station',
  'kanalın yanındaki yıldıza bas':
      'tap the star next to a channel',
  '{0} kanal':
      '{0} channels',
  'Çalma kontrolü':
      'Playback control',
  'Şarkı bilgisi alınamadı, tekrar denenecek':
      'Could not get song info, will retry',
  'Şarkı ne':
      'What song is this',
  'Şu an bir şey çalmıyor.':
      'Nothing is playing right now.',
  'Şu an çalan şarkı bilgisi yok.':
      'No song info for what is playing.',
  'Şu an çalmıyor.':
      'Not playing right now.',
  'Şunu mu demek istedin: “{0}”?':
      'Did you mean: “{0}”?',
  'İpucu: Mikrofona uzun basınca sürekli dinleme açılır.':
      'Tip: Long-press the microphone to turn on continuous listening.',
  'İpucu: "Komut listesi" dersen tüm sesli komutları görürsün.':
      'Tip: Say "command list" to see all voice commands.',
  'İpucu: Radyo, TV ve diğer sayfaların üstündeki anahtarla çalma çubuğunu ana ekrana ekleyebilirsin.':
      'Tip: Use the switch at the top of the Radio, TV and other pages to add their player to the home screen.',
  'İpucu: Ana ekrandaki radyo şeridini yukarı ya da aşağı kaydırınca istasyon değişir.':
      'Tip: Swipe the radio strip on the home screen up or down to change the station.',
  'İpucu: Radyoda istasyonun yanındaki yıldıza basarak favori yap; şeridin ⌄ panelinde görünür.':
      'Tip: Tap the star next to a station to favorite it; it shows in the strip\'s ⌄ panel.',
  'İpucu: "TV aç" dersen son izlediğin kanal pop-up olarak açılır.':
      'Tip: Say "open TV" and your last channel opens as a pop-up.',
  'İpucu: TV pop-up\'ına dokununca büyür; köşedeki düğmeyle tam ekran olur.':
      'Tip: Tap the TV pop-up to enlarge it; the corner button makes it full screen.',
  'İpucu: Radyoda çalan şarkıyı tanımak için Shazam düğmesine bas.':
      'Tip: Tap the Shazam button to identify the song playing on the radio.',
  'İpucu: Beğendiğin şarkıyı kalp simgesiyle İsteklerim listene ekleyebilirsin.':
      'Tip: Add a song you like to your Wishes list with the heart icon.',
  'İpucu: Yedeği Ayarlar > Yedek bölümünden alabilirsin; otomatik yedek de var.':
      'Tip: You can back up in Settings > Backup; there is also automatic backup.',
  'İpucu: "Radyo kapat" ya da "durdur" diyerek çalanı susturabilirsin.':
      'Tip: Say "stop radio" or "stop" to silence what is playing.',
  'İpucu: Uyandırma kelimesini Ayarlar > Sesli komut bölümünden değiştirebilirsin.':
      'Tip: You can change the wake word in Settings > Voice command.',
  'İpucu: "Asistan" gibi uzun ve net bir uyandırma kelimesi daha iyi algılanır.':
      'Tip: A long, clear wake word like "Asistan" is recognized better.',
  'İpucu: Rutini sola tam çekersen yalnız o günden silinir.':
      'Tip: Swipe a routine fully to the left to remove it from that day only.',
  'İpucu: "Haber oku" dersen haberler sesli okunur.':
      'Tip: Say "read the news" and the news is read aloud.',
  'İpucu: "Saat kaç" ya da "bugün ne yaptım" diye sorabilirsin.':
      'Tip: You can ask "what time is it" or "what did I do today".',
  'İpucu: Bu satır dokununca bir sonrakine geçer; Ayarlar > Ana ekran\'dan kapatabilirsin.':
      'Tip: Tap this line for the next one; you can turn it off in Settings > Home screen.',
  'Medya sayfalarının (Radyo, TV, Müzik, Podcast, Haber, Online) üstünde "Ana ekrana arayüz ekle" anahtarı var: açınca o sayfanın çalma şeridi ana ekranda görünür. Kulaklığa uzun basma menüsü kalktı.':
      'Each media page (Radio, TV, Music, Podcast, News, Online) has an "Add player to home screen" switch: turn it on and that page\'s player strip shows on the home screen. The long-press menu on the headphones icon is gone.',
  'Şeridin ⌄ panelinde favori istasyonlar ve favori TV kanalları görünür; çift ✕ düzeltildi.':
      'The strip\'s ⌄ panel shows favorite stations and favorite TV channels; the duplicate ✕ is fixed.',
  'Radyo şarkı bilgisi okuyucusu yenilendi; takılı kalan "aranıyor" yazısı yerine durum yazar.':
      'The radio song info reader was rebuilt; instead of a stuck "searching" text it now shows the status.',
  'TV pop-up\'ına dokununca büyür; TV rehberinde tür seçimi ve ülkelerde Tümü seçeneği var.':
      'Tap the TV pop-up to enlarge it; the TV guide has genre selection and an "All" option for countries.',
  'Mikrofona uzun bas: sürekli dinleme açılır/kapanır. Ana ekranda dinleme şeridi ve özlü söz / ipucu satırı çıkar.':
      'Long-press the microphone to turn continuous listening on/off. The home screen shows a listening strip and a quote / tip line.',
  'Yeni sesli komutlar: radyo/TV/müzik kapat, duraklat, devam et, sonraki, önceki, ses, saat kaç, bugün ne yaptım, şarkı ne. "TV aç" artık TV\'yi doğrudan açar. Uyandırma kelimesi daha toleranslı; komut listesinde "Son duyulan" görünür.':
      'New voice commands: stop radio/TV/music, pause, resume, next, previous, volume, what time is it, what did I do today, what song is this. "Open TV" now opens TV directly. The wake word is more tolerant; the command list shows "Last heard".',
  'Radyo panelinde şarkı ve sanatçı artık şeritle aynı anda güncellenir (eski şarkı kalıyordu).':
      'In the radio panel the song and artist now update together with the strip (an old song used to stay).',
  'Alt bildirim alanında özlü sözler ve uygulama ipuçları kart olarak görünür.': 'Quotes and app tips appear as a card in the bottom notification area.',
  'Ana ekran radyo paneli bütünleşik: tekrar eden ad ve şarkı yazısı yok, tek kontrol satırı var.': 'The home radio panel is integrated: no repeated name or song text, a single controls row.',
  'Ana ekran şeridi yeniden düzenlendi: solda ⌄ ve oynat/duraklat, sağda ✕. ✕ çalanı durdurur, şeridi kaldırır ve "Geri al" sunar.': 'The home strip was rearranged: ⌄ and play/pause on the left, ✕ on the right. ✕ stops playback, removes the strip and offers "Undo".',
  'Ana ekrandan kaldır': 'Remove from home screen',
  'Ana ekrandan kaldırıldı.': 'Removed from the home screen.',
  'Bildirimde şarkı adı (radyo)': 'Song name in notification (radio)',
  'Listelerim': 'My lists',
  'Listeyi aç': 'Open list',
  'Medya': 'Media',
  'Medya bildirimi (kilit ekranı düğmeleri) için düzeltme denendi; radyo bildirimi "Sanatçı - Şarkı" gösterir (Ayarlar\'dan kapanır).': 'A fix was attempted for the media notification (lock screen buttons); the radio notification shows "Artist - Song" (can be turned off in Settings).',
  'Müzik ve Radyo sayfası artık Medya (yeni simge). Müzik sekmesinde Listelerim, Online ve İsteklerim bir arada; Online ayrı sekme olmaktan çıktı.': 'The Music and Radio page is now Media (new icon). The Music tab combines My lists, Online and Wishes; Online is no longer a separate tab.',
  'Radyoda bildirimde "Sanatçı - Şarkı" yazar. Şarkı değişince yayında kısa bir kesinti olabilir.': 'On radio the notification shows "Artist - Song". The stream may glitch briefly when the song changes.',
  'Söz ve ipucu artık alttaki bildirim alanının en üstünde kart olarak görünür; dokununca kapanır, saat başı ve her açılışta yenilenir.': 'Quotes and tips now appear as a card at the top of the bottom notification area; tap to dismiss; refreshed hourly and on every launch.',
  'TV pop-up\'ında dokununca düğmeler çıkar ve 3 sn sonra gizlenir; çift dokunuş büyütür/küçültür.': 'Tapping the TV pop-up shows the buttons and hides them after 3 s; double tap enlarges/shrinks.',
  'Çalmıyorken şeritteki ▶: Haber\'de sesli okumayı, Podcast\'te kaldığın bölümü, Müzik\'te son şarkıyı (online dahil) başlatır.': 'When idle, the strip\'s ▶ starts news reading, resumes your podcast episode, or plays the last song (online included).',
  'Bildirimden radyoyu durdurup başlatınca ve istasyon değiştirince artık bildirim sesi gelmez.': 'Pausing/resuming the radio from the notification or changing station no longer plays a notification sound.',
  'Medya bildirimindeki düğmeler köşeleri yuvarlatılmış yeni simgelerle geliyor (telefon tarzı farklıysa değişmeyebilir).': 'Media notification buttons use new rounded icons (may not change if your phone styles them itself).',
  'Radyoda bildirim başlığı şarkı adı, alt satırı istasyon adı olur; şarkı bilgisi gelmezse nedeni küçük satırda yazar.': 'On radio the notification title is the song and the second line is the station; if song info is missing, the reason is shown on a small line.',
  'Radyoda çalarken çıkan yalancı "Çalınamadı: Connection aborted" uyarısı ve bildirimde yanlış istasyon adı düzeltildi.': 'Fixed the false "Connection aborted" warning while the radio plays and wrong station names in the notification.',
  'Ana ekran şeridinde oynat en solda, ok yanında; satırlar aynı hizadan başlar.': 'On the home strip, play is at the far left with the arrow beside it; rows line up.',
  'Yeni ana ekran aracı (widget): hava durumu, radyo (⏮ ⏯ ⏭ doğrudan), TV ve bugünün rutinleri. Ana ekranda boş yere uzun bas > Araçlar > Daily Routine.': 'New home screen widget: weather, radio (⏮ ⏯ ⏭ directly), TV and today\'s routines. Long-press an empty spot on the home screen > Widgets > Daily Routine.',
  'Araçta TV\'ye dokununca uygulama açılır ve TV küçük pop-up olarak başlar (çift dokunuşla büyür).': 'Tapping TV in the widget opens the app and starts TV as a small pop-up (double tap enlarges).',
  'Radyo çalmıyorken araçtaki ▶ uygulamayı açıp son radyoyu çalar; çalarken düğmeler uygulamayı açmadan çalışır.': 'When the radio is not playing, the widget\'s ▶ opens the app and plays the last station; while playing, the buttons work without opening the app.',
  'Bildirimden radyoyu durdurup başlatınca bildirim sesi gelmez; bildirim düğmeleri yuvarlatıldı; radyo bildirim başlığı şarkı adı.': 'Pausing/resuming the radio from the notification no longer plays a sound; notification buttons are rounded; the radio notification title is the song.',
  'Bugün için rutin yok': 'No routines for today',
  'Hepsi tamam': 'All done',
  'TV rehberinde "Sadece çalışanlar" anahtarı: adresi yanıt vermeyen kanallar listeden çıkar (önce ülke ya da tür seç; çok kanal varsa uyarır).': '"Working only" switch in the TV guide: channels whose address does not respond are removed from the list (pick a country or genre first; warns if there are too many).',
  'Uyandırma kelimesi artık yalnız kelimeyi dinler (gramer): daha doğru bulur. Kelimeden sonra komut ayrıca söylenir. Sesli komut kartından kapatılabilir.': 'The wake word now listens for the word only (grammar): more accurate. Say the command after the word. Can be turned off in the voice command card.',
  'Ana ekran aracı (widget): hava, radyo, TV ve rutinler. Bildirim sesi ve yuvarlak bildirim düğmeleri düzeltmeleri de var.': 'Home screen widget: weather, radio, TV and routines. Also includes the notification sound and rounded notification button fixes.',
  'Deneniyor {0}/{1}': 'Testing {0}/{1}',
  'Kelimeyi daha doğru bulur. Kelimeden sonra komutu söylersin. Uygulamayı yeniden açınca geçerli olur.': 'Finds the word more accurately. Say the command after the word. Takes effect after restarting the app.',
  'Sadece çalışanlar': 'Working only',
  'Yalnız uyandırma kelimesini dinle': 'Listen for the wake word only',
  'Çok fazla kanal var ({0}). Önce ülke ya da tür seçerek daralt.': 'Too many channels ({0}). Narrow it down by picking a country or genre first.',
  'Ana ekran aracı (widget) derleme dosyasına gömüldü; artık Ana ekran > Araçlar\'da Daily Routine olarak görünür.': 'The home screen widget is now embedded in the build file; it shows up as Daily Routine under Home screen > Widgets.',
  'Medya bildirimi için yeni sessiz kanal açıldı (bildirim sesi gelmemeli). Eski "Daily Routine müzik" kanalını telefon ayarlarından silebilirsin.': 'A new silent channel was created for the media notification (no sound should play). You can delete the old "Daily Routine müzik" channel in phone settings.',
  'Radyo panelinde bildirim başlığının durumu küçük satırda yazar (şarkı adı bildirime geçmezse nedeni görmek için).': 'The radio panel shows the status of the notification title on a small line (to see why the song name does not reach the notification).',
  'Ana ekran radyo şeridinde iki satır: üstte radyo adı, altında sanatçı ve şarkı.': 'Two lines on the home radio strip: the radio name on top, artist and song below.',
  'Ayarlar > Ana ekran: ana ekran aracı (widget) durumu ve "Ana ekrana ekle" düğmesi.': 'Settings > Home screen: widget status and an "Add to home screen" button.',
  'Ana ekran aracı (widget)': 'Home screen widget',
  'Ana ekrana ekle': 'Add to home screen',
  'Ana ekranda {0} adet var.': '{0} on the home screen.',
  'Bu sürümde araç desteği yok (eski sürüm kurulu olabilir).': 'No widget support in this version (an old build may be installed).',
  'Telefon eklemeyi desteklemiyor ya da izin kapalı. Uygulama izinlerinde "Ana ekrana kısayol oluştur"u aç ya da ana ekranda boş yere uzun basıp Widget\'lar\'dan ekle.': 'The phone does not support adding or the permission is off. Turn on "Create home screen shortcuts" in app permissions, or long-press an empty spot on the home screen and add it from Widgets.',
  'Telefon onay isterse "Ekle"ye dokun.': 'If the phone asks for confirmation, tap "Add".',
  'Telefonda kayıtlı değil (derleme eksik olabilir).': 'Not registered on the phone (the build may be incomplete).',
  'Telefonda kayıtlı, henüz ana ekranda yok.': 'Registered on the phone, not on the home screen yet.',
  'Radyoda istasyon değiştirince medya bildirimi artık yeni istasyon adını ve şarkıyı gösterir (eski ad kalıyordu).': 'When you change radio station, the media notification now shows the new station name and song (the old name used to stay).',
  'Ana ekran aracı (widget) yenilendi: ana sayfa gibi renkli kartlar, radyo/TV, rutinler, yapılacaklar, günlük, hatırlatıcı, namaz vakti, hava ve tarih.': 'Home screen widget redesigned: colourful cards like the main page - radio/TV, routines, to-dos, diary, reminders, prayer time, weather and date.',
  'Ayarlar > Ana ekran > "Araçta görünecekler" ile araçta hangi bölümlerin olacağını seçebilirsin.': 'Choose which sections the widget shows in Settings > Home > "Shown in the widget".',
  'TV, uygulama arka plana geçince ya da ekran kilitlenince de çalmaya devam eder.': 'TV keeps playing when the app goes to the background or the screen locks.',
  'İstekler listesi tek satır ve ince: ▶ ve ⋮ menüsü (YouTube, Spotify, Amazon Music).': 'The wishlist is now one thin line per song: ▶ and a ⋮ menu (YouTube, Spotify, Amazon Music).',
  'Radyoda bildirimde istasyon adı ve şarkı adı daha güvenilir görünür.': 'The notification shows the station name and song title more reliably for radio.',
  'Derleme: yeni commit gelince eski derleme iptal edilir.': 'Build: a new commit cancels the older running build.',
  'Araçta görünecekler': 'Shown in the widget',
  'Namaz vakti': 'Prayer time',
  'Tarih ve sıcaklık': 'Date and temperature',
  'TV küçük pencerede devam eder: TV açıkken Ana ekran tuşuna basınca ya da başka uygulamaya geçince TV telefonun üstünde küçük yüzen pencereye geçer (sürüklenir, çift dokunuşla büyür).': 'TV keeps playing in a small floating window: when you press Home or switch apps while TV is on, it moves to a small window over the phone (drag it, double-tap to enlarge).',
  'Widget\'taki TV düğmesi TV\'yi başlatır ve hemen küçük pencereye geçer.': 'The widget\'s TV button starts TV and moves it to the small window right away.',
  'TV pop-up\'ında ve tam ekran TV sayfasında "Küçük pencere" düğmesi; Ayarlar > Ana ekran\'da açma/kapama anahtarı.': '"Small window" button on the TV pop-up and the full-screen TV page; on/off switch in Settings > Home.',
  'Telefon ayarlarında uygulama için "Resim içinde resim" izni açık olmalı (Xiaomi\'de kapalı olabilir).': '"Picture-in-picture" permission must be on for the app in phone settings (it may be off on Xiaomi).',
  'Küçük pencere': 'Small window',
  'TV küçük pencerede devam etsin': 'Keep TV in a small window',
  'TV açıkken ana ekrana ya da başka uygulamaya çıkınca TV telefonun üstünde küçük pencerede çalar. Telefon ayarlarında uygulama için "Resim içinde resim" izni açık olmalı.': 'When you leave the app while TV is on, it keeps playing in a small window over the phone. "Picture-in-picture" must be allowed for the app in phone settings.',
  'Ana ekran araçları çoğaldı: Medya (radyo, TV, podcast, müzik), Rutin ve yapılacaklar (kaydırılabilir liste), Hava ve imsak, Bildirimler ve Hepsi bir arada. Ayarlar > Ana ekran\'dan her biri eklenir.': 'More home screen widgets: Media (radio, TV, podcast, music), Routines and to-dos (scrollable list), Weather and prayer time, Notifications and All-in-one. Add each from Settings > Home.',
  'Araçtaki radyo uygulama kapalıyken de başlar.': 'The widget radio now also starts when the app is closed.',
  'Meditasyona frekans sesleri: binaural ritimler (kulaklık), saf frekanslar ve gürültüler; ayrıca "Sadece frekans dinle".': 'Frequency sounds for meditation: binaural beats (headphones), pure tones and noises; plus "Listen to frequency only".',
  'Söz ve ipucu ayrı kartlar: sağa kaydır gizle, sola kaydır yenisi gelsin; Ayarlar\'da ayrı anahtarlar.': 'Quote and tip are separate cards: swipe right to hide, left for a new one; separate switches in Settings.',
  'Hava satırında en yakın yağışın günü ("En yakın yağış 2 gün sonra").': 'The weather line shows the day of the nearest rain ("Nearest rain in 2 days").',
  'Favori radyo ve TV düğmelerinde ad en fazla 2 kelime.': 'Favourite radio and TV buttons show at most 2 words of the name.',
  'Açılış ekranı: "Geç" düğmesi görselin hemen altında, ipucu tam görünür, ana sayfa gibi arka plan.': 'Splash screen: the "Go" button sits right below the picture, the tip is fully visible, home-like background.',
  'Ekle metinleri düzeltildi (artık ⊕ düğmesi anlatılıyor).': 'Fixed the "add" texts (they now describe the ⊕ button).',
  'İpucu kartı': 'Tip card',
  'Söz kartı': 'Quote card',
  'Alt bildirim alanında uygulama ipuçları kart olarak görünür. Sağa kaydır: gizle, sola kaydır: yenisi.': 'App tips appear as a card in the bottom notification area. Swipe right to hide, left for a new one.',
  'Alt bildirim alanında özlü sözler ayrı bir kart olarak görünür.': 'Quotes appear as a separate card in the bottom notification area.',
  'Ana ekran araçları (widget)': 'Home screen widgets',
  'Bildirimler': 'Notifications',
  'Bu gün için kayıt yok.\nBir bölüm başlığındaki ⊕ düğmesine dokunarak rutin veya kayıt ekleyebilirsin. Bölümler görünmüyorsa ekranı aşağı çek.': 'No entries for this day.\nTap the ⊕ button on a section header to add a routine or entry. If sections are hidden, pull the screen down.',
  'Bugün için yapılacak yok': 'Nothing to do today',
  'Ekle için bölüm başlığındaki ⊕ düğmesine dokun.': 'Tap the ⊕ button on a section header to add.',
  'Frekans sesi': 'Frequency sound',
  'Frekans sesi yok': 'No frequency sound',
  'Rahatlama amaçlıdır; sağlık iddiası yoktur. Binaural ritimler için kulaklık kullan.': 'For relaxation only; no health claims. Use headphones for binaural beats.',
  'Rutinler başlığındaki ⊕ düğmesine dokun; kategori ve alt kategori seç, “Rutin olsun” anahtarını aç ve günlük hedefini yaz. Hedefe ulaşınca satır yeşile döner. Satırı sağa kaydırarak düzenle; sola kaydırarak rutini o gün için kaldır (tüm günlerden kaldırmak için düzenlemede “Rutin olsun” anahtarını kapat); ≡ ile sürükleyip sırala. Boş yere sağa veya sola kaydırarak günler arasında geçebilirsin.': 'Tap the ⊕ button on the Routines header; pick a category and sub-category, switch on "Make it a routine" and enter your daily goal. When you reach it the row turns green. Swipe a row right to edit; swipe left to remove the routine for that day (to remove it from all days, turn off "Make it a routine" in the editor); drag with ≡ to reorder. Swipe right or left on an empty area to move between days.',
  'Sadece frekans dinle': 'Listen to frequency only',
  '{0} gün sonra': 'in {0} days',
  '{0}, yağış yok. En yakın yağış {1} ({2}): {3}': '{0}, no rain. Nearest rain {1} ({2}): {3}',
  '{0}, yağış yok. Önümüzdeki {1} gün yağış görünmüyor.': '{0}, no rain. No rain expected in the next {1} days.',
  'Şimdilik bildirim yok': 'No notifications for now',
  'Hepsi bir arada': 'All in one',
  'Rutin ve yapılacaklar': 'Routines and to-dos',
  'Hava ve imsak': 'Weather and prayer time',
  'Alfa 10 Hz': 'Alpha 10 Hz',
  'Gama 40 Hz': 'Gamma 40 Hz',
  'Pembe gürültü': 'Pink noise',
  'Kahverengi gürültü': 'Brown noise',
  'Beyaz gürültü': 'White noise',
  'derin dinlenme · kulaklık': 'deep rest · headphones',
  'meditasyon · kulaklık': 'meditation · headphones',
  'sakin odak · kulaklık': 'calm focus · headphones',
  'uyanık odak · kulaklık': 'alert focus · headphones',
  'dikkat · kulaklık': 'attention · headphones',
  'saf frekans': 'pure tone',
  'odak ve uyku': 'focus and sleep',
  'derin, yumuşak': 'deep, soft',
  'dış sesleri bastırır': 'masks outside noise',
  '"{0}" etiketi silinsin mi?': 'Delete the "{0}" tag?',
  '1 hafta sonra {0}': '{0} in 1 week',
  '1 hafta önce ve gününde (sabah)': '1 week before and on the day (morning)',
  'Aktarılacak not bulunamadı.': 'No notes found to import.',
  'Anahtar: bölümü ana ekranda göster / gizle (veriler silinmez). Tutup sürükleyerek sırala. Hava ve namaz satırları sabit çubuktur: yalnız kendi aralarındaki sırası değişir (Tema 3\'te altta).': 'Switch: show / hide the section on the home screen (data is kept). Hold and drag to reorder. Weather and prayer lines are fixed bars: only their order relative to each other changes (at the bottom in Theme 3).',
  'Boş not': 'Empty note',
  'Bu filtreye uyan not yok.': 'No notes match this filter.',
  'Bugün {0}': 'Today: {0}',
  'Dini günler': 'Religious days',
  'Etiket': 'Tag',
  'Etiket adı': 'Tag name',
  'Etiketsiz': 'No tag',
  'Fotoğraf': 'Photo',
  'Fotoğraf ekle': 'Add photo',
  'Henüz not yok. + ile ekle ya da ⋮ menüsünden içe aktar.': 'No notes yet. Add with + or import from the ⋮ menu.',
  'Henüz not yok. Başlıktaki ⊕ ile ekle.': 'No notes yet. Add with ⊕ in the header.',
  'Kişisel': 'Personal',
  'Kontrol listesi': 'Checklist',
  'Madde ekle': 'Add item',
  'Milli günler': 'National days',
  'Not hatırlatması': 'Note reminder',
  'Not silindi': 'Note deleted',
  'Notlar silinmez, etiketsiz kalır.': 'Notes are not deleted; they become untagged.',
  'Notlarda ara': 'Search notes',
  'Sabitle': 'Pin',
  'Sabitlemeyi kaldır': 'Unpin',
  'Tüm notlar': 'All notes',
  'Yarın {0}': 'Tomorrow: {0}',
  'Yeni etiket': 'New tag',
  'tahmini': 'estimated',
  '{0} gün sonra {1}': '{1} in {0} days',
  '{0} not aktarıldı.': '{0} notes imported.',
  'Önemli gün': 'Important day',
  'Önemli günler': 'Important days',
  'İçe aktar (Keep, Mi Notlar, dosya)': 'Import (Keep, Mi Notes, file)',
  'İçe aktarılamadı: {0}': 'Import failed: {0}',
  'Notlar (Araçlar > Kişisel): MIUI Notlar gibi iki sütunlu kartlar, etiket / klasör çubuğu, arama, sabitleme, isteğe bağlı fotoğraf, kontrol listesi ve hatırlatma.': 'Notes (Tools > Personal): two-column cards like MIUI Notes, tag / folder bar, search, pinning, optional photos, checklists and reminders.',
  'Google Keep (Takeout zip / json) ve Mi Notlar / metin dosyalarından içe aktarma: Notlar > ⋮ > İçe aktar.': 'Import from Google Keep (Takeout zip / json) and Mi Notes / text files: Notes > ⋮ > Import.',
  'Araçlar\'a Kişisel grubu: Notlar, Hatırlatıcı, Günlük ve Önemli günler.': 'New Personal group in Tools: Notes, Reminders, Diary and Important days.',
  'Rutinler, Yapılacaklar, Günlük, Hatırlatıcı ve Notlar ana ekrana eklenip çıkarılabilir (Ayarlar > Ana ekran düzeni ve araç sayfalarındaki anahtar).': 'Routines, To-dos, Diary, Reminders and Notes can be added to or removed from the home screen (Settings > Home layout and the switch on each tool page).',
  'Önemli günler: milli ve dini günler (bayram, kandil...) takvimde işaretlenir; 1 hafta önce ve gününde bildirim gelir, ana ekranın altında da görünür.': 'Important days: national and religious days (holidays, kandil nights...) are marked on the calendar; notifications come 1 week before and on the day, and also show at the bottom of the home screen.',
  'Rutinleri düzenle': 'Edit routines',
  'Ana ekranda varsayılan olarak yalnız Rutinler görünür. Yapılacaklar, Günlük, Hatırlatıcı ve Notlar isteğe bağlı eklenir; sola çekince kalıcı gizlenir.': 'On the home screen only Routines show by default. To-dos, Diary, Reminders and Notes are optional; swiping left hides one for good.',
  'Araçlar > Kişisel altında Rutinler, Yapılacaklar, Günlük, Hatırlatıcı, Notlar ve Önemli günler; her birinde "Ana ekrana ekle" anahtarı.': 'Tools > Personal now has Routines, To-dos, Diary, Reminders, Notes and Important days; each has an "Add to home screen" switch.',
  'Hava ve namaz widget\'ı yenilendi: 48 saatlik saatlik hava şeridi (yağışlı saatler mavi), tek metin hava satırı, sıradaki vakitten başlayan namaz şeridi ve tek satır bildirim. Şeritler ‹ › oklarıyla kayar.': 'Weather and prayer widget redone: 48-hour hourly strip (rainy hours in blue), one-text weather line, prayer strip starting from the next time, and a one-line notification. Strips page with ‹ › arrows.',
  'Medya widget\'ı: favori radyo ve TV kanalları kutu kutu (kısa adlarla), oklarla kayar; podcast ve müzik düğmeleri altta.': 'Media widget: favorite radio and TV channels as boxes (short names) paged with arrows; podcast and music buttons below.',
  'Widget\'lar artık enine de daraltılabilir (yaklaşık 2 hücreye kadar). Daralınca ekrandaki kutu sayısı azalır.': 'Widgets can now also be narrowed (down to about 2 cells). Fewer boxes show when narrow.',
  'Ad (Ayşe\'nin doğum günü, Kasko...)': 'Name (Ayşe\'s birthday, Insurance...)',
  'Başlık (Doğum günleri, Araç...)': 'Heading (Birthdays, Car...)',
  'Başlık seç': 'Choose heading',
  'Bir ad yaz.': 'Enter a name.',
  'Bir kez': 'Once',
  'Bu etikette not yok.': 'No notes with this tag.',
  'Doğum günü, kasko, muayene, bakım gibi tarihlerini + ile ekle. Bildirim önceden ve gününde gelir.': 'Add dates like birthdays, insurance, inspection and maintenance with +. You are notified in advance and on the day.',
  'Eski hatırlatıcılar': 'Old reminders',
  'Etiketi sil': 'Delete tag',
  'Geçti': 'Passed',
  'Her ay': 'Every month',
  'Her hafta': 'Every week',
  'Her yıl': 'Every year',
  'Metin notu': 'Text note',
  'Ne zaman haber verilsin': 'When to notify',
  'Silindi': 'Deleted',
  'Tarihi düzenle': 'Edit date',
  'Tikli maddeler, isteğe bağlı alarm': 'Items with ticks, optional alarm',
  'Yapılacak listesi': 'To-do list',
  'Yapılacak yok': 'Nothing to do',
  'Yeni başlık': 'New heading',
  'Yeni tarih': 'New date',
  '{0} ayda bir': 'Every {0} months',
  '{0} günde bir': 'Every {0} days',
  '{0} haftada bir': 'Every {0} weeks',
  '{0} yılda bir': 'Every {0} years',
  '2 yılda bir': 'Every 2 years',
  '6 ayda bir': 'Every 6 months',
  '3 ayda bir': 'Every 3 months',
  'Gününde': 'On the day',
  '1 gün önce': '1 day before',
  '3 gün önce': '3 days before',
  '1 hafta önce': '1 week before',
  '2 hafta önce': '2 weeks before',
  '1 ay önce': '1 month before',
  'Yapılacaklar artık Notlar içinde: + ile Metin notu ya da Yapılacak listesi eklenir; maddelerin yanında tik ve isteğe bağlı alarm vardır. Kartlara dokununca pop-up açılır.': 'To-dos now live inside Notes: + adds a Text note or a To-do list; items have a tick and an optional alarm. Tapping a card opens a pop-up.',
  'Ev, İş gibi etiketlerle ayrı yapılacak listeleri; istediğin not ya da etiketi ana ekrana kendi bölümü olarak ekleyebilirsin.': 'Separate to-do lists with tags like Home and Work; any note or tag can be added to the home screen as its own section.',
  'Önemli günler artık kişisel tarihlerini de tutar: doğum günü, kasko, muayene, bakım. Başlıklarla gruplanır, tekrar ve \'ne zaman haber verilsin\' seçilir.': 'Important days now also holds your personal dates: birthdays, insurance, inspection, maintenance. Grouped by heading, with repeat and when-to-notify options.',
  'Rutinler sayfası ana ekrandaki gibi işaretlenebilir. Ayrı Hatırlatıcı ve Yapılacaklar araçları kalktı; eski veriler korunur (eski hatırlatıcılar Önemli günler > ⋮ menüsünde).': 'The Routines page can be ticked like the home screen. The separate Reminders and To-dos tools are gone; old data is kept (old reminders are in Important days > ⋮ menu).',
  'Eski Yapılacaklar \'Eski yapılacaklar\' listesine, tarihli tekrarlı hatırlatıcılar Önemli günler\'e taşındı.': 'Old To-dos moved to an \'Eski yapılacaklar\' list; dated repeating reminders moved to Important days.',
};
