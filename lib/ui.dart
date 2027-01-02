import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'fx.dart';
import 'reminders.dart';
import 'strings.dart';
import 'theme.dart';

// ---------------------------------------------------------------
// ORTAK YARDIMCILAR: renk paleti, pencereler
// Tüm metinler tx() ile çevrilir (Türkçe metin anahtardır).
// ---------------------------------------------------------------

/// Geçerli temaya (açık/koyu) ve seçili vurgu rengine göre palet verir
Pal palOf(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return Pal(dark, accentFor(store.accent, dark));
}

/// Sadece sayı, virgül ve nokta girilebilen alan filtresi
final numberFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
];

const numberKeyboard = TextInputType.numberWithOptions(decimal: true);

// ---------- Metin sorma penceresi ----------

Future<String?> askText(BuildContext context, String title,
    {String initial = '', String label = ''}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AskDialog(title: title, initial: initial, label: label),
  );
}

class _AskDialog extends StatefulWidget {
  final String title;
  final String initial;
  final String label;
  const _AskDialog(
      {required this.title, required this.initial, required this.label});

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() {
    final t = _c.text.trim();
    Navigator.pop(context, t.isEmpty ? null : t);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        // 1.25.85: uzun metin alt satıra kayar, Enter yeni satır açar (Tamam düğmesi kaydeder)
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        minLines: 1,
        maxLines: 6,
        decoration: InputDecoration(
            labelText: widget.label.isEmpty ? null : widget.label),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tx('Vazgeç'))),
        FilledButton(onPressed: _ok, child: Text(tx('Tamam'))),
      ],
    );
  }
}

// ---------- Sayı sorma penceresi ----------

Future<double?> askNumber(BuildContext context,
    {required String title, String unit = '', double? initial}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _NumberDialog(title: title, unit: unit, initial: initial),
  );
}

class _NumberDialog extends StatefulWidget {
  final String title;
  final String unit;
  final double? initial;
  const _NumberDialog(
      {required this.title, required this.unit, required this.initial});

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _c = TextEditingController(
      text: widget.initial == null ? '' : plain(widget.initial!));
  String? _err;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() {
    final v = parseNum(_c.text);
    if (v == null || v < 0) {
      setState(() => _err = tx('Geçerli bir sayı gir'));
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: numberKeyboard,
        inputFormatters: numberFormatters,
        decoration: InputDecoration(
          labelText: tx('Veri'),
          suffixText: widget.unit,
          errorText: _err,
        ),
        onSubmitted: (_) => _ok(),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tx('Vazgeç'))),
        FilledButton(onPressed: _ok, child: Text(tx('Kaydet'))),
      ],
    );
  }
}

// ---------- Onay penceresi ----------

Future<bool> confirmDialog(BuildContext context, String title, String message,
    {String? okLabel, String? cancelLabel}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel ?? tx('Vazgeç'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(okLabel ?? tx('Evet'))),
      ],
    ),
  );
  return r ?? false;
}

// ---------- Rutin günleri seçici (Pzt ... Paz) ----------
// En az bir gün her zaman seçili kalır.
class WeekdayChips extends StatelessWidget {
  final Set<int> selected;
  final void Function(Set<int>) onChanged;
  const WeekdayChips({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 6, runSpacing: 4, children: [
      for (var d = 1; d <= 7; d++)
        FilterChip(
          label: Text(wdShort(d)),
          selected: selected.contains(d),
          visualDensity: VisualDensity.compact,
          onSelected: (on) {
            final next = Set<int>.from(selected);
            if (on) {
              next.add(d);
            } else if (next.length > 1) {
              next.remove(d);
            }
            onChanged(next);
          },
        ),
    ]);
  }
}

// ---------- Alt kategori oluştur / düzenle penceresi ----------
// simple = true: sadece ad + birim sorulur (Ekle ekranındaki "Yeni" için)
// simple = false: rutin, hedef, üst sınır, toplanır ayarları da gelir

