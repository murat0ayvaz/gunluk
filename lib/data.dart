import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'fx.dart' show fxMarkAdded;
import 'profile.dart' show entryRemSync;
import 'quotes.dart';
import 'strings.dart';
import 'theme.dart';
import 'version.dart';

// ---------------------------------------------------------------
// VERİ KATMANI: modeller + telefona kayıt (eklentisiz, dosyaya JSON)
// Kayıtlar isme değil KİMLİK (id) numarasına bağlıdır; bu yüzden
// kategori / alt kategori adı değişse bile geçmiş veri bozulmaz.
// ---------------------------------------------------------------

/// Uygulama genelinde tek veri deposu
final store = AppStore();

// ---------- Yardımcı fonksiyonlar ----------

String _two(int n) => n.toString().padLeft(2, '0');

/// Tarihi "yyyy-MM-dd" anahtarına çevirir (kayıtlar bu anahtarla tutulur)
String dKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// "yyyy-MM-dd" anahtarını tarihe çevirir
DateTime parseKey(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// "1,5" veya "1.5" yazılmış sayıyı çevirir; geçersizse null
double? parseNum(String s) {
  final t = s.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v.isNaN || v.isInfinite) return null;
  return v;
}

String _group(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Ekranda gösterim: 5000 -> "5.000", 1.5 -> "1,5"
String fmt(double v) {
  final neg = v < 0;
  final r = double.parse(v.abs().toStringAsFixed(2));
  final whole = r.truncate();
  final frac = ((r - whole) * 100).round();
  var out = _group(whole);
  if (frac != 0) {
    out += ',${frac % 10 == 0 ? (frac ~/ 10).toString() : frac.toString().padLeft(2, '0')}';
  }
  return neg ? '-$out' : out;
}

/// Metin kutusuna yazılacak sade biçim (binlik ayraçsız)
String plain(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toString().replaceAll('.', ',');
}

/// Şifreyi tuzla birlikte 5000 tur SHA-256 ile özetler (düz şifre saklanmaz)
String hashPassword(String pw, String salt) {
  final saltBytes = utf8.encode(salt);
  List<int> bytes = utf8.encode('$salt:$pw');
  for (var i = 0; i < 5000; i++) {
    bytes = sha256.convert([...bytes, ...saltBytes]).bytes;
  }
  return base64Encode(bytes);
}

String _randomSalt() {
  final r = Random.secure();
  return base64Encode(List<int>.generate(16, (_) => r.nextInt(256)));
}

/// Bugünün hedef durumu: ulaşılan / toplam hedef sayısı
class GoalStat {
  final int met;
  final int total;
  const GoalStat(this.met, this.total);
  int get pct => total == 0 ? 0 : (met * 100 / total).round();
  bool get all => total > 0 && met >= total;
}

/// Hedefe ulaşıldı mı? (toplanan veriler için; en fazla = üst sınır)
bool goalMet(SubCat s, double v) {
  if (s.check) return v > 0; // 1.25.99: hedefsiz "yapıldı" rutini: kayıt varsa tamam
  final g = s.goal;
  if (g == null || !s.summable) return false;
  return s.isMax ? v <= g : v >= g;
}

// ---------- Hazır liste (iki dilde) ----------
// Hazır kategorilere gizli bir etiket (key) konur. Dil değişince, adını
// kendin değiştirmediysen hazır öğeler yeni dile çevrilir; değiştirdiysen
// senin yazdığın ad kalır.

const _presetCat = <String, List<String>>{
  'sport': ['Spor', 'Sports'],
  'life': ['Yaşam', 'Life'],
  'food': ['Beslenme', 'Nutrition'],
  'faith': ['Din', 'Faith'],
  'growth': ['Kişisel gelişim', 'Personal growth'],
  'edu': ['Eğitim', 'Education'],
  'fun': ['Eğlence', 'Entertainment'],
};

// [trAd, enAd, trBirim, enBirim]
const _presetSub = <String, List<String>>{
  'walk': ['Yürüyüş', 'Walking', 'adım', 'steps'],
  'run': ['Koşu', 'Running', 'km', 'km'],
  'bike': ['Bisiklet', 'Cycling', 'km', 'km'],
  'swim': ['Yüzme', 'Swimming', 'dk', 'min'],
  'weights': ['Ağırlık', 'Weight training', 'dk', 'min'],
  'water': ['Su', 'Water', 'lt', 'L'],
  'sleep': ['Uyku', 'Sleep', 'saat', 'hours'],
  'calorie': ['Kalori', 'Calories', 'kcal', 'kcal'],
  'weight': ['Kilo', 'Body weight', 'kg', 'kg'],
  'pill': ['İlaç', 'Medication', '', ''],
  'fast': ['Oruç Tut', 'Fasting', 'gün', 'days'],
  'quran': ['Kuran oku', 'Read Quran', 'sayfa', 'pages'],
  'hadith': ['Hadis Oku', 'Read Hadith', 'adet', 'items'],
  'listen': ['Süre dinle', 'Listen to Surah', '', ''],
  'book': ['Kitap', 'Book', 'sayfa', 'pages'],
  'meditate': ['Meditasyon', 'Meditation', 'dk', 'min'],
  'language': ['Yabancı dil', 'Foreign language', 'dk', 'min'],
  'hobby': ['Hobi', 'Hobby', '', ''],
  'science': ['Fen', 'Science', 'soru', 'questions'],
  'math': ['Matematik', 'Math', 'soru', 'questions'],
  'turkish': ['Türkçe', 'Turkish', 'soru', 'questions'],
  'mock': ['Deneme', 'Practice exam', '', ''],
  'series': ['Dizi', 'TV series', 'bölüm', 'episodes'],
  'movie': ['Film', 'Movie', '', ''],
  'game': ['Oyun', 'Games', 'dk', 'min'],
};

String presetCatName(String key, String lang) =>
    _presetCat[key]![lang == 'en' ? 1 : 0];
String presetSubName(String key, String lang) =>
    _presetSub[key]![lang == 'en' ? 1 : 0];
String presetSubUnit(String key, String lang) =>
    _presetSub[key]![lang == 'en' ? 3 : 2];

// ---------- Modeller ----------

class SubCat {
  String id;
  String? key; // hazır öğe etiketi (kendi eklediklerinde null)
  String name;
  String unit;
  bool routine; // her gün ana ekranda görünsün mü
  double? goal; // günlük hedef (toplanmayanlarda: hedef değer)
  bool isMax; // true: hedef üst sınırdır (ör. kalori)
  bool summable; // false: toplam anlamsız (ör. kilo)
  bool check; // 1.25.99: "Hedef yok": sayı girilmez, satırdaki daireye dokunarak sadece "yapıldı" işaretlenir (ilaç al, oruç tut...)
  Set<int> days; // rutinin görüneceği günler (1 = pazartesi ... 7 = pazar)
  Set<String> skip; // rutinin sadece o gün gizlendiği tarihler (yyyy-MM-dd)
  int rh; // rutin hatırlatma saati (-1 = hatırlatma yok)
  int rm; // rutin hatırlatma dakikası
  int nid; // bildirim numarası (0 = yok)
  String link; // rutine bağlı yer ('' = yok): in:... (uygulama içi) | app:paket|ad (telefon uygulaması)

  SubCat({
    required this.id,
    this.key,
    required this.name,
    this.unit = '',
    this.routine = false,
    this.goal,
    this.isMax = false,
    this.summable = true,
    this.check = false,
    Set<int>? days,
    Set<String>? skip,
    this.rh = -1,
    this.rm = 0,
    this.nid = 0,
    this.link = '',
  })  : days = days ?? {1, 2, 3, 4, 5, 6, 7},
        skip = skip ?? <String>{};

  /// Rutin bu tarihte listelenmeli mi? (seçili gün + o güne özel gizleme yok)
  bool scheduledOn(DateTime d) =>
      routine && days.contains(d.weekday) && !skip.contains(dKey(d));

  Map<String, dynamic> toJson() => {
        'id': id,
        'key': key,
        'name': name,
        'unit': unit,
        'routine': routine,
        'goal': goal,
        'isMax': isMax,
        'summable': summable,
        'check': check,
        'days': days.toList()..sort(),
        'skip': skip.toList()..sort(),
        'rh': rh,
        'rm': rm,
        'nid': nid,
        'link': link,
      };

  factory SubCat.fromJson(Map<String, dynamic> j) => SubCat(
        id: j['id'] as String,
        key: j['key'] as String?,
        name: j['name'] as String,
        unit: (j['unit'] ?? '') as String,
        routine: (j['routine'] ?? false) as bool,
        goal: (j['goal'] as num?)?.toDouble(),
        isMax: (j['isMax'] ?? false) as bool,
        summable: (j['summable'] ?? true) as bool,
        check: (j['check'] ?? false) as bool,
        days: ((j['days'] as List?) ?? [1, 2, 3, 4, 5, 6, 7])
            .map((e) => e as int)
            .toSet(),
        skip: ((j['skip'] as List?) ?? []).map((e) => e as String).toSet(),
        rh: (j['rh'] ?? -1) as int,
        rm: (j['rm'] ?? 0) as int,
        nid: (j['nid'] ?? 0) as int,
        link: (j['link'] ?? '') as String,
      );
}

/// Müzik listesindeki şarkı (dosya uygulamanın kendi klasörüne kopyalanır)
class Song {
  final String id;
  String title;
  String path;
  Song({required this.id, required this.title, required this.path});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'path': path};

  factory Song.fromJson(Map<String, dynamic> j) => Song(
        id: j['id'] as String,
        title: (j['title'] ?? '') as String,
        path: (j['path'] ?? '') as String,
      );
}

/// Oynatma listesi (içindeki şarkıların sırası listenin sırasıdır)
/// Yapılan bir meditasyon seansı (Meditasyon sayfasındaki kayıt listesi)
/// Ders çalışma: kullanıcının kendi kartı (hazır kartlar studydata.dart'ta)
class StudyCard {
  final String id;
  String topic; // hazır konu kimliği (örn. lgs_tr.0) ya da 'u:...' özel konu
  String front;
  String exp;
  String ex;
  StudyCard(this.id, this.topic, this.front, this.exp, this.ex);

  Map<String, dynamic> toJson() =>
      {'id': id, 't': topic, 'f': front, 'e': exp, 'x': ex};

  factory StudyCard.fromJson(Map<String, dynamic> j) => StudyCard(
      (j['id'] ?? '').toString(),
      (j['t'] ?? '').toString(),
      (j['f'] ?? '').toString(),
      (j['e'] ?? '').toString(),
      (j['x'] ?? '').toString());
}

/// Hava durumunda favori yer
class WxFav {
  final String name;
  final double lat, lon;
  const WxFav(this.name, this.lat, this.lon);

  Map<String, dynamic> toJson() => {'n': name, 'a': lat, 'o': lon};

  factory WxFav.fromJson(Map<String, dynamic> j) => WxFav(
      (j['n'] ?? '').toString(),
      (j['a'] as num?)?.toDouble() ?? 0,
      (j['o'] as num?)?.toDouble() ?? 0);
}

/// Alarm (belirli saat + günler)
class AlarmItem {
  final String id;
  int h, m;
  Set<int> days; // 1..7; boş = her gün
  String label;
  bool on;
  int nid;
  int iv; // aralıklı alarm: dakika (0 = tek saat)
  int eh, em; // aralıklı alarm: bitiş saati
  int at; // tek seferlik alarm: kesin zaman (ms), 0 = yok
  AlarmItem(this.id, this.h, this.m, this.days, this.label, this.on, this.nid,
      {this.iv = 0, this.eh = 22, this.em = 0, this.at = 0});

  /// Günün alarm saatleri: tek saat ya da başlangıçtan bitişe aralıklı (en çok 48)
  List<(int, int)> slots() {
    if (iv <= 0) return [(h, m)];
    final out = <(int, int)>[];
    final end = eh * 60 + em;
    for (var t = h * 60 + m; t <= end && out.length < 48; t += iv) {
      out.add((t ~/ 60, t % 60));
    }
    return out.isEmpty ? [(h, m)] : out;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'h': h,
        'm': m,
        'd': days.toList(),
        'l': label,
        'o': on,
        'n': nid,
        'iv': iv,
        'eh': eh,
        'em': em,
        'at': at,
      };

  factory AlarmItem.fromJson(Map<String, dynamic> j) => AlarmItem(
      (j['id'] ?? '').toString(),
      (j['h'] as num?)?.toInt() ?? 7,
      (j['m'] as num?)?.toInt() ?? 0,
      {for (final d in ((j['d'] as List?) ?? [])) (d as num).toInt()},
      (j['l'] ?? '').toString(),
      j['o'] != false,
      (j['n'] as num?)?.toInt() ?? 0,
      iv: (j['iv'] as num?)?.toInt() ?? 0,
      eh: (j['eh'] as num?)?.toInt() ?? 22,
      em: (j['em'] as num?)?.toInt() ?? 0,
      at: (j['at'] as num?)?.toInt() ?? 0);

  bool onDay(int weekday) => days.isEmpty || days.contains(weekday);
}

/// Başlatıcı: belirli saatte bildirim gelir, dokununca uygulama içindeki şey başlar
class LaunchItem {
  final String id;
  int h, m;
  Set<int> days;
  String kind; // meditate | pomodoro | breath | radio | music | podcast
  String ref; // radyo / liste / podcast kimliği
  String label; // görünen ad
  bool on;
  int nid;
  LaunchItem(this.id, this.h, this.m, this.days, this.kind, this.ref,
      this.label, this.on, this.nid);

  Map<String, dynamic> toJson() => {
        'id': id,
        'h': h,
        'm': m,
        'd': days.toList(),
        'k': kind,
        'r': ref,
        'l': label,
        'o': on,
        'n': nid,
      };

  factory LaunchItem.fromJson(Map<String, dynamic> j) => LaunchItem(
      (j['id'] ?? '').toString(),
      (j['h'] as num?)?.toInt() ?? 7,
      (j['m'] as num?)?.toInt() ?? 0,
      {for (final d in ((j['d'] as List?) ?? [])) (d as num).toInt()},
      (j['k'] ?? 'meditate').toString(),
      (j['r'] ?? '').toString(),
      (j['l'] ?? '').toString(),
      j['o'] != false,
      (j['n'] as num?)?.toInt() ?? 0);

  bool onDay(int weekday) => days.isEmpty || days.contains(weekday);
}

/// Kısayol: telefondaki bir uygulama (paket adı ile)
class AppShortcut {
  final String id;
  String name;
  String pkg;
  AppShortcut(this.id, this.name, this.pkg);
  Map<String, dynamic> toJson() => {'id': id, 'n': name, 'p': pkg};
  factory AppShortcut.fromJson(Map<String, dynamic> j) => AppShortcut(
      (j['id'] ?? '').toString(), (j['n'] ?? '').toString(), (j['p'] ?? '').toString());
}

/// Konuya yazılan not
class StudyNote {
  final String id;
  final String topic;
  String text;
  int ms;
  String title; // 1.25.99: not başlığı (boşsa metnin ilk kelimeleri gösterilir)
  StudyNote(this.id, this.topic, this.text, this.ms, [this.title = '']);

  /// Kapalı kartta görünen başlık
  String get head {
    if (title.trim().isNotEmpty) return title.trim();
    final w = text.trim().split(RegExp(r'\s+'));
    final h = w.take(5).join(' ');
    return w.length > 5 ? '$h…' : h;
  }

  Map<String, dynamic> toJson() => {'id': id, 't': topic, 'x': text, 'm': ms, 'h': title};

  factory StudyNote.fromJson(Map<String, dynamic> j) => StudyNote(
      (j['id'] ?? '').toString(),
      (j['t'] ?? '').toString(),
      (j['x'] ?? '').toString(),
      (j['m'] as num?)?.toInt() ?? 0,
      (j['h'] ?? '').toString());
}

/// Konuya ait ses kaydı (dosya, voice klasöründe; .zip yedeğe ve 1.25.99'dan itibaren otomatik .zip yedeğe girer)
class StudyRec {
  final String id;
  final String topic;
  final String file;
  StudyRec(this.id, this.topic, this.file);

  Map<String, dynamic> toJson() => {'id': id, 't': topic, 'f': file};

  factory StudyRec.fromJson(Map<String, dynamic> j) => StudyRec(
      (j['id'] ?? '').toString(),
      (j['t'] ?? '').toString(),
      (j['f'] ?? '').toString());
}

/// Haftalık çalışma programı satırı
class StudyPlan {
  final String id;
  int day; // 1 = pazartesi ... 7 = pazar
  String subj; // ders adı
  int sh, sm, eh, em; // başlangıç ve bitiş saati
  bool remind;
  int nid;
  String prog; // 1.25.85: hangi programa ait ('' = ilk / ana program)
  String topic; // 1.25.88: dersin konusu (isteğe bağlı)
  StudyPlan(this.id, this.day, this.subj, this.sh, this.sm, this.eh, this.em,
      this.remind, this.nid,
      [this.prog = '', this.topic = '']);

  Map<String, dynamic> toJson() => {
        'id': id,
        'd': day,
        's': subj,
        'sh': sh,
        'sm': sm,
        'eh': eh,
        'em': em,
        'r': remind,
        'n': nid,
        'p': prog,
        't': topic,
      };

  factory StudyPlan.fromJson(Map<String, dynamic> j) => StudyPlan(
      (j['id'] ?? '').toString(),
      (j['d'] as num?)?.toInt() ?? 1,
      (j['s'] ?? '').toString(),
      (j['sh'] as num?)?.toInt() ?? 18,
      (j['sm'] as num?)?.toInt() ?? 0,
      (j['eh'] as num?)?.toInt() ?? 19,
      (j['em'] as num?)?.toInt() ?? 0,
      j['r'] == true,
      (j['n'] as num?)?.toInt() ?? 0,
      (j['p'] ?? '').toString(),
      (j['t'] ?? '').toString());
}

/// 1.25.85: Haftalık çalışma programı (birden fazla program tutulabilir: "Okul dönemi", "Yaz tatili"...)
class StudyProg {
  final String id; // '' = ilk / ana program (eski veriler buna bağlanır)
  String name;
  int h0; // 1.25.87: tablonun ilk saat satırı (başlangıç saati)
  int h1; // son saat satırının başlangıcı (23 = 23:00-24:00)
  int dm; // gün kapsamı: 0 tüm hafta, 1 hafta içi, 2 hafta sonu
  String note; // 1.25.88: tablo altındaki serbest not
  StudyProg(this.id, this.name,
      {this.h0 = 6, this.h1 = 23, this.dm = 0, this.note = ''});

  /// Programın günleri (1 = pazartesi ... 7 = pazar)
  List<int> get days => dm == 1
      ? [1, 2, 3, 4, 5]
      : (dm == 2 ? [6, 7] : [1, 2, 3, 4, 5, 6, 7]);

  Map<String, dynamic> toJson() =>
      {'id': id, 'n': name, 'h0': h0, 'h1': h1, 'dm': dm, 'nt': note};

  factory StudyProg.fromJson(Map<String, dynamic> j) => StudyProg(
      (j['id'] ?? '').toString(), (j['n'] ?? '').toString(),
      h0: (j['h0'] as num?)?.toInt() ?? 6,
      h1: (j['h1'] as num?)?.toInt() ?? 23,
      dm: (j['dm'] as num?)?.toInt() ?? 0,
      note: (j['nt'] ?? '').toString());
}

/// Kullanıcının eklediği konu başlığı
class StudyTopicUser {
  final String id; // 'u:...'
  final String subj; // ders kimliği
  String name;
  StudyTopicUser(this.id, this.subj, this.name);

  Map<String, dynamic> toJson() => {'id': id, 's': subj, 'n': name};

