
import 'package:flutter/material.dart';

import '../../data/models/learning_models.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/ui_components.dart';

class LessonCategoryEditor extends StatefulWidget {
  const LessonCategoryEditor({
    super.key,
    this.category,
  });

  final LearningCategory? category;

  @override
  State<LessonCategoryEditor> createState() =>
      _LessonCategoryEditorState();
}

class _LessonCategoryEditorState
    extends State<LessonCategoryEditor> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;

  late String _selectedIcon;
  late int _selectedColor;

  static const List<Map<String, dynamic>> _icons = [
    {'name': 'school', 'icon': Icons.school_rounded},
    {'name': 'traffic', 'icon': Icons.traffic_rounded},
    {'name': 'menu_book', 'icon': Icons.menu_book_rounded},
    {'name': 'directions_car', 'icon': Icons.directions_car_rounded},
    {'name': 'warning', 'icon': Icons.warning_rounded},
    {'name': 'signpost', 'icon': Icons.signpost_rounded},
    {'name': 'light', 'icon': Icons.traffic},
    {'name': 'quiz', 'icon': Icons.quiz_rounded},
    {'name': 'security', 'icon': Icons.security_rounded},
    {'name': 'route', 'icon': Icons.route_rounded},
    {'name': 'local_taxi', 'icon': Icons.local_taxi_rounded},
    {'name': 'pedestrian', 'icon': Icons.directions_walk_rounded},
  ];

  static const List<int> _colors = [
    0xFF2196F3,
    0xFF4CAF50,
    0xFFFF9800,
    0xFFE53935,
    0xFF9C27B0,
    0xFF00ACC1,
    0xFF795548,
    0xFF607D8B,
    0xFFEC407A,
    0xFF8BC34A,
  ];

  @override
  void initState() {
    super.initState();

    final category = widget.category;

    _titleController = TextEditingController(
      text: category?.title ?? '',
    );

    _subtitleController = TextEditingController(
      text: category?.subtitle ?? '',
    );

    _selectedIcon = category?.icon ?? 'school';
    _selectedColor = category?.colorValue ?? _colors.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  IconData _iconFromName(String name) {
    for (final item in _icons) {
      if (item['name'] == name) {
        return item['icon'] as IconData;
      }
    }

    return Icons.school_rounded;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final category = LearningCategory(
      id: widget.category?.id ?? '',
      title: _titleController.text.trim(),
      subtitle: _subtitleController.text.trim(),
      icon: _selectedIcon,
      colorValue: _selectedColor,
    );

    Navigator.pop(context, category);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.category != null;
    final color = Color(_selectedColor);

    return AlertDialog(
      title: Text(
        isEditing ? 'Modifier la catégorie' : 'Nouvelle catégorie',
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Prévisualisation
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: color.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Icon(
                          _iconFromName(_selectedIcon),
                          size: 38,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _titleController.text.isEmpty
                            ? 'Nom de la catégorie'
                            : _titleController.text,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _subtitleController.text.isEmpty
                            ? 'Description'
                            : _subtitleController.text,
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Titre
                const Text(
                  'Nom de la catégorie',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 7),
                TextFormField(
                  controller: _titleController,
                  maxLength: 35,
                  decoration: const InputDecoration(
                    hintText: 'Ex : Signalisation',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le nom est obligatoire.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Sous-titre
                const Text(
                  'Sous-titre',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 7),
                TextFormField(
                  controller: _subtitleController,
                  maxLength: 65,
                  decoration: const InputDecoration(
                    hintText: 'Ex : Les règles de circulation',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le sous-titre est obligatoire.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // Icônes
                const Text(
                  'Choisir une icône',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: _icons.map((item) {
                    final name = item['name'] as String;
                    final icon = item['icon'] as IconData;
                    final selected = _selectedIcon == name;

                    return InkWell(
                      onTap: () {
                        setState(() => _selectedIcon = name);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 47,
                        height: 47,
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withValues(alpha: 0.15)
                              : Colors.grey.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? color
                                : Colors.grey.withValues(alpha: 0.2),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: selected ? color : AppTheme.muted,
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // Couleurs
                const Text(
                  'Choisir une couleur',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _colors.map((value) {
                    final selected = _selectedColor == value;

                    return InkWell(
                      onTap: () {
                        setState(() => _selectedColor = value);
                      },
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: Color(value),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? Theme.of(context).colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 19,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_rounded),
          label: Text(isEditing ? 'Enregistrer' : 'Créer'),
        ),
      ],
    );
  }
}
