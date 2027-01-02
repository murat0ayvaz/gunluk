import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ambient.dart';
import 'backup.dart';
import 'gdrive.dart' show GDriveTile;
import 'data.dart';
import 'about.dart';
import 'intro.dart';
import 'net.dart';
import 'lock.dart';
import 'notify.dart';
import 'reminders.dart';
import 'prayer.dart';
import 'tools.dart' show toolList;
import 'layoutpage.dart';
import 'profile.dart' show ProfilePage;
import 'media.dart' show slideFromRight;
import 'study.dart' show showTtsSettings; // 1.25.106: okuma ayarları
import 'strings.dart';
import 'theme.dart';
import 'tips.dart' show tipsOn, quotesOn;
import 'ui.dart';
import 'voicecmd.dart' show voiceListener, VoiceCommandsPage;
import 'version.dart';
import 'pip.dart';
import 'tvpop.dart' show tvPop;
import 'widget.dart' show WidgetSetupTile, WidgetSectionsTile;
import 'weather.dart';

// ---------------------------------------------------------------
// AYARLAR: dil (Türkçe / English), tema (görünüm + vurgu rengi),
// tanıtımı tekrar göster.
// Dil değişince adı değiştirilmemiş hazır kategoriler de çevrilir.
// ---------------------------------------------------------------
String _bkDate(DateTime d) {
  String t(int v) => v.toString().padLeft(2, '0');
  return '${t(d.day)}.${t(d.month)}.${d.year} ${t(d.hour)}:${t(d.minute)}';
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _snack(BuildContext context, String msg) {
    final m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 5),
      persist: false,
    ));
  }

  /// Uygulama kilidini açar (şifre belirletir) ya da kapatır (mevcut şifreyi sorar)
  Future<void> _toggleLock(BuildContext context, bool on) async {
    if (on) {
      final r = await askNewPassword(context);
      if (r == null || !context.mounted) return;
      store.setPassword(r.password, r.hint);
      _snack(context, tx('Uygulama kilidi açıldı.'));
    } else {
      final ok = await askCurrentPassword(context);
      if (!ok || !context.mounted) return;
      store.removePassword();
      _snack(context, tx('Uygulama kilidi kapatıldı.'));
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    final ok = await askCurrentPassword(context);
    if (!ok || !context.mounted) return;
    final r = await askNewPassword(context);
    if (r == null || !context.mounted) return;
    store.setPassword(r.password, r.hint);
    _snack(context, tx('Şifre değiştirildi.'));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final dark = p.dark;


        Widget sub(String s) => Padding(
              padding: const EdgeInsets.fromLTRB(0, 16, 0, 6),
              child: Row(children: [
                Text(s,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                        color: p.accent)),
                const SizedBox(width: 10),
                Expanded(child: Divider(height: 1, color: p.line)),
              ]),
            );
        // Uygulama / araç satırı: ad + simge, altında açma kapama düğmeleri
        // 1.25.112: Aktif / Araç / Ana Ekran sütunlu aç-kapa listesi; program adı solda, sığmazsa alt satıra geçer
        Widget colSw(bool v, ValueChanged<bool> f) => SizedBox(
              width: 46,
              height: 32,
              child: FittedBox(child: Switch(value: v, onChanged: f)),
            );
        Widget colCell(Widget? w) => SizedBox(
              width: 46,
              child: Center(child: w ?? Text('–', style: TextStyle(color: p.soft.withOpacity(0.6)))),
            );
        Widget colHead() {
          final st = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.soft, height: 1.1);
          Widget h(String t) => SizedBox(width: 46, child: Text(t, textAlign: TextAlign.center, style: st));
          return Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Row(children: [
              const Expanded(child: SizedBox()),
              h(tx('Aktif')),
              h(tx('Araç')),
              h(tx('Ana\nEkran')),
            ]),
          );
        }
        Widget colRow(String name, IconData ic, Color? c, {Widget? act, Widget? tool, Widget? home}) => Column(children: [
              Divider(height: 1, color: p.line),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Icon(ic, size: 20, color: c ?? p.soft),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tx(name),
                        style: TextStyle(color: p.ink, fontWeight: FontWeight.w600)),
                  ),
                  colCell(act),
                  colCell(tool),
                  colCell(home),
                ]),
              ),
            ]);
        Widget sec(String s, Color tone, IconData ic, List<Widget> kids) => Container(
              margin: const EdgeInsets.only(top: 10),
              decoration: toneCardDeco(p, tone),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: PageStorageKey('set_$s'),
                  initiallyExpanded: false,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  leading: toneIcon(p, tone, ic),
                  title: Text(s,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.ink)),
                  children: kids,
                ),
              ),
            );

        return AmbScaffold(kind: 'settings', 
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(tx('Ayarlar')),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              sec(tx('Profil ve hatırlatma'), const Color(0xFF4A90D9), Icons.person_rounded, [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(tx('Beni tanı')),
                  subtitle: Text(tx('Uyku, mesai, boy, kilo, spor: hatırlatmalar ve öneriler buna göre şekillenir.')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context)
                      .push(slideFromRight(const ProfilePage())),
                ),
              sub(tx('Bildirimler')),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(tx('İzin durumunu kontrol et')),
                onTap: () => showPermissionStatus(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(tx('Deneme bildirimi')),
                onTap: () => sendTestNotification(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.help_outline_rounded),
                title: Text(tx('Çalışmıyorsa ne yapmalı?')),
                onTap: () => showReminderHelp(context),
              ),
              ]),
              sec(tx('Ana ekran'), const Color(0xFF4CAF7A), Icons.home_rounded, [
                const WidgetSetupTile(),
                const WidgetSectionsTile(),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.picture_in_picture_alt_rounded),
                  title: Text(tx('TV küçük pencerede devam etsin')),
                  subtitle: Text(tx('TV açıkken ana ekrana ya da başka uygulamaya çıkınca TV telefonun üstünde küçük pencerede çalar. Telefon ayarlarında uygulama için "Resim içinde resim" izni açık olmalı.')),
                  value: store.pBool('tvpip', true),
                  onChanged: (v) {
                    store.setProf('tvpip', v);
                    pip.want(v && tvPop.chan != null);
                  },
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: Text(tx('Bildirimde şarkı adı (radyo)')),
                  subtitle: Text(tx('Radyoda bildirimde "Sanatçı - Şarkı" yazar. Şarkı değişince yayında kısa bir kesinti olabilir.')),
                  value: store.pBool('ntitle', true),
                  onChanged: (v) => store.setProf('ntitle', v),
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.gradient_rounded),
                  title: Text(tx('Ambiyans arka plan')),
                  subtitle: Text(tx('Ana ekranın arkasında tema renginin tonlarından yumuşak geçiş.')),
                  value: store.pBool('amb', true),
                  onChanged: (v) => store.setProf('amb', v),
                ),
                if (store.pBool('amb', true))
                  HSwitch(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.blur_linear_rounded),
                    title: Text(tx('Sade gradyan')),
                    subtitle: Text(tx('Şekil yok; yukarıdan aşağı gittikçe açılan sade renk geçişi.')),
                    value: store.pBool('ambflat', false),
                    onChanged: (v) => store.setProf('ambflat', v),
                  ),
                if (store.pBool('amb', true))
                  HSwitch(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.cloudy_snowing),
                    title: Text(tx('Hava durumu arka planı')),
                    subtitle: Text(tx('Ana ekranın arkasında Hava durumu sayfasındaki hareketli sahne (güneş, bulut, yağmur, kar, gece ve ayın evresi) oynar. Hava verisi yoksa standart şekil görünür. Ekran açıkken animasyon biraz pil harcar.')),
                    value: store.pBool('ambwx', false),
                    onChanged: (v) => store.setProf('ambwx', v),
                  ),
                if (store.pBool('amb', true)) const AmbientPicker(),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                  child: HelpNote(
                    title: Text(tx('Satır efektleri'), style: TextStyle(color: p.soft)),
                    help: tx('Satırlarda ışık süzülmesi, hedef parlaması, dokunma dalgası ve kaydırırken dolan renk. Göz alıcı daha çok pil harcar.'),
                  ),
                ),
                Wrap(spacing: 8, children: [
                  for (final e in [
                    [0, tx('Kapalı')],
                    [1, tx('Hafif')],
                    [2, tx('Göz alıcı')],
                  ])
                    ChoiceChip(
                      label: Text(e[1] as String),
                      selected: store.pInt('fx', 1) == e[0],
                      onSelected: (_) => store.setProf('fx', e[0]),
                    ),
                ]),
                HelpNote(
                  title: Text(tx('Ana sayfa teması'), style: TextStyle(color: p.soft)),
                  help: tx('Tema 2: üst barda yalnız programlar, altında "Bugün 18.11.2026 Perşembe" tarih satırı; iki bar sabit durur. Tema 3: üstte programlar, en altta sabit namaz, hava ve tarih satırı; paneller yukarı açılır.'),
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: [
                  ChoiceChip(
                    label: Text(tx('Tema 1')),
                    selected: store.homeTheme == 1,
                    onSelected: (_) => store.setHomeTheme(1),
                  ),
                  ChoiceChip(
                    label: Text(tx('Tema 2')),
                    selected: store.homeTheme == 2,
                    onSelected: (_) => store.setHomeTheme(2),
                  ),
                  ChoiceChip(
                    label: Text(tx('Tema 3')),
                    selected: store.homeTheme == 3,
                    onSelected: (_) => store.setHomeTheme(3),
                  ),
                ]),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.swap_vert_rounded),
                  title: Text(tx('Ana ekran düzeni')),
                  subtitle: Text(tx('Bölümlerin ve üst bar simgelerinin sırasını değiştir.')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context)
                      .push(slideFromRight(const HomeLayoutPage())),
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: Text(tx('Hava durumunu göster')),
                  subtitle:
                      Text(tx('Ana ekranda tek satır hava yazısı; dokununca saatlik hava açılır.')),
                  value: store.wxOn,
                  onChanged: (v) {
                    store.setWxOn(v);
                    if (v) weather.ensure();
                  },
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.mosque_rounded),
                  title: Text(tx('Namaz vakitlerini göster')),
                  subtitle: Text(tx('Seçili yere göre (Diyanet yöntemi). Ana ekranda tek satır yazı; dokununca tüm vakitler açılır.')),
                  value: store.prayOn,
                  onChanged: (v) {
                    store.setPrayOn(v);
                    if (v) prayer.ensure();
                  },
                ),
              sub(tx('Özlü sözler ve ipuçları')),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.tips_and_updates_outlined),
                  title: Text(tx('İpucu kartı')),
                  subtitle: Text(tx('Alt bildirim alanında uygulama ipuçları kart olarak görünür. Sağa kaydır: gizle, sola kaydır: yenisi.')),
                  value: tipsOn(),
                  onChanged: (v) => store.setProf('tipson', v),
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.format_quote_rounded),
                  title: Text(tx('Söz kartı')),
                  subtitle: Text(tx('Alt bildirim alanında özlü sözler ayrı bir kart olarak görünür.')),
                  value: quotesOn(),
                  onChanged: (v) => store.setProf('quoteon', v),
                ),
              HSwitch(
                contentPadding: EdgeInsets.zero,
                title: Text(tx('Ana ekranda özlü söz göster')),
                value: store.quotesOn,
                onChanged: store.setQuotesOn,
              ),
              if (store.quotesOn) ...[
                const SizedBox(height: 4),
                Text(tx('Türler'), style: TextStyle(color: p.soft)),
                const SizedBox(height: 8),
                for (final k in [
                  ['motivation', tx('Motivasyon')],
                  ['ayet', tx('Ayet')],
                  ['hadis', tx('Hadis')],
                  ['custom', tx('Kendi sözlerim')],
                ])
                  HSwitch(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(k[1]),
                    value: store.quoteKinds.contains(k[0]),
                    onChanged: (_) => store.toggleQuoteKind(k[0]),
                  ),
                const SizedBox(height: 16),
                Text(tx('Ne sıklıkla değişsin? (saat · dakika; boş = her açılışta)'),
                    style: TextStyle(color: p.soft)),
                const SizedBox(height: 8),
                DurField(
                  key: const ValueKey('quote_dur'),
                  seconds: store.quoteMinutes * 60,
                  showSec: false,
                  onChanged: (s) => store.setQuoteMinutes(s ~/ 60),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(tx('Kendi sözlerimi yönet')),
                  trailing: Text('${store.customQuotes.length}',
                      style: TextStyle(color: p.soft)),
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const CustomQuotesPage()));
                  },
                ),
                Text(
                  tx('Ayet ve hadisler kısa meâl / anlam özetleridir; kaynak numaraları baskıya göre değişebilir. Önemli bir yerde kullanmadan önce kaynağından doğrulamanı öneririz.'),
                  style: TextStyle(fontSize: 12.5, color: p.soft, height: 1.4),
                ),
              ],
              ]),
              sec(tx('Görünüm ve dil'), const Color(0xFF8E6BD8), Icons.palette_rounded, [
              Text(tx('Görünüm'), style: TextStyle(color: p.soft)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: Text(tx('Telefona uy')),
                  selected: store.themeMode == ThemeMode.system,
                  onSelected: (_) => store.setThemeMode(ThemeMode.system),
                ),
                ChoiceChip(
                  label: Text(tx('Açık')),
                  selected: store.themeMode == ThemeMode.light,
                  onSelected: (_) => store.setThemeMode(ThemeMode.light),
                ),
                ChoiceChip(
                  label: Text(tx('Koyu')),
                  selected: store.themeMode == ThemeMode.dark,
                  onSelected: (_) => store.setThemeMode(ThemeMode.dark),
                ),
              ]),
              const SizedBox(height: 18),
              Text(tx('Vurgu rengi'), style: TextStyle(color: p.soft)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < accentColors.length; i++)
                    GestureDetector(
                      onTap: () => store.setAccent(i),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accentFor(i, dark),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: store.accent == i ? p.ink : p.line,
                                width: store.accent == i ? 2.5 : 1,
                              ),
                            ),
                            child: store.accent == i
                                ? Icon(Icons.check_rounded, color: p.onAccent)
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(tx(accentNames[i]),
                              style: TextStyle(fontSize: 11, color: p.soft)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _ColorScale(key: ValueKey(store.accent)),
              sub(tx('Dil')),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: const Text('Türkçe'),
                  selected: store.lang == 'tr',
                  onSelected: (_) => store.setLang('tr'),
                ),
                ChoiceChip(
                  label: const Text('English'),
                  selected: store.lang == 'en',
                  onSelected: (_) => store.setLang('en'),
                ),
              ]),
              const SizedBox(height: 8),
              Text(
                tx('Kendi eklediğin kategori ve alt kategori adları çevrilmez. Adını değiştirmediğin hazır kategoriler yeni dile çevrilir.'),
                style: TextStyle(fontSize: 12.5, color: p.soft, height: 1.4),
              ),
              ]),
              sec(tx('Uygulamalar ve araçlar'), const Color(0xFFE8913A), Icons.apps_rounded, [
                HelpNote(
                  title: Text(tx('Sağdaki düğmeler'), style: TextStyle(color: p.soft, fontSize: 13)),
                  help: tx('Aktif: kapatırsan bölüm ekrandan kalkar, veri silinmez. Araç: Araçlar menüsünde görünsün. Ana Ekran: ana ekranda kısayol olsun.'),
                ),
                colHead(),
                for (final a in const [
                  ('todo', 'Yapılacaklar', Icons.task_alt_rounded),
                  ('study', 'Ders çalışma', Icons.school_rounded),
                  ('study_lgs', 'LGS', Icons.menu_book_rounded),
                  ('study_dil', 'Yabancı dil', Icons.translate_rounded),
                  ('shortcuts', 'Kısayollar', Icons.apps_rounded),
                  ('tools', 'Araçlar', Icons.handyman_outlined),
                  ('media', 'Medya', Icons.play_circle_rounded),
                  ('music', 'Müzik', Icons.music_note_rounded),
                  ('radio', 'Radyo', Icons.radio_rounded),
                  ('tv', 'TV', Icons.live_tv_rounded),
                  ('podcast', 'Podcast', Icons.podcasts_rounded),
                  ('news', 'Haber', Icons.newspaper_rounded),
                  ('borsa', 'Borsa', Icons.show_chart_rounded),
                  ('online', 'Online', Icons.cloud_queue_rounded),
                ])
                  colRow(a.$2, a.$3, null,
                      act: colSw(!store.appHidden(a.$1), (v) => store.setAppHidden(a.$1, !v))),
                for (final t in toolList())
                  colRow(t.$2, t.$3, t.$4,
                      // Günlük ve Cüzdan: uygulama açma kapama da burada
                      act: (t.$1 == 'wallet' || t.$1 == 'diarytool')
                          ? colSw(!store.appHidden(t.$1 == 'wallet' ? 'wallet' : 'diary'),
                              (v) => store.setAppHidden(t.$1 == 'wallet' ? 'wallet' : 'diary', !v))
                          : null,
                      tool: colSw(!store.hiddenTools.contains(t.$1), (v) => store.setToolHidden(t.$1, !v)),
                      home: colSw(store.shortcutOn(t.$1), (v) => store.setShortcut(t.$1, v))),
              ]),
              sec(tx('Sesli komut'), const Color(0xFF22B3B3), Icons.mic_rounded, [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.list_alt_rounded),
                  title: Text(tx('Komut listesi')),
                  subtitle: Text(tx('Neler söyleyebileceğini örneklerle gör.')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context)
                      .push(slideFromRight(const VoiceCommandsPage())),
                ),
                // 1.25.106: sesli okuma (ders ve notlardaki hoparlör): hız, motor, Türkçe/İngilizce ses
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.record_voice_over_rounded),
                  title: Text(tx('Sesli okuma')),
                  subtitle: Text(tx('Okuyucu sesini, motorunu ve hızını seç.')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showTtsSettings(context),
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.mic_rounded),
                  title: Text(tx('Mikrofon düğmesi')),
                  subtitle: Text(tx('Üst barda mikrofon görünsün; basınca komutu söylersin.')),
                  value: !store.appHidden('voice'),
                  onChanged: (v) => store.setAppHidden('voice', !v),
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.hearing_rounded),
                  title: Text(tx('Sürekli dinle')),
                  subtitle: Text(tx('Uygulama açıkken uyandırma kelimesini bekler (örn. "Günlük, radyo aç"). Pil harcar; uygulama arka plana geçince durur.')),
                  value: store.voiceListen,
                  onChanged: (v) {
                    store.setVoiceListen(v);
                    voiceListener.sync();
                  },
                ),
                if (store.voiceListen)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.record_voice_over_rounded),
                    title: Text(tx('Uyandırma kelimesi')),
                    subtitle: Text('${store.voiceWake}\n${tx('Tek heceli ya da çok yaygın kelimeler yanlışlıkla tetiklenebilir.')}'),
                    trailing: const Icon(Icons.edit_rounded, size: 18),
                    onTap: () async {
                      final w = await askText(context, tx('Uyandırma kelimesi'),
                          initial: store.voiceWake, label: tx('Kelime'));
                      if (w == null) return;
                      store.setVoiceWake(w);
                    },
                  ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.volume_up_rounded),
                  title: Text(tx('Sesli yanıt')),
                  subtitle: Text(tx('Komut anlaşılınca kısa sesli onay verir.')),
                  value: store.voiceSpeak,
                  onChanged: store.setVoiceSpeak,
                ),
                HSwitch(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.fact_check_outlined),
                  title: Text(tx('Kayıttan önce onay iste')),
                  subtitle: Text(tx('Kapalıysa komut eksiksiz anlaşılınca onay sormadan kaydeder.')),
                  value: store.voiceConfirm,
                  onChanged: store.setVoiceConfirm,
                ),
              ]),
              sec(tx('Güvenlik ve yedek'), const Color(0xFFE0607E), Icons.shield_rounded, [
              HSwitch(
                contentPadding: EdgeInsets.zero,
                title: Text(tx('Uygulama kilidi')),
                subtitle: Text(tx(
                    'Açıkken uygulama açılırken ve arka plandan 5 saniyeden uzun kaldıktan sonra dönünce şifre sorulur.') +
                    '\n\n' +
                    tx('Bu kilit uygulamanın ekranını korur. Veri telefonda şifrelenmeden durur; “son uygulamalar” ekranındaki önizleme de korunmaz.')),
                value: store.lockEnabled,
                onChanged: (v) => _toggleLock(context, v),
              ),
              if (store.lockEnabled)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.key_rounded),
                  title: Text(tx('Şifreyi değiştir')),
                  onTap: () => _changePassword(context),
                ),
              sub(tx('Yedek')),
              HelpNote(
                title: Text(tx('Yedek nedir?'), style: TextStyle(fontSize: 13.5, color: p.soft)),
                help: tx('Uygulamayı kaldırırsan tüm verilerin silinir. Yedek dosyası günlük notların, yapılacakların ve ses kayıtların dahil tüm verini tek bir .zip dosyasında toplar. Sakladığın yeri başkalarıyla paylaşma.'),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  onPressed: () => saveBackupFile(context),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text(tx('Yedeği dosyaya kaydet')),
                ),
                OutlinedButton.icon(
                  onPressed: () => restoreBackupFile(context),
                  icon: const Icon(Icons.folder_open_rounded),
                  label: Text(tx('Dosyadan geri yükle')),
                ),
              ]),
              const SizedBox(height: 14),
              const GDriveTile(), // 1.25.111: Google Drive yedeği
              const SizedBox(height: 14),
              // 1.25.99: Otomatik yedek: aç/kapa anahtarı + sol ◀ / sağ ▶ düğmeleriyle tek yerden gün ayarı
              HelpNote(
                title: Text(tx('Otomatik yedek'),
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: p.ink)),
                help: tx('Otomatik yedek, seçtiğin gün aralığında verilerini ve ses/ders kayıtlarını .zip olarak telefonun İndirilenler/GunlukYedek klasörüne yazar (Android 10 ve üstü). Uygulamayı kaldırsan da dosya silinmez. Yeniden kurunca "Dosyadan geri yükle"yi seçip bu klasördeki en yeni dosyayı göster. Eski yedekleri ara sıra bu klasörden silebilirsin.'),
                trailing: Switch(
                  value: store.pInt('abk', 1) != 0,
                  onChanged: (v) {
                    store.setProf('abk', v ? 1 : 0);
                    if (v) store.setProf('lastabk', 0); // açılınca ilk yedek hemen alınır
                    autoBackupTick();
                  },
                ),
              ),
              const SizedBox(height: 6),
              Opacity(
                opacity: store.pInt('abk', 1) != 0 ? 1 : 0.4,
                child: IgnorePointer(
                  ignoring: store.pInt('abk', 1) == 0,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tx('Kaç günde bir yedek alınsın?'),
                        style: TextStyle(fontSize: 13, color: p.soft)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.line),
                      ),
                      child: Row(children: [
                        IconButton.filledTonal(
                          iconSize: 28,
                          onPressed: backupIntervalDays() <= 1
                              ? null
                              : () {
                                  store.setProf('abkd', backupIntervalDays() - 1);
                                  backupRemSync();
                                },
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Center(
                            child: Text.rich(TextSpan(children: [
                              TextSpan(
                                  text: '${backupIntervalDays()}',
                                  style: TextStyle(
                                      fontSize: 34, fontWeight: FontWeight.w800, color: p.ink)),
                              TextSpan(
                                  text: ' ${tx('gün')}',
                                  style: TextStyle(fontSize: 18, color: p.ink)),
                            ])),
                          ),
                        ),
                        IconButton.filledTonal(
                          iconSize: 28,
                          onPressed: backupIntervalDays() >= 90
                              ? null
                              : () {
                                  store.setProf('abkd', backupIntervalDays() + 1);
                                  backupRemSync();
                                },
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                store.pInt('lastbk', 0) > 0
                    ? tx('Son yedek: {0}', [
                        _bkDate(DateTime.fromMillisecondsSinceEpoch(
                            store.pInt('lastbk', 0)))
                      ])
                    : tx('Henüz yedek alınmadı.'),
                style: TextStyle(fontSize: 12.5, color: p.ink),
              ),
              ]),
              sec(tx('Hakkında'), const Color(0xFF7F8FA6), Icons.info_rounded, [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.auto_awesome_rounded),
                title: Text(tx('Neler yapabilir?')),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(
                        builder: (_) => const FeaturesPage())),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.new_releases_outlined),
                title: Text(tx('Yenilikler')),
                onTap: () => showWhatsNew(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.info_outline_rounded),
                title: Text(tx('Sürüm')),
                trailing: Text('$appVersion ($appBuild)',
                    style: TextStyle(color: p.soft)),
              ),
              sub(tx('Kullanım şartları')),
                for (final line in [
                  tx('Ticari amacı yoktur.'),
                  tx('Maddi gelir sağlanmamaktadır.'),
                  tx('İnsana fayda amaçlanmıştır.'),
                  tx('“Hayır duası” ya da “kamuya hayrı olan bir kuruma bağış” karşılığında helaldir.'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 7, right: 10),
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                                color: p.accent, shape: BoxShape.circle),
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
              ]),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// KENDİ SÖZLERİM: kendi özlü sözlerini ekle / sil