  factory StudyTopicUser.fromJson(Map<String, dynamic> j) => StudyTopicUser(
      (j['id'] ?? '').toString(),
      (j['s'] ?? '').toString(),
      (j['n'] ?? '').toString());
}

class MedSession {
  final String id;
  final int ms; // seansın bittiği zaman
  final double minutes; // süre (dakika)
  String note;
  MedSession(this.id, this.ms, this.minutes, [this.note = '']);

  Map<String, dynamic> toJson() =>
      {'id': id, 'ms': ms, 'm': minutes, 'n': note};

  factory MedSession.fromJson(Map<String, dynamic> j) => MedSession(
      (j['id'] ?? '').toString(),
      (j['ms'] ?? 0) as int,
      ((j['m'] ?? 0) as num).toDouble(),
      (j['n'] ?? '').toString());
}

/// Online müzik parçası (Jamendo / Audius)
class OnTrack {
  final String id; // 'jam:123' / 'aud:abc'
  final String title;
  final String artist;
  final String url; // yayın adresi
  final String art; // kapak resmi
  OnTrack(this.id, this.title, this.artist, this.url, this.art);

  Map<String, dynamic> toJson() =>
      {'id': id, 't': title, 'a': artist, 'u': url, 'r': art};

  factory OnTrack.fromJson(Map<String, dynamic> j) => OnTrack(
      (j['id'] ?? '').toString(),
      (j['t'] ?? '').toString(),
      (j['a'] ?? '').toString(),
      (j['u'] ?? '').toString(),
      (j['r'] ?? '').toString());
}

class Playlist {
  final String id;
  String name;
  bool open; // ekranda aşağı doğru açık mı
  List<Song> songs;
  Playlist(
      {required this.id,
      required this.name,
      this.open = true,
      List<Song>? songs})
      : songs = songs ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'open': open,
        'songs': songs.map((s) => s.toJson()).toList(),
      };

  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        open: (j['open'] ?? true) as bool,
        songs: ((j['songs'] as List?) ?? [])
            .map((e) => Song.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Radyo istasyonu (ad + yayın adresi)
class Station {
  final String id;
  String name;
  String url;
  bool fav; // favori (yıldız)
  String art; // istasyon kapağı / logosu (adres); yoksa ''
  Station(
      {required this.id,
      required this.name,
      required this.url,
      this.fav = false,
      this.art = ''});

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'url': url,
        'fav': fav,
        if (art.isNotEmpty) 'art': art
      };

  factory Station.fromJson(Map<String, dynamic> j) => Station(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        url: (j['url'] ?? '') as String,
        fav: (j['fav'] ?? false) as bool,
        art: (j['art'] ?? '').toString(),
      );
}