Future<SubDraft?> showSubDialog(BuildContext context,
    {SubCat? sub, bool simple = false, String? title}) {
  return showDialog<SubDraft>(
    context: context,
    builder: (_) => _SubDialog(sub: sub, simple: simple, title: title),
  );
}

class _SubDialog extends StatefulWidget {
  final SubCat? sub;
  final bool simple;
  final String? title;
  const _SubDialog(
      {required this.sub, required this.simple, required this.title});

  @override
  State<_SubDialog> createState() => _SubDialogState();
}

class _SubDialogState extends State<_SubDialog> {
  late final TextEditingController _name;
  late final TextEditingController _unit;
  late final TextEditingController _goal;
  late bool _routine;
  late bool _isMax;
  late bool _summable;
  late bool _check; // 1.25.99: hedef yok
  late Set<int> _days;
  String? _err;

  @override
  void initState() {
    super.initState();
    final s = widget.sub;
    _name = TextEditingController(text: s?.name ?? '');
    _unit = TextEditingController(text: s?.unit ?? '');
    _goal = TextEditingController(
        text: (s == null || s.goal == null) ? '' : plain(s.goal!));
    _routine = s?.routine ?? false;
    _isMax = s?.isMax ?? false;
    _summable = s?.summable ?? true;
    _check = s?.check ?? false;
    _days = Set<int>.from(s?.days ?? {1, 2, 3, 4, 5, 6, 7});
  }

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _goal.dispose();
    super.dispose();
  }

  // Hedef alanı: rutinse veya toplanmayan (ör. kilo) veriyse görünür
  bool get _showGoal => !widget.simple && !_check && (_routine || !_summable);

  void _ok() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _err = tx('Ad boş olamaz'));
      return;
    }
    double? goal;
    if (_showGoal && _goal.text.trim().isNotEmpty) {
      goal = parseNum(_goal.text);
      if (goal == null || goal < 0) {
        setState(() => _err = tx('Hedef geçerli bir sayı olmalı'));
        return;
      }
    }
    Navigator.pop(
      context,
      SubDraft(
        name: name,
        unit: _unit.text.trim(),
        routine: widget.simple ? false : _routine,
        goal: goal,
        isMax: _showGoal && _routine && _summable && _isMax,
        summable: widget.simple ? true : _summable,
        check: !widget.simple && _routine && _check,
        days: _days,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title ?? tx('Alt kategori')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: widget.sub == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tx('Ad (ör. Su)')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _unit,
              onChanged: (_) => setState(() {}),
              decoration:
                  InputDecoration(labelText: tx('Birim (ör. lt, adım, soru)')),
            ),
            if (!widget.simple) ...[
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tx('Rutin (her gün listede)')),
                value: _routine,
                onChanged: (v) => setState(() => _routine = v),
              ),
              if (_routine) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 6),
                  child: Text(tx('Hangi günler?'),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                WeekdayChips(
                  selected: _days,
                  onChanged: (v) => setState(() => _days = v),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tx('Hedef yok')),
                  subtitle: Text(tx('Sayı girilmez, sadece “yapıldı” işaretlenir (ilaç al, oruç tut...)')),
                  value: _check,
                  onChanged: (v) => setState(() => _check = v),
                ),
              ],
              if (!_check) SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tx('Değerler toplanır')),
                subtitle:
                    Text(tx('Su, adım gibi. Kilo gibi veriler için kapat.')),
                value: _summable,
                onChanged: (v) => setState(() => _summable = v),
              ),
              if (_showGoal)
                TextField(
                  controller: _goal,
                  keyboardType: numberKeyboard,
                  inputFormatters: numberFormatters,
                  decoration: InputDecoration(
                    labelText:
                        _summable ? tx('Günlük hedef') : tx('Hedef değer'),
                    suffixText: _unit.text,
                  ),
                ),
              if (_routine && _summable)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tx('Hedef üst sınırdır')),
                  subtitle:
                      Text(tx('Kalori gibi aşılmaması gereken veriler için.')),
                  value: _isMax,
                  onChanged: (v) => setState(() => _isMax = v),
                ),
            ],
            if (_err != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_err!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tx('Vazgeç'))),
        FilledButton(onPressed: _ok, child: Text(tx('Kaydet'))),
      ],
    );
  }
}