// ("Kendi sözlerim" türü açıkken ana ekranda diğerleriyle birlikte döner)
// ---------------------------------------------------------------
class CustomQuotesPage extends StatefulWidget {
  const CustomQuotesPage({super.key});

  @override
  State<CustomQuotesPage> createState() => _CustomQuotesPageState();
}

class _CustomQuotesPageState extends State<CustomQuotesPage> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _add() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    store.addCustomQuote(t);
    _c.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        return AmbScaffold(kind: 'settings', 
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(tx('Kendi sözlerim')),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _c,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: tx('Yeni söz yaz'),
                          isDense: true,
                          filled: true,
                          fillColor: p.card,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: p.line),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _add,
                      icon: const Icon(Icons.add_circle_rounded, size: 30),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: store.customQuotes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            tx('Henüz kendi sözün yok. Yukarıdan ekleyebilirsin.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.soft),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        children: [
                          for (var i = 0; i < store.customQuotes.length; i++)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                              decoration: BoxDecoration(
                                color: p.card,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.line),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(store.customQuotes[i],
                                        style: TextStyle(
                                            color: p.ink, height: 1.35)),
                                  ),
                                  IconButton(
                                    tooltip: tx('Sil'),
                                    icon: const Icon(
                                        Icons.delete_outline_rounded),
                                    onPressed: () => store.deleteCustomQuote(i),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// RENK SKALASI: ton (renk), doygunluk ve parlaklık kaydırıcılarıyla
// istenen vurgu rengi seçilir. "Uygula" ile kaydedilir.
// ---------------------------------------------------------------
class _ColorScale extends StatefulWidget {
  const _ColorScale({super.key});

  @override
  State<_ColorScale> createState() => _ColorScaleState();
}

class _ColorScaleState extends State<_ColorScale> {
  late double _h;
  late double _s;
  late double _v;

  @override
  void initState() {
    super.initState();
    final hsv = HSVColor.fromColor(accentBase(store.accent));
    _h = hsv.hue;
    _s = hsv.saturation;
    _v = hsv.value;
  }

  Color get _color => HSVColor.fromAHSV(1, _h, _s, _v).toColor();

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final dark = p.dark;
    // Ton kaydırıcısının gökkuşağı zemini
    final rainbow = [
      for (var i = 0; i <= 6; i++)
        HSVColor.fromAHSV(1, i * 60.0, _s.clamp(0.35, 1.0), 1).toColor(),
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: dark
                      ? Color.lerp(_color, const Color(0xFF1F2125), 0.3)
                      : _color,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: store.accent == -1 ? p.ink : p.line,
                      width: store.accent == -1 ? 2.5 : 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(tx('Renk skalası'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: p.ink)),
              ),
              FilledButton(
                onPressed: () => store.setCustomAccent(_color),
                child: Text(tx('Uygula')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(tx('Renk'), style: TextStyle(color: p.soft, fontSize: 12)),
          _track(rainbow, _h, 360, (v) => setState(() => _h = v)),
          Text(tx('Doygunluk'), style: TextStyle(color: p.soft, fontSize: 12)),
          _track([
            HSVColor.fromAHSV(1, _h, 0, _v).toColor(),
            HSVColor.fromAHSV(1, _h, 1, _v).toColor(),
          ], _s, 1, (v) => setState(() => _s = v)),
          Text(tx('Parlaklık'), style: TextStyle(color: p.soft, fontSize: 12)),
          _track([
            HSVColor.fromAHSV(1, _h, _s, 0.35).toColor(),
            HSVColor.fromAHSV(1, _h, _s, 1).toColor(),
          ], _v, 1, (v) => setState(() => _v = v), min: 0.35),
        ],
      ),
    );
  }

  /// Renk geçişli çizgi üstünde kaydırıcı
  Widget _track(List<Color> colors, double value, double max,
      ValueChanged<double> onChanged,
      {double min = 0}) {
    return SizedBox(
      height: 32,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(colors: colors),
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 0,
              activeTrackColor: Colors.transparent,
              inactiveTrackColor: Colors.transparent,
              overlayShape: SliderComponentShape.noOverlay,
              thumbColor: Colors.white,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