/// Radyo kategorisi (ör. Genel, Haber)
class RadioCat {
  final String id;
  String name;
  bool open;
  List<Station> stations;
  RadioCat(
      {required this.id,
      required this.name,
      this.open = true,
      List<Station>? stations})
      : stations = stations ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'open': open,
        'stations': stations.map((s) => s.toJson()).toList(),
      };

  factory RadioCat.fromJson(Map<String, dynamic> j) => RadioCat(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        open: (j['open'] ?? true) as bool,
        stations: ((j['stations'] as List?) ?? [])
            .map((e) => Station.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Takip edilen podcast (bölümler her açılışta internetten okunur)
class Podcast {
  final String id;
  String title;
  String author;
  String feed; // RSS adresi
  String art; // kapak resmi adresi
  bool open;
  bool fav; // favori (yıldız)
  Podcast(
      {required this.id,
      required this.title,
      this.author = '',
      required this.feed,
      this.art = '',
      this.open = false,
      this.fav = false});

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'feed': feed,
        'art': art,
        'open': open,
        'fav': fav,
      };

  factory Podcast.fromJson(Map<String, dynamic> j) => Podcast(
        id: j['id'] as String,
        title: (j['title'] ?? '') as String,
        author: (j['author'] ?? '') as String,
        feed: (j['feed'] ?? '') as String,
        art: (j['art'] ?? '') as String,
        open: (j['open'] ?? false) as bool,
        fav: (j['fav'] ?? false) as bool,
      );
}

/// Podcast kategorisi (ör. Genel, Haber)
class PodCat {
  final String id;
  String name;
  bool open;
  List<Podcast> pods;
  PodCat(
      {required this.id,
      required this.name,
      this.open = true,
      List<Podcast>? pods})
      : pods = pods ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'open': open,
        'pods': pods.map((p) => p.toJson()).toList(),
      };

  factory PodCat.fromJson(Map<String, dynamic> j) => PodCat(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        open: (j['open'] ?? true) as bool,
        pods: ((j['pods'] as List?) ?? [])
            .map((e) => Podcast.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Haber kaynağı (RSS adresi)
class NewsSrc {
  final String id;
  String name;
  String url;
  bool open;
  NewsSrc(
      {required this.id,
      required this.name,
      required this.url,
      this.open = false});

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'url': url, 'open': open};

  factory NewsSrc.fromJson(Map<String, dynamic> j) => NewsSrc(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        url: (j['url'] ?? '') as String,
        open: (j['open'] ?? false) as bool,
      );
}

/// Haber kategorisi (ör. Gündem, Spor)
class NewsCat {
  final String id;
  String name;
  bool open;
  List<NewsSrc> srcs;
  NewsCat(
      {required this.id,
      required this.name,
      this.open = true,
      List<NewsSrc>? srcs})
      : srcs = srcs ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'open': open,
        'srcs': srcs.map((s) => s.toJson()).toList(),
      };

  factory NewsCat.fromJson(Map<String, dynamic> j) => NewsCat(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        open: (j['open'] ?? true) as bool,
        srcs: ((j['srcs'] as List?) ?? [])
            .map((e) => NewsSrc.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Category {
  String id;
  String? key; // hazır öğe etiketi
  String name;
  List<SubCat> subs;
  Category(
      {required this.id, this.key, required this.name, required this.subs});

  Map<String, dynamic> toJson() => {
        'id': id,
        'key': key,
        'name': name,
        'subs': subs.map((s) => s.toJson()).toList(),
      };

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as String,
        key: j['key'] as String?,
        name: j['name'] as String,
        subs: (j['subs'] as List)
            .map((e) => SubCat.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Entry {
  final String id;
  final String date; // yyyy-MM-dd
  final String sub; // alt kategori kimliği
  double value;
  Entry(
      {required this.id,
      required this.date,
      required this.sub,
      required this.value});

  Map<String, dynamic> toJson() =>
      {'id': id, 'date': date, 'sub': sub, 'value': value};

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'] as String,
        date: j['date'] as String,
        sub: j['sub'] as String,
        value: (j['value'] as num).toDouble(),
      );
}

/// Notlar: kontrol listesi maddesi
class MemoCheck {
  String t;
  bool d;
  int rm; // alarm zamanı (ms, 0 = yok)
  int nid; // alarm bildirim numarası (0 = yok)
  MemoCheck(this.t, this.d, {this.rm = 0, this.nid = 0});
  Map<String, dynamic> toJson() => {'t': t, 'd': d, if (rm > 0) 'rm': rm, if (nid != 0) 'nid': nid};
  factory MemoCheck.fromJson(Map<String, dynamic> j) => MemoCheck(
      (j['t'] ?? '').toString(), j['d'] == true,
      rm: (j['rm'] as num?)?.toInt() ?? 0, nid: (j['nid'] as num?)?.toInt() ?? 0);
}

/// Önemli günler: kişisel tarih (doğum günü, kasko, muayene, bakım...). Başlık altında gruplanır.
class ImpDate {
  final String id;
  String group; // başlık (Doğum günleri, Araç...)
  String title;
  int dateMs; // ilk / asıl tarih (gün başı, ms)
  int rep; // 0 = bir kez; aksi halde her [rep] [unit] bir
  String unit; // d gün, w hafta, m ay, y yıl
  List<int> leads; // kaç gün önce haber verilsin (0 = gününde); en fazla 3
  List<int> lt; // her hatırlatmanın saati (gün başından dakika); leads ile aynı sırada, eksikse varsayılan
  int nid; // bildirim numarası tabanı
  ImpDate(this.id,
      {this.group = '',
      this.title = '',
      required this.dateMs,
      this.rep = 1,
      this.unit = 'y',
      List<int>? leads,
      List<int>? lt,
      this.nid = 0})
      : leads = leads ?? [7, 0],
        lt = lt ?? [];

  /// k. hatırlatmanın saati (dakika): yazılmadıysa gününde 08:00, diğerleri 09:00
  int timeOf(int k) => (k < lt.length && lt[k] >= 0) ? lt[k] : (leads[k] == 0 ? 480 : 540);

  /// En fazla 3 hatırlatma: fazlaysa 3 gün önce olan düşer (yoksa ortadakiler)
  static List<int> cap3(List<int> l) {
    final s = List<int>.of(l)..sort((a, b) => b.compareTo(a));
    while (s.length > 3) {
      final i = s.indexOf(3);
      s.removeAt(i >= 0 ? i : s.length - 2);
    }
    return s;
  }

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(dateMs);

  /// Bugünden (dahil) sonraki ilk gerçekleşme; bir kez olup geçmişse null
  DateTime? nextOn(DateTime from) {
    final t0 = DateTime(from.year, from.month, from.day);
    var cur = DateTime(date.year, date.month, date.day);
    if (rep <= 0) return cur.isBefore(t0) ? null : cur;
    var n = 0;
    while (cur.isBefore(t0) && n < 4000) {
      n++;
      switch (unit) {
        case 'd':
          cur = DateTime(date.year, date.month, date.day + rep * n);
          break;
        case 'w':
          cur = DateTime(date.year, date.month, date.day + 7 * rep * n);
          break;
        case 'm':
          cur = _addMonths(date, rep * n);
          break;
        default:
          cur = _addMonths(date, 12 * rep * n);
      }
    }
    return cur;
  }

  static DateTime _addMonths(DateTime d, int months) {
    final total = d.month - 1 + months;
    final y = d.year + total ~/ 12;
    final m = total % 12 + 1;
    final last = DateTime(y, m + 1, 0).day;
    return DateTime(y, m, d.day > last ? last : d.day);
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'g': group, 'ti': title, 'dt': dateMs,
        'rp': rep, 'un': unit, 'ld': leads, 'lt': lt, 'nid': nid,
      };

  factory ImpDate.fromJson(Map<String, dynamic> j) => ImpDate(
        (j['id'] ?? '').toString(),
        group: (j['g'] ?? '').toString(),
        title: (j['ti'] ?? '').toString(),
        dateMs: (j['dt'] as num?)?.toInt() ?? 0,
        rep: (j['rp'] as num?)?.toInt() ?? 1,
        unit: (j['un'] ?? 'y').toString(),
        leads: cap3([for (final x in ((j['ld'] as List?) ?? [7, 0])) (x as num).toInt()]),
        lt: [for (final x in ((j['lt'] as List?) ?? [])) (x as num).toInt()],
        nid: (j['nid'] as num?)?.toInt() ?? 0,
      );
}

/// Bir not (Araçlar > Kişisel > Notlar): başlık, metin ya da kontrol listesi, etiket, fotoğraflar, hatırlatma
class MemoItem {
  final String id;
  String title;
  String text;
  String tag; // etiket / klasör adı (boş = etiketsiz)
  bool pinned;
  int created; // ms
  int updated; // ms
  List<String> images; // fotoğraf dosya adları (voice/ klasöründe, "memo_" ile başlar)
  List<MemoCheck> checks;
  bool isList; // kontrol listesi notu mu
  int remindMs; // hatırlatma zamanı (0 = yok)
  int nid; // bildirim numarası (0 = yok)
  bool home; // ana ekranda kendi bölümü olarak görünsün
  MemoItem(this.id,
      {this.title = '',
      this.text = '',
      this.tag = '',
      this.pinned = false,
      int? created,
      int? updated,
      List<String>? images,
      List<MemoCheck>? checks,
      this.isList = false,
      this.remindMs = 0,
      this.nid = 0,
      this.home = false})
      : created = created ?? DateTime.now().millisecondsSinceEpoch,
        updated = updated ?? DateTime.now().millisecondsSinceEpoch,
        images = images ?? [],
        checks = checks ?? [];

  bool get isEmpty =>
      title.trim().isEmpty &&
      text.trim().isEmpty &&
      images.isEmpty &&
      checks.every((c) => c.t.trim().isEmpty);

  Map<String, dynamic> toJson() => {
        'id': id,
        'ti': title,
        'tx': text,
        'tg': tag,
        'pin': pinned,
        'cr': created,
        'up': updated,
        'im': images,
        'ck': checks.map((c) => c.toJson()).toList(),
        'ls': isList,
        'rm': remindMs,
        'nid': nid,
        'hm': home,
      };

  factory MemoItem.fromJson(Map<String, dynamic> j) => MemoItem(
        (j['id'] ?? '').toString(),
        title: (j['ti'] ?? '').toString(),
        text: (j['tx'] ?? '').toString(),
        tag: (j['tg'] ?? '').toString(),
        pinned: j['pin'] == true,
        created: (j['cr'] as num?)?.toInt(),
        updated: (j['up'] as num?)?.toInt(),
        images: [for (final x in ((j['im'] as List?) ?? [])) x.toString()],
        checks: ((j['ck'] as List?) ?? [])
            .map((e) => MemoCheck.fromJson(e as Map<String, dynamic>))
            .toList(),
        isList: j['ls'] == true,
        remindMs: (j['rm'] as num?)?.toInt() ?? 0,
        nid: (j['nid'] as num?)?.toInt() ?? 0,
        home: j['hm'] == true,
      );
}

/// Yapılacaklar listesindeki bir madde
class Todo {
  final String id;
  String text;
  bool done;
  final int created; // sıralama için (milisaniye)
  int nid; // bildirim numarası (0 = yok)
  int remindMs; // hatırlatma zamanı (0 = yok)
  int remindEvery; // tekrar aralığı (dakika, 0 = tek sefer)
  int remindCount; // toplam kaç kez bildirilecek
  String voice; // ses kaydı dosya adı ('' = yok)
  String day; // yapılacağı gün (yyyy-MM-dd)
  Todo(
      {required this.id,
      required this.text,
      this.done = false,
      required this.created,
      this.nid = 0,
      this.remindMs = 0,
      this.remindEvery = 0,
      this.remindCount = 1,
      this.voice = '',
      this.day = ''});

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'text': text,
        'voice': voice,
        'done': done,
        'created': created,
        'nid': nid,
        'rms': remindMs,
        'rev': remindEvery,
        'rct': remindCount,
      };

  factory Todo.fromJson(Map<String, dynamic> j) => Todo(
        id: j['id'] as String,
        text: j['text'] as String,
        done: (j['done'] ?? false) as bool,
        created: (j['created'] ?? 0) as int,
        nid: (j['nid'] ?? 0) as int,
        remindMs: (j['rms'] ?? 0) as int,
        remindEvery: (j['rev'] ?? 0) as int,
        remindCount: (j['rct'] ?? 1) as int,
        voice: (j['voice'] ?? '') as String,
        day: (j['day'] ?? '') as String,
      );
}

/// Hatırlatıcı: kind = once (tek sefer) | interval (aralıklı) | daily (her gün) | repeat (tarihli tekrar)
class Reminder {
  final String id;
  int nid; // bildirim numarası
  String text;
  bool enabled;
  String kind;
  int startMs; // once / interval için başlangıç
  int every; // interval: dakika
  int count; // interval: kaç kez
  int hour; // daily / repeat: saat
  int minute; // daily / repeat: dakika
  // repeat (tarihli tekrar: araç muayenesi, sigorta gibi): her [rep] [unit] bir
  int rep; // kaç birimde bir
  String unit; // d = gün, w = hafta, m = ay, y = yıl
  int early; // kaç gün önceden de haber ver (0 = yalnız o gün)
  Reminder({
    required this.id,
    required this.nid,
    required this.text,
    this.enabled = true,
    this.kind = 'once',
    this.startMs = 0,
    this.every = 15,
    this.count = 1,
    this.hour = 9,
    this.minute = 0,
    this.rep = 1,
    this.unit = 'y',
    this.early = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nid': nid,
        'text': text,
        'on': enabled,
        'kind': kind,
        'start': startMs,
        'every': every,
        'count': count,
        'h': hour,
        'm': minute,
        'rep': rep,
        'unit': unit,
        'early': early,
      };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
        id: j['id'] as String,
        nid: (j['nid'] ?? 0) as int,
        text: (j['text'] ?? '') as String,
        enabled: (j['on'] ?? true) as bool,
        kind: (j['kind'] ?? 'once') as String,
        startMs: (j['start'] ?? 0) as int,
        every: (j['every'] ?? 15) as int,
        count: (j['count'] ?? 1) as int,
        hour: (j['h'] ?? 9) as int,
        minute: (j['m'] ?? 0) as int,
        rep: (j['rep'] ?? 1) as int,
        unit: (j['unit'] ?? 'y') as String,
        early: (j['early'] ?? 0) as int,
      );
}

/// Ana ekrandaki serbest satır: başlık + serbest metin (o güne ait)
class FreeRow {
  final String id;
  String date; // yyyy-MM-dd
  String title;
  String text;
  int nid; // bildirim numarası (0 = yok)
  int remindMs; // hatırlatma zamanı (0 = yok)
  FreeRow(
      {required this.id,
      required this.date,
      required this.title,
      this.text = '',
      this.nid = 0,
      this.remindMs = 0});

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'text': text,
        'nid': nid,
        'rms': remindMs,
      };

  factory FreeRow.fromJson(Map<String, dynamic> j) => FreeRow(
        id: j['id'] as String,
        date: j['date'] as String,
        title: (j['title'] ?? '') as String,
        text: (j['text'] ?? '') as String,
        nid: (j['nid'] ?? 0) as int,
        remindMs: (j['rms'] ?? 0) as int,
      );
}

/// Bir hatırlatıcının planlanan bildirim zamanları (şimdiden sonrakiler)
List<DateTime> reminderTimes(Reminder r, DateTime now) {
  final out = <DateTime>[];
  if (r.kind == 'daily') {
    for (var d = 0; d < 14; d++) {
      final t = DateTime(now.year, now.month, now.day + d, r.hour, r.minute);
      if (t.isAfter(now)) out.add(t);
    }
  } else if (r.kind == 'interval') {
    final start = DateTime.fromMillisecondsSinceEpoch(r.startMs);
    // count = 0: sınırsız; önümüzdeki 24 tekrar kurulur, uygulama açıldıkça yenilenir
    if (r.count <= 0) {
      for (var k = 0; k < 100000 && out.length < 24; k++) {
        final t = start.add(Duration(minutes: r.every * k));
        if (t.isAfter(now)) out.add(t);
      }
    } else {
      for (var k = 0; k < r.count && k < 99; k++) {
        final t = start.add(Duration(minutes: r.every * k));
        if (t.isAfter(now)) out.add(t);
      }
    }
  } else if (r.kind == 'repeat') {
    out.addAll(repeatTimes(r, now));
  } else {
    final t = DateTime.fromMillisecondsSinceEpoch(r.startMs);
    if (t.isAfter(now)) out.add(t);
  }
  return out;
}

/// Tarihli tekrar: k. oluşum tarihi (ay/yıl eklerken ayın son gününe taşmaz)
DateTime repeatOccurrence(Reminder r, int k) {
  final st = DateTime.fromMillisecondsSinceEpoch(r.startMs);
  final n = (r.rep < 1 ? 1 : r.rep) * k;
  switch (r.unit) {
    case 'd':
      return DateTime(st.year, st.month, st.day + n, r.hour, r.minute);
    case 'w':
      return DateTime(st.year, st.month, st.day + 7 * n, r.hour, r.minute);
    default:
      final months = r.unit == 'y' ? 12 * n : n;
      final total = st.year * 12 + (st.month - 1) + months;
      final y = total ~/ 12;
      final m = total % 12 + 1;
      final last = DateTime(y, m + 1, 0).day;
      return DateTime(y, m, st.day > last ? last : st.day, r.hour, r.minute);
  }
}

/// Tarihli tekrar: önümüzdeki bildirim zamanları (varsa "kaç gün önce" uyarısıyla)
List<DateTime> repeatTimes(Reminder r, DateTime now) {
  final out = <DateTime>[];
  for (var k = 0; k < 400 && out.length < 24; k++) {
    final d = repeatOccurrence(r, k);
    if (r.early > 0) {
      final e = DateTime(d.year, d.month, d.day - r.early, r.hour, r.minute);
      if (e.isAfter(now)) out.add(e);
    }
    if (d.isAfter(now)) out.add(d);
  }
  out.sort();
  return out.length > 24 ? out.sublist(0, 24) : out;
}

/// Tek seferlik / aralıklı hatırlatıcı bitti mi? (her gün olanlar bitmez)
bool reminderFinished(Reminder r) {
  if (r.kind == 'daily' || r.kind == 'repeat') return false;
  return reminderTimes(r, DateTime.now()).isEmpty;
}

/// Yapılacak maddesinin planlanan bildirim zamanları
List<DateTime> todoRemindTimes(Todo t, DateTime now) {
  final out = <DateTime>[];
  if (t.remindMs <= 0) return out;
  final start = DateTime.fromMillisecondsSinceEpoch(t.remindMs);
  final n = t.remindEvery > 0 ? t.remindCount : 1;
  for (var k = 0; k < n; k++) {
    final x = start.add(Duration(minutes: t.remindEvery * k));
    if (x.isAfter(now)) out.add(x);
  }
  return out;
}

/// Alt kategori düzenleme penceresinden dönen taslak
class SubDraft {
  String name;
  String unit;
  bool routine;
  double? goal;
  bool isMax;
  bool summable;
  bool check; // 1.25.99: hedef yok, sadece yapıldı
  Set<int> days;
  SubDraft({
    this.name = '',
    this.unit = '',
    this.routine = false,
    this.goal,
    this.isMax = false,
    this.summable = true,
    this.check = false,
    Set<int>? days,
  }) : days = days ?? {1, 2, 3, 4, 5, 6, 7};

  factory SubDraft.from(SubCat s) => SubDraft(
        name: s.name,
        unit: s.unit,
        routine: s.routine,
        goal: s.goal,
        isMax: s.isMax,
        summable: s.summable,
        check: s.check,
        days: Set<int>.from(s.days),
      );
}

// ---------- Depo ----------

class AppStore extends ChangeNotifier {
  List<Category> cats = [];
  List<Entry> entries = [];
  List<Todo> todos = [];
  List<Reminder> reminders = [];
  List<FreeRow> freeRows = [];
  int nextNid = 1000; // bildirim numarası sayacı
  Map<String, String> notes = {}; // tarih -> günün notu
  Map<String, List<String>> voices = {}; // tarih -> ses kaydı dosya adları
  Map<String, List<String>> photos = {}; // 1.25.106: tarih -> günlük fotoğraf dosya adları (voice/ klasöründe, yedeğe girer)
  ThemeMode themeMode = ThemeMode.system;
  int accent = 0;
  String lang = 'tr'; // 'tr' veya 'en'
  bool seenIntro = false;
  int lastBuild = 0; // en son açılan sürüm numarası (güncelleme tespiti için)
  bool _updateNotice = false; // bu açılışta "güncellendi" penceresi gösterilsin mi

  // Ana ekrandaki satır sırası (alt kategori kimlikleri; kullanıcı sürükleyerek değiştirir)
  List<String> homeOrder = [];

  // Uygulama kilidi (şifre): sadece tuzlu özet saklanır
  String? lockSalt;
  String? lockHash;
  String lockHint = '';
  bool locked = false; // çalışma anında: şu an kilitli mi

  // Özlü sözler ayarları
  bool quotesOn = true;
  Set<String> quoteKinds = {'motivation'}; // motivation, ayet, hadis, custom
  int quoteHours = 24; // 0 = her açılışta yeni söz, 24 = günde bir ...
  List<String> customQuotes = [];
  int _quoteBump = 0; // "sonraki söz" için
  int _hiddenSlot = -1; // kartı kapatınca o dilim boyunca gizlenir
  final int _openSeed = DateTime.now().millisecondsSinceEpoch;

  /// Kayıt alanı açılamazsa ekranda uyarı olarak gösterilir
  String? storageError;

  File? _file; // telefondaki veri dosyası
  bool _writing = false;
  bool _dirty = false;
  int _seq = 0;

  // ----- Açılış ekranındaki söz: art arda aynı söz gelmesin -----
  int _splashLast = -1;

  Future<void> loadSplashLast() async {
    try {
      final d = await _baseDir().timeout(const Duration(seconds: 2));
      final f = File('${d.path}/splash_last.txt');
      if (await f.exists()) {
        _splashLast = int.tryParse((await f.readAsString()).trim()) ?? -1;
      }
    } catch (_) {}
  }

  /// 0..n-1 arasında rastgele bir sıra seçer (öncekinden farklı) ve kaydeder
  int pickSplashQuote(int n) {
    if (n <= 0) return 0;
    var i = Random().nextInt(n);
    if (n > 1 && i == _splashLast) i = (i + 1) % n;
    _splashLast = i;
    _baseDir().then((d) {
      try {
        File('${d.path}/splash_last.txt').writeAsStringSync('$i');
      } catch (_) {}
    }).catchError((_) {});
    return i;
  }

  // ----- Hava durumu ayarları -----
  bool wxOn = false;
  String wxCity = '';
  double? wxLat;
  double? wxLon;
  String wxProvider = 'om'; // om, ecmwf, icon, gfs, met, mgm, owm
  String wxOwmKey = ''; // OpenWeatherMap anahtarı (kullanıcı kendi yazar)
  bool wxGps = false; // true: telefonun konumu kullanılır

  void setWxProvider(String p) {
    wxProvider = p;
    _commit();
  }

  void setWxOwmKey(String k) {
    wxOwmKey = k.trim();
    _commit();
  }

  void setWxGps(bool v) {
    wxGps = v;
    if (v) wxOn = true;
    _commit();
  }

  /// Telefonun konumu bulununca kaydedilir (ekranı yenilemez)
  void setWxPos(double lat, double lon) {
    wxLat = lat;
    wxLon = lon;
    _persist();
  }

  List<WxFav> wxFavs = [];
  int wxSel = -1; // seçili yer: -1 = Konumum, 0.. = favori yer (ana ekran da bunu kullanır)
  List<String> wxSecOrder = []; // hava durumu bölümlerinin sırası (boşsa hazır sıra)

  void setWxSel(int i) {
    wxSel = (i >= 0 && i < wxFavs.length) ? i : -1;
    _commit();
  }

  void setWxSecOrder(List<String> ids) {
    wxSecOrder = ids;
    _commit();
  }

  // Araçlar menüsü sırası (boşsa hazır sıra)
  List<String> toolOrder = [];
  List<String> toolGroupOrder = [];

  void setToolOrder(List<String> ids) {
    toolOrder = ids;
    _commit();
  }

  void setToolGroupOrder(List<String> ids) {
    toolGroupOrder = ids;
    _commit();
  }

  void addWxFav(String name, double lat, double lon) {
    if (wxFavs.any((f) => f.name == name)) return;
    wxFavs.add(WxFav(name, lat, lon));
    _commit();
  }

  void removeWxFav(int i) {
    if (i < 0 || i >= wxFavs.length) return;
    wxFavs.removeAt(i);
    if (wxSel == i) {
      wxSel = -1;
    } else if (wxSel > i) {
      wxSel -= 1;
    }
    _commit();
  }

  void setWxOn(bool v) {
    wxOn = v;
    _commit();
  }

  void setWeatherCity(String name, double lat, double lon) {
    wxCity = name;
    wxLat = lat;
    wxLon = lon;
    wxOn = true;
    wxGps = false;
    _commit();
  }

  // ----- Müzik, radyo ve podcast -----

  List<Playlist> playlists = [];
  List<RadioCat> radCats = [];
  // Listeden kaldırılsa bile favori kalan radyo / podcast'ler
  List<Station> radFavKeep = [];
  List<Podcast> podFavKeep = [];
  bool _radLoaded = false;
  List<PodCat> podCats = [];
  List<NewsCat> newsCats = [];

  // ----- Online müzik (Jamendo / Audius) -----
  String jamendoKey = '';
  List<OnTrack> onFavs = [];

  void setJamendoKey(String k) {
    jamendoKey = k.trim();
    _commit();
  }

  bool isOnFav(String id) => onFavs.any((t) => t.id == id);

  void toggleOnFav(OnTrack t) {
    final i = onFavs.indexWhere((x) => x.id == t.id);
    if (i >= 0) {
      onFavs.removeAt(i);
    } else {
      onFavs.insert(0, t);
    }
    _commit();
  }

  // ----- Ders çalışma -----
  List<StudyCard> studyCards = []; // kullanıcı kartları
  List<StudyTopicUser> studyTopics = []; // kullanıcı konuları
  Map<String, List<int>> studySt = {}; // kart kimliği -> [kutu, tekrar zamanı (ms)]
  Set<String> studyHid = {}; // gizlenen hazır kartlar
  String studyTab = 'lgs';
  Set<String> studyRev = {}; // tekrar listesine eklenen hazır bilgi kimlikleri
  Set<String> studyPk = {}; // yüklü ders kimlikleri (LGS / dil paketi)
  Set<String> studyAsked = {}; // paket sorusu sorulan gruplar ('lgs', 'dil')
  List<StudyNote> studyNotes = [];
  List<StudyRec> studyRecs = [];
  List<StudyPlan> studyPlan = [];
  // 1.25.85: çalışma programları; her zaman en az bir program vardır (id '' = ana program)
  List<StudyProg> studyProgs = [StudyProg('', 'Ana program')];
  String studyProgSel = ''; // seçili programın kimliği

  static const studyAllSubjects = [
    'lgs_tr',
    'lgs_mat',
    'lgs_fen',
    'lgs_ink',
    'lgs_din',
    'lgs_ing',
    'dil_en'
  ];

  static const studyDays = [1, 3, 7, 14];

  int studyBox(String id) => studySt[id]?[0] ?? 0;
  int studyDue(String id) => studySt[id]?[1] ?? 0;

  /// Şimdi tekrar edilmesi gereken mi (yeni kartlar da dahil)
  bool studyIsDue(String id) =>
      studyDue(id) <= DateTime.now().millisecondsSinceEpoch;

  void studyKnow(String id) {
    final box = (studyBox(id) + 1).clamp(1, studyDays.length);
    final n = DateTime.now();
    final due = DateTime(n.year, n.month, n.day + studyDays[box - 1])
        .millisecondsSinceEpoch;
    studySt[id] = [box, due];
    _commit();
  }

  void studyForget(String id) {
    studySt[id] = [0, 0];
    _commit();
  }

  bool studyInRev(String id) => studyRev.contains(id);

  void studyToggleRev(String id) {
    if (!studyRev.remove(id)) studyRev.add(id);
    _commit();
  }

  void studyAddRev(Iterable<String> ids) {
    studyRev.addAll(ids);
    _commit();
  }

  void studyRemoveRev(String id) {
    studyRev.remove(id);
    studySt.remove(id);
    _commit();
  }

  void studyAsk(String group) {
    studyAsked.add(group);
    _commit();
  }

  void studyInstall(Iterable<String> subjIds) {
    studyPk.addAll(subjIds);
    _commit();
  }

  /// Dersi kaldırır; kullanıcının kartları, notları ve ses kayıtları kalır
  void studyUninstall(Iterable<String> subjIds) {
    studyPk.removeAll(subjIds);
    _commit();
  }

  StudyNote addStudyNote(String topic, String text, {String title = ''}) {
    final n = StudyNote(newId(), topic, text.trim(),
        DateTime.now().millisecondsSinceEpoch, title.trim());
    studyNotes.add(n);
    _commit();
    return n;
  }

  void editStudyNote(String id, String text, {String? title}) {
    for (final n in studyNotes) {
      if (n.id == id) {
        n.text = text.trim();
        if (title != null) n.title = title.trim();
      }
    }
    _commit();
  }

  void deleteStudyNote(String id) {
    studyNotes.removeWhere((n) => n.id == id);
    _commit();
  }

  void addStudyRec(String topic, String file) {
    studyRecs.add(StudyRec(newId(), topic, file));
    _commit();
  }

  void deleteStudyRec(String id) {
    final r = studyRecs.where((x) => x.id == id).toList();
    studyRecs.removeWhere((x) => x.id == id);
    _commit();
    for (final x in r) {
      () async {
        try {
          final d = await voiceDir();
          final f = File('${d.path}/${x.file}');
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }();
    }
  }

  StudyPlan addStudyPlan(
      int day, String subj, int sh, int sm, int eh, int em, bool remind,
      {String? prog, String topic = ''}) {
    final p = StudyPlan(newId(), day, subj.trim(), sh, sm, eh, em, remind,
        remind ? newNid() : 0, prog ?? studyProgSel, topic.trim());
    studyPlan.add(p);
    _commit();
    return p;
  }

  /// Seçili program (liste boş kalmaz; seçili kayıp ise ilki)
  StudyProg get studyProg {
    for (final g in studyProgs) {
      if (g.id == studyProgSel) return g;
    }
    return studyProgs.first;
  }

  /// Programın dersleri
  List<StudyPlan> studyPlanOf(String prog) =>
      studyPlan.where((r) => r.prog == prog).toList();

  StudyProg addStudyProg(String name) {
    final g = StudyProg(newId(), name.trim().isEmpty ? 'Program' : name.trim());
    studyProgs.add(g);
    studyProgSel = g.id;
    _commit();
    return g;
  }

  /// Programın saat aralığı ve gün kapsamı
  void setStudyProgCfg(String id, {int? h0, int? h1, int? dm, String? note}) {
    for (final g in studyProgs) {
      if (g.id != id) continue;
      if (note != null) g.note = note;
      if (h0 != null) g.h0 = h0;
      if (h1 != null) g.h1 = h1;
      if (dm != null) g.dm = dm;
    }
    _commit();
  }

  void renameStudyProg(String id, String name) {
    for (final g in studyProgs) {
      if (g.id == id && name.trim().isNotEmpty) g.name = name.trim();
    }
    _commit();
  }

  /// Programı ve derslerini siler (en az bir program kalır). Bildirimleri çağıran iptal eder.
  void deleteStudyProg(String id) {
    if (studyProgs.length <= 1) return;
    studyProgs.removeWhere((g) => g.id == id);
    studyPlan.removeWhere((r) => r.prog == id);
    if (studyProgSel == id) studyProgSel = studyProgs.first.id;
    _commit();
  }

  void setStudyProgSel(String id) {
    studyProgSel = id;
    _commit();
  }

  void updateStudyPlan(StudyPlan p,
      {int? day,
      String? subj,
      int? sh,
      int? sm,
      int? eh,
      int? em,
      bool? remind,
      String? topic}) {
    if (topic != null) p.topic = topic.trim();
    if (day != null) p.day = day;
    if (subj != null) p.subj = subj.trim();
    if (sh != null) p.sh = sh;
    if (sm != null) p.sm = sm;
    if (eh != null) p.eh = eh;
    if (em != null) p.em = em;
    if (remind != null) p.remind = remind;
    if (p.remind && p.nid == 0) p.nid = newNid();
    _commit();
  }

  void deleteStudyPlan(String id) {
    studyPlan.removeWhere((p) => p.id == id);
    _commit();
  }

  void setStudyTab(String t) {
    studyTab = t;
    _commit();
  }

  StudyCard addStudyCard(String topic, String front, String exp, String ex) {
    final c = StudyCard(newId(), topic, front.trim(), exp.trim(), ex.trim());
    studyCards.add(c);
    _commit();
    return c;
  }

  void editStudyCard(String id, String front, String exp, String ex) {
    for (final c in studyCards) {
      if (c.id == id) {
        c.front = front.trim();
        c.exp = exp.trim();
        c.ex = ex.trim();
      }
    }
    _commit();
  }

  /// Hazır kartı düzenleyince kullanıcı kopyası oluşur, hazır olan gizlenir
  StudyCard editBuiltinCard(
      String id, String topic, String front, String exp, String ex) {
    final c = StudyCard(newId(), topic, front.trim(), exp.trim(), ex.trim());
    studyCards.add(c);
    studyHid.add(id);
    final old = studySt.remove(id);
    if (old != null) studySt[c.id] = old;
    _commit();
    return c;
  }

  void deleteStudyCard(String id) {
    final before = studyCards.length;
    studyCards.removeWhere((c) => c.id == id);
    if (studyCards.length == before) studyHid.add(id); // hazır kart
    studySt.remove(id);
    _commit();
  }

  void restoreStudyHidden(String topicPrefix) {
    studyHid.removeWhere((h) => h.startsWith('$topicPrefix#'));
    _commit();
  }

  StudyTopicUser addStudyTopic(String subj, String name) {
    final t = StudyTopicUser('u:${newId()}', subj, name.trim());
    studyTopics.add(t);
    _commit();
    return t;
  }

  void renameStudyTopic(String id, String name) {
    for (final t in studyTopics) {
      if (t.id == id) t.name = name.trim();
    }
    _commit();
  }

  void deleteStudyTopic(String id) {
    studyTopics.removeWhere((t) => t.id == id);
    for (final c in studyCards.where((c) => c.topic == id)) {
      studySt.remove(c.id);
    }
    studyCards.removeWhere((c) => c.topic == id);
    studyNotes.removeWhere((n) => n.topic == id);
    for (final r in studyRecs.where((r) => r.topic == id).toList()) {
      deleteStudyRec(r.id);
    }
    _commit();
  }

  // ----- Zamanlama: alarm ve başlatıcı -----
  List<AlarmItem> alarms = [];
  List<LaunchItem> launchers = [];

  AlarmItem addAlarm(int h, int m, Set<int> days, String label,
      {int iv = 0, int eh = 22, int em = 0, int at = 0}) {
    final a = AlarmItem(newId(), h, m, days, label.trim(), true, newNid(),
        iv: iv, eh: eh, em: em, at: at);
    alarms.add(a);
    _commit();
    return a;
  }

  void touchAlarm() => _commit();

  void deleteAlarm(String id) {
    alarms.removeWhere((a) => a.id == id);
    _commit();
  }

  LaunchItem addLauncher(int h, int m, Set<int> days, String kind, String ref,
      String label) {
    final a =
        LaunchItem(newId(), h, m, days, kind, ref, label.trim(), true, newNid());
    launchers.add(a);
    _commit();
    return a;
  }

  void touchLauncher() => _commit();

  // ----- Kısayollar (uygulama başlatma) -----
  List<AppShortcut> shortcuts = [];

  bool hasShortcut(String pkg) => shortcuts.any((x) => x.pkg == pkg);

  void addShortcut(String name, String pkg) {
    if (hasShortcut(pkg)) return;
    shortcuts.add(AppShortcut(newId(), name, pkg));
    _commit();
  }

  /// Kısayolun yerini değiştirir (sürükle-bırak)
  void moveShortcut(int from, int to) {
    if (from == to || from < 0 || to < 0) return;
    if (from >= shortcuts.length || to >= shortcuts.length) return;
    final x = shortcuts.removeAt(from);
    shortcuts.insert(to, x);
    _commit();
  }

  /// Kısayolu siler; ona bağlı otomatik başlatmalar da silinir
  List<LaunchItem> removeShortcut(String id) {
    final sc = shortcuts.where((x) => x.id == id).toList();
    shortcuts.removeWhere((x) => x.id == id);
    final gone = <LaunchItem>[];
    for (final x in sc) {
      gone.addAll(launchers.where((l) => l.kind == 'app' && l.ref == x.pkg));
    }
    launchers.removeWhere((l) => gone.contains(l));
    _commit();
    return gone;
  }

  void deleteLauncher(String id) {
    launchers.removeWhere((a) => a.id == id);
    _commit();
  }

  // ----- Meditasyon -----
  List<MedSession> medLog = [];
  bool medSound = true; // nefes sesleri ve gong
  bool medVibe = false; // nefeste titreşim

  MedSession addMed(double minutes, {String note = ''}) {
    final m = MedSession(
        newId(), DateTime.now().millisecondsSinceEpoch, minutes, note);
    medLog.insert(0, m);
    _commit();
    return m;
  }

  void setMedNote(String id, String note) {
    for (final m in medLog) {
      if (m.id == id) m.note = note.trim();
    }
    _commit();
  }

  void deleteMed(String id) {
    medLog.removeWhere((m) => m.id == id);
    _commit();
  }

  void restoreMed(MedSession m) {
    if (medLog.every((x) => x.id != m.id)) {
      medLog.add(m);
      medLog.sort((a, b) => b.ms.compareTo(a.ms));
      _commit();
    }
  }

  void setMedSound(bool v) {
    medSound = v;
    _commit();
  }

  // Pomodoro ayarları (dakika) ve süre bitiş uyarıları
  int pomoWork = 25;
  int pomoShort = 5;
  int pomoLong = 15;
  bool pomoSound = true; // süre bitince gong
  bool pomoVibe = true; // süre bitince titreşim

  void setPomo({int? work, int? short, int? long}) {
    if (work != null) pomoWork = work.clamp(1, 240).toInt();
    if (short != null) pomoShort = short.clamp(1, 120).toInt();
    if (long != null) pomoLong = long.clamp(1, 240).toInt();
    _commit();
  }

  void setPomoSound(bool v) {
    pomoSound = v;
    _commit();
  }

  void setPomoVibe(bool v) {
    pomoVibe = v;
    _commit();
  }

  void setMedVibe(bool v) {
    medVibe = v;
    _commit();
  }

  // ----- Araçlar -----
  Map<String, String> toolLinks = {}; // araç -> bağlı rutin (alt kategori) kimliği
  int zikirCount = 0;
  int zikirTarget = 33;
  int sleepStart = 0; // "Yattım" zamanı (ms), 0 = kapalı
  int glassMl = 250; // su sayacında bir bardak (ml)

  void setToolLink(String tool, String? subId) {
    if (subId == null || subId.isEmpty) {
      toolLinks.remove(tool);
    } else {
      toolLinks[tool] = subId;
    }
    _persist();
  }

  void setZikir(int count, {int? target}) {
    zikirCount = count;
    if (target != null) zikirTarget = target;
    _persist();
  }

  void setSleepStart(int ms) {
    sleepStart = ms;
    _persist();
  }

  void setGlassMl(int ml) {
    glassMl = ml;
    _commit();
  }

  NewsCat? newsCatById(String id) {
    for (final c in newsCats) {
      if (c.id == id) return c;
    }
    return null;
  }

  void addNewsCat(String name) {
    newsCats.add(NewsCat(id: newId(), name: name));
    _commit();
  }

  void renameNewsCat(String id, String name) {
    newsCatById(id)?.name = name;
    _commit();
  }

  bool removeNewsCat(String id) {
    if (newsCats.length < 2) return false;
    final c = newsCatById(id);
    if (c == null) return false;
    newsCats.removeWhere((x) => x.id == id);
    newsCats.first.srcs.addAll(c.srcs);
    _commit();
    return true;
  }

  void toggleNewsCat(String id) {
    final c = newsCatById(id);
    if (c == null) return;
    c.open = !c.open;
    _commit();
  }

  void toggleNewsSrc(String id) {
    for (final c in newsCats) {
      for (final s in c.srcs) {
        if (s.id == id) s.open = !s.open;
      }
    }
    _commit();
  }

  /// Kaynak ekler (id null) ya da düzenler / başka kategoriye taşır
  void saveNewsSrc(String catId, String? id, String name, String url) {
    if (id == null) {
      newsCatById(catId)?.srcs.add(NewsSrc(id: newId(), name: name, url: url));
    } else {
      NewsSrc? found;
      for (final c in newsCats) {
        final i = c.srcs.indexWhere((s) => s.id == id);
        if (i >= 0) {
          found = c.srcs[i];
          if (c.id != catId) c.srcs.removeAt(i);
          break;
        }
      }
      if (found != null) {
        found.name = name;
        found.url = url;
        final t = newsCatById(catId);
        if (t != null && !t.srcs.any((s) => s.id == id)) t.srcs.add(found);
      }
    }
    _commit();
  }

  void removeNewsSrc(String id) {
    for (final c in newsCats) {
      c.srcs.removeWhere((s) => s.id == id);
    }
    _commit();
  }

  void moveNewsSrc(String catId, int from, int to) {
    final c = newsCatById(catId);
    if (c == null || from < 0 || from >= c.srcs.length) return;
    final s = c.srcs.removeAt(from);
    c.srcs.insert(to.clamp(0, c.srcs.length).toInt(), s);
    _commit();
  }
  List<Podcast> get podcasts => [for (final c in podCats) ...c.pods];
  Map<String, int> epPos = {}; // podcast bölümü -> kaldığı yer (ms)
  Set<String> epDone = {}; // bitirilen bölümler
  int repeatMode = 0; // 0 kapalı, 1 sürekli tekrar (liste), 2 tek parça tekrar
  bool shuffleOn = false; // karışık çalma
  double ttsRate = 0.5; // haber okuma hızı
  String ttsVoice = ''; // seçilen ses ("ad|dil"), boş = varsayılan
  int newsN = 0; // "Oku": her kaynaktan okunacak haber sayısı (0 = hepsi)

  /// Radyo kategorileri hiç yoksa (ilk kurulum) hazır listeyi kurar
  void _mediaDefaults() {
    if (newsCats.isEmpty) {
      newsCats = [
        NewsCat(id: newId(), name: tx('Gündem'), srcs: [
          NewsSrc(
              id: newId(),
              name: 'TRT Haber',
              url: 'https://www.trthaber.com/sondakika_articles.rss'),
          NewsSrc(
              id: newId(),
              name: 'BBC Türkçe',
              url: 'https://feeds.bbci.co.uk/turkce/rss.xml'),
          NewsSrc(
              id: newId(),
              name: 'DW Türkçe',
              url: 'https://rss.dw.com/rdf/rss-tur-all'),
          NewsSrc(
              id: newId(),
              name: 'Anadolu Ajansı',
              url: 'https://www.aa.com.tr/tr/rss/default?cat=guncel'),
        ]),
      ];
    }
    if (!evtCat) {
      evtCat = true;
      if (!newsCats.any((c) => c.name == 'Etkinlikler' || c.name == tx('Etkinlikler'))) {
        newsCats.add(NewsCat(id: newId(), name: tx('Etkinlikler')));
      }
    }
    if (podCats.isEmpty) {
      podCats = [
        PodCat(id: newId(), name: tx('Genel')),
        PodCat(id: newId(), name: tx('Haber')),
      ];
    }
    if (_radLoaded && radCats.isNotEmpty) return;
    radCats = [
      RadioCat(id: newId(), name: tx('Genel'), stations: [
        Station(
            id: newId(),
            name: 'SomaFM Groove Salad',
            url: 'https://ice1.somafm.com/groovesalad-128-mp3'),
        Station(
            id: newId(),
            name: 'BBC World Service',
            url: 'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service'),
      ]),
      RadioCat(id: newId(), name: tx('Haber')),
    ];
  }

  /// Şarkı dosyalarının tutulduğu klasör (uygulamanın kendi alanı)
  Future<Directory> musicDir() async {
    final base = await _baseDir();
    final d = Directory('${base.path}/music');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  void setRepeat(int m) {
    repeatMode = m.clamp(0, 2).toInt();
    _commit();
  }

  void setTts({double? rate, String? voice, int? n}) {
    if (rate != null) ttsRate = rate.clamp(0.2, 1.0).toDouble();
    if (voice != null) ttsVoice = voice;
    if (n != null) newsN = n;
    _commit();
  }

  void setShuffle(bool v) {
    shuffleOn = v;
    _commit();
  }

  // --- oynatma listeleri ---
  Playlist? playlistById(String id) {
    for (final p in playlists) {
      if (p.id == id) return p;
    }
    return null;
  }

  void addPlaylist(String name) {
    playlists.add(Playlist(id: newId(), name: name));
    _commit();
  }

  void renamePlaylist(String id, String name) {
    playlistById(id)?.name = name;
    _commit();
  }

  void removePlaylist(String id) {
    final p = playlistById(id);
    if (p == null) return;
    for (final s in p.songs) {
      try {
        File(s.path).deleteSync();
      } catch (_) {}
    }
    playlists.removeWhere((x) => x.id == id);
    _commit();
  }

  void togglePlaylist(String id) {
    final p = playlistById(id);
    if (p == null) return;
    p.open = !p.open;
    _commit();
  }

  void addSong(String plId, String title, String path) {
    playlistById(plId)?.songs.add(Song(id: newId(), title: title, path: path));
    _commit();
  }

  void removeSong(String plId, String songId) {
    final p = playlistById(plId);
    if (p == null) return;
    final i = p.songs.indexWhere((s) => s.id == songId);
    if (i < 0) return;
    final s = p.songs.removeAt(i);
    // Dosya hemen silinmez: "Geri al" için 8 saniye beklenir
    _songTimers[s.id]?.cancel();
    _songTimers[s.id] = Timer(const Duration(seconds: 8), () {
      _songTimers.remove(s.id);
      try {
        File(s.path).deleteSync();
      } catch (_) {}
    });
    _commit();
  }

  final Map<String, Timer> _songTimers = {};

  /// Silinen şarkıyı yerine geri koyar (dosya henüz silinmediyse)
  void restoreSong(String plId, Song s, int index) {
    final p = playlistById(plId);
    if (p == null) return;
    _songTimers.remove(s.id)?.cancel();
    if (p.songs.any((x) => x.id == s.id)) return;
    p.songs.insert(index.clamp(0, p.songs.length).toInt(), s);
    _commit();
  }

  void movePlaylist(int from, int to) {
    if (from < 0 || from >= playlists.length) return;
    final x = playlists.removeAt(from);
    playlists.insert(to.clamp(0, playlists.length).toInt(), x);
    _commit();
  }

  void moveRadCat(int from, int to) {
    if (from < 0 || from >= radCats.length) return;
    final x = radCats.removeAt(from);
    radCats.insert(to.clamp(0, radCats.length).toInt(), x);
    _commit();
  }

  void movePodCat(int from, int to) {
    if (from < 0 || from >= podCats.length) return;
    final x = podCats.removeAt(from);
    podCats.insert(to.clamp(0, podCats.length).toInt(), x);
    _commit();
  }

  void moveNewsCat(int from, int to) {
    if (from < 0 || from >= newsCats.length) return;
    final x = newsCats.removeAt(from);
    newsCats.insert(to.clamp(0, newsCats.length).toInt(), x);
    _commit();
  }

  void restoreStation(String catId, Station s, int index) {
    final c = radCatById(catId) ?? (radCats.isEmpty ? null : radCats.first);
    if (c == null || c.stations.any((x) => x.id == s.id)) return;
    radFavKeep.removeWhere((x) => x.id == s.id);
    c.stations.insert(index.clamp(0, c.stations.length).toInt(), s);
    _commit();
  }

  void restorePodcast(String catId, Podcast p, int index) {
    final c = podCatById(catId) ?? (podCats.isEmpty ? null : podCats.first);
    if (c == null || podcasts.any((x) => x.id == p.id)) return;
    podFavKeep.removeWhere((x) => x.id == p.id);
    c.pods.insert(index.clamp(0, c.pods.length).toInt(), p);
    _commit();
  }

  void restoreNewsSrc(String catId, NewsSrc s, int index) {
    final c = newsCatById(catId) ?? (newsCats.isEmpty ? null : newsCats.first);
    if (c == null || c.srcs.any((x) => x.id == s.id)) return;
    c.srcs.insert(index.clamp(0, c.srcs.length).toInt(), s);
    _commit();
  }

  void renamePodcast(String id, String title) {
    for (final p in podcasts) {
      if (p.id == id) p.title = title;
    }
    _commit();
  }


  void renameSong(String plId, String songId, String title) {
    final p = playlistById(plId);
    if (p == null) return;
    for (final s in p.songs) {
      if (s.id == songId) s.title = title;
    }
    _commit();
  }

  void moveSong(String plId, int from, int to) {
    final p = playlistById(plId);
    if (p == null || from < 0 || from >= p.songs.length) return;
    final s = p.songs.removeAt(from);
    p.songs.insert(to.clamp(0, p.songs.length).toInt(), s);
    _commit();
  }

  // --- radyo kategorileri ve istasyonlar ---
  RadioCat? radCatById(String id) {
    for (final c in radCats) {
      if (c.id == id) return c;
    }
    return null;
  }

  void addRadCat(String name) {
    radCats.add(RadioCat(id: newId(), name: name));
    _commit();
  }

  void renameRadCat(String id, String name) {
    radCatById(id)?.name = name;
    _commit();
  }

  /// Kategoriyi siler; içindeki radyolar ilk kalan kategoriye geçer
  bool removeRadCat(String id) {
    if (radCats.length < 2) return false;
    final c = radCatById(id);
    if (c == null) return false;
    radCats.removeWhere((x) => x.id == id);
    radCats.first.stations.addAll(c.stations);
    _commit();
    return true;
  }

  void toggleRadCat(String id) {
    final c = radCatById(id);
    if (c == null) return;
    c.open = !c.open;
    _commit();
  }

  /// id == null: yeni radyo; değilse düzenle (kategori değiştiyse taşınır)
  void saveStation(String catId, String? id, String name, String url) {
    if (id == null) {
      // daha önce kaldırılmış ama favori kalmış radyo geri eklenirse yıldızı korunur
      final k = radFavKeep.indexWhere((x) => x.url == url);
      if (k >= 0) {
        final kept = radFavKeep.removeAt(k);
        radCatById(catId)?.stations
            .add(Station(id: kept.id, name: name, url: url, fav: true));
      } else {
        radCatById(catId)?.stations
            .add(Station(id: newId(), name: name, url: url));
      }
    } else {
      Station? found;
      for (final c in radCats) {
        final i = c.stations.indexWhere((s) => s.id == id);
        if (i >= 0) {
          found = c.stations[i];
          if (c.id != catId) c.stations.removeAt(i);
          break;
        }
      }
      if (found != null) {
        found.name = name;
        found.url = url;
        final target = radCatById(catId);
        if (target != null && !target.stations.any((s) => s.id == id)) {
          target.stations.add(found);
        }
      }
    }
    _commit();
  }

  void removeStation(String catId, String id) {
    final c = radCatById(catId);
    if (c != null) {
      for (final st in c.stations.where((s) => s.id == id)) {
        // favori radyo listeden kalksa da Favoriler'de kalır
        if (st.fav && !radFavKeep.any((x) => x.url == st.url)) {
          radFavKeep.add(Station(id: st.id, name: st.name, url: st.url, fav: true));
        }
      }
      c.stations.removeWhere((s) => s.id == id);
    }
    _commit();
  }

  /// Arama listesinde ✓'ye basınca: radyoyu (önce seçili kategoriden) listeden kaldırır
  void removeStationByUrl(String url, String prefCat) {
    final pref = radCatById(prefCat);
    if (pref != null && pref.stations.any((s) => s.url == url)) {
      for (final s in [...pref.stations.where((s) => s.url == url)]) {
        removeStation(pref.id, s.id);
      }
      return;
    }
    for (final c in radCats) {
      final hit = c.stations.where((s) => s.url == url).toList();
      if (hit.isNotEmpty) {
        removeStation(c.id, hit.first.id);
        return;
      }
    }
  }

  void moveStation(String catId, int from, int to) {
    final c = radCatById(catId);
    if (c == null || from < 0 || from >= c.stations.length) return;
    final s = c.stations.removeAt(from);
    c.stations.insert(to.clamp(0, c.stations.length).toInt(), s);
    _commit();
  }

  bool hasStationUrl(String url) {
    for (final c in radCats) {
      for (final s in c.stations) {
        if (s.url == url) return true;
      }
    }
    return false;
  }

  // --- podcast ---
  bool isFollowing(String feed) => podcasts.any((p) => p.feed == feed);

  PodCat? podCatById(String id) {
    for (final c in podCats) {
      if (c.id == id) return c;
    }
    return null;
  }

  void addPodCat(String name) {
    podCats.add(PodCat(id: newId(), name: name));
    _commit();
  }

  void renamePodCat(String id, String name) {
    podCatById(id)?.name = name;
    _commit();
  }

  /// Kategoriyi siler; içindeki podcast'ler ilk kalan kategoriye geçer
  bool removePodCat(String id) {
    if (podCats.length < 2) return false;
    final c = podCatById(id);
    if (c == null) return false;
    podCats.removeWhere((x) => x.id == id);
    podCats.first.pods.addAll(c.pods);
    _commit();
    return true;
  }

  void togglePodCat(String id) {
    final c = podCatById(id);
    if (c == null) return;
    c.open = !c.open;
    _commit();
  }

  void addPodcast(
      String catId, String title, String author, String feed, String art) {
    if (isFollowing(feed)) return;
    final c = podCatById(catId) ?? (podCats.isEmpty ? null : podCats.first);
    if (c == null) return;
    final k = podFavKeep.indexWhere((x) => x.feed == feed);
    if (k >= 0) {
      // daha önce kaldırılmış favori podcast geri eklenirse yıldızı korunur
      final kept = podFavKeep.removeAt(k);
      c.pods.add(Podcast(
          id: kept.id, title: title, author: author, feed: feed, art: art, fav: true));
    } else {
      c.pods.add(Podcast(
          id: newId(), title: title, author: author, feed: feed, art: art));
    }
    _commit();
  }

  void _keepFavPod(String id) {
    for (final c in podCats) {
      for (final p in c.pods.where((p) => p.id == id && p.fav)) {
        if (!podFavKeep.any((x) => x.feed == p.feed)) {
          podFavKeep.add(Podcast(
              id: p.id, title: p.title, author: p.author, feed: p.feed, art: p.art, fav: true));
        }
      }
    }
  }

  /// Arama listesinde ✓'ye basınca: podcast takipten çıkar (favoriyse Favoriler'de kalır)
  void unfollowByFeed(String feed) {
    for (final p in podcasts.where((p) => p.feed == feed).toList()) {
      removePodcast(p.id);
    }
  }

  /// Takipten çıkarır ama dinleme konumlarını silmez ("Geri al" için)
  void unfollowKeep(String id) {
    _keepFavPod(id);
    for (final c in podCats) {
      c.pods.removeWhere((p) => p.id == id);
    }
    _commit();
  }

  void removePodcast(String id) {
    final keep = podcasts.any((p) => p.id == id && p.fav);
    _keepFavPod(id);
    for (final c in podCats) {
      c.pods.removeWhere((p) => p.id == id);
    }
    if (!keep) {
      epPos.removeWhere((k, v) => k.startsWith('$id|'));
      epDone.removeWhere((k) => k.startsWith('$id|'));
    }
    _commit();
  }

  /// Favori yıldızı (radyo / podcast)
  void toggleFavStation(String id) {
    for (final c in radCats) {
      for (final st in c.stations) {
        if (st.id == id) st.fav = !st.fav;
      }
    }
    // listede olmayan (yalnız favori) radyonun yıldızı kalkınca tamamen silinir
    radFavKeep.removeWhere((x) => x.id == id);
    _commit();
  }

  void toggleFavPodcast(String id) {
    for (final pd in podcasts) {
      if (pd.id == id) pd.fav = !pd.fav;
    }
    podFavKeep.removeWhere((x) => x.id == id);
    _commit();
  }

  // Podcast Index (ücretsiz anahtar + gizli anahtar)
  String pIdxKey = '';
  String pIdxSecret = '';

  void setPIdx(String key, String secret) {
    pIdxKey = key.trim();
    pIdxSecret = secret.trim();
    _commit();
  }

  void togglePodcast(String id) {
    for (final p in [...podcasts, ...podFavKeep]) {
      if (p.id == id) p.open = !p.open;
    }
    _commit();
  }

  void movePodcast(String catId, int from, int to) {
    final c = podCatById(catId);
    if (c == null || from < 0 || from >= c.pods.length) return;
    final p = c.pods.removeAt(from);
    c.pods.insert(to.clamp(0, c.pods.length).toInt(), p);
    _commit();
  }

  /// Podcast'i başka bir kategoriye taşır (sona eklenir)
  void setPodcastCat(String podId, String catId) {
    final target = podCatById(catId);
    if (target == null) return;
    Podcast? found;
    for (final c in podCats) {
      final i = c.pods.indexWhere((p) => p.id == podId);
      if (i >= 0) {
        if (c.id == catId) return;
        found = c.pods.removeAt(i);
        break;
      }
    }
    if (found != null) {
      target.pods.add(found);
      _commit();
    }
  }

  /// Dinleme konumu sık kaydedilir; ekranı yenilemeye gerek yok
  void setEpPos(String key, int ms) {
    if (ms <= 0) {
      epPos.remove(key);
    } else {
      epPos[key] = ms;
    }
    _persist();
  }

  void setEpDone(String key, bool done) {
    if (done) {
      epDone.add(key);
    } else {
      epDone.remove(key);
    }
    _commit();
  }

  String newId() => '${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  /// Telefonun diline göre başlangıç dilini ayarlar (Türkçe değilse English)
  void prepareLang() {
    final dev = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    lang = dev == 'tr' ? 'tr' : 'en';
    appLang = lang;
  }

  /// Hata mesajını ekrana sığacak kadar kısaltır
  String _short(Object e) {
    final s = e.toString().replaceAll('\n', ' ');
    return s.length > 120 ? '${s.substring(0, 120)}…' : s;
  }

  /// Uygulamaya özel kalıcı klasörü bulur. EKLENTİ KULLANMAZ (önceki sürümlerde
  /// kayıt eklentisi yayın sürümünde çöktüğü için): Android'de önbellek klasörünün
  /// (.../cache) yanındaki "files" klasörü sadece bu uygulamaya aittir.
  Future<Directory> _baseDir() async {
    final t = Directory.systemTemp.path;
    if (t.startsWith('/data/') && t.endsWith('/cache')) {
      return Directory('${t.substring(0, t.length - '/cache'.length)}/files');
    }
    // Olmazsa süreç adından paket adını bul
    try {
      final raw = await File('/proc/self/cmdline').readAsBytes();
      final end = raw.indexOf(0);
      final pkg =
          String.fromCharCodes(end < 0 ? raw : raw.sublist(0, end)).trim();
      if (pkg.isNotEmpty) return Directory('/data/data/$pkg/files');
    } catch (_) {}
    return Directory.systemTemp;
  }

  Future<File> _dataFile() async {
    final dir = await _baseDir();
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/gunluk_data.json');
  }

  /// Dosyadaki veriyi belleğe yükler (eski sürümde olmayan alanlar boş başlar)
  void _load(Map<String, dynamic> j) {
    cats = ((j['cats'] as List?) ?? [])
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
    entries = ((j['entries'] as List?) ?? [])
        .map((e) => Entry.fromJson(e as Map<String, dynamic>))
        .toList();
    memos = ((j['memos'] as List?) ?? [])
        .map((e) => MemoItem.fromJson(e as Map<String, dynamic>))
        .toList();
    memoTags = [for (final x in ((j['mtags'] as List?) ?? [])) x.toString()];
    memoHomeTags = {for (final x in ((j['mhtags'] as List?) ?? [])) x.toString()};
    impDates = ((j['impd'] as List?) ?? [])
        .map((e) => ImpDate.fromJson(e as Map<String, dynamic>))
        .toList();
    impGroups = [for (final x in ((j['impg'] as List?) ?? [])) x.toString()];
    todos = ((j['todos'] as List?) ?? [])
        .map((e) => Todo.fromJson(e as Map<String, dynamic>))
        .toList();
    // Eski sürümde yapılacaklar güne bağlı değildi: hepsi bugüne bağlanır
    final todayKey = dKey(DateTime.now());
    for (final t in todos) {
      if (t.day.isEmpty) t.day = todayKey;
    }
    // Bitmeyen geçmiş maddeler bugüne taşınır
    for (final t in todos) {
      if (!t.done && t.day.compareTo(todayKey) < 0) t.day = todayKey;
    }
    notes = ((j['notes'] as Map?) ?? {})
        .map((k, v) => MapEntry(k as String, v as String));
    voices = ((j['voices'] as Map?) ?? {}).map((k, v) => MapEntry(
        k as String, [for (final x in (v as List)) x as String]));
    photos = ((j['photos'] as Map?) ?? {}).map((k, v) => MapEntry(
        k as String, [for (final x in (v as List)) x as String])); // 1.25.106
    reminders = ((j['reminders'] as List?) ?? [])
        .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
        .toList();
    freeRows = ((j['free'] as List?) ?? [])
        .map((e) => FreeRow.fromJson(e as Map<String, dynamic>))
        .toList();
    nextNid = (j['nextNid'] as int?) ?? 1000;
    final s = (j['settings'] as Map?) ?? {};
    final l = s['lang'];
    if (l == 'tr' || l == 'en') {
      lang = l as String;
      appLang = lang;
    }
    themeMode = ThemeMode
        .values[((s['themeMode'] as int?) ?? 0).clamp(0, 2).toInt()];
    accent = ((s['accent'] as int?) ?? 0)
        .clamp(-1, accentColors.length - 1)
        .toInt();
    if (s['customAccent'] is int) customAccent = Color(s['customAccent'] as int);
    seenIntro = (s['seenIntro'] as bool?) ?? false;
    lastBuild = (s['lastBuild'] as int?) ?? 0;

    // Hava durumu ayarı: yedekte yoksa mevcut ayar korunur
    final wx = j['weather'];
    if (wx is Map) {
      wxOn = (wx['on'] as bool?) ?? false;
      wxCity = (wx['city'] as String?) ?? '';
      wxLat = (wx['lat'] as num?)?.toDouble();
      wxLon = (wx['lon'] as num?)?.toDouble();
      wxProvider = (wx['prov'] as String?) ?? 'om';
      wxOwmKey = (wx['owm'] as String?) ?? '';
      wxGps = (wx['gps'] as bool?) ?? false;
    }

    // Müzik / radyo / podcast: yedekte yoksa mevcut liste korunur
    if (j['lists'] is List) {
      playlists = (j['lists'] as List)
          .map((e) => Playlist.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (j['music'] is List) {
      // v16'daki tek liste -> "Listem"
      playlists = [
        Playlist(
          id: newId(),
          name: tx('Listem'),
          songs: (j['music'] as List)
              .map((e) => Song.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
      ];
    }
    radFavKeep = ((j['radfk'] as List?) ?? [])
        .map((e) => Station.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    podFavKeep = ((j['podfk'] as List?) ?? [])
        .map((e) => Podcast.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (j['radcats'] is List) {
      radCats = (j['radcats'] as List)
          .map((e) => RadioCat.fromJson(e as Map<String, dynamic>))
          .toList();
      _radLoaded = true;
    } else if (j['radios'] is List) {
      // v16'daki tek liste -> "Genel" kategorisi
      radCats = [
        RadioCat(
          id: newId(),
          name: tx('Genel'),
          stations: (j['radios'] as List)
              .map((e) => Station.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        RadioCat(id: newId(), name: tx('Haber')),
      ];
      _radLoaded = true;
    }
    if (j['podcats'] is List) {
      podCats = (j['podcats'] as List)
          .map((e) => PodCat.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (j['pods'] is List) {
      // v17-v18'deki tek liste -> "Genel" kategorisi
      podCats = [
        PodCat(
          id: newId(),
          name: tx('Genel'),
          pods: (j['pods'] as List)
              .map((e) => Podcast.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        PodCat(id: newId(), name: tx('Haber')),
      ];
    }
    jamendoKey = (j['jamkey'] as String?) ?? '';
    if (j['medlog'] is List) {
      medLog = (j['medlog'] as List)
          .map((e) => MedSession.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final stj = j['study'];
    if (stj is Map) {
      studyCards = ((stj['cards'] as List?) ?? [])
          .map((e) => StudyCard.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      studyTopics = ((stj['topics'] as List?) ?? [])
          .map((e) =>
              StudyTopicUser.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      studySt = {};
      ((stj['st'] as Map?) ?? {}).forEach((k, v) {
        final l = (v as List).map((x) => (x as num).toInt()).toList();
        if (l.length >= 2) studySt[k.toString()] = l;
      });
      studyHid = {for (final h in ((stj['hid'] as List?) ?? [])) h.toString()};
      studyTab = (stj['tab'] as String?) ?? 'lgs';
      studyRev = {for (final h in ((stj['rev'] as List?) ?? [])) h.toString()};
      studyNotes = ((stj['notes'] as List?) ?? [])
          .map((e) => StudyNote.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      studyRecs = ((stj['recs'] as List?) ?? [])
          .map((e) => StudyRec.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      studyPlan = ((stj['plan'] as List?) ?? [])
          .map((e) => StudyPlan.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      // 1.25.85: programlar (eski yedeklerde yok: tek 'Ana program')
      studyProgs = ((stj['progs'] as List?) ?? [])
          .map((e) => StudyProg.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (studyProgs.isEmpty) studyProgs = [StudyProg('', 'Ana program')];
      studyProgSel = (stj['psel'] ?? '').toString();
      if (!studyProgs.any((g) => g.id == studyProgSel)) {
        studyProgSel = studyProgs.first.id;
      }
      if (stj['pk'] is List) {
        studyPk = {for (final h in (stj['pk'] as List)) h.toString()};
        studyAsked = {for (final h in ((stj['ask'] as List?) ?? [])) h.toString()};
      } else {
        // eski sürümden gelen: hazır içerikler zaten yüklüydü
        studyPk = {...studyAllSubjects};
        studyAsked = {'lgs', 'dil'};
        // daha önce çalışılan kartlar tekrar listesinde kalsın
        studyRev = {...studyRev, ...studySt.keys};
      }
    }
    toolOrder = [for (final x in ((j['tord'] as List?) ?? [])) x.toString()];
    toolGroupOrder = [for (final x in ((j['tgord'] as List?) ?? [])) x.toString()];
    wxFavs = ((j['wxfavs'] as List?) ?? [])
        .map((e) => WxFav.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    wxSecOrder = [for (final x in ((j['wxsec'] as List?) ?? [])) x.toString()];
    if (j['wxsel'] is int) {
      wxSel = j['wxsel'] as int;
      if (wxSel >= wxFavs.length) wxSel = -1;
    } else {
      // eski sürüm: ana ekrandaki şehir favori yer olur; yoksa Konumum
      wxSel = -1;
      if (!wxGps && wxCity.isNotEmpty && wxLat != null && wxLon != null) {
        var k = wxFavs.indexWhere((f) => f.name == wxCity);
        if (k < 0) {
          wxFavs.add(WxFav(wxCity, wxLat!, wxLon!));
          k = wxFavs.length - 1;
        }
        wxSel = k;
        wxLat = null;
        wxLon = null;
      }
    }
    alarms = ((j['alarms'] as List?) ?? [])
        .map((e) => AlarmItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    shortcuts = ((j['appsc'] as List?) ?? [])
        .map((e) => AppShortcut.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    launchers = ((j['launch'] as List?) ?? [])
        .map((e) => LaunchItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (j['onfavs'] is List) {
      onFavs = (j['onfavs'] as List)
          .map((e) => OnTrack.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final tl = j['tools'];
    if (tl is Map) {
      toolLinks = ((tl['links'] as Map?) ?? {})
          .map((k, v) => MapEntry(k as String, v as String));
      zikirCount = (tl['zc'] as num?)?.toInt() ?? 0;
      zikirTarget = (tl['zt'] as num?)?.toInt() ?? 33;
      sleepStart = (tl['sleep'] as num?)?.toInt() ?? 0;
      glassMl = (tl['glass'] as num?)?.toInt() ?? 250;
      medSound = (tl['msnd'] as bool?) ?? true;
      medVibe = (tl['mvib'] as bool?) ?? false;
      pIdxKey = (tl['pik'] as String?) ?? '';
      pIdxSecret = (tl['pis'] as String?) ?? '';
      pomoWork = ((tl['pw'] as int?) ?? 25).clamp(1, 240).toInt();
      pomoShort = ((tl['ps'] as int?) ?? 5).clamp(1, 120).toInt();
      pomoLong = ((tl['pl'] as int?) ?? 15).clamp(1, 240).toInt();
      pomoSound = (tl['psnd'] as bool?) ?? true;
      pomoVibe = (tl['pvib'] as bool?) ?? true;
    }
    if (j['newscats'] is List) {
      newsCats = (j['newscats'] as List)
          .map((e) => NewsCat.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (j['eppos'] is Map) {
      epPos = (j['eppos'] as Map)
          .map((k, v) => MapEntry(k as String, (v as num).toInt()));
    }
    if (j['epdone'] is List) {
      epDone = (j['epdone'] as List).map((e) => e as String).toSet();
    }
    ttsRate = ((j['ttsr'] as num?) ?? 0.5).toDouble();
    ttsVoice = (j['ttsv'] as String?) ?? '';
    newsN = (j['newsn2'] as int?) ?? 0;
    hiddenTools = {for (final x in ((j['thid'] as List?) ?? [])) x.toString()};
    final kz = [for (final x in ((j['kaza'] as List?) ?? [])) (x as num).toInt()];
    kaza = [for (var i = 0; i < 5; i++) i < kz.length ? kz[i] : 0];
    prayOn = (j['prayon'] as bool?) ?? true;
    wxBarOpen = (j['wxbar'] as bool?) ?? false;
    linesOn = (j['lines'] as bool?) ?? true;
    lastRadioId = (j['lrad'] ?? '').toString();
    tvChans = [
      for (final x in ((j['tvch'] as List?) ?? []))
        TvChan.fromJson(Map<String, dynamic>.from(x as Map))
    ];
    wishes = [
      for (final x in ((j['wishes'] as List?) ?? []))
        Wish.fromJson(Map<String, dynamic>.from(x as Map))
    ];
    tvCats = [
      for (final x in ((j['tvcats'] as List?) ?? []))
        TvCat.fromJson(Map<String, dynamic>.from(x as Map))
    ];
    _tvEnsure();
    voiceListen = (j['vlisten'] as bool?) ?? false;
    voiceWake = ((j['vwake'] ?? 'Günlük').toString().trim().isEmpty)
        ? 'Günlük'
        : (j['vwake'] ?? 'Günlük').toString().trim();
    voiceSpeak = (j['vspeak'] as bool?) ?? true;
    voiceConfirm = (j['vconf'] as bool?) ?? true;
    prof = Map<String, dynamic>.from((j['prof'] as Map?) ?? {});
    lastEntryMs = (j['lastent'] as num?)?.toInt() ?? 0;
    secOrder = _fixOrder(j['horder'], kHomeOrder);
    iconOrder = _fixOrder(j['iorder'], kIconOrder);
    iconOff = ((j['ioff'] as List?) ?? const []).map((e) => e.toString()).toSet();
    homeTheme = (((j['htheme'] as num?)?.toInt() ?? 1).clamp(1, 3)).toInt();
    hiddenApps = {for (final x in ((j['apphid'] as List?) ?? [])) x.toString()};
    evtCat = (j['evtcat'] as bool?) ?? false;
    final pa = [for (final x in ((j['pralert'] as List?) ?? [])) (x as num).toInt()];
    prayAlert = [for (var i = 0; i < 6; i++) i < pa.length ? pa[i] : -1];
    wxPlace = (j['wxpl'] as int?) == 1 ? 1 : 0;
    prayPlace = (j['prpl'] as int?) == 1 ? 1 : 0;
    prayCache = j['praycache'] is Map
        ? Map<String, dynamic>.from(j['praycache'] as Map)
        : {};
    wallets = [
      for (final e in ((j['wal'] as List?) ?? []))
        Wallet.fromJson(Map<String, dynamic>.from(e as Map))
    ];
    wtx = [
      for (final e in ((j['wtx'] as List?) ?? []))
        WalletTx.fromJson(Map<String, dynamic>.from(e as Map))
    ];
    wdebts = [
      for (final e in ((j['wdebt'] as List?) ?? []))
        WalletDebt.fromJson(Map<String, dynamic>.from(e as Map))
    ];
    final ec = [for (final x in ((j['wecat'] as List?) ?? [])) x.toString()];
    walletExpCats = ec.isEmpty ? List.of(defaultExpCats) : ec;
    final ic = [for (final x in ((j['wicat'] as List?) ?? [])) x.toString()];
    walletIncCats = ic.isEmpty ? List.of(defaultIncCats) : ic;
    walletSel = (j['wsel'] ?? '').toString();
    if (j['rep'] is int) {
      repeatMode = ((j['rep'] as int).clamp(0, 2)).toInt();
      shuffleOn = (j['shuf'] as bool?) ?? false;
    } else if (j['pmode'] is int) {
      // eski sürümden: 1 tekrar, 2 tek şarkı, 3 karışık
      final o = (j['pmode'] as int);
      repeatMode = o == 2 ? 2 : (o == 1 || o == 3 ? 1 : 0);
      shuffleOn = o == 3;
    }

    homeOrder = ((j['order'] as List?) ?? []).map((e) => e as String).toList();

    // Kilit bilgisi yedekte yoktur; yedek yüklenince mevcut kilit korunur
    final lk = j['lock'];
    if (lk is Map) {
      lockSalt = lk['salt'] as String?;
      lockHash = lk['hash'] as String?;
      lockHint = (lk['hint'] ?? '') as String;
    }

    final q = (j['quotes'] as Map?) ?? {};
    quotesOn = (q['on'] as bool?) ?? true;
    quoteKinds = ((q['kinds'] as List?) ?? ['motivation'])
        .map((e) => e as String)
        .toSet();
    quoteHours = (q['hours'] as int?) ?? 24;
    customQuotes =
        ((q['custom'] as List?) ?? []).map((e) => e as String).toList();
  }

  /// Açılışta veriyi okur. Ne olursa olsun TAMAMLANIR (takılıp kalmaz):
  /// okuma olmazsa uygulama geçici bellekle çalışır ve uyarı gösterir.
  Future<void> init() async {
    prepareLang(); // kayıtlı dil varsa aşağıda üzerine yazılır
    File? f;
    try {
      f = await _dataFile().timeout(const Duration(seconds: 5));
      _file = f;
    } catch (e) {
      storageError = tx(
          'Kayıt alanı açılamadı; veriler şimdilik sadece bu oturumda tutulacak. ({0})',
          [_short(e)]);
    }

    if (f != null) {
      try {
        if (await f.exists()) {
          final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
          _load(j);
        } else {
          cats = _defaults();
          _persist(); // ilk kurulum: dosya oluşturulur
        }
      } catch (e) {
        // Dosya okunamadıysa üzerine yazmadan önce yedeğini al
        try {
          await f.copy('${f.path}.bak');
        } catch (_) {}
        cats = _defaults();
        entries = [];
        todos = [];
        reminders = [];
        freeRows = [];
        notes = {};
        voices = {};
        photos = {};
        storageError = tx(
            'Kayıt dosyası okunamadı; eski dosya yedeklendi ve yeni liste açıldı. ({0})',
            [_short(e)]);
      }
    } else if (cats.isEmpty) {
      cats = _defaults();
    }

    _mediaDefaults();

    // Sürüm numarası değiştiyse uygulama güncellenmiştir (ilk kurulumda değil)
    if (_file != null && lastBuild != appBuild) {
      _updateNotice = seenIntro;
      lastBuild = appBuild;
      _persist();
    }
    notifyListeners();
  }

  /// "Güncellendi" penceresi gösterilecekse true döner (bir kez)
  bool takeUpdateNotice() {
    final v = _updateNotice;
    _updateNotice = false;
    return v;
  }

  /// İlk açılışta gelen hazır liste (hepsi sonradan eklenebilir/silinebilir).
  /// Adlar o anki dilde gelir.
  List<Category> _defaults() {
    SubCat s(String key,
            {bool routine = false,
            double? goal,
            bool isMax = false,
            Set<int>? days}) =>
        SubCat(
          id: newId(),
          key: key,
          name: presetSubName(key, lang),
          unit: presetSubUnit(key, lang),
          routine: routine,
          goal: goal,
          isMax: isMax,
          days: days,
        );
    Category c(String key, List<SubCat> subs) => Category(
          id: newId(),
          key: key,
          name: presetCatName(key, lang),
          subs: subs,
        );
    return [
      c('sport', [
        s('walk', routine: true, goal: 5000),
        s('run'),
        s('bike'),
        s('swim'),
        s('weights', routine: true, goal: 30, days: {2, 4, 7}),
      ]),
      c('life', [
        s('pill', routine: true, goal: 1),
        s('water', routine: true, goal: 2),
        s('sleep', routine: true),
        s('calorie', routine: true, isMax: true),
      ]),
      c('faith', [
        s('fast', routine: true, goal: 1, days: {1, 4}),
        s('quran', routine: true, goal: 2),
        s('hadith', routine: true, goal: 3),
        s('listen', routine: true, goal: 3),
      ]),
      c('growth', [
        s('book', routine: true, goal: 5),
        s('meditate', routine: true, goal: 15),
        s('language', routine: true, goal: 15),
        s('hobby'),
      ]),
      c('edu', [
        s('science', routine: true),
        s('math', routine: true),
        s('turkish', routine: true),
        s('mock', routine: true, goal: 1, days: {7}),
      ]),
      c('fun', [
        s('series', routine: true, goal: 1, isMax: true),
        s('movie', routine: true, goal: 1, isMax: true, days: {7}),
        s('game', routine: true, goal: 30, isMax: true, days: {1, 4}),
      ]),
    ];
  }

  /// Kaydedilecek tüm veri (tek JSON dosyası)
  Map<String, dynamic> _snapshot() => {
        'v': 3,
        'cats': cats.map((c) => c.toJson()).toList(),
        'entries': entries.map((e) => e.toJson()).toList(),
        'todos': todos.map((t) => t.toJson()).toList(),
        'memos': memos.map((m) => m.toJson()).toList(),
        'mtags': memoTags,
        'mhtags': memoHomeTags.toList(),
        'impd': impDates.map((x) => x.toJson()).toList(),
        'impg': impGroups,
        'reminders': reminders.map((r) => r.toJson()).toList(),
        'free': freeRows.map((f) => f.toJson()).toList(),
        'nextNid': nextNid,
        'lists': playlists.map((p) => p.toJson()).toList(),
        'radcats': radCats.map((c) => c.toJson()).toList(),
        'radfk': radFavKeep.map((c) => c.toJson()).toList(),
        'podfk': podFavKeep.map((c) => c.toJson()).toList(),
        'podcats': podCats.map((c) => c.toJson()).toList(),
        'newscats': newsCats.map((c) => c.toJson()).toList(),
        'jamkey': jamendoKey,
        'medlog': medLog.map((m) => m.toJson()).toList(),
        'onfavs': onFavs.map((t) => t.toJson()).toList(),
        'tools': {
          'links': toolLinks,
          'zc': zikirCount,
          'zt': zikirTarget,
          'sleep': sleepStart,
          'glass': glassMl,
          'msnd': medSound,
          'mvib': medVibe,
          'pik': pIdxKey,
          'pis': pIdxSecret,
          'pw': pomoWork,
          'ps': pomoShort,
          'pl': pomoLong,
          'psnd': pomoSound,
          'pvib': pomoVibe,
        },
        'study': {
          'cards': studyCards.map((c) => c.toJson()).toList(),
          'topics': studyTopics.map((t) => t.toJson()).toList(),
          'st': studySt,
          'hid': studyHid.toList(),
          'tab': studyTab,
          'rev': studyRev.toList(),
          'pk': studyPk.toList(),
          'ask': studyAsked.toList(),
          'notes': studyNotes.map((n) => n.toJson()).toList(),
          'recs': studyRecs.map((r) => r.toJson()).toList(),
          'plan': studyPlan.map((p) => p.toJson()).toList(),
          'progs': studyProgs.map((g) => g.toJson()).toList(),
          'psel': studyProgSel,
        },
        'tord': toolOrder,
        'tgord': toolGroupOrder,
        'wxfavs': wxFavs.map((f) => f.toJson()).toList(),
        'wxsel': wxSel,
        'wxsec': wxSecOrder,
        'alarms': alarms.map((a) => a.toJson()).toList(),
        'launch': launchers.map((a) => a.toJson()).toList(),
        'appsc': shortcuts.map((a) => a.toJson()).toList(),
        'eppos': epPos,
        'epdone': epDone.toList(),
        'rep': repeatMode,
        'shuf': shuffleOn,
        'ttsr': ttsRate,
        'ttsv': ttsVoice,
        'newsn2': newsN,
        'thid': hiddenTools.toList(),
        'kaza': kaza,
        'prayon': prayOn,
        'wxbar': wxBarOpen,
        'lines': linesOn,
        'lrad': lastRadioId,
        'tvch': tvChans.map((t) => t.toJson()).toList(),
        'tvcats': tvCats.map((t) => t.toJson()).toList(),
        'wishes': wishes.map((w) => w.toJson()).toList(),
        'vlisten': voiceListen,
        'vwake': voiceWake,
        'vspeak': voiceSpeak,
        'vconf': voiceConfirm,
        'htheme': homeTheme,
        'prof': prof,
        'lastent': lastEntryMs,
        'horder': secOrder,
        'iorder': iconOrder,
        'ioff': iconOff.toList(),
        'apphid': hiddenApps.toList(),
        'evtcat': evtCat,
        'pralert': prayAlert,
        'wxpl': wxPlace,
        'prpl': prayPlace,
        'praycache': prayCache,
        'wal': wallets.map((w) => w.toJson()).toList(),
        'wtx': wtx.map((t) => t.toJson()).toList(),
        'wdebt': wdebts.map((d) => d.toJson()).toList(),
        'wecat': walletExpCats,
        'wicat': walletIncCats,
        'wsel': walletSel,
        'weather': {
          'on': wxOn,
          'city': wxCity,
          'lat': wxLat,
          'lon': wxLon,
          'prov': wxProvider,
          'owm': wxOwmKey,
          'gps': wxGps,
        },
        'notes': notes,
        'voices': voices,
        'photos': photos, // 1.25.106
        'order': homeOrder,
        'lock': lockHash == null
            ? null
            : {'salt': lockSalt, 'hash': lockHash, 'hint': lockHint},
        'quotes': {
          'on': quotesOn,
          'kinds': quoteKinds.toList(),
          'hours': quoteHours,
          'custom': customQuotes,
        },
        'settings': {
          'lang': lang,
          'themeMode': themeMode.index,
          'accent': accent,
          'customAccent': customAccent.value,
          'seenIntro': seenIntro,
          'lastBuild': lastBuild,
        },
      };

  /// Veriyi dosyaya yazar. Art arda çağrılar birleştirilir; yazma önce
  /// geçici dosyaya yapılıp sonra yerine taşınır (yarım kalan yazma veriyi bozmaz).
  /// Arka plan motoru (widget hava yenilemesi) açıkken true: dosyaya hiçbir şey yazılmaz,
  /// böylece açık uygulamanın verisi eski kopyayla ezilmez.
  bool bgMode = false;

  void _persist() {
    if (bgMode) return;
    _dirty = true;
    if (!_writing) _flush();
  }

  Future<void> _flush() async {
    _writing = true;
    try {
      while (_dirty) {
        _dirty = false;
        final f = _file;
        if (f == null) break;
        final data = jsonEncode(_snapshot());
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(data, flush: true);
        await tmp.rename(f.path);
      }
    } catch (e) {
      storageError = tx(
          'Kayıt alanı açılamadı; veriler şimdilik sadece bu oturumda tutulacak. ({0})',
          [_short(e)]);
      notifyListeners();
    } finally {
      _writing = false;
    }
  }

  void _commit() {
    _persist();
    notifyListeners();
  }

  // ----- Arama -----

  Category? catById(String id) {
    for (final c in cats) {
      if (c.id == id) return c;
    }
    return null;
  }

  SubCat? subById(String id) {
    for (final c in cats) {
      for (final s in c.subs) {
        if (s.id == id) return s;
      }
    }
    return null;
  }

  Category? catOfSub(String subId) {
    for (final c in cats) {
      for (final s in c.subs) {
        if (s.id == subId) return c;
      }
    }
    return null;
  }

  /// Bugün listelenen rutinlerin hedef durumu. "En fazla" (üst sınır) türündeki
  /// hedefler sayılmaz: hiç veri girilmese de sınır aşılmış olmaz.
  GoalStat todayGoals() {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final key = dKey(day);
    var met = 0;
    var total = 0;
    for (final c in cats) {
      for (final s in c.subs) {
        if (!s.check && (s.goal == null || !s.summable || s.isMax)) continue; // 1.25.99: check rutinleri de sayılır
        if (!s.scheduledOn(day)) continue;
        total++;
        final e = entryFor(s.id, key);
        if (e != null && goalMet(s, e.value)) met++;
      }
    }
    return GoalStat(met, total);
  }

  Entry? entryFor(String subId, String date) {
    for (final e in entries) {
      if (e.sub == subId && e.date == date) return e;
    }
    return null;
  }

  List<Entry> entriesOf(String subId) =>
      entries.where((e) => e.sub == subId).toList();

  int categoryEntryCount(String catId) {
    final c = catById(catId);
    if (c == null) return 0;
    final ids = c.subs.map((s) => s.id).toSet();
    return entries.where((e) => ids.contains(e.sub)).length;
  }

  // ----- Kategori işlemleri -----

  void moveCategory(int from, int to) {
    if (from < 0 || from >= cats.length) return;
    final x = cats.removeAt(from);
    cats.insert(to.clamp(0, cats.length).toInt(), x);
    _commit();
  }

  void moveSub(String catId, int from, int to) {
    final c = catById(catId);
    if (c == null || from < 0 || from >= c.subs.length) return;
    final x = c.subs.removeAt(from);
    c.subs.insert(to.clamp(0, c.subs.length).toInt(), x);
    _commit();
  }

  Category addCategory(String name) {
    final n = name.trim();
    for (final c in cats) {
      if (c.name.toLowerCase() == n.toLowerCase()) return c;
    }
    final nc = Category(id: newId(), name: n, subs: []);
    cats.add(nc);
    _commit();
    return nc;
  }

  void renameCategory(String id, String name) {
    final c = catById(id);
    if (c == null || name.trim().isEmpty) return;
    c.name = name.trim();
    _commit();
  }

  /// Kategoriyi ve altındaki tüm kayıtları siler
  void deleteCategory(String id) {
    final c = catById(id);
    if (c == null) return;
    final ids = c.subs.map((s) => s.id).toSet();
    entries.removeWhere((e) => ids.contains(e.sub));
    cats.removeWhere((x) => x.id == id);
    _commit();
  }

  // ----- Alt kategori işlemleri -----

  SubCat addSub(String catId, SubDraft d) {
    final c = catById(catId)!;
    final n = d.name.trim();
    for (final s in c.subs) {
      if (s.name.toLowerCase() == n.toLowerCase()) return s;
    }
    final ns = SubCat(
      id: newId(),
      name: n,
      unit: d.unit.trim(),
      routine: d.routine,
      goal: d.goal,
      isMax: d.isMax,
      summable: d.summable,
      check: d.check,
      days: Set<int>.from(d.days),
    );
    c.subs.add(ns);
    fxMarkAdded(); // yeni satır girişte süzülür
    _commit();
    return ns;
  }

  void updateSub(String subId, SubDraft d) {
    final s = subById(subId);
    if (s == null) return;
    s.name = d.name.trim();
    s.unit = d.unit.trim();
    s.routine = d.routine;
    s.goal = d.goal;
    s.isMax = d.isMax;
    s.summable = d.summable;
    s.check = d.check;
    s.days = d.days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : Set<int>.from(d.days);
    if (!s.routine) s.rh = -1; // rutin kapanınca hatırlatması da kalkar
    _commit();
  }

  /// Rutini o güne özel gizler (diğer günlerde durur)
  void skipDay(String subId, String date) {
    subById(subId)?.skip.add(date);
    _commit();
  }

  void unskipDay(String subId, String date) {
    subById(subId)?.skip.remove(date);
    _commit();
  }

  /// Rutini bugünden itibaren tamamen kaldırır (geçmiş veriler durur)
  void setRoutineOff(String subId) {
    final s = subById(subId);
    if (s == null) return;
    s.routine = false;
    s.rh = -1;
    _commit();
  }

  void setRoutineOn(String subId) {
    subById(subId)?.routine = true;
    _commit();
  }

  /// Rutin günlerini ve günlük hatırlatma saatini kaydeder (rh = -1: hatırlatma yok)
  void setRoutineOptions(String subId,
      {required Set<int> days, required int rh, int rm = 0}) {
    final s = subById(subId);
    if (s == null) return;
    s.days = days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : Set<int>.from(days);
    s.rh = rh;
    s.rm = rm;
    if (rh >= 0 && s.nid == 0) s.nid = newNid();
    _commit();
  }

  /// Rutine uygulama / araç bağlar (boş = bağlantıyı kaldır)
  void setRoutineLink(String subId, String link) {
    final s = subById(subId);
    if (s == null) return;
    s.link = link;
    if (link.isNotEmpty && s.nid == 0) s.nid = newNid();
    _commit();
  }

  /// 1.25.99: "Hedef yok / sadece yapıldı" rutini aç-kapa
  void setCheck(String subId, bool v) {
    final s = subById(subId);
    if (s == null) return;
    s.check = v;
    if (v) s.goal = null;
    _commit();
  }

  void setGoal(String subId, double? goal) {
    final s = subById(subId);
    if (s == null) return;
    s.goal = goal;
    _commit();
  }

  /// Alt kategoriyi ve tüm kayıtlarını siler
  void deleteSub(String subId) {
    for (final c in cats) {
      c.subs.removeWhere((s) => s.id == subId);
    }
    entries.removeWhere((e) => e.sub == subId);
    _commit();
  }

  // ----- Kayıt (günlük veri) işlemleri -----

  /// Aynı alt kategoriye günde tek veri: varsa günceller, yoksa ekler
  void setEntry(String subId, String date, double v) {
    final e = entryFor(subId, date);
    if (e != null) {
      e.value = v;
    } else {
      entries.add(Entry(id: newId(), date: date, sub: subId, value: v));
    }
    lastEntryMs = DateTime.now().millisecondsSinceEpoch; // giriş hatırlatması sıfırlanır
    _commit();
    Future.microtask(entryRemSync);
  }

  /// 1.25.85: Rutin o gün "yapıldı" sayılır mı? Hedefli toplanabilir rutinde hedef tutmuşsa;
  /// hedefsiz ya da toplanamayan (kilo gibi) rutinde kayıt varsa.
  bool entryDone(SubCat s, Entry? e) {
    if (e == null) return false;
    if (s.check) return true;
    if (s.goal == null || !s.summable) return true;
    return goalMet(s, e.value);
  }

  /// [date] gününe kadar (o gün dahil) üst üste kaç günlük seri var. Rutinin planlı olmadığı günler
  /// seriyi bozmaz ama saymaz; planlı bir günde yapılmamışsa seri biter.
  int streakOf(SubCat s, DateTime date) {
    var n = 0;
    var d = DateTime(date.year, date.month, date.day);
    if (!entryDone(s, entryFor(s.id, dKey(d)))) return 0;
    for (var i = 0; i < 3650; i++) {
      if (s.scheduledOn(d) || i == 0) {
        if (entryDone(s, entryFor(s.id, dKey(d)))) {
          n++;
        } else {
          break;
        }
      }
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  void deleteEntry(String id) {
    entries.removeWhere((e) => e.id == id);
    _commit();
  }

  /// "Geri al" için silinen kaydı geri koyar
  void restoreEntry(Entry e) {
    if (entryFor(e.sub, e.date) == null && subById(e.sub) != null) {
      entries.add(e);
      _commit();
    }
  }

  // ----- Yapılacaklar -----

  /// Verilen günün yapılacakları (kullanıcının sırasıyla)
  List<Todo> todosFor(String day) => [
        for (final t in todos)
          if (t.day == day) t
      ];

  void addTodo(String text, {String voice = '', String? day}) {
    final t = text.trim();
    if (t.isEmpty) return;
    todos.add(Todo(
        id: newId(),
        text: t,
        voice: voice,
        day: day ?? dKey(DateTime.now()),
        created: DateTime.now().millisecondsSinceEpoch));
    _commit();
  }

  /// Bitmeyen geçmiş maddeleri bugüne taşır (uygulama açılınca / gün değişince)
  void rollTodos() {
    final today = dKey(DateTime.now());
    var changed = false;
    for (final t in todos) {
      if (!t.done && t.day.compareTo(today) < 0) {
        t.day = today;
        changed = true;
      }
    }
    if (changed) _commit();
  }

  /// Maddeyi başka bir güne taşır; hatırlatma saati de aynı gün kadar kayar.
  /// Geri almak için eski gün ve hatırlatma saati verilir.
  void moveTodo(String id, String newDay, {int? remindMs}) {
    final t = todoById(id);
    if (t == null) return;
    if (remindMs != null) {
      t.remindMs = remindMs;
    } else if (t.remindMs > 0 && t.day.isNotEmpty) {
      final diff =
          parseKey(newDay).difference(parseKey(t.day)).inDays;
      final old = DateTime.fromMillisecondsSinceEpoch(t.remindMs);
      t.remindMs = DateTime(old.year, old.month, old.day + diff, old.hour,
              old.minute)
          .millisecondsSinceEpoch;
    }
    t.day = newDay;
    _commit();
  }

  void toggleTodo(String id) {
    for (final t in todos) {
      if (t.id == id) {
        t.done = !t.done;
        break;
      }
    }
    _commit();
  }

  void deleteTodo(String id) {
    todos.removeWhere((t) => t.id == id);
    _commit();
  }

  void restoreTodo(Todo t, {int? index}) {
    if (todos.every((x) => x.id != t.id)) {
      if (index != null && index >= 0 && index <= todos.length) {
        todos.insert(index, t);
      } else {
        todos.add(t);
      }
      _commit();
    }
  }

  int indexOfTodo(String id) => todos.indexWhere((t) => t.id == id);

  Todo? todoById(String id) {
    for (final t in todos) {
      if (t.id == id) return t;
    }
    return null;
  }

  void editTodo(String id, String text) {
    final t = todoById(id);
    final v = text.trim();
    if (t == null || v.isEmpty) return;
    t.text = v;
    _commit();
  }

  /// Sürükleyerek sıralama: verilen kimlik sırası listenin yeni sırası olur
  void setTodoOrder(List<String> ids) {
    final byId = {for (final t in todos) t.id: t};
    final out = <Todo>[for (final id in ids) if (byId[id] != null) byId[id]!];
    for (final t in todos) {
      if (!ids.contains(t.id)) out.add(t);
    }
    todos = out;
    _commit();
  }

  // ----- Araç seçimi, kaza namazı, namaz vakitleri -----
  Set<String> hiddenTools = {}; // Araçlar menüsünde gizlenen araçlar
  List<int> kaza = [0, 0, 0, 0, 0]; // sabah, öğle, ikindi, akşam, yatsı (negatif olabilir)
  bool prayOn = true; // ana ekranda namaz vakitleri
  // Namaz vakti uyarıları: vakit başına -1 = kapalı, aksi halde kaç dk önce (0 = vaktinde)
  List<int> prayAlert = [-1, -1, -1, -1, -1, -1];
  void setPrayAlert(int i, int v) {
    if (i < 0 || i >= prayAlert.length) return;
    prayAlert[i] = v;
    _commit();
  }

  bool evtCat = false; // 'Etkinlikler' haber kategorisi bir kez kuruldu mu
  // ----- Notlar (Araçlar > Kişisel > Notlar) -----
  List<MemoItem> memos = [];
  List<String> memoTags = []; // etiket / klasör adları
  Set<String> memoHomeTags = {}; // ana ekranda kendi bölümü olan etiketler
  List<ImpDate> impDates = []; // kişisel önemli günler
  List<String> impGroups = []; // önemli gün başlıkları

  void impSave(ImpDate x) {
    if (x.nid == 0) x.nid = newNid();
    final i = impDates.indexWhere((e) => e.id == x.id);
    if (i >= 0) {
      impDates[i] = x;
    } else {
      impDates.add(x);
    }
    if (x.group.isNotEmpty && !impGroups.contains(x.group)) impGroups.add(x.group);
    _commit();
  }

  void impDelete(String id) {
    impDates.removeWhere((e) => e.id == id);
    _commit();
  }

  void impRestore(ImpDate x) {
    if (impDates.any((e) => e.id == x.id)) return;
    impDates.add(x);
    _commit();
  }

  void setMemoHomeTag(String tag, bool on) {
    if (on) {
      memoHomeTags.add(tag);
    } else {
      memoHomeTags.remove(tag);
    }
    _commit();
  }

  /// Bir kez yapılan taşıma (1.25.46): eski Yapılacaklar -> "Eski yapılacaklar" listesi;
  /// tekrarlı (tarihli) hatırlatıcılar -> Önemli günler. Eski veriler silinmez.
  /// Taşınan tekrarlı hatırlatıcıların bildirimini [onMovedReminder] iptal eder.
  void migrate46(void Function(Reminder r) onMovedReminder) {
    if (pBool('mig46', false)) return;
    prof['mig46'] = true;
    if (todos.isNotEmpty && !memos.any((m) => m.title == 'Eski yapılacaklar')) {
      final l = List<Todo>.of(todos)..sort((a, b) => a.day.compareTo(b.day));
      memos.add(MemoItem(newId(),
          title: 'Eski yapılacaklar',
          tag: 'Eski',
          isList: true,
          checks: [for (final t in l) MemoCheck(t.day.isEmpty ? t.text : '${t.text} (${t.day})', t.done)]));
      if (!memoTags.contains('Eski')) memoTags.add('Eski');
    }
    for (final r in reminders) {
      if (r.kind != 'repeat' || r.startMs <= 0) continue;
      final unit = r.unit.isEmpty ? 'y' : r.unit;
      impDates.add(ImpDate(newId(),
          group: 'Hatırlatıcılar',
          title: r.text,
          dateMs: r.startMs,
          rep: r.rep < 1 ? 1 : r.rep,
          unit: unit,
          leads: r.early > 0 ? [r.early, 0] : [0],
          nid: newNid()));
      r.enabled = false;
      onMovedReminder(r);
    }
    if (impDates.isNotEmpty && !impGroups.contains('Hatırlatıcılar') && impDates.any((x) => x.group == 'Hatırlatıcılar')) {
      impGroups.add('Hatırlatıcılar');
    }
    _commit();
  }

  /// Notlar: sabitlenenler önde, sonra son değişen önde
  List<MemoItem> memosSorted([String tag = '']) {
    final l = [for (final m in memos) if (tag.isEmpty || m.tag == tag) m];
    l.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updated.compareTo(a.updated);
    });
    return l;
  }

  MemoItem? memoById(String id) {
    for (final m in memos) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Notu ekler ya da günceller; boş not kaydedilmez (varsa silinir)
  void memoSave(MemoItem m, {bool touch = true}) {
    if (touch) m.updated = DateTime.now().millisecondsSinceEpoch;
    final i = memos.indexWhere((x) => x.id == m.id);
    if (m.isEmpty) {
      if (i >= 0) memos.removeAt(i);
    } else if (i >= 0) {
      memos[i] = m;
    } else {
      memos.add(m);
    }
    if (m.tag.isNotEmpty && !memoTags.contains(m.tag)) memoTags.add(m.tag);
    _commit();
  }

  void memoDelete(String id) {
    memos.removeWhere((x) => x.id == id);
    _commit();
  }

  /// "Geri al": silinen notu eski sırasıyla geri koyar
  void memoRestore(MemoItem m) {
    if (memos.any((x) => x.id == m.id)) return;
    memos.add(m);
    _commit();
  }

  void memoAddTag(String name) {
    final t = name.trim();
    if (t.isEmpty || memoTags.contains(t)) return;
    memoTags.add(t);
    _commit();
  }

  /// Etiketi siler; o etiketli notlar etiketsiz kalır (silinmez)
  void memoRemoveTag(String name) {
    memoTags.remove(name);
    for (final m in memos) {
      if (m.tag == name) m.tag = '';
    }
    _commit();
  }

  /// Fotoğrafı notlar için saklar ve dosya adını döner (yedeğe ses kayıtlarıyla birlikte girer)
  Future<String?> memoSaveImage(List<int> bytes, String ext) async {
    try {
      final d = await voiceDir();
      final e = ext.isEmpty ? 'jpg' : ext.toLowerCase().replaceAll('.', '');
      final name = 'memo_${DateTime.now().microsecondsSinceEpoch}_${_seq++}.$e';
      await File('${d.path}/$name').writeAsBytes(bytes);
      return name;
    } catch (_) {
      return null;
    }
  }

  /// Ana ekran arka planı için telefondan seçilen resmi saklar, dosya adını döner
  Future<String?> ambSaveImage(List<int> bytes, String ext) async {
    try {
      final d = await voiceDir();
      final e = ext.isEmpty ? 'jpg' : ext.toLowerCase().replaceAll('.', '');
      final name = 'amb_${DateTime.now().microsecondsSinceEpoch}_${_seq++}.$e';
      await File('${d.path}/$name').writeAsBytes(bytes);
      return name;
    } catch (_) {
      return null;
    }
  }

  /// Arka plan resmini siler (dosya yoksa sessizce geçer)
  Future<void> ambDeleteImage(String name) async {
    try {
      final d = await voiceDir();
      final f = File('${d.path}/$name');
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  // Ayarlar > Uygulamalar: kapatılan bölümler (veriler silinmez)
  Set<String> hiddenApps = {};
  bool appHidden(String id) => hiddenApps.contains(id);
  void setAppHidden(String id, bool hidden) {
    if (hidden) {
      hiddenApps.add(id);
    } else {
      hiddenApps.remove(id);
    }
    _commit();
  }

  // Canlı TV kanalları ve kategorileri
  List<TvChan> tvChans = [];
  List<TvCat> tvCats = [];

  // ---- İsteklerim (radyoda / çalarda duyulan şarkılar) ----
  List<Wish> wishes = [];

  bool hasWish(String title, String artist) => wishes.any((w) =>
      w.title.toLowerCase() == title.toLowerCase() &&
      w.artist.toLowerCase() == artist.toLowerCase());

  /// Eklendiyse true; aynısı zaten varsa false
  bool addWish(String title, String artist, String from) {
    final t = title.trim();
    if (t.isEmpty || hasWish(t, artist.trim())) return false;
    wishes.insert(
        0,
        Wish(newId(), t, artist.trim(), from,
            DateTime.now().millisecondsSinceEpoch));
    _commit();
    return true;
  }

  void removeWish(String id) {
    wishes.removeWhere((w) => w.id == id);
    _commit();
  }

  void restoreWish(Wish w, int index) {
    if (wishes.any((x) => x.id == w.id)) return;
    wishes.insert(index.clamp(0, wishes.length).toInt(), w);
    _commit();
  }

  /// Dizinden eklenen radyonun kapağını kaydeder
  void setStationArt(String url, String art) {
    if (art.isEmpty) return;
    for (final c in radCats) {
      for (final st in c.stations) {
        if (st.url == url && st.art != art) {
          st.art = art;
          _commit();
          return;
        }
      }
    }
  }

  /// Ekran açılırken: en az bir kategori olsun
  void tvReady() => _tvEnsure();

  /// En az bir kategori olsun; kategorisiz kanallar ilk kategoriye geçsin
  void _tvEnsure() {
    if (tvCats.isEmpty) {
      tvCats.add(TvCat(id: 'tvgen', name: tx('Genel')));
    }
    final ids = {for (final c in tvCats) c.id};
    for (final c in tvChans) {
      if (!ids.contains(c.cat)) c.cat = tvCats.first.id;
    }
  }

  TvCat? tvCatById(String id) {
    for (final c in tvCats) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Kategorideki kanallar (listedeki sırayla)
  List<TvChan> tvIn(String catId) =>
      [for (final c in tvChans) if (c.cat == catId) c];

  /// Ada göre kategori bulur (büyük/küçük harf fark etmez); yoksa oluşturur
  String tvCatByName(String name) {
    final n = name.trim().toLowerCase();
    for (final c in tvCats) {
      if (c.name.trim().toLowerCase() == n) return c.id;
    }
    final c = TvCat(id: newId(), name: name.trim());
    tvCats.add(c);
    return c.id;
  }

  void addTvCat(String name) {
    tvCats.add(TvCat(id: newId(), name: name.trim()));
    _commit();
  }

  void renameTvCat(String id, String name) {
    tvCatById(id)?.name = name.trim();
    _commit();
  }

  /// Kategoriyi siler; içindeki kanallar ilk kalan kategoriye geçer
  bool removeTvCat(String id) {
    if (tvCats.length < 2) return false;
    final c = tvCatById(id);
    if (c == null) return false;
    tvCats.removeWhere((x) => x.id == id);
    for (final ch in tvChans) {
      if (ch.cat == id) ch.cat = tvCats.first.id;
    }
    _commit();
    return true;
  }

  void toggleTvCat(String id) {
    final c = tvCatById(id);
    if (c == null) return;
    c.open = !c.open;
    _commit();
  }

  void moveTvCat(int from, int to) {
    if (from < 0 || from >= tvCats.length) return;
    final x = tvCats.removeAt(from);
    tvCats.insert(to.clamp(0, tvCats.length).toInt(), x);
    _commit();
  }

  /// Kategori içinde kanal sırasını değiştirir
  void moveTvChan(String catId, int from, int to) {
    final items = tvIn(catId);
    if (from < 0 || from >= items.length) return;
    final x = items.removeAt(from);
    items.insert(to.clamp(0, items.length).toInt(), x);
    tvChans = [
      for (final c in tvCats)
        ...(c.id == catId ? items : tvIn(c.id)),
    ];
    _commit();
  }

  TvChan addTvChan(String name, String url, {String? catId}) {
    _tvEnsure();
    final cid = (catId != null && tvCatById(catId) != null)
        ? catId
        : tvCats.first.id;
    final c = TvChan(newId(), name.trim(), url.trim(), cat: cid);
    tvChans.add(c);
    _commit();
    return c;
  }

  void updateTvChan(TvChan c, String name, String url, {String? catId}) {
    c.name = name.trim();
    c.url = url.trim();
    if (catId != null && tvCatById(catId) != null) c.cat = catId;
    _commit();
  }

  void toggleTvFav(TvChan c) {
    c.fav = !c.fav;
    _commit();
  }

  void removeTvChan(TvChan c) {
    tvChans.remove(c);
    _commit();
  }

  /// Aynı adresli kanalı kaldırır (dizinden "Kaldır")
  void removeTvChanByUrl(String url) {
    tvChans.removeWhere((c) => c.url == url);
    _commit();
  }

  void restoreTvChan(TvChan c, int index) {
    _tvEnsure();
    if (tvCatById(c.cat) == null) c.cat = tvCats.first.id;
    tvChans.insert(index.clamp(0, tvChans.length).toInt(), c);
    _commit();
  }

  /// Hazır listeden ekler (ad, adres, kategori adı); aynı adresi olanı atlar.
  /// Eklenen sayısını döndürür.
  int addTvPresets(List<(String, String, String)> list) {
    var n = 0;
    for (final p in list) {
      if (tvChans.any((t) => t.url == p.$2)) continue;
      final cid = tvCatByName(p.$3);
      tvChans.add(TvChan(newId(), p.$1, p.$2, cat: cid));
      n++;
    }
    if (n > 0) _commit();
    return n;
  }

  // Sesli komut ayarları
  bool voiceListen = false; // uygulama açıkken uyandırma kelimesini sürekli dinle
  String voiceWake = 'Günlük'; // uyandırma kelimesi
  bool voiceSpeak = true; // komut anlaşılınca kısa sesli yanıt
  bool voiceConfirm = true; // kayıt eklemeden önce onay iste
  void setVoiceListen(bool v) {
    voiceListen = v;
    _commit();
  }

  void setVoiceWake(String v) {
    final t = v.trim();
    voiceWake = t.isEmpty ? 'Günlük' : t;
    _commit();
  }

  void setVoiceSpeak(bool v) {
    voiceSpeak = v;
    _commit();
  }

  void setVoiceConfirm(bool v) {
    voiceConfirm = v;
    _commit();
  }

  String lastRadioId = ''; // en son çalınan radyo (sesli komut: "radyo çal")
  void setLastRadio(String id) {
    if (lastRadioId == id) return;
    lastRadioId = id;
    _commit();
  }

  bool linesOn = true; // hava ve namaz yazı satırları görünsün mü (başlıktaki simgeyle)
  void setLinesOn(bool v) {
    linesOn = v;
    _commit();
  }

  // ---- Kişisel profil ve giriş hatırlatması ----
  // prof: tek bir harita (cinsiyet, boy, kilo, uyanma/uyku, mesai, spor, hatırlatma ayarları ...)
  Map<String, dynamic> prof = {};
  int lastEntryMs = 0; // son veri girişinin zamanı (giriş hatırlatması için)
  int pInt(String k, int d) => (prof[k] as num?)?.toInt() ?? d;
  double? pNum(String k) => (prof[k] as num?)?.toDouble();
  String pStr(String k, [String d = '']) => (prof[k] ?? d).toString();
  bool pBool(String k, bool d) => prof[k] is bool ? prof[k] as bool : d;
  // ---- Ana ekran kısayolları (araç sayfalarındaki raptiye) ----
  static const kDefaultShortcuts = ['routinetool', 'memo', 'diarytool', 'wx'];
  List<String> get homeShortcuts {
    if (!prof.containsKey('hsc')) return List.of(kDefaultShortcuts);
    final s = pStr('hsc');
    return s.isEmpty ? <String>[] : s.split(',');
  }
  bool shortcutOn(String id) => homeShortcuts.contains(id);
  // 1.25.100: Bağlantı kısayolları (ders / konu / borsa / medya sekmesi...). prof 'hlp' = JSON [[link, ad], ...].
  // Simge kaydedilmez, linkIcon(link)'ten bulunur (simge ağaç-budama hatası olmasın diye).
  List<List<String>> get linkPins {
    try {
      final l = jsonDecode(pStr('hlp', '[]')) as List;
      return [for (final e in l) [for (final x in (e as List)) x.toString()]];
    } catch (_) {
      return [];
    }
  }

  bool linkPinOn(String link) => linkPins.any((e) => e.first == link);
  void toggleLinkPin(String link, String label) {
    final l = linkPins;
    if (l.any((e) => e.first == link)) {
      l.removeWhere((e) => e.first == link);
    } else {
      l.add([link, label]);
    }
    setProf('hlp', jsonEncode(l));
  }

  void setShortcut(String id, bool on) {
    final l = homeShortcuts..remove(id);
    if (on) l.add(id);
    setProf('hsc', l.join(','));
  }

  void setProf(String k, dynamic v) {
    if (v == null) {
      prof.remove(k);
    } else {
      prof[k] = v;
    }
    _commit();
  }

  void markEntryNow() {
    lastEntryMs = DateTime.now().millisecondsSinceEpoch;
    _commit();
  }

  // ---- Ana ekran düzeni: bölüm sırası ve üst bar simgeleri ----
  static const kHomeOrder = ['wx', 'pr', 'routine', 'todo', 'note', 'memo', 'other'];

  /// Bölüm ana ekranda gösteriliyor mu (Notlar varsayılan kapalı; diğerleri açık)
  bool homeOn(String id) {
    if (id == 'memo') return pBool('memohome', false);
    if (id == 'routine') return pBool('hon_routine', false); // 1.25.51: Rutinler satırı artık varsayılan kapalı (kısayol var)
    // Yapılacaklar, Günlük, Hatırlatıcı: varsayılan kapalı (ana ekranda yalnız Rutinler); anahtarla eklenir
    return pBool('hon_$id', false);
  }
  void setHomeOn(String id, bool on) {
    if (id == 'memo') {
      setProf('memohome', on);
    } else {
      if (id == 'routine') {
        setProf('hon_routine', on); // homeOn('routine') de 'hon_routine' okur (1.25.57 düzeltmesi)
      } else {
        setProf('hon_$id', on);
      }
    }
  }
  static const kIconOrder = ['menu', 'study', 'short', 'mic', 'tools', 'media'];
  List<String> secOrder = List.of(kHomeOrder);
  List<String> iconOrder = List.of(kIconOrder);
  Set<String> iconOff = {};
  // Kayıtlı sıradaki bilinmeyenleri atar, eksik olanları sona ekler
  static List<String> _fixOrder(dynamic raw, List<String> all) {
    final out = <String>[];
    if (raw is List) {
      for (final e in raw) {
        final k = e.toString();
        if (all.contains(k) && !out.contains(k)) out.add(k);
      }
    }
    for (final k in all) {
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  void setSecOrder(List<String> v) {
    secOrder = _fixOrder(v, kHomeOrder);
    _commit();
  }

  void setIconOrder(List<String> v) {
    iconOrder = _fixOrder(v, kIconOrder);
    _commit();
  }

  void setIconOn(String id, bool on) {
    on ? iconOff.remove(id) : iconOff.add(id);
    _commit();
  }

  void resetHomeLayout() {
    secOrder = List.of(kHomeOrder);
    iconOrder = List.of(kIconOrder);
    iconOff = {};
    _commit();
  }

  int homeTheme = 1; // ana sayfa teması: 1 = eski düzen, 2 = üst bar + tarih satırı, 3 = alt bar düzeni
  void setHomeTheme(int v) {
    homeTheme = v.clamp(1, 3).toInt();
    _commit();
  }

  bool wxBarOpen = false; // hava durumu barı açık mı (sembolle açılır/kapanır, kalıcı)
  void setWxBarOpen(bool v) {
    wxBarOpen = v;
    _commit();
  }
  int wxPlace = 0; // hava: 0 üst bar, 1 sol sütun
  int prayPlace = 0; // namaz vakitleri: 0 üst bar, 1 sol sütun
  Map<String, dynamic> prayCache = {}; // {'d': gün, 'k': konum, 't': [6 saat]}

  void setToolHidden(String id, bool hidden) {
    if (hidden) {
      hiddenTools.add(id);
    } else {
      hiddenTools.remove(id);
    }
    _commit();
  }

  void setKaza(int i, int v) {
    if (i < 0 || i >= kaza.length) return;
    kaza[i] = v;
    _commit();
  }

  void setWxPlace(int v) {
    wxPlace = v == 1 ? 1 : 0;
    _commit();
  }

  void setPrayPlace(int v) {
    prayPlace = v == 1 ? 1 : 0;
    _commit();
  }

  void setPrayOn(bool v) {
    prayOn = v;
    _commit();
  }

  void setPrayCache(Map<String, dynamic> c) {
    prayCache = c;
    _persist();
  }

  // ----- Cüzdan -----
  List<Wallet> wallets = [];
  List<WalletTx> wtx = [];
  List<WalletDebt> wdebts = [];
  List<String> walletExpCats = List.of(defaultExpCats);
  List<String> walletIncCats = List.of(defaultIncCats);
  String walletSel = ''; // seçili cüzdan ('' = ilk, '*' = hepsi)

  Wallet addWallet(String name) {
    final w = Wallet(newId(), name.trim());
    wallets.add(w);
    walletSel = w.id;
    _commit();
    return w;
  }

  void renameWallet(Wallet w, String name) {
    w.name = name.trim();
    _commit();
  }

  void deleteWallet(Wallet w) {
    wallets.remove(w);
    wtx.removeWhere((t) => t.wid == w.id);
    wdebts.removeWhere((d) => d.wid == w.id);
    if (walletSel == w.id) walletSel = '';
    _commit();
  }

  void selectWallet(String id) {
    walletSel = id;
    _commit();
  }

  void walletAddTx(WalletTx t) {
    wtx.add(t);
    _commit();
  }

  void walletRemoveTx(WalletTx t) {
    wtx.remove(t);
    _commit();
  }

  void walletSave() => _commit();

  void walletAddDebt(WalletDebt d) {
    wdebts.add(d);
    _commit();
  }

  void walletRemoveDebt(WalletDebt d) {
    wdebts.remove(d);
    _commit();
  }

  void walletSetCats(bool income, List<String> l) {
    if (income) {
      walletIncCats = l;
    } else {
      walletExpCats = l;
    }
    _commit();
  }

  int newNid() => nextNid++;

  /// Maddeye hatırlatma koy (ms=0 → kaldır)
  void setTodoReminder(String id, {required int ms, int every = 0, int count = 1}) {
    final t = todoById(id);
    if (t == null) return;
    if (ms > 0 && t.nid == 0) t.nid = newNid();
    t.remindMs = ms;
    t.remindEvery = every;
    t.remindCount = count;
    _commit();
  }

  // ----- Hatırlatıcılar -----

  Reminder addReminder(Reminder r) {
    reminders.add(r);
    _commit();
    return r;
  }

  void updateReminder(Reminder r) {
    _commit();
  }

  void toggleReminder(String id) {
    for (final r in reminders) {
      if (r.id == id) {
        r.enabled = !r.enabled;
        break;
      }
    }
    _commit();
  }

  void deleteReminder(String id) {
    reminders.removeWhere((r) => r.id == id);
    _commit();
  }

  void restoreReminder(Reminder r, {int? index}) {
    if (reminders.every((x) => x.id != r.id)) {
      if (index != null && index >= 0 && index <= reminders.length) {
        reminders.insert(index, r);
      } else {
        reminders.add(r);
      }
      _commit();
    }
  }

  // ----- Serbest satırlar -----

  FreeRow addFree(String date, String title, String text, {int remindMs = 0}) {
    final f = FreeRow(
        id: newId(),
        date: date,
        title: title,
        text: text,
        remindMs: remindMs,
        nid: remindMs > 0 ? newNid() : 0);
    freeRows.add(f);
    fxMarkAdded();
    _commit();
    return f;
  }

  /// Serbest satırı günceller (tarih ve hatırlatma da değişebilir)
  FreeRow? updateFree(String id, String title, String text,
      {String? date, int remindMs = 0}) {
    FreeRow? hit;
    for (final f in freeRows) {
      if (f.id == id) {
        f.title = title;
        f.text = text;
        if (date != null) f.date = date;
        f.remindMs = remindMs;
        if (remindMs > 0 && f.nid == 0) f.nid = newNid();
        hit = f;
        break;
      }
    }
    _commit();
    return hit;
  }

  void deleteFree(String id) {
    freeRows.removeWhere((f) => f.id == id);
    _commit();
  }

  void restoreFree(FreeRow f) {
    if (freeRows.every((x) => x.id != f.id)) {
      freeRows.add(f);
      _commit();
    }
  }

  void clearDoneTodos({String? day}) {
    todos.removeWhere((t) => t.done && (day == null || t.day == day));
    _commit();
  }

  // ----- Günün notu (günlük) -----

  String noteOf(String date) => notes[date] ?? '';

  List<String> voicesOf(String date) => voices[date] ?? const [];

  void addVoice(String date, String name) {
    (voices[date] ??= []).add(name);
    _commit();
  }

  // 1.25.106: günlük fotoğrafları (dosyalar voice/ klasöründe durur, böylece yedek zip'ine de girer)
  List<String> photosOf(String date) => photos[date] ?? const [];

  void addPhoto(String date, String name) {
    (photos[date] ??= []).add(name);
    _commit();
  }

  void removePhoto(String date, String name) {
    photos[date]?.remove(name);
    if (photos[date]?.isEmpty ?? false) photos.remove(date);
    _commit();
    () async {
      try {
        final d = await voiceDir();
        final f = File('${d.path}/$name');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }();
  }

  void removeVoice(String date, String name) {
    voices[date]?.remove(name);
    if (voices[date]?.isEmpty ?? false) voices.remove(date);
    _commit();
    () async {
      try {
        final d = await voiceDir();
        final f = File('${d.path}/$name');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }();
  }

  /// Ses kayıtlarının tutulduğu klasör (uygulamanın kendi alanı)
  Future<Directory> voiceDir() async {
    final base = await _baseDir();
    final d = Directory('${base.path}/voice');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Boş metin notu siler. notify=false: yazarken ekranı yeniden çizmeden
  /// sadece telefona kaydeder (not ekranı bunu kullanır).
  void setNote(String date, String text, {bool notify = true}) {
    if (text.trim().isEmpty) {
      notes.remove(date);
    } else {
      notes[date] = text;
    }
    if (notify) {
      _commit();
    } else {
      _persist();
    }
  }

  // ----- Uygulama kilidi -----

  bool get lockEnabled => lockHash != null;

  /// Kilidi devreye sokar (kilit ekranı açılır)
  void lock() {
    if (lockEnabled && !locked) {
      locked = true;
      notifyListeners();
    }
  }

  void unlock() {
    if (locked) {
      locked = false;
      notifyListeners();
    }
  }

  /// Yeni şifre belirler (eskisi varsa değiştirir)
  void setPassword(String pw, String hint) {
    lockSalt = _randomSalt();
    lockHash = hashPassword(pw, lockSalt!);
    lockHint = hint.trim();
    _commit();
  }

  bool checkPassword(String pw) {
    final s = lockSalt;
    final h = lockHash;
    if (s == null || h == null) return true;
    return hashPassword(pw, s) == h;
  }

  /// Kilidi tamamen kaldırır
  void removePassword() {
    lockSalt = null;
    lockHash = null;
    lockHint = '';
    locked = false;
    _commit();
  }

  // ----- Ayarlar -----

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _commit();
  }

  void setAccent(int i) {
    accent = i;
    _commit();
  }

  /// Renk skalasından özel vurgu rengi (accent = -1)
  void setCustomAccent(Color c) {
    customAccent = c;
    accent = -1;
    _commit();
  }

  /// Dili değiştirir. Adı değiştirilmemiş hazır öğeler yeni dile çevrilir.
  void setLang(String l) {
    if (l == lang) return;
    final old = lang;
    for (final c in cats) {
      final ck = c.key;
      if (ck != null &&
          _presetCat.containsKey(ck) &&
          c.name == presetCatName(ck, old)) {
        c.name = presetCatName(ck, l);
      }
      for (final s in c.subs) {
        final sk = s.key;
        if (sk != null && _presetSub.containsKey(sk)) {
          if (s.name == presetSubName(sk, old)) s.name = presetSubName(sk, l);
          if (s.unit == presetSubUnit(sk, old)) s.unit = presetSubUnit(sk, l);
        }
      }
    }
    lang = l;
    appLang = l;
    _commit();
  }

  // ----- Ana ekran satır sırası -----

  /// Sıralama sırasında kullanılır: küçük sayı = daha üstte
  int rankOf(String subId) {
    final i = homeOrder.indexOf(subId);
    return i < 0 ? 1 << 30 : i;
  }

  /// Ekranda görünen satırların yeni sırasını kaydeder. Görünmeyen
  /// alt kategorilerin yerleri korunur (sadece görünenler kendi aralarında
  /// yer değiştirir).
  void setHomeOrder(List<String> visibleNew) {
    final exists = <String>{
      for (final c in cats)
        for (final s in c.subs) s.id,
      for (final f in freeRows) f.id,
    };
    final all = homeOrder.where(exists.contains).toList();
    for (final c in cats) {
      for (final s in c.subs) {
        if (!all.contains(s.id)) all.add(s.id);
      }
    }
    for (final f in freeRows) {
      if (!all.contains(f.id)) all.add(f.id);
    }
    final vis = visibleNew.toSet();
    final slots = <int>[
      for (var i = 0; i < all.length; i++)
        if (vis.contains(all[i])) i,
    ];
    for (var k = 0; k < slots.length && k < visibleNew.length; k++) {
      all[slots[k]] = visibleNew[k];
    }
    homeOrder = all;
    _commit();
  }

  // ----- Özlü sözler -----

  /// Seçili türlerdeki sözlerin birleşik listesi
  List<QuoteItem> quotePool() {
    final out = <QuoteItem>[];
    for (final k in ['motivation', 'ayet', 'hadis']) {
      if (quoteKinds.contains(k)) out.addAll(builtInQuotes(k, lang));
    }
    if (quoteKinds.contains('custom')) {
      out.addAll(customQuotes.map((t) => QuoteItem(t, '')));
    }
    return out;
  }

  /// Zaman dilimi numarası: söz bu dilim boyunca aynı kalır
  /// Söz değişim sıklığı (dakika): 'quoteMin' yazılmışsa o; yoksa eski saat ayarı x 60 (0 = her açılışta)
  int get quoteMinutes => pInt('quoteMin', quoteHours * 60);

  int quoteSlot() => quoteMinutes <= 0
      ? 0
      : DateTime.now().millisecondsSinceEpoch ~/ (quoteMinutes * 60000);

  /// Şu an gösterilecek söz (kapalı / gizli / liste boşsa null)
  QuoteItem? currentQuote() {
    if (!quotesOn) return null;
    if (_hiddenSlot == quoteSlot()) return null;
    final pool = quotePool();
    if (pool.isEmpty) return null;
    final base = (quoteMinutes <= 0 ? _openSeed : quoteSlot()) + _quoteBump;
    final idx = ((base * 1103515245 + 12345) & 0x7fffffff) % pool.length;
    return pool[idx];
  }

  void nextQuote() {
    _quoteBump++;
    notifyListeners();
  }

  void hideQuote() {
    _hiddenSlot = quoteSlot();
    notifyListeners();
  }

  void setQuotesOn(bool v) {
    quotesOn = v;
    _hiddenSlot = -1;
    _commit();
  }

  void toggleQuoteKind(String kind) {
    if (quoteKinds.contains(kind)) {
      quoteKinds.remove(kind);
    } else {
      quoteKinds.add(kind);
    }
    _hiddenSlot = -1;
    _commit();
  }

  void setQuoteHours(int h) {
    quoteHours = h;
    _hiddenSlot = -1;
    _commit();
  }

  void setQuoteMinutes(int m) {
    prof['quoteMin'] = m < 0 ? 0 : m;
    _hiddenSlot = -1;
    _commit();
  }

  void addCustomQuote(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    customQuotes.add(t);
    _commit();
  }

  void deleteCustomQuote(int index) {
    if (index < 0 || index >= customQuotes.length) return;
    customQuotes.removeAt(index);
    _commit();
  }

  // ----- Yedek (panoya kopyala / yapıştırarak geri yükle) -----

  /// Tüm veriyi (kategoriler, kayıtlar, yapılacaklar, günlük notları, ayarlar)
  /// tek bir metin olarak verir
  String exportBackup() {
    final m = _snapshot();
    m.remove('lock'); // şifre özeti yedek metnine girmez
    return jsonEncode(m);
  }

  /// Yedek metnini yükler. Başarılıysa null, değilse hata mesajı döner.
  /// Hata olursa mevcut veri korunur.
  String? importBackup(String text) {
    final before = _snapshot();
    try {
      final j = jsonDecode(text.trim());
      if (j is! Map<String, dynamic> ||
          (j['cats'] == null && j['entries'] == null)) {
        return tx('Bu bir Daily Routine yedeği gibi görünmüyor.');
      }
      _load(j);
      lastBuild = appBuild; // yedekten gelen eski sürüm numarası pencereyi tetiklemesin
      _commit();
      return null;
    } catch (e) {
      try {
        _load(before); // yarım kalan yüklemeyi geri al
      } catch (_) {}
      return tx('Yedek okunamadı: {0}', [_short(e)]);
    }
  }

  void markIntroSeen() {
    seenIntro = true;
    _commit();
  }
}

// ---------------------------------------------------------------
// CÜZDAN modelleri (tutarlar kuruş cinsinden tam sayı tutulur)
// ---------------------------------------------------------------
/// Canlı TV kanalı (Müzik ve Radyo > TV sekmesi)
class TvChan {
  final String id;
  String name;
  String url;
  bool fav;
  String cat; // kategori kimliği
  TvChan(this.id, this.name, this.url, {this.fav = false, this.cat = ''});
  Map<String, dynamic> toJson() =>
      {'id': id, 'n': name, 'u': url, 'f': fav, 'c': cat};
  factory TvChan.fromJson(Map<String, dynamic> j) => TvChan(
      j['id'].toString(), (j['n'] ?? '').toString(), (j['u'] ?? '').toString(),
      fav: (j['f'] as bool?) ?? false, cat: (j['c'] ?? '').toString());
}

/// TV kategorisi (ör. Genel, Haber, Spor)
class TvCat {
  final String id;
  String name;
  bool open;
  TvCat({required this.id, required this.name, this.open = true});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'open': open};
  factory TvCat.fromJson(Map<String, dynamic> j) => TvCat(
      id: j['id'].toString(),
      name: (j['name'] ?? '').toString(),
      open: (j['open'] as bool?) ?? true);
}

/// "İsteklerim" listesindeki şarkı
class Wish {
  final String id;
  String title; // şarkı adı
  String artist; // sanatçı (bilinmiyorsa '')
  String from; // hangi radyodan / çalardan eklendi
  int at; // ekleme zamanı (ms)
  Wish(this.id, this.title, this.artist, this.from, this.at);
  Map<String, dynamic> toJson() =>
      {'id': id, 't': title, 'a': artist, 'f': from, 'at': at};
  factory Wish.fromJson(Map<String, dynamic> j) => Wish(
      j['id'].toString(),
      (j['t'] ?? '').toString(),
      (j['a'] ?? '').toString(),
      (j['f'] ?? '').toString(),
      (j['at'] as num?)?.toInt() ?? 0);
  String get query => artist.isEmpty ? title : '$artist $title';
}

class Wallet {
  final String id;
  String name;
  Wallet(this.id, this.name);
  Map<String, dynamic> toJson() => {'id': id, 'n': name};
  factory Wallet.fromJson(Map<String, dynamic> j) =>
      Wallet(j['id'].toString(), (j['n'] ?? '').toString());
}

/// Harcama / gelir kaydı. pay: 0 peşin, 1 kredi kartı, 2 banka kartı
class WalletTx {
  final String id;
  String wid;
  int ms; // gün (yalnızca tarih)
  int amount; // kuruş
  bool income;
  String cat;
  int pay;
  String note;
  WalletTx(this.id, this.wid, this.ms, this.amount, this.income, this.cat,
      this.pay, this.note);
  Map<String, dynamic> toJson() => {
        'id': id,
        'w': wid,
        'ms': ms,
        'a': amount,
        'in': income,
        'c': cat,
        'p': pay,
        'n': note,
      };
  factory WalletTx.fromJson(Map<String, dynamic> j) => WalletTx(
        j['id'].toString(),
        (j['w'] ?? '').toString(),
        (j['ms'] as num?)?.toInt() ?? 0,
        (j['a'] as num?)?.toInt() ?? 0,
        (j['in'] as bool?) ?? false,
        (j['c'] ?? '').toString(),
        (j['p'] as num?)?.toInt() ?? 0,
        (j['n'] ?? '').toString(),
      );
}

/// Borç (theirs=false: ben borçluyum) veya alacak (theirs=true: bana borçlu)
class WalletDebt {
  final String id;
  String wid;
  bool theirs;
  String person;
  int total; // kuruş
  int ms; // tarih
  int dueMs; // vade (0 = yok)
  String note;
  bool remind;
  int nid;
  List<List<int>> pays; // [ms, kuruş]
  WalletDebt(this.id, this.wid, this.theirs, this.person, this.total, this.ms,
      this.dueMs, this.note, this.remind, this.nid, this.pays);
  int get paid => pays.fold<int>(0, (a, b) => a + b[1]);
  int get left => total - paid < 0 ? 0 : total - paid;
  bool get done => left <= 0;
  Map<String, dynamic> toJson() => {
        'id': id,
        'w': wid,
        't': theirs,
        'who': person,
        'a': total,
        'ms': ms,
        'due': dueMs,
        'n': note,
        'rem': remind,
        'nid': nid,
        'pays': pays,
      };
  factory WalletDebt.fromJson(Map<String, dynamic> j) => WalletDebt(
        j['id'].toString(),
        (j['w'] ?? '').toString(),
        (j['t'] as bool?) ?? false,
        (j['who'] ?? '').toString(),
        (j['a'] as num?)?.toInt() ?? 0,
        (j['ms'] as num?)?.toInt() ?? 0,
        (j['due'] as num?)?.toInt() ?? 0,
        (j['n'] ?? '').toString(),
        (j['rem'] as bool?) ?? false,
        (j['nid'] as num?)?.toInt() ?? 0,
        [
          for (final x in ((j['pays'] as List?) ?? []))
            [(x as List)[0] as int, x[1] as int]
        ],
      );
}

const defaultExpCats = [
  'Market', 'Yemek-kafe', 'Ulaşım', 'Akaryakıt', 'Fatura', 'Kira', 'Sağlık',
  'Giyim', 'Eğlence', 'Eğitim', 'Diğer'
];
const defaultIncCats = ['Maaş', 'Ek gelir', 'Diğer'];
