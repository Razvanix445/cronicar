import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_config.dart';
import 'store.dart';

/// Cont (email + parolă) și sincronizare în users/{uid}/records.
class Sync extends ChangeNotifier {
  Sync(this.store);

  final Store store;
  bool available = false;
  String? email;
  String? error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  Future<void> init() async {
    final options = firebaseOptions;
    if (options == null) return;
    try {
      await Firebase.initializeApp(options: options);
      available = true;
      FirebaseAuth.instance.authStateChanges().listen(_onUser);
    } catch (e) {
      debugPrint('Firebase indisponibil: $e');
    }
  }

  void _onUser(User? user) {
    _sub?.cancel();
    _sub = null;
    store.onLocalChange = null;
    email = user?.email;
    error = null;
    if (user != null) _start(user.uid);
    notifyListeners();
  }

  void _start(String uid) {
    store.adopt(uid);
    final col = FirebaseFirestore.instance.collection('users/$uid/records');
    void push(Rec r) {
      if (r.kind == 'setting') return; // setările sunt per dispozitiv
      col.doc(r.key).set(r.toJson()).catchError((Object e) => _fail(e));
    }

    store.onLocalChange = push;
    var reconciled = false;
    _sub = col.snapshots(includeMetadataChanges: true).listen((snap) {
      final remote = [for (final d in snap.docs) Rec.fromJson(d.data())];
      store.merge(remote);
      // O singură dată, cu date de pe server: urcă ce e mai nou local.
      if (!reconciled && !snap.metadata.isFromCache) {
        reconciled = true;
        final there = {for (final r in remote) r.key: r.updatedAt};
        for (final r in store.records.values.toList()) {
          if (r.updatedAt > (there[r.key] ?? 0)) push(r);
        }
      }
    }, onError: _fail);
  }

  void _fail(Object e) {
    error = 'Sincronizarea a eșuat: $e';
    notifyListeners();
  }

  Future<String?> signIn(String mail, String password, {bool create = false}) =>
      _auth(() => create
          ? FirebaseAuth.instance
              .createUserWithEmailAndPassword(email: mail, password: password)
          : FirebaseAuth.instance
              .signInWithEmailAndPassword(email: mail, password: password));

  Future<String?> resetPassword(String mail) =>
      _auth(() => FirebaseAuth.instance.sendPasswordResetEmail(email: mail));

  Future<void> signOut() => FirebaseAuth.instance.signOut();

  Future<String?> _auth(Future<Object?> Function() action) async {
    try {
      await action();
      return null;
    } on FirebaseAuthException catch (e) {
      return switch (e.code) {
        'invalid-email' => 'Adresa de email nu e validă.',
        'email-already-in-use' => 'Există deja un cont cu acest email.',
        'weak-password' => 'Parola trebuie să aibă măcar 6 caractere.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Email sau parolă greșită.',
        'network-request-failed' => 'Nu există conexiune la internet.',
        _ => e.message ?? e.code,
      };
    }
  }
}
