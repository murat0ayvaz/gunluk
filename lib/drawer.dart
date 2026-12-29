import 'package:flutter/material.dart';
import 'data.dart';
import 'diary.dart';
import 'settings.dart';
import 'stats.dart';
import 'strings.dart';
import 'ui.dart';
import 'version.dart';
import 'wallet.dart';

// ---------------------------------------------------------------
// SOLDAKİ MENÜ (Your Book): verileri topluca görmek için
//  - 1.25.106: İstatistik (açılır): Günlük (günlük istatistiği) ve Rutinler (kategori > alt kategori istatistiği)
//    Günlük yazma yeri artık sadece Ajanda > Günlük'tür; menüdeki ayrı "Günlük" satırı kalktı.
//  - Ayarlar (tonlu gradyan kartlar)
//  - En altta sürüm bilgisi
// ---------------------------------------------------------------
// 1.25.85: İstatistik sayfasından geri gelince menü aynı yerde (Kategoriler açık, aynı kategori
// açık) yeniden açılır; böylece ana sayfaya dönüp menüyü baştan açmak gerekmez.
bool _katOpen = false; // "İstatistik" bölümü açık mı
bool _rutOpen = false; // 1.25.106: İstatistik içinde "Rutinler" açık mı
String _openCatId = ''; // açık olan kategori

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final nav = Navigator.of(context);

        const tCuz = Color(0xFF4CAF7A);
        const tKat = Color(0xFF4A90D9);
        const tAyr = Color(0xFF7F8FA6);

        // Tonlu gradyan kart içinde tek satır
        Widget card(Color tone, IconData ic, String title, VoidCallback onTap) =>
            Container(
              margin: const EdgeInsets.fromLTRB(12, 5, 12, 5),
              decoration: toneCardDeco(p, tone),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: toneIcon(p, tone, ic),
                  title: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded, color: p.soft),
                  onTap: onTap,
                ),
              ),
            );

        return Drawer(
          backgroundColor: p.bg,
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      if (!store.appHidden('wallet'))
                        card(tCuz, Icons.account_balance_wallet_rounded,
                            tx('Cüzdan'), () {
                          nav.pop();
                          nav.push(MaterialPageRoute<void>(
                              builder: (_) => const WalletPage(stats: true)));
                        }),
                      Container(
                        margin: const EdgeInsets.fromLTRB(12, 5, 12, 5),
                        decoration: toneCardDeco(p, tKat),
                        child: Theme(
                          data: Theme.of(context)
                              .copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            shape: const Border(),
                            collapsedShape: const Border(),
                            initiallyExpanded: _katOpen,
                            onExpansionChanged: (v) => _katOpen = v,
                            leading: toneIcon(p, tKat, Icons.insights_rounded),
                            title: Text(tx('İstatistik'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            childrenPadding:
                                const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            children: [
                              // 1.25.106: Günlük istatistiği
                              if (!store.appHidden('diary'))
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  decoration: toneCardDeco(p, tKat, radius: 12, light: true),
                                  child: ListTile(
                                    leading: Icon(Icons.menu_book_rounded, color: p.soft),
                                    title: Text(tx('Günlük'),
                                        style: const TextStyle(fontWeight: FontWeight.w600)),
                                    trailing: Icon(Icons.chevron_right_rounded, color: p.soft),
                                    onTap: () async {
                                      final sc = Scaffold.maybeOf(context);
                                      nav.pop();
                                      await nav.push(MaterialPageRoute<void>(
                                          builder: (_) => const DiaryCalendarPage(stats: true)));
                                      if (sc != null && sc.mounted) sc.openDrawer();
                                    },
                                  ),
                                ),
                              // 1.25.106: Rutinler istatistiği = eski "Kategoriler" ağacı
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: toneCardDeco(p, tKat, radius: 12, light: true),
                                child: Theme(
                                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                  child: ExpansionTile(
                                    shape: const Border(),
                                    collapsedShape: const Border(),
                                    initiallyExpanded: _rutOpen,
                                    onExpansionChanged: (v) => _rutOpen = v,
                                    leading: Icon(Icons.checklist_rounded, color: p.soft),
                                    title: Text(tx('Rutinler'),
                                        style: const TextStyle(fontWeight: FontWeight.w600)),
                                    childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                                    children: [
                              for (final c in store.cats)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  decoration:
                                      toneCardDeco(p, tKat, radius: 12, light: true),
                                  child: Theme(
                                    data: Theme.of(context).copyWith(
                                        dividerColor: Colors.transparent),
                                    child: ExpansionTile(
                                      shape: const Border(),
                                      collapsedShape: const Border(),
                                      initiallyExpanded: _openCatId == c.id,
                                      onExpansionChanged: (v) {
                                        if (v) {
                                          _openCatId = c.id;
                                        } else if (_openCatId == c.id) {
                                          _openCatId = '';
                                        }
                                      },
                                      title: Text(c.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      children: [
                                        if (c.subs.isEmpty)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                16, 0, 16, 12),
                                            child: Text(tx('Alt kategori yok'),
                                                style: TextStyle(color: p.soft)),
                                          ),
                                        for (final s in c.subs)
                                          ListTile(
                                            contentPadding:
                                                const EdgeInsets.only(
                                                    left: 16, right: 16),
                                            title: Text(s.name),
                                            trailing: Text(s.unit,
                                                style: TextStyle(color: p.soft)),
                                            onTap: () async {
                                              // menünün bağlı olduğu ana ekran iskelesi (menü kapanınca da yaşar)
                                              final sc = Scaffold.maybeOf(context);
                                              nav.pop();
                                              await nav.push(MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      StatsPage(subId: s.id)));
                                              // geri dönünce menü aynı yerde yeniden açılır
                                              if (sc != null && sc.mounted) sc.openDrawer();
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (store.cats.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                      tx('Henüz kategori yok. Ekle ile veya Araçlar > Rutinler > Rutinleri düzenle ile oluşturabilirsin.'),
                                      style: TextStyle(color: p.soft)),
                                ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                card(tAyr, Icons.settings_outlined, tx('Ayarlar'), () {
                  nav.pop();
                  nav.push(MaterialPageRoute<void>(
                      builder: (_) => const SettingsPage()));
                }),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 10),
                  child: Text('Your Book • v$appVersion',
                      style: TextStyle(fontSize: 12, color: p.soft)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