// ---------- Serbest satır penceresi (başlık + serbest metin + tarih + hatırlatma) ----------

class FreeRowResult {
  final String title;
  final String text;
  final String date; // yyyy-MM-dd (satırın görüneceği gün)
  final int remindMs; // 0 = hatırlatma yok
  const FreeRowResult(this.title, this.text, this.date, this.remindMs);
}

Future<FreeRowResult?> showFreeRowDialog(BuildContext context,
    {String title = '',
    String text = '',
    required String date,
    int remindMs = 0,
    bool isNew = true}) {
  return showDialog<FreeRowResult>(
    context: context,
    builder: (_) => _FreeRowDialog(
        title: title, text: text, date: date, remindMs: remindMs, isNew: isNew),
  );
}

class _FreeRowDialog extends StatefulWidget {
  final String title;
  final String text;
  final String date;
  final int remindMs;
  final bool isNew;
  const _FreeRowDialog(
      {required this.title,
      required this.text,
      required this.date,
      required this.remindMs,
      required this.isNew});

  @override
  State<_FreeRowDialog> createState() => _FreeRowDialogState();
}

class _FreeRowDialogState extends State<_FreeRowDialog> {
  late final TextEditingController _t = TextEditingController(text: widget.title);
  late final TextEditingController _v = TextEditingController(text: widget.text);
  late String _date = widget.date;
  late int _remind = widget.remindMs;

  @override
  void dispose() {
    _t.dispose();
    _v.dispose();
    super.dispose();
  }

  void _ok() {
    final t = _t.text.trim();
    if (t.isEmpty) return;
    Navigator.pop(context, FreeRowResult(t, _v.text.trim(), _date, _remind));
  }

  Future<void> _pickDay() async {
    final cur = parseKey(_date);
    final d = await showDatePicker(
      context: context,
      initialDate: cur,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = dKey(dayOnly(d)));
  }

  Future<void> _pickRemind() async {
    final v = await pickDateTime(context, initialMs: _remind);
    if (v != null) setState(() => _remind = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final d = parseKey(_date);
    final dayText =
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    return AlertDialog(
      title: Text(widget.isNew ? tx('Serbest satır') : tx('Satırı düzenle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _t,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tx('Başlık')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _v,
              decoration: InputDecoration(labelText: tx('Serbest veri')),
            ),
            const SizedBox(height: 14),
            Text(tx('Hangi günde görünsün?'),
                style: TextStyle(fontSize: 12.5, color: p.soft)),
            OutlinedButton.icon(
              onPressed: _pickDay,
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              label: Text(dayText),
            ),
            const SizedBox(height: 10),
            Text(tx('Hatırlatma (isteğe bağlı)'),
                style: TextStyle(fontSize: 12.5, color: p.soft)),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickRemind,
                    icon: const Icon(Icons.notifications_none_rounded, size: 18),
                    label: Text(_remind > 0 ? dtLabel(_remind) : tx('Hatırlatma ekle')),
                  ),
                ),
                if (_remind > 0)
                  IconButton(
                    tooltip: tx('Kaldır'),
                    onPressed: () => setState(() => _remind = 0),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tx('Vazgeç'))),
        FilledButton(onPressed: _ok, child: Text(tx('Kaydet'))),
      ],
    );
  }
}


// ---------------------------------------------------------------
// ORTAK KAYDIRMA SATIRI: sağa kaydır = düzenle, sola kaydır = sil.
// İkisi de eylemi çağırır; satır yerinde kalır (silme/onay çağıranın işidir).
// ---------------------------------------------------------------
class SwipeRow extends StatefulWidget {
  final String tag; // benzersiz kimlik (Dismissible anahtarı için)
  final Widget child;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final EdgeInsetsGeometry padding;
  final double radius;
  const SwipeRow({
    super.key,
    required this.tag,
    required this.child,
    required this.onEdit,
    required this.onDelete,
    this.padding = EdgeInsets.zero,
    this.radius = 0,
  });

