import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/ui_components.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const _badges = {
    'premier_pas': (
      'Premier pas',
      'Votre première bonne réponse',
      Icons.flag_rounded,
      Color(0xFF25845D),
    ),
    'observateur': (
      'Œil attentif',
      '10 bonnes réponses',
      Icons.visibility_rounded,
      Color(0xFF4B83E6),
    ),
    'as_du_volant': (
      'As du volant',
      '50 bonnes réponses',
      Icons.emoji_events_rounded,
      Color(0xFFE7A029),
    ),
    'premiere_lecon': (
      'En route !',
      'Votre première leçon réussie',
      Icons.route_rounded,
      Color(0xFF8B72D9),
    ),
    'simulation_80': (
      'As du code',
      '80 % ou plus à la simulation',
      Icons.workspace_premium_rounded,
      Color(0xFFD69B22),
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final account = ref.watch(authSessionProvider).currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: PagePadding(
        child: ListView(
          children: [
            AppCard(
              color: AppTheme.navy,
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDAF0E2),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text('🚘', style: TextStyle(fontSize: 40)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    progress.nickname,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 21,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Niveau ${progress.level} · ${progress.xp} XP',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .72),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ProfileMetric(
                        icon: Icons.bolt_rounded,
                        value: '${progress.xp}',
                        label: 'XP',
                      ),
                      const SizedBox(width: 25),
                      _ProfileMetric(
                        icon: Icons.local_fire_department_rounded,
                        value: '${progress.streak}',
                        label: 'jours',
                      ),
                      const SizedBox(width: 25),
                      _ProfileMetric(
                        icon: Icons.favorite_rounded,
                        value: '${progress.hearts}',
                        label: 'vies',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (account != null) ...[
              const SectionTitle('Compte local'),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.account_circle_rounded,
                        color: AppTheme.green,
                      ),
                      title: Text(
                        account.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        '${account.email}\n${account.isAdmin ? 'Administrateur' : 'Compte utilisateur'}',
                      ),
                      isThreeLine: true,
                    ),
                    if (account.isAdmin) ...[
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Color(0xFF4B83E6),
                        ),
                        title: const Text('Espace administrateur'),
                        subtitle: const Text('Leçons, questions et données'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/admin'),
                      ),
                    ],
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(
                        Icons.logout_rounded,
                        color: Color(0xFFD45B4E),
                      ),
                      title: const Text('Se déconnecter'),
                      onTap: () async {
                        await ref.read(authSessionProvider).signOut();
                        if (context.mounted) context.go('/auth');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],
            const SectionTitle('Récompenses'),
            const SizedBox(height: 10),
            AppCard(
              child: Wrap(
                spacing: 12,
                runSpacing: 14,
                children: [
                  for (final entry in _badges.entries)
                    _BadgeItem(
                      badge: entry.value,
                      unlocked: progress.badges.contains(entry.key),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('Préférences'),
            const SizedBox(height: 10),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.person_outline_rounded,
                      color: AppTheme.green,
                    ),
                    title: const Text('Pseudo'),
                    subtitle: Text(progress.nickname),
                    trailing: const Icon(Icons.edit_outlined, size: 18),
                    onTap: () => _editNickname(context, ref, progress.nickname),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(
                      Icons.favorite_outline_rounded,
                      color: Color(0xFFE87863),
                    ),
                    title: const Text('Vies de démonstration'),
                    subtitle: Text('${progress.hearts}/5 disponibles'),
                    trailing: const Icon(Icons.refresh_rounded),
                    onTap: () => _restoreHearts(context, ref),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(
                      Icons.tune_rounded,
                      color: Color(0xFF4B83E6),
                    ),
                    title: const Text('Objectif quotidien'),
                    subtitle: Text('${progress.dailyGoal} bonnes réponses'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editGoal(context, ref, progress.dailyGoal),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.volume_up_outlined,
                      color: Color(0xFF8B72D9),
                    ),
                    title: const Text('Retour sonore'),
                    subtitle: const Text(
                      'Préférence enregistrée pour une future version',
                    ),
                    value: progress.soundEnabled,
                    onChanged: ref
                        .read(progressProvider.notifier)
                        .setSoundEnabled,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 17),
            const Center(child: DemoPill()),
          ],
        ),
      ),
    );
  }

  Future<void> _editNickname(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final controller = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Votre pseudo'),
        content: TextField(
          controller: controller,
          maxLength: 20,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Comment vous appeler ?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (value != null) ref.read(progressProvider.notifier).setNickname(value);
  }

  Future<void> _restoreHearts(BuildContext context, WidgetRef ref) async {
    final restore = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recharger les vies ?'),
        content: const Text(
          'En mode démonstration, vous pouvez réinitialiser vos vies à tout moment.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Recharger'),
          ),
        ],
      ),
    );
    if (restore == true) ref.read(progressProvider.notifier).restoreHearts();
  }

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    var value = current.toDouble();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Objectif quotidien'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${value.round()} bonnes réponses'),
              Slider(
                value: value,
                min: 5,
                max: 30,
                divisions: 5,
                label: '${value.round()}',
                onChanged: (next) => setState(() => value = next),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                ref.read(progressProvider.notifier).setDailyGoal(value.round());
                Navigator.pop(context);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Icon(icon, color: const Color(0xFFFFD166), size: 16),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: .65),
          fontSize: 10,
        ),
      ),
    ],
  );
}

class _BadgeItem extends StatelessWidget {
  const _BadgeItem({required this.badge, required this.unlocked});
  final (String, String, IconData, Color) badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 137,
    child: Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: unlocked
                ? badge.$4.withValues(alpha: .13)
                : const Color(0xFFF0F2F1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            badge.$3,
            color: unlocked ? badge.$4 : const Color(0xFFB9C0BC),
            size: 21,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge.$1,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  color: unlocked ? AppTheme.ink : AppTheme.muted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                unlocked ? badge.$2 : 'À débloquer',
                style: const TextStyle(color: AppTheme.muted, fontSize: 9),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
