import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/nannos_config.dart';
import '../services/protocol.dart';
import '../services/session.dart';
import '../widgets/nannos_flat.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.popOnSuccess = false});
  final bool popOnSuccess;
  @override
  State<AuthScreen> createState() => _S();
}

class _S extends State<AuthScreen> {
  bool _register = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.read<Session>();
    try {
      if (_register) {
        await s.register(_name.text.trim(), _email.text.trim(), _pass.text);
      } else {
        await s.login(_email.text.trim(), _pass.text);
      }
      if (widget.popOnSuccess && mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.popOnSuccess ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: NannosFlat(config: NannosConfig.defaults, expression: _error != null ? Expression.sad : Expression.happy, width: 130)),
                      const SizedBox(height: 24),
                      Text(_register ? 'Create your account' : 'Welcome back', style: display(32), textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      const Text('See your Nannos, orders and saved designs — same account as the website.',
                          textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 15)),
                      const SizedBox(height: 28),
                      if (_register) ...[
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(labelText: 'Name'),
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(labelText: 'Email'),
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email',
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _hide,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: _register ? 'At least 8 characters' : null,
                          suffixIcon: IconButton(
                            tooltip: _hide ? 'Show password' : 'Hide password',
                            icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                        autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) => (v ?? '').length < (_register ? 8 : 1) ? (_register ? 'At least 8 characters' : 'Enter your password') : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: C.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                          child: Text(_error!, style: const TextStyle(color: C.danger, fontWeight: FontWeight.w600)),
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: C.cream))
                            : Text(_register ? 'Create account' : 'Sign in'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => setState(() {
                          _register = !_register;
                          _error = null;
                        }),
                        child: Text(_register ? 'I already have an account' : 'New here? Create an account',
                            style: const TextStyle(color: C.ink, fontWeight: FontWeight.w700)),
                      ),
                      if (!widget.popOnSuccess) ...[
                        const Divider(height: 32),
                        OutlinedButton(onPressed: () => context.read<Session>().continueAsGuest(), child: const Text('Just play — continue as guest')),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