  @override
  State<SwipeRow> createState() => _SwipeRowState();
}

class _SwipeRowState extends State<SwipeRow> {
  final _pn = ValueNotifier<double>(0); // silme dolumu
  final _pe = ValueNotifier<double>(0); // düzenleme dolumu

  @override
  void dispose() {
    _pn.dispose();
    _pe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return Padding(
      padding: widget.padding,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Dismissible(
          key: ValueKey('swp_${widget.tag}'),
          onUpdate: (d) =>
              (d.direction == DismissDirection.endToStart ? _pn : _pe).value =
                  d.progress,
          background: FxFillBg(
              prog: _pe,
              base: p.editBg,
              strong: const Color(0xFF4F8EF7),
              icon: Icons.edit_rounded,
              align: Alignment.centerLeft,
              hot: 0.4),
          secondaryBackground: FxFillBg(
              prog: _pn,
              base: p.delBg,
              strong: const Color(0xFFD9534F),
              icon: Icons.delete_outline_rounded,
              align: Alignment.centerRight,
              hot: 0.4),
          confirmDismiss: (dir) async {
            _pe.value = 0;
            _pn.value = 0;
            if (dir == DismissDirection.startToEnd) {
              widget.onEdit();
            } else {
              widget.onDelete();
            }
            return false;
          },
          child: FxShine(radius: widget.radius, child: widget.child),
        ),
      ),
    );
  }
}

