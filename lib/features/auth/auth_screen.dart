import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/progress_repository.dart';
import '../../shared/widgets/ui_components.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _obscurePassword = true;
  bool _loading = false;
  bool? _hasUsers;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(localDatabaseProvider).hasUsers().then((value) {
      if (mounted) setState(() => _hasUsers = value);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = ref.read(authSessionProvider);
      if (_signUp) {
        await session.signUp(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
      } else {
        final ok = await session.signIn(
          email: _email.text,
          password: _password.text,
        );
        if (!ok) {
          setState(() => _error = 'Adresse e-mail ou mot de passe incorrect.');
          return;
        }
      }
      if (!mounted) return;
      final user = session.currentUser!;
      await ref
          .read(progressProvider.notifier)
          .switchRepository(
            SharedPreferencesProgressRepository(
              session.preferences,
              accountScope: user.id == 1 ? null : 'user_${user.id}',
            ),
          );
      if (_signUp && ref.read(progressProvider).nickname == 'Conducteur') {
        ref.read(progressProvider.notifier).setNickname(user.name);
      }
      if (!mounted) return;
      session.notifySessionChanged(
        onboardingDone: ref.read(progressProvider).onboardingDone,
      );
      context.go(session.onboardingDone ? '/home' : '/onboarding');
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _signUp
              ? 'Cette adresse e-mail est déjà utilisée. Essaie de te connecter.'
              : 'La connexion a échoué. Réessaie.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F4EB),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Icon(
                    Icons.directions_car_filled_rounded,
                    color: AppTheme.green,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 19),
                Text(
                  _signUp ? 'Créer un compte' : 'Content de te revoir',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 7),
                Text(
                  _signUp
                      ? 'Crée ton espace CodeMaster sur cet appareil.'
                      : 'Connecte-toi pour retrouver ton espace CodeMaster.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppTheme.muted),
                ),
                const SizedBox(height: 22),
                if (_signUp && _hasUsers == false)
                  const AppCard(
                    color: Color(0xFFFFF3D7),
                    child: Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Color(0xFFD69B22),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Le premier compte créé recevra le rôle administrateur.',
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_signUp && _hasUsers == false) const SizedBox(height: 13),
                AppCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (_signUp) ...[
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Nom affiché',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Saisis ton nom.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Adresse e-mail',
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                          ),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return email.contains('@') && email.contains('.')
                                ? null
                                : 'Saisis une adresse e-mail valide.';
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Saisis ton mot de passe.';
                            }
                            if (_signUp && value.length < 6) {
                              return '6 caractères minimum.';
                            }
                            return null;
                          },
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 13),
                          Text(
                            _error!,
                            style: const TextStyle(color: Color(0xFFD45B4E)),
                          ),
                        ],
                        const SizedBox(height: 18),
                        ElevatedButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _signUp ? 'Créer mon compte' : 'Se connecter',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                          _signUp = !_signUp;
                          _error = null;
                        }),
                  child: Text(
                    _signUp
                        ? 'J’ai déjà un compte · Me connecter'
                        : 'Pas encore de compte · M’inscrire',
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'Les comptes et données restent sur cet appareil.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
