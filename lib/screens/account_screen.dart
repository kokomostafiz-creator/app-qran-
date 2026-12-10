import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../l10n.dart';
import '../services/account_service.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  AccountService get _account => AccountService.instance;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final settings = SettingsScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_register) {
        await _account.createAccountWithEmail(
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        await _account.signInWithEmail(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      final enteredName = _name.text.trim();
      await _account.upsertProfile(
          displayName: enteredName.isEmpty ? null : enteredName);
      if (enteredName.isNotEmpty) {
        await settings.setUserName(enteredName);
      } else {
        final remoteName = await _account.loadProfileName();
        if (remoteName != null) await settings.setUserName(remoteName);
      }
      await _account.syncLocalSettings(settings);
      if (mounted) setState(() {});
    } catch (e) {
      setState(() => _error = context.tr('operation_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = context.tr('write_email_first'));
      return;
    }
    try {
      await _account.sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('reset_link_sent'))),
        );
      }
    } catch (_) {
      setState(() => _error = context.tr('reset_link_failed'));
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('delete_account')),
        content: Text(context.tr('delete_account_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _account.deleteAccount();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr('operation_failed'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('account'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              context.tr('firebase_not_configured'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final user = _account.currentUser;
    if (user != null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('account'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_circle, size: 72),
                const SizedBox(height: 12),
                Text(user.email ?? ''),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () async {
                    await _account.signOut();
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.logout),
                  label: Text(context.tr('sign_out')),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _deleteAccount,
                  child: Text(
                    context.tr('delete_account'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('account'))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            context.tr('account_optional'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: context.tr('user_name'),
              hintText: context.tr('user_name_hint'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: context.tr('email')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(labelText: context.tr('password')),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy
                ? context.tr('working')
                : (_register
                    ? context.tr('create_account')
                    : context.tr('sign_in'))),
          ),
          TextButton(
            onPressed: _busy ? null : () => setState(() => _register = !_register),
            child: Text(_register
                ? context.tr('has_account')
                : context.tr('new_account')),
          ),
          if (!_register)
            TextButton(
              onPressed: _busy ? null : _resetPassword,
              child: Text(context.tr('forgot_password')),
            ),
        ],
      ),
    );
  }
}
