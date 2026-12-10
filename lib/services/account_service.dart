import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../app_settings.dart';
import '../data/activity.dart';
import '../data/khatma.dart';

/// Firebase account and cloud-sync gateway.
///
/// The app remains usable without an account. Local preferences continue to
/// be the source of truth until the user signs in and explicitly syncs.
class AccountService {
  AccountService._();

  static final AccountService instance = AccountService._();
  Timer? _syncTimer;
  AppSettings? _pendingSettings;
  AppSettings? _observedSettings;
  bool _syncing = false;

  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get firestore => FirebaseFirestore.instance;
  User? get currentUser => Firebase.apps.isEmpty ? null : auth.currentUser;
  Stream<User?> get authStateChanges => auth.authStateChanges();

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) {
    return auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> createAccountWithEmail({
    required String email,
    required String password,
  }) {
    return auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) {
    return auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() async {
    _syncTimer?.cancel();
    await auth.signOut();
  }

  void attach(AppSettings settings) {
    if (identical(_observedSettings, settings)) return;
    _observedSettings?.removeListener(_onSettingsChanged);
    _observedSettings?.onSyncChange = null;
    _observedSettings = settings;
    settings.addListener(_onSettingsChanged);
    settings.onSyncChange = _onSettingsChanged;
    Activity.onChanged = _scheduleProgressSync;
    Khatma.onChanged = _scheduleProgressSync;
  }

  void _onSettingsChanged() {
    if (currentUser != null && _observedSettings != null) {
      saveLocalSettings(_observedSettings!);
    }
  }

  void _scheduleProgressSync() {
    if (currentUser != null && _observedSettings != null) {
      saveLocalSettings(_observedSettings!);
    }
  }

  /// Permanently removes the authenticated account and its synced document.
  Future<void> deleteAccount() async {
    final user = currentUser;
    if (user == null) return;

    await user.delete();
    await firestore.collection('users').doc(user.uid).delete();
  }

  /// Stores a small profile document without copying sensitive credentials.
  Future<void> upsertProfile({String? displayName}) async {
    final user = currentUser;
    if (user == null) return;

    await firestore.collection('users').doc(user.uid).set(
      {
        'email': user.email,
        'displayName': displayName ?? user.displayName,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<String?> loadProfileName() async {
    final user = currentUser;
    if (user == null) return null;
    final snapshot = await firestore.collection('users').doc(user.uid).get();
    final name = snapshot.data()?['displayName'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }

  /// Writes synchronizable reading data under the authenticated user.
  Future<void> saveReadingState(Map<String, Object?> state) async {
    final user = currentUser;
    if (user == null) return;

    await firestore.collection('users').doc(user.uid).set(
      {
        'reading': {
          ...state,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      },
      SetOptions(merge: true),
    );
  }

  Future<Map<String, dynamic>?> loadReadingState() async {
    final user = currentUser;
    if (user == null) return null;

    final snapshot = await firestore.collection('users').doc(user.uid).get();
    final data = snapshot.data()?['reading'];
    return data is Map<String, dynamic> ? data : null;
  }

  Future<Map<String, Object?>> _localSyncState(AppSettings settings) async => {
        ...settings.syncState,
        'khatma': await Khatma.exportSyncState(),
        'activity': await Activity.exportSyncState(),
      };

  Map<String, Object?> _mergeProgress(
    Map<String, Object?> preferred,
    Map<String, Object?> other,
  ) {
    final merged = <String, Object?>{...other, ...preferred};

    List<Object?> values(Object? value) => value is List ? value : const [];
    final bookmarks = <int>{
      ...values(preferred['bookmarks']).whereType<num>().map((v) => v.toInt()),
      ...values(other['bookmarks']).whereType<num>().map((v) => v.toInt()),
    }..removeWhere((page) => page < 1 || page > 604);
    merged['bookmarks'] = bookmarks.toList()..sort();

    final wirdDays = <String>{
      ...values(preferred['wirdDays']).whereType<String>(),
      ...values(other['wirdDays']).whereType<String>(),
    };
    merged['wirdDays'] = wirdDays.toList()..sort();

    final localPage = preferred['lastPage'];
    final remotePage = other['lastPage'];
    if (localPage is num || remotePage is num) {
      merged['lastPage'] = [
        if (localPage is num) localPage.toInt(),
        if (remotePage is num) remotePage.toInt(),
      ].reduce((a, b) => a > b ? a : b).clamp(1, 604);
    }

    final localActivity = preferred['activity'];
    final remoteActivity = other['activity'];
    if (localActivity is Map && remoteActivity is Map) {
      merged['activity'] = Activity.mergeSyncStates(
        Map<String, Object?>.from(localActivity),
        Map<String, dynamic>.from(remoteActivity),
      );
    } else {
      merged['activity'] = localActivity ?? remoteActivity ?? <String, Object?>{};
    }

    final localKhatma = preferred['khatma'];
    final remoteKhatma = other['khatma'];
    if (localKhatma is Map && remoteKhatma is Map) {
      final local = Map<String, dynamic>.from(localKhatma);
      final remote = Map<String, dynamic>.from(remoteKhatma);
      if (local['startDate'] == remote['startDate'] && local['startDate'] != null) {
        final pages = <int>{
          ...values(local['readPages']).whereType<num>().map((v) => v.toInt()),
          ...values(remote['readPages']).whereType<num>().map((v) => v.toInt()),
        }..removeWhere((page) => page < 1 || page > 604);
        final latest = ((local['updatedAt'] as num?)?.toInt() ?? 0) >=
                ((remote['updatedAt'] as num?)?.toInt() ?? 0)
            ? local
            : remote;
        merged['khatma'] = {
          ...latest,
          'readPages': pages.toList()..sort(),
        };
      } else {
        merged['khatma'] = ((local['updatedAt'] as num?)?.toInt() ?? 0) >=
                ((remote['updatedAt'] as num?)?.toInt() ?? 0)
            ? local
            : remote;
      }
    } else {
      merged['khatma'] = localKhatma ?? remoteKhatma ?? <String, Object?>{};
    }
    return merged;
  }

  Future<void> syncLocalSettings(AppSettings settings) async {
    attach(settings);
    if (currentUser == null) return;
    _syncing = true;
    try {
      final local = await _localSyncState(settings);
      final remote = await loadReadingState();
      if (remote == null) {
        await saveReadingState(local);
        return;
      }
      // Account settings are authoritative; progress and lists merge with this device.
      final withLocalProgress = _mergeProgress(remote, local);
      await settings.applyCloudState(withLocalProgress);
      final khatma = withLocalProgress['khatma'];
      if (khatma is Map) {
        await Khatma.applySyncState(Map<String, dynamic>.from(khatma));
      }
      final activity = withLocalProgress['activity'];
      if (activity is Map) {
        await Activity.applySyncState(Map<String, dynamic>.from(activity));
      }
      await saveReadingState(withLocalProgress);
    } finally {
      _syncing = false;
    }
  }

  Future<void> saveLocalSettings(AppSettings settings) async {
    if (currentUser == null) return;
    _pendingSettings = settings;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 700), () {
      final pending = _pendingSettings;
      if (pending == null || currentUser == null) return;
      unawaited(_saveMergedLocalState(pending).catchError((_) {}));
    });
  }

  Future<void> _saveMergedLocalState(AppSettings settings) async {
    if (currentUser == null) return;
    if (_syncing) {
      saveLocalSettings(settings);
      return;
    }
    _syncing = true;
    try {
      final local = await _localSyncState(settings);
      final remote = await loadReadingState();
      final merged = remote == null ? local : _mergeProgress(local, remote);
      await saveReadingState(merged);
    } finally {
      _syncing = false;
    }
  }
}
