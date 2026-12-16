import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/learning_models.dart';
// ignore: unused_import
import '../../data/repositories/local_database.dart';

/// Catégories proposées par défaut (suggestions seulement : une catégorie
/// n'existe réellement que lorsqu'au moins un panneau l'utilise).
const kDefaultSignCategories = <String, int>{
  'Danger': 0xFFEA5A55,
  'Interdiction': 0xFFD94848,
  'Obligation': 0xFF4388DB,
  'Indication': 0xFF4388DB,
  'Priorité': 0xFFEA5A55,
};

const kCategoryPalette = <int>[
  0xFFEA5A55,
  0xFFD94848,
  0xFFF2A53B,
  0xFFE7A029,
  0xFF2F9E6B,
  0xFF14B8A6,
  0xFF4388DB,
  0xFF6C5CE7,
  0xFFEC4899,
  0xFF64748B,
];
const kFallbackCategoryColor = 0xFF64748B;

class SignCategoryInfo {
  const SignCategoryInfo(this.name, this.colorValue, this.count);
  final String name;
  final int colorValue;
  final int count;

  /// Clé de regroupement : "danger" et "Danger" sont la même catégorie.
  String get key => name.trim().toLowerCase();
}

/// Déduit les catégories à partir des panneaux de la bibliothèque.
List<SignCategoryInfo> collectSignCategories(
  List<RoadSign> signs, {
  bool withDefaults = false,
}) {
  final names = <String, String>{};
  final colors = <String, int>{};
  final counts = <String, int>{};
  for (final sign in signs) {
    final name = sign.category.trim();
    if (name.isEmpty) continue;
    final key = name.toLowerCase();
    names.putIfAbsent(key, () => name);
    colors.putIfAbsent(key, () => sign.colorValue);
    counts.update(key, (value) => value + 1, ifAbsent: () => 1);
  }
  if (withDefaults) {
    kDefaultSignCategories.forEach((name, color) {
      final key = name.toLowerCase();
      names.putIfAbsent(key, () => name);
      colors.putIfAbsent(key, () => color);
      counts.putIfAbsent(key, () => 0);
    });
  }
  final result = [
    for (final key in names.keys)
      SignCategoryInfo(names[key]!, colors[key]!, counts[key]!),
  ]..sort((a, b) => a.key.compareTo(b.key));
  return result;
}

// ============================================================ Dialogue nom + couleur

Future<({String name, int color})?> showCategoryDialog(
  BuildContext context, {
  required String title,
  String initialName = '',
  required int initialColor,
}) => showDialog<({String name, int color})>(
  context: context,
  builder: (_) => _CategoryDialog(
    title: title,
    initialName: initialName,
    initialColor: initialColor,
  ),
);

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({
    required this.title,
    required this.initialName,
    required this.initialColor,
  });
  final String title;
  final String initialName;
  final int initialColor;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _name;
  late int _color;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
    _color = widget.initialColor;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Le nom est obligatoire.');
      return;
    }
    Navigator.pop(context, (name: name, color: _color));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Nom de la catégorie',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Couleur', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final value in kCategoryPalette)
                GestureDetector(
                  onTap: () => setState(() => _color = value),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(value),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == value
                            ? AppTheme.ink
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: _color == value
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 20,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );
}

// ============================================================ Feuille de gestion