/// Altta kısa süre "Geri al" düğmeli bildirim gösterir
void showUndo(BuildContext context, String message, VoidCallback onUndo) {
  final m = ScaffoldMessenger.of(context);
  m.clearSnackBars();
  m.showSnackBar(SnackBar(
    duration: const Duration(seconds: 5),
    persist: false, // "Geri al" olsa da 5 saniye sonra kapansın
    // Tüm satır geri al düğmesi: satırın herhangi bir yerine dokununca geri alınır.
    // "Geri al" yazısı solda, mesaj yanında.
    content: InkWell(
      onTap: () {
        m.hideCurrentSnackBar();
        onUndo();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Text(tx('Geri al'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: Color(0xFFA6D4B0))),
            const SizedBox(width: 14),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  ));
}

// ---------------------------------------------------------------
// KATEGORİ RENKLERİ: her kategori/liste kimliğine göre sabit bir ton.
// Uygulamanın genel vurgu renginden bağımsızdır.
// ---------------------------------------------------------------
const _tagHues = <int>[
  0xFF4F8EF7, // mavi
  0xFF2FB38A, // yeşil
  0xFF9A6BF0, // mor
  0xFFF08A3C, // turuncu
  0xFFE95E8F, // pembe
  0xFF17A9C4, // turkuaz
  0xFFD6A21E, // hardal
  0xFF7DA23A, // zeytin
];

Color tagTone(String seed) {
  var h = 0;
  for (final u in seed.codeUnits) {
    h = (h * 31 + u) & 0x7fffffff;
  }
  return Color(_tagHues[h % _tagHues.length]);
}

// ---------------------------------------------------------------
// Her sayfada: sayfanın en üstündeyken aşağı çekip bırakınca ana sayfaya dön
// ---------------------------------------------------------------
final ValueNotifier<int> homeReset = ValueNotifier<int>(0);

class PullHome extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navKey;
  const PullHome({super.key, required this.child, required this.navKey});

  @override
  State<PullHome> createState() => _PullHomeState();
}

class _PullHomeState extends State<PullHome> {
  static const double _need = 110; // yaklaşık 3 cm
  double _pull = 0;
  bool _active = false;
  final ValueNotifier<double> _prog = ValueNotifier<double>(0);

  bool _typing() {
    final f = FocusManager.instance.primaryFocus;
    return f?.context?.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification) {
      _pull = 0;
      _active = false;
      _prog.value = 0;
      final ctx = n.context;
      final route = ctx == null ? null : ModalRoute.of(ctx);
      // pencere / alt panel / yazı yazarken devre dışı
      // yalnız ana ekranda (ilk sayfa) çalışır; diğer sayfalarda çekince bir şey olmaz
      // Günlük açıkken yazı kutusu odaklı olsa da çalışır; yenilenince klavye kapanır
      _active = route is PageRoute && route.isFirst && !store.locked;
    } else if (n is OverscrollNotification) {
      if (_active &&
          n.dragDetails != null &&
          n.overscroll < 0 &&
          n.metrics.pixels <= n.metrics.minScrollExtent + 0.5) {
        _pull += -n.overscroll;
        _prog.value = (_pull / _need).clamp(0.0, 1.0);
      }
    } else if (n is ScrollUpdateNotification) {
      if (n.metrics.pixels > n.metrics.minScrollExtent + 1) {
        _pull = 0;
        _prog.value = 0;
      }
    } else if (n is ScrollEndNotification) {
      final go = _active && _pull >= _need;
      _pull = 0;
      _active = false;
      _prog.value = 0;
      if (go) {
        homeReset.value++;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _prog.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _prog,
                builder: (context, v, _) => v <= 0.05
                    ? const SizedBox.shrink()
                    : Center(
                        child: Opacity(
                          opacity: v.clamp(0.0, 1.0).toDouble(),
                          child: Container(
                            width: 42,
                            height: 42,
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: p.card,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.line),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2)),
                              ],
                            ),
                            // çekildikçe dolar; eşikte (bırakılabilir) dönmeye başlar
                            child: CircularProgressIndicator(
                              value: v >= 1 ? null : v,
                              strokeWidth: 3,
                              color: p.accent,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------
// Ortada açılan pencere: dokunulan + düğmesinin konumundan büyüyerek çıkar,
// kapanırken aynı noktaya küçülür. origin yoksa normal pencere gibi açılır.
// card = true ise içerik yuvarlak köşeli bir kartın içine konur (AlertDialog kendi kartını getirir).
// Klavye açılınca pencere yukarı kayar ve yüksekliği daralır.
// ---------------------------------------------------------------
Future<T?> showGrow<T>(BuildContext context, Offset? origin,
    Widget Function(BuildContext) builder,
    {bool card = true, double heightFactor = 0.8, bool fixed = false}) {
  if (origin == null) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => card
          ? Dialog(
              backgroundColor: palOf(ctx).bg,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
              child: builder(ctx))
          : builder(ctx),
    );
  }
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tx('Kapat'),
    barrierColor: Colors.black45,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, a, b) {
      final m = MediaQuery.of(ctx);
      final kb = m.viewInsets.bottom;
      final maxH = (m.size.height - kb - m.padding.top - m.padding.bottom - 24)
          .clamp(200.0, 4000.0)
          .toDouble();
      final h = maxH < m.size.height * heightFactor
          ? maxH
          : m.size.height * heightFactor;
      final p = palOf(ctx);
      final inner = MediaQuery(
        // klavye payını dışarıda ele aldık; içerideki formlar tekrar eklemesin
        data: m.copyWith(viewInsets: EdgeInsets.zero),
        child: card
            ? Material(
                color: p.bg,
                elevation: 12,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: fixed
                    ? SizedBox(height: h, child: builder(ctx))
                    : builder(ctx),
              )
            : builder(ctx),
      );
      return Padding(
        padding: EdgeInsets.only(bottom: kb),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: 560, maxHeight: card ? h : maxH),
                child: inner,
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, a, b, child) {
      final m = MediaQuery.of(ctx);
      final center = Offset(m.size.width / 2, m.size.height / 2);
      final delta = origin - center;
      final t = CurvedAnimation(
          parent: a,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic);
      return AnimatedBuilder(
        animation: t,
        builder: (_, w) => Opacity(
          opacity: a.value.clamp(0.0, 1.0).toDouble(),
          child: Transform.translate(
            offset: delta * (1 - t.value),
            child: Transform.scale(scale: t.value.clamp(0.0, 1.0).toDouble(), child: w),
          ),
        ),
        child: child,
      );
    },
  );
}


