// 1.25.111: Google hesabı ile giriş + Google Drive'a yedekleme (uygulamaya özel gizli klasör: appDataFolder).
// Yedek, uygulamanın kendi gizli alanına gider; Drive'ında dosya olarak görünmez, başka uygulama okuyamaz.
// Dosyalar: DailyRoutine-<tarih>.zip (en yeni 3 yedek tutulur). Aynı .zip biçimi (veriler + ses + fotoğraf).
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'backup.dart';
import 'data.dart';
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';

const _kScope = 'https://www.googleapis.com/auth/drive.appdata';
const _kApi = 'https://www.googleapis.com/drive/v3/files';
const _kUp = 'https://www.googleapis.com/upload/drive/v3/files';
const _kKeep = 3; // Drive'da tutulan yedek sayısı

final GoogleSignIn _gs = GoogleSignIn(scopes: [_kScope]);

String _gstamp() {
  final n = DateTime.now();
  String t(int x) => x.toString().padLeft(2, '0');
  return '${n.year}-${t(n.month)}-${t(n.day)}_${t(n.hour)}${t(n.minute)}';
}

/// Oturum açık mı? (sessiz giriş denenir). Açıksa hesabı döndürür.
Future<GoogleSignInAccount?> gdriveAccount() async {
  try {
    return _gs.currentUser ?? await _gs.signInSilently();
  } catch (_) {
    return null;
  }
}

/// Giriş penceresini açar. Hata olursa metin döner (başarıda null).
Future<String?> gdriveSignIn() async {
  try {
    final a = await _gs.signIn();
    if (a == null) return tx('Giriş iptal edildi.');
    // Drive izni verilmemişse (kullanıcı onay kutusunu kapatmışsa) açıkça uyar
    final ok = await _gs.canAccessScopes([_kScope]);
    if (!ok) {
      final r = await _gs.requestScopes([_kScope]);
      if (!r) return tx('Drive izni verilmedi.');
    }
    store.setProf('gdon', 1);
    return null;
  } catch (e) {
    return '$e';
  }
}

Future<void> gdriveSignOut() async {
  try {
    await _gs.signOut();
  } catch (_) {}
  store.setProf('gdon', 0);
}

Future<Map<String, String>?> _hdr() async {
  final a = await gdriveAccount();
  if (a == null) return null;
  return await a.authHeaders;
}

class _GFile {
  final String id, name;
  _GFile(this.id, this.name);
}

/// Gizli klasördeki yedekleri (en yeni üstte) listeler
Future<List<_GFile>> _list(Map<String, String> h) async {
  final u = Uri.parse(
      '$_kApi?spaces=appDataFolder&orderBy=createdTime%20desc&pageSize=50&fields=files(id,name,createdTime)');
  final r = await http.get(u, headers: h);
  if (r.statusCode != 200) throw Exception('Drive ${r.statusCode}: ${r.body}');
  final js = jsonDecode(r.body) as Map<String, dynamic>;
  return [
    for (final f in (js['files'] as List? ?? const []))
      _GFile(f['id'] as String, f['name'] as String)
  ];
}

/// Yedeği Drive'a yükler. Başarıda null, hatada metin döner.
Future<String?> gdriveUpload() async {
  try {
    final h = await _hdr();
    if (h == null) return tx('Google oturumu açık değil.');
    final zip = await buildBackupZip();
    const b = 'gunlukbnd7a1';
    final meta = jsonEncode({
      'name': 'DailyRoutine-${_gstamp()}.zip',
      'parents': ['appDataFolder'],
    });
    final body = BytesBuilder()
      ..add(utf8.encode('--$b\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'))
      ..add(utf8.encode('--$b\r\nContent-Type: application/zip\r\n\r\n'))
      ..add(zip)
      ..add(utf8.encode('\r\n--$b--'));
    final r = await http.post(
      Uri.parse('$_kUp?uploadType=multipart'),
      headers: {...h, 'Content-Type': 'multipart/related; boundary=$b'},
      body: body.toBytes(),
    );
    if (r.statusCode != 200) return 'Drive ${r.statusCode}: ${r.body}';
    // Eski yedekleri temizle: en yeni _kKeep tanesi kalır
    try {
      final all = await _list(h);
      for (final f in all.skip(_kKeep)) {
        await http.delete(Uri.parse('$_kApi/${f.id}'), headers: h);
      }
    } catch (_) {}
    final now = DateTime.now().millisecondsSinceEpoch;
    store.setProf('lastgd', now);
    store.setProf('lastbk', now);
    return null;
  } catch (e) {
    return '$e';
  }
}

