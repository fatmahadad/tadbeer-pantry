import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/pantry.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String storageKey = 'tadbeer.pantry.v1';

  Pantry _pantry = Pantry();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(storageKey);
    Pantry loaded = Pantry();
    if (raw != null && raw.isNotEmpty) {
      try {
        loaded = Pantry.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        loaded = Pantry();
      }
    }
    if (!mounted) return;
    setState(() {
      _pantry = loaded;
      _loading = false;
    });
  }

  Future<void> _save(Pantry pantry) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(pantry.toJson()));
    if (!mounted) return;
    setState(() => _pantry = pantry);
  }

  Future<void> _addItem() async {
    final TextEditingController name = TextEditingController();
    final TextEditingController quantity = TextEditingController(text: '1');
    DateTime expires = dateOnly(DateTime.now()).add(const Duration(days: 7));

    final Item? created = await showDialog<Item>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, void Function(void Function()) setLocal) {
            return AlertDialog(
              title: const Text('حاجة جديدة'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: name,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'الاسم',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: quantity,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly
                    ],
                    decoration: const InputDecoration(
                      labelText: 'العدد',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('بينتهي'),
                    trailing: Text(
                        '${expires.day}/${expires.month}/${expires.year}'),
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: expires,
                        firstDate: DateTime(DateTime.now().year - 1),
                        lastDate: DateTime(DateTime.now().year + 5),
                      );
                      if (picked != null) {
                        setLocal(() => expires = dateOnly(picked));
                      }
                    },
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    final String trimmed = name.text.trim();
                    if (trimmed.isEmpty) return;
                    final int count = int.tryParse(quantity.text.trim()) ?? 1;
                    Navigator.of(context).pop(Item(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: trimmed,
                      expiresOn: expires,
                      quantity: count <= 0 ? 1 : count,
                    ));
                  },
                  child: const Text('ضيف'),
                ),
              ],
            );
          },
        );
      },
    );
    if (created == null) return;
    await _save(_pantry.add(created));
  }

  String _label(Urgency urgency) {
    switch (urgency) {
      case Urgency.expired:
        return 'خلص';
      case Urgency.today:
        return 'النهاردة';
      case Urgency.soon:
        return 'قريب';
      case Urgency.thisWeek:
        return 'الأسبوع ده';
      case Urgency.later:
        return 'لسه';
    }
  }

  Color _tone(Urgency urgency, ColorScheme scheme) {
    switch (urgency) {
      case Urgency.expired:
        return scheme.error;
      case Urgency.today:
        return scheme.error;
      case Urgency.soon:
        return scheme.tertiary;
      case Urgency.thisWeek:
        return scheme.secondary;
      case Urgency.later:
        return scheme.primary;
    }
  }

  String _subtitle(Item item, DateTime today) {
    final int left = item.daysLeft(today);
    final String date =
        '${item.expiresOn.day}/${item.expiresOn.month}/${item.expiresOn.year}';
    if (left < 0) return 'بينتهي $date · خلص من ${-left} يوم';
    if (left == 0) return 'بينتهي $date · النهاردة آخر يوم';
    return 'بينتهي $date · فاضل $left يوم';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime today = DateTime.now();
    final List<Item> items = _pantry.byUrgency(today);
    final int expired = _pantry.countOf(Urgency.expired, today);
    final int close = _pantry.countOf(Urgency.today, today) +
        _pantry.countOf(Urgency.soon, today);

    return Scaffold(
      appBar: AppBar(title: const Text('تدبير')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('حاجة جديدة'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'سجلي اللي في المطبخ وتاريخ انتهاءه، وتدبير هيرتبهولك: اللي خلص الأول، وبعده اللي قرب يخلص.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _chip(theme, 'خلص $expired', theme.colorScheme.error),
                        const SizedBox(width: 8),
                        _chip(theme, 'قرب يخلص $close', theme.colorScheme.tertiary),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...items.map((Item item) {
                      final Urgency urgency = item.urgency(today);
                      final Color tone = _tone(urgency, theme.colorScheme);
                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.4),
                        child: ListTile(
                          title: Text('${item.name}  ×${item.quantity}'),
                          subtitle: Text(_subtitle(item, today)),
                          leading: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: tone.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _label(urgency),
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: tone),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              TextButton(
                                onPressed: () => _save(_pantry.use(item.id)),
                                child: const Text('استخدمت'),
                              ),
                              IconButton(
                                tooltip: 'حذف',
                                onPressed: () => _save(_pantry.remove(item.id)),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }

  Widget _chip(ThemeData theme, String text, Color tone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: theme.textTheme.labelMedium?.copyWith(color: tone)),
    );
  }
}