/// [onCreate] est appelée pour une nouvelle catégorie : l'écran admin ouvre
/// alors l'éditeur de panneau avec cette catégorie déjà choisie.
Future<void> showSignCategoriesSheet(
  BuildContext context, {
  required void Function(String name, int color) onCreate,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _SignCategoriesSheet(onCreate: onCreate),
);

class _SignCategoriesSheet extends ConsumerStatefulWidget {
  const _SignCategoriesSheet({required this.onCreate});
  final void Function(String name, int color) onCreate;

  @override
  ConsumerState<_SignCategoriesSheet> createState() =>
      _SignCategoriesSheetState();
}

class _SignCategoriesSheetState extends ConsumerState<_SignCategoriesSheet> {
  bool _busy = false;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool?> _confirm(String title, String message, String action) =>
      showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(action),
            ),
          ],
        ),
      );

  /// Applique un nouveau nom / une nouvelle couleur à tous les panneaux de la
  /// catégorie [key].
  Future<void> _apply(
    String key, {
    required String category,
    required int color,
  }) async {
    setState(() => _busy = true);
    try {
      final db = ref.read(localDatabaseProvider);
      final signs = ref.read(roadSignsProvider).valueOrNull ?? const <RoadSign>[];
      for (final s in signs.where((s) => s.category.trim().toLowerCase() == key)) {
        await db.saveRoadSign(
          RoadSign(
            id: s.id,
            name: s.name,
            meaning: s.meaning,
            explanation: s.explanation,
            category: category,
            kind: s.kind,
            colorValue: color,
            imageBytes: s.imageBytes,
          ),
        );
      }
      ref.invalidate(roadSignsProvider);
      await ref.read(roadSignsProvider.future);
    } catch (e, s) {
      debugPrint('Modification de catégorie impossible : $e\n$s');
      _toast('Modification impossible : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final cats = collectSignCategories(
      ref.read(roadSignsProvider).valueOrNull ?? const <RoadSign>[],
    );
    final result = await showCategoryDialog(
      context,
      title: 'Nouvelle catégorie',
      initialColor: kCategoryPalette[cats.length % kCategoryPalette.length],
    );
    if (result == null || !mounted) return;
    if (cats.any((c) => c.key == result.name.toLowerCase())) {
      _toast('Cette catégorie existe déjà.');
      return;
    }
    // Une catégorie existe dès qu'un panneau l'utilise : on ouvre donc
    // directement l'éditeur pour créer son premier panneau.
    Navigator.of(context).pop();
    widget.onCreate(result.name, result.color);
  }

  Future<void> _edit(SignCategoryInfo category, List<SignCategoryInfo> all) async {
    final result = await showCategoryDialog(
      context,
      title: 'Modifier la catégorie',
      initialName: category.name,
      initialColor: category.colorValue,
    );
    if (result == null || !mounted) return;

    final other = all
        .where((c) => c.key != category.key && c.key == result.name.toLowerCase())
        .firstOrNull;
    if (other != null) {
      final ok = await _confirm(
        'Fusionner avec « ${other.name} » ?',
        'Les ${category.count} panneaux de « ${category.name} » rejoindront cette catégorie existante.',
        'Fusionner',
      );
      if (ok != true || !mounted) return;
      await _apply(category.key, category: other.name, color: other.colorValue);
      return;
    }
    if (result.name == category.name && result.color == category.colorValue) {
      return;
    }
    await _apply(category.key, category: result.name, color: result.color);
  }

  Future<void> _delete(SignCategoryInfo category, List<SignCategoryInfo> all) async {
    final others = all.where((c) => c.key != category.key).toList();
    final options = [
      ...others,
      if (!others.any((c) => c.key == 'autre'))
        const SignCategoryInfo('Autre', kFallbackCategoryColor, 0),
    ];
    var selected = options.first;
    final target = await showDialog<SignCategoryInfo>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Supprimer « ${category.name} » ?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Les ${category.count} panneaux ne seront pas supprimés : ils seront déplacés vers',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<SignCategoryInfo>(
                isExpanded: true,
                initialValue: selected,
                items: [
                  for (final option in options)
                    DropdownMenuItem(value: option, child: Text(option.name)),
                ],
                onChanged: (value) {
                  if (value != null) setLocal(() => selected = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: const Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
    if (target == null || !mounted) return;
    await _apply(category.key, category: target.name, color: target.colorValue);
  }

  @override
  Widget build(BuildContext context) {
    final signs = ref.watch(roadSignsProvider).valueOrNull ?? const <RoadSign>[];
    final categories = collectSignCategories(signs);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Catégories de panneaux',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          const Text(
            'Renomme, recolore, fusionne ou supprime tes catégories. Les panneaux suivent automatiquement.',
            style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 10),
          if (_busy) const LinearProgressIndicator(),
          Flexible(
            child: categories.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('Aucune catégorie : ajoute un premier panneau.'),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: Color(category.colorValue),
                          child: Text(
                            String.fromCharCode(category.name.runes.first)
                                .toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        title: Text(
                          category.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${category.count} panneau${category.count > 1 ? 'x' : ''}',
                        ),
                        trailing: PopupMenuButton<String>(
                          enabled: !_busy,
                          onSelected: (value) => value == 'edit'
                              ? _edit(category, categories)
                              : _delete(category, categories),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Modifier (nom, couleur)'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Supprimer'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nouvelle catégorie'),
            ),
          ),
        ],
      ),
    );
  }
}