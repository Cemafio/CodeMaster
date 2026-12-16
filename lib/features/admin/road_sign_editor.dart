import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/state/app_providers.dart';
import '../../data/models/learning_models.dart';
// ignore: unused_import
import '../../data/repositories/local_database.dart';
import '../../shared/widgets/road_sign_artwork.dart';
import 'sign_categories.dart';

/// Éditeur de panneau. Les catégories viennent de la bibliothèque
/// (voir [collectSignCategories]) et on peut en créer une à la volée.
class RoadSignEditor extends StatefulWidget {
  const RoadSignEditor({
    super.key,
    this.sign,
    required this.categories,
    this.presetCategory,
    this.presetColor,
  });

  final RoadSign? sign;
  final List<SignCategoryInfo> categories;
  final String? presetCategory;
  final int? presetColor;

  @override
  State<RoadSignEditor> createState() => _RoadSignEditorState();
}

class _RoadSignEditorState extends State<RoadSignEditor> {
  static const _newCategory = '__new_category__';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _meaning;
  late final TextEditingController _explanation;
  late List<SignCategoryInfo> _cats;
  late String _category;
  late int _colorValue;
  late RoadSignKind _kind;
  Uint8List? _imageBytes;
  bool _saving = false;

  SignCategoryInfo? _find(String name) {
    final key = name.trim().toLowerCase();
    for (final c in _cats) {
      if (c.key == key) return c;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final sign = widget.sign;
    _name = TextEditingController(text: sign?.name ?? '');
    _meaning = TextEditingController(text: sign?.meaning ?? '');
    _explanation = TextEditingController(text: sign?.explanation ?? '');
    _kind = sign?.kind ?? RoadSignKind.stop;
    _imageBytes = sign?.imageBytes;
    _cats = [...widget.categories];

    final signCategory = sign?.category.trim() ?? '';
    final wanted = signCategory.isNotEmpty
        ? signCategory
        : (widget.presetCategory ??
              (_cats.isNotEmpty ? _cats.first.name : 'Danger'));
    final found = _find(wanted);
    if (found != null) {
      _category = found.name;
      _colorValue = sign?.colorValue ?? found.colorValue;
    } else {
      _category = wanted;
      _colorValue =
          sign?.colorValue ?? widget.presetColor ?? kFallbackCategoryColor;
      _cats.add(SignCategoryInfo(wanted, _colorValue, 0));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _meaning.dispose();
    _explanation.dispose();
    super.dispose();
  }

  Future<void> _createCategory() async {
    final result = await showCategoryDialog(
      context,
      title: 'Nouvelle catégorie',
      initialColor: kCategoryPalette[_cats.length % kCategoryPalette.length],
    );
    if (result == null || !mounted) return;
    final existing = _find(result.name);
    setState(() {
      if (existing != null) {
        _category = existing.name;
        _colorValue = existing.colorValue;
      } else {
        _cats.add(SignCategoryInfo(result.name, result.color, 0));
        _category = result.name;
        _colorValue = result.color;
      }
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final sign = RoadSign(
      id: widget.sign?.id ?? '',
      name: _name.text.trim(),
      meaning: _meaning.text.trim(),
      explanation: _explanation.text.trim(),
      category: _category,
      kind: _kind,
      colorValue: _colorValue,
      imageBytes: _imageBytes,
    );
    final container = ProviderScope.containerOf(context);
    setState(() => _saving = true);
    try {
      await container.read(localDatabaseProvider).saveRoadSign(sign);
    } catch (e, s) {
      debugPrint('Enregistrement du panneau impossible : $e\n$s');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enregistrement impossible : $e')),
      );
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _imageBytes = bytes);
    } catch (error) {
      debugPrint('Échec de la sélection du panneau : $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de charger cette image : $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dialogHeight = MediaQuery.sizeOf(context).height * .88;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: SizedBox(
        width: 620,
        height: dialogHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(23, 21, 23, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.sign == null ? 'Nouveau panneau' : 'Modifier le panneau',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 15),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      Center(
                        child: Container(
                          width: 170,
                          height: 150,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6F4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: RoadSignArtwork(
                            kind: _kind,
                            size: 126,
                            semanticLabel: _name.text,
                            imageBytes: _imageBytes,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.image_outlined),
                            label: Text(
                              _imageBytes == null
                                  ? 'Importer une image'
                                  : 'Changer l’image',
                            ),
                          ),
                          if (_imageBytes != null)
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _imageBytes = null),
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('Retirer'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 23),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Nom du panneau',
                        ),
                        validator: _requiredField,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        // La clé force la mise à jour quand on crée une catégorie.
                        key: ValueKey('category_$_category'),
                        isExpanded: true,
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Catégorie',
                        ),
                        items: [
                          for (final c in _cats)
                            DropdownMenuItem(
                              value: c.name,
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: Color(c.colorValue),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      c.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const DropdownMenuItem(
                            value: _newCategory,
                            child: Row(
                              children: [
                                Icon(Icons.add_circle_outline_rounded, size: 18),
                                SizedBox(width: 10),
                                Text('Nouvelle catégorie…'),
                              ],
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          if (value == _newCategory) {
                            _createCategory();
                            return;
                          }
                          final info = _find(value);
                          setState(() {
                            _category = value;
                            if (info != null) _colorValue = info.colorValue;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<RoadSignKind>(
                        initialValue: _kind,
                        decoration: const InputDecoration(
                          labelText: 'Illustration',
                        ),
                        items: [
                          for (final kind in RoadSignKind.values)
                            DropdownMenuItem(
                              value: kind,
                              child: Text(_kindLabel(kind)),
                            ),
                        ],
                        onChanged: (value) => setState(() => _kind = value!),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _meaning,
                        decoration: const InputDecoration(
                          labelText: 'Signification',
                        ),
                        minLines: 2,
                        maxLines: 4,
                        validator: _requiredField,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _explanation,
                        decoration: const InputDecoration(
                          labelText: 'Explication détaillée',
                        ),
                        minLines: 3,
                        maxLines: 6,
                        validator: _requiredField,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredField(String? value) => value == null || value.trim().isEmpty
      ? 'Ce champ est obligatoire.'
      : null;

  String _kindLabel(RoadSignKind kind) => switch (kind) {
    RoadSignKind.dangerCurve => 'Virage dangereux',
    RoadSignKind.slipperyRoad => 'Chaussée glissante',
    RoadSignKind.noEntry => 'Sens interdit',
    RoadSignKind.speedLimit => 'Limitation de vitesse',
    RoadSignKind.straightAhead => 'Tout droit obligatoire',
    RoadSignKind.cycleTrack => 'Piste cyclable',
    RoadSignKind.parking => 'Stationnement',
    RoadSignKind.pedestrianCrossing => 'Passage piéton',
    RoadSignKind.stop => 'STOP',
    RoadSignKind.yield => 'Cédez-le-passage',
  };
}