import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/local_database.dart';
import '../../data/repositories/progress_repository.dart';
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
    final unlockedBadges = _badges.keys.where(progress.badges.contains).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 8, 17, 28),
        children: [
          _ProfileHero(progress: progress),
          const SizedBox(height: 23),
          Row(
            children: [
              const Expanded(child: SectionTitle('Récompenses')),
              _CountPill(label: '$unlockedBadges/${_badges.length} débloqués'),
            ],
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.all(12),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.9,
              children: [
                for (final entry in _badges.entries)
                  _BadgeItem(
                    badge: entry.value,
                    unlocked: progress.badges.contains(entry.key),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 23),
          const SectionTitle('Mon activité'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActivityCard(
                  icon: Icons.check_circle_outline_rounded,
                  value: '${progress.correct}',
                  label: 'Bonnes réponses',
                  color: AppTheme.green,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _ActivityCard(
                  icon: Icons.track_changes_rounded,
                  value: '${(progress.accuracy * 100).round()}%',
                  label: 'Précision',
                  color: const Color(0xFF4B83E6),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _ActivityCard(
                  icon: Icons.quiz_outlined,
                  value: '${progress.answered}',
                  label: 'Questions',
                  color: const Color(0xFF8B72D9),
                ),
              ),
            ],
          ),
          if (account != null) ...[
            const SizedBox(height: 23),
            const SectionTitle('Mon compte'),
            const SizedBox(height: 10),
            _AccountCard(
              account: account,
              onAdminTap: () => context.push('/admin'),
              onSignOut: () async {
                await ref.read(authSessionProvider).signOut();
                if (context.mounted) context.go('/auth');
              },
            ),
          ],
          const SizedBox(height: 23),
          const SectionTitle('Préférences'),
          const SizedBox(height: 10),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _PreferenceRow(
                  icon: Icons.person_outline_rounded,
                  color: AppTheme.green,
                  title: 'Pseudo',
                  subtitle: progress.nickname,
                  trailing: Icons.edit_outlined,
                  onTap: () => _editNickname(context, ref, progress.nickname),
                ),
                const _ProfileDivider(),
                _PreferenceRow(
                  icon: Icons.favorite_outline_rounded,
                  color: const Color(0xFFE87863),
                  title: 'Vies de démonstration',
                  subtitle: '${progress.hearts}/5 disponibles',
                  trailing: Icons.refresh_rounded,
                  onTap: () => _restoreHearts(context, ref),
                ),
                const _ProfileDivider(),
                _PreferenceRow(
                  icon: Icons.tune_rounded,
                  color: const Color(0xFF4B83E6),
                  title: 'Objectif quotidien',
                  subtitle: '${progress.dailyGoal} bonnes réponses',
                  trailing: Icons.chevron_right_rounded,
                  onTap: () => _editGoal(context, ref, progress.dailyGoal),
                ),
                const _ProfileDivider(),
                SwitchListTile.adaptive(
                  secondary: const _PreferenceIcon(
                    icon: Icons.volume_up_outlined,
                    color: Color(0xFF8B72D9),
                  ),
                  title: const Text(
                    'Retour sonore',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Préférence enregistrée sur cet appareil',
                  ),
                  value: progress.soundEnabled,
                  onChanged: ref
                      .read(progressProvider.notifier)
                      .setSoundEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Center(child: DemoPill()),
        ],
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

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.progress});
  final UserProgress progress;

  @override
  Widget build(BuildContext context) {
    final nickname = progress.nickname.trim().isEmpty
        ? 'Conducteur'
        : progress.nickname.trim();
    final xpInLevel = progress.xp % 100;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12372E), Color(0xFF176849), Color(0xFF25845D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(29),
        boxShadow: [
          BoxShadow(
            color: AppTheme.green.withValues(alpha: .18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -45, top: -60, child: _HeroOrbit(size: 180)),
          Positioned(right: 80, bottom: -82, child: _HeroOrbit(size: 155)),
          Padding(
            padding: const EdgeInsets.fromLTRB(19, 18, 19, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'VOTRE ESPACE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .72),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ),
                    const _CountPill(label: 'CODEMASTER'),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDAF0E2),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .42),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          nickname.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.green,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 21,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Niveau ${progress.level} · ${progress.xp} XP cumulés',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .75),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.directions_car_filled_rounded,
                      color: Color(0xFFFFD980),
                      size: 28,
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Progression du niveau',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      '$xpInLevel / 100 XP',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .76),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: xpInLevel / 100,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: .17),
                    color: const Color(0xFFFFD166),
                  ),
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        icon: Icons.bolt_rounded,
                        value: '${progress.xp}',
                        label: 'XP',
                      ),
                    ),
                    _HeroDivider(),
                    Expanded(
                      child: _HeroMetric(
                        icon: Icons.local_fire_department_rounded,
                        value: '${progress.streak}',
                        label: 'jours de suite',
                      ),
                    ),
                    _HeroDivider(),
                    Expanded(
                      child: _HeroMetric(
                        icon: Icons.favorite_rounded,
                        value: '${progress.hearts}',
                        label: 'vies',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroOrbit extends StatelessWidget {
  const _HeroOrbit({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white.withValues(alpha: .06), width: 22),
    ),
  );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFFFFD166), size: 15),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white.withValues(alpha: .68),
          fontSize: 9,
        ),
      ),
    ],
  );
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 31,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: Colors.white.withValues(alpha: .2),
  );
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFE5F4EB),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppTheme.green,
        fontSize: 10,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => AppCard(
    color: color.withValues(alpha: .07),
    padding: const EdgeInsets.fromLTRB(10, 12, 8, 11),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 9),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.muted,
            fontSize: 10,
            height: 1.2,
          ),
        ),
      ],
    ),
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.onAdminTap,
    required this.onSignOut,
  });
  final AuthUser account;
  final VoidCallback onAdminTap;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(15),
    child: Column(
      children: [
        Row(
          children: [
            const _PreferenceIcon(
              icon: Icons.account_circle_rounded,
              color: AppTheme.green,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.name,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    account.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            _CountPill(label: account.isAdmin ? 'ADMIN' : 'MEMBRE'),
          ],
        ),
        if (account.isAdmin) ...[
          const SizedBox(height: 13),
          InkWell(
            onTap: onAdminTap,
            borderRadius: BorderRadius.circular(17),
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4FF),
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Color(0xFF4B83E6),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Espace administrateur',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Gérer les leçons et les questions',
                          style: TextStyle(fontSize: 11, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Color(0xFF4B83E6),
                    size: 19,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onSignOut,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFD45B4E),
            ),
            icon: const Icon(Icons.logout_rounded, size: 17),
            label: const Text('Se déconnecter'),
          ),
        ),
      ],
    ),
  );
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final IconData trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
    leading: _PreferenceIcon(icon: icon, color: color),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle),
    trailing: Icon(trailing, size: 19, color: AppTheme.muted),
    onTap: onTap,
  );
}

class _PreferenceIcon extends StatelessWidget {
  const _PreferenceIcon({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(icon, color: color, size: 21),
  );
}

class _ProfileDivider extends StatelessWidget {
  const _ProfileDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 70, endIndent: 15);
}

class _BadgeItem extends StatelessWidget {
  const _BadgeItem({required this.badge, required this.unlocked});
  final (String, String, IconData, Color) badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(
      color: unlocked
          ? badge.$4.withValues(alpha: .07)
          : const Color(0xFFF6F7F6),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: unlocked
            ? badge.$4.withValues(alpha: .16)
            : const Color(0xFFE9EDEA),
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: unlocked
                ? badge.$4.withValues(alpha: .14)
                : const Color(0xFFE9EDEA),
            shape: BoxShape.circle,
          ),
          child: Icon(
            badge.$3,
            color: unlocked ? badge.$4 : const Color(0xFFADB6B1),
            size: 18,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge.$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                  color: unlocked ? AppTheme.ink : AppTheme.muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                unlocked ? badge.$2 : 'À débloquer',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 8,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