/// Otomatik yedekten çağrılır: Drive yedeği açıksa ve süre dolduysa yükler (sessizce)
Future<void> gdriveAutoTick() async {
  try {
    if (store.pInt('gdon', 0) != 1) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - store.pInt('lastgd', 0) < backupIntervalDays() * 86400000) return;
    final err = await gdriveUpload();
    store.setProf('gderr', err ?? '');
  } catch (_) {}
}

/// En yeni Drive yedeğini indirip geri yükler. Başarıda null.
Future<String?> gdriveRestoreLatest() async {
  try {
    final h = await _hdr();
    if (h == null) return tx('Google oturumu açık değil.');
    final all = await _list(h);
    if (all.isEmpty) return tx('Drive\'da yedek bulunamadı.');
    final r = await http.get(Uri.parse('$_kApi/${all.first.id}?alt=media'), headers: h);
    if (r.statusCode != 200) return 'Drive ${r.statusCode}';
    return await restoreFromBytes(Uint8List.fromList(r.bodyBytes));
  } catch (e) {
    return '$e';
  }
}

/// Ayarlar > Yedekleme sayfasına konan Google Drive bölümü
class GDriveTile extends StatefulWidget {
  const GDriveTile({super.key});
  @override
  State<GDriveTile> createState() => _GDriveTileState();
}

class _GDriveTileState extends State<GDriveTile> {
  String? _mail;
  bool _busy = false;
  String _msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = store.pInt('gdon', 0) == 1 ? await gdriveAccount() : null;
    if (mounted) setState(() => _mail = a?.email);
  }

  Future<void> _run(Future<String?> Function() f, String okMsg) async {
    setState(() {
      _busy = true;
      _msg = '';
    });
    final err = await f();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = err ?? okMsg;
    });
    await _load();
  }

  String _ago() {
    final t = store.pInt('lastgd', 0);
    if (t == 0) return tx('Henüz Drive yedeği alınmadı.');
    final d = DateTime.fromMillisecondsSinceEpoch(t);
    String x(int n) => n.toString().padLeft(2, '0');
    return tx('Son Drive yedeği: {0}', ['${x(d.day)}.${x(d.month)}.${d.year} ${x(d.hour)}:${x(d.minute)}']);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final on = _mail != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tx('Google Drive yedeği'),
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: p.ink)),
      const SizedBox(height: 6),
      Text(
        on
            ? tx('Hesap: {0}', [_mail!])
            : tx('Giriş yaparsan yedeklerin Google Drive\'daki uygulamaya özel gizli alana da gider; telefon değişse bile geri yükleyebilirsin.'),
        style: TextStyle(fontSize: 13, color: p.soft, height: 1.35),
      ),
      const SizedBox(height: 8),
      if (!on)
        FilledButton.icon(
          onPressed: _busy ? null : () => _run(gdriveSignIn, tx('Giriş yapıldı.')),
          icon: const Icon(Icons.login_rounded),
          label: Text(tx('Google ile giriş yap')),
        )
      else ...[
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(gdriveUpload, tx('Drive\'a yedeklendi.')),
            icon: const Icon(Icons.cloud_upload_rounded),
            label: Text(tx('Şimdi Drive\'a yedekle')),
          ),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final ok = await confirmDialog(
                      context,
                      tx('Drive\'dan geri yüklensin mi?'),
                      tx('Mevcut verilerin Drive\'daki en yeni yedekle değiştirilecek. Devam edilsin mi?'),
                      okLabel: tx('Geri yükle'),
                    );
                    if (ok) await _run(gdriveRestoreLatest, tx('Drive yedeği geri yüklendi.'));
                  },
            icon: const Icon(Icons.cloud_download_rounded),
            label: Text(tx('Drive\'dan geri yükle')),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    await gdriveSignOut();
                    if (mounted) setState(() {
                      _mail = null;
                      _msg = '';
                    });
                  },
            child: Text(tx('Çıkış yap')),
          ),
        ]),
        const SizedBox(height: 6),
        Text(_ago(), style: TextStyle(fontSize: 12.5, color: p.soft)),
        Text(tx('Otomatik yedek açıksa, seçtiğin gün aralığında Drive\'a da yüklenir (uygulama açılırken). En yeni 3 yedek tutulur.'),
            style: TextStyle(fontSize: 12.5, color: p.soft, height: 1.35)),
      ],
      if (_busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
      if (_msg.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_msg, style: TextStyle(fontSize: 13, color: p.ink)),
        ),
      if (store.pStr('gderr', '').isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(tx('Son otomatik Drive yedeği başarısız: {0}', [store.pStr('gderr', '')]),
              style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
        ),
    ]);
  }
}
