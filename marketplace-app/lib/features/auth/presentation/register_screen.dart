import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_button.dart';
import '../domain/professions.dart';
import 'auth_notifier.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _formKey      = GlobalKey<FormState>();

  String  _selectedRole  = 'CLIENT';
  String? _selectedProf;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRole == 'WORKER' && _selectedProf == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select your profession'),
        backgroundColor: AppTheme.error,
      ));
      return;
    }
    final ok = await ref.read(authNotifierProvider.notifier).register(
      name:       _nameCtrl.text.trim(),
      email:      _emailCtrl.text.trim(),
      password:   _passwordCtrl.text.trim(),
      role:       _selectedRole,
      profession: _selectedRole == 'WORKER' ? _selectedProf : null,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ref.read(authNotifierProvider).error ?? 'Registration failed'),
        backgroundColor: AppTheme.error,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider).isLoading;
    final isWorker  = _selectedRole == 'WORKER';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Create Account'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Role Toggle ─────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [_roleTab('CLIENT', Icons.person_outline),
                               _roleTab('WORKER', Icons.engineering_outlined)],
                  ),
                ),
                const SizedBox(height: 28),

                AppTextField(
                  controller: _nameCtrl,
                  label: 'Full name',
                  hint: 'Ahmed Hassan',
                  icon: Icons.person_outline,
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Enter your name' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _emailCtrl,
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                      (v == null || !v.contains('@')) ? 'Valid email required' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _passwordCtrl,
                  label: 'Password',
                  hint: 'At least 8 characters',
                  icon: Icons.lock_outline,
                  obscure: true,
                  validator: (v) =>
                      (v == null || v.length < 8) ? 'Min 8 characters' : null,
                ),

                // ── Profession (worker only) ─────────────────────────
                if (isWorker) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Profession',
                      prefixIcon: const Icon(Icons.construction_outlined,
                          color: AppTheme.textMed),
                      filled: true,
                      fillColor: AppTheme.cardColor,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    dropdownColor: AppTheme.cardColor,
                    style: const TextStyle(color: AppTheme.textHigh),
                    initialValue: _selectedProf,
                    hint: const Text('Select profession',
                        style: TextStyle(color: AppTheme.textLow)),
                    items: Professions.all.map((p) => DropdownMenuItem(
                      value: p.apiValue,
                      child: Text(p.displayName),
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedProf = v),
                  ),
                ],

                const SizedBox(height: 36),
                AppButton(
                  label: 'Create Account',
                  onPressed: _register,
                  isLoading: isLoading,
                  gradient: isWorker
                      ? AppTheme.workerGradient
                      : AppTheme.primaryGradient,
                ),
                const SizedBox(height: 24),
                Center(
                  child: GestureDetector(
                    onTap: () => context.go('/login'),
                    child: const Text.rich(TextSpan(children: [
                      TextSpan(text: 'Already have an account? ',
                          style: TextStyle(color: AppTheme.textMed)),
                      TextSpan(text: 'Sign in',
                          style: TextStyle(color: AppTheme.primary,
                              fontWeight: FontWeight.w700)),
                    ])),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleTab(String role, IconData icon) {
    final selected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _selectedRole = role;
          _selectedProf = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: selected
                ? (role == 'WORKER'
                    ? AppTheme.workerGradient
                    : AppTheme.primaryGradient)
                : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18,
                  color: selected ? Colors.white : AppTheme.textMed),
              const SizedBox(width: 8),
              Text(role == 'CLIENT' ? 'I need help' : 'I am a pro',
                style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13,
                  color: selected ? Colors.white : AppTheme.textMed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