// ---------------------------------------------------------------
// TONLU KARTLAR (Ayarlar bölümleri + sol menü): sol üstte tonun
// ~%22'si, sağ alta doğru kart rengine akan gradyan + ince ton çerçeve
// ---------------------------------------------------------------
BoxDecoration toneCardDeco(Pal p, Color tone, {double radius = 14, bool light = false}) {
  final t = p.tint(tone);
  final a = light ? (p.dark ? 0.12 : 0.10) : (p.dark ? 0.26 : 0.22);
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color.alphaBlend(t.withOpacity(a), p.card), p.card],
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: t.withOpacity(light ? 0.28 : 0.45)),
  );
}

/// Tonda yuvarlak simge kutusu
Widget toneIcon(Pal p, Color tone, IconData ic, {double size = 34}) {
  final t = p.tint(tone);
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: t.withOpacity(p.dark ? 0.30 : 0.20),
    ),
    child: Icon(ic, size: size * 0.56, color: p.dark ? p.ink : Color.lerp(t, Colors.black, 0.25)),
  );
}

// ---------------------------------------------------------------
// SÜRE KUTULARI (1.25.57): hazır düğme yerine saat · dakika · saniye yazılır.
// Boş kutu 0 sayılır; sınır yoktur (dakikaya 90 yazılırsa 1 saat 30 dk olur).
// [seconds] yalnız ilk değeri verir; yazdıkça [onChanged] toplam saniyeyi bildirir.
// ---------------------------------------------------------------
class DurField extends StatefulWidget {
  final int seconds;
  final bool showSec;
  final ValueChanged<int> onChanged;
  const DurField(
      {super.key, required this.seconds, required this.onChanged, this.showSec = true});

  @override
  State<DurField> createState() => _DurFieldState();
}

class _DurFieldState extends State<DurField> {
  late final TextEditingController _h;
  late final TextEditingController _m;
  late final TextEditingController _s;

  @override
  void initState() {
    super.initState();
    final t = widget.seconds < 0 ? 0 : widget.seconds;
    String f(int v) => v > 0 ? '$v' : '';
    _h = TextEditingController(text: f(t ~/ 3600));
    _m = TextEditingController(text: f((t % 3600) ~/ 60));
    _s = TextEditingController(text: f(t % 60));
  }

  @override
  void dispose() {
    _h.dispose();
    _m.dispose();
    _s.dispose();
    super.dispose();
  }

  void _changed() {
    int v(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;
    widget.onChanged(v(_h) * 3600 + v(_m) * 60 + (widget.showSec ? v(_s) : 0));
  }

  Widget _box(TextEditingController c, String label) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          // 1.25.68: sabit yükseklik: kutu hiçbir yerleşimde sonsuz uzamaz
          child: SizedBox(
            height: 56,
            child: TextField(
              controller: c,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLines: 1,
              minLines: 1,
              expands: false,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                  isDense: true,
                  labelText: label,
                  hintText: '0',
                  border: const OutlineInputBorder()),
              onChanged: (_) => _changed(),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        _box(_h, tx('saat')),
        _box(_m, tx('dakika')),
        if (widget.showSec) _box(_s, tx('saniye')),
      ]),
    );
  }
}

/// Saniyeyi "1 sa 30 dk 15 sn" gibi kısa yazıya çevirir
String durText(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, x = s % 60;
  final parts = <String>[
    if (h > 0) '$h ${tx('sa')}',
    if (m > 0) '$m ${tx('dk')}',
    if (x > 0) '$x ${tx('sn')}',
  ];
  return parts.isEmpty ? '0' : parts.join(' ');
}


/// 1.25.85: Rutin üst üste günlerde yapılınca kısa bilgi: "2 günlük seri yaptın!"
/// Yalnız seri 2 ve üstüyse görünür. [date] veri girilen gün (yyyy-MM-dd).
void showStreakIfAny(BuildContext context, SubCat sub, String date) {
  final n = store.streakOf(sub, parseKey(date));
  if (n < 2) return;
  final String msg;
  if (n == 7) {
    msg = tx('🔥 {0}: 1 haftalık seri! Harika gidiyorsun.', [sub.name]);
  } else if (n == 30) {
    msg = tx('🔥 {0}: 30 günlük seri! Muhteşem.', [sub.name]);
  } else {
    msg = tx('🔥 {0}: {1} günlük seri yaptın!', [sub.name, n]);
  }
  final m = ScaffoldMessenger.maybeOf(context);
  if (m == null) return;
  m.clearSnackBars();
  m.showSnackBar(SnackBar(
      content: Text(msg), duration: const Duration(seconds: 3)));
}

// 1.25.112: "?" ile açılan açıklama. Uzun açıklamalar gizli başlar; "?" e dokununca başlığın altında açılır.
class HelpIcon extends StatelessWidget {
  final bool open;
  final VoidCallback onTap;
  const HelpIcon({super.key, required this.open, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return InkResponse(
      onTap: onTap,
      radius: 20,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(open ? Icons.help_rounded : Icons.help_outline_rounded,
            size: 20, color: open ? p.ink : p.soft),
      ),
    );
  }
}

/// Başlık + yanında "?"; altında açılır açıklama (SwitchListTile yerine, altyazısı uzunsa "?" arkasına alır)
class HSwitch extends StatefulWidget {
  final EdgeInsetsGeometry? contentPadding;
  final Widget? secondary;
  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool dense;
  const HSwitch({
    super.key,
    this.contentPadding,
    this.secondary,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.dense = false,
  });
  @override
  State<HSwitch> createState() => _HSwitchState();
}

class _HSwitchState extends State<HSwitch> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final sub = widget.subtitle;
    // kısa altyazı (bir satıra sığan) olduğu gibi kalır
    final short = sub is Text && (sub.data ?? '').length <= 45;
    if (sub == null || short) {
      return SwitchListTile(
        contentPadding: widget.contentPadding,
        secondary: widget.secondary,
        title: widget.title,
        subtitle: sub,
        value: widget.value,
        onChanged: widget.onChanged,
        dense: widget.dense,
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SwitchListTile(
        contentPadding: widget.contentPadding,
        secondary: widget.secondary,
        title: Row(children: [
          Flexible(child: widget.title),
          HelpIcon(open: _open, onTap: () => setState(() => _open = !_open)),
        ]),
        value: widget.value,
        onChanged: widget.onChanged,
        dense: widget.dense,
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.topCenter,
        child: _open
            ? Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 8, 8),
                child: DefaultTextStyle.merge(
                    style: TextStyle(fontSize: 13, color: p.soft, height: 1.35), child: sub),
              )
            : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}

/// Başlık satırı + "?" ve altında açılır açıklama metni (düğmesiz bölümler için)
class HelpNote extends StatefulWidget {
  final Widget title;
  final String help;
  final Widget? trailing;
  const HelpNote({super.key, required this.title, required this.help, this.trailing});
  @override
  State<HelpNote> createState() => _HelpNoteState();
}

class _HelpNoteState extends State<HelpNote> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Flexible(child: widget.title),
        HelpIcon(open: _open, onTap: () => setState(() => _open = !_open)),
        if (widget.trailing != null) ...[const Spacer(), widget.trailing!],
      ]),
      AnimatedSize(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.topCenter,
        child: _open
            ? Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(widget.help,
                    style: TextStyle(fontSize: 12.5, color: p.soft, height: 1.4)),
              )
            : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}
