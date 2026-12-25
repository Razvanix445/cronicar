import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

/// Proiectul Firebase "Cronicar". Cheile de aici doar identifică aplicația;
/// accesul la date e protejat de `firestore.rules`.
const _android = FirebaseOptions(
  apiKey: 'AIzaSyDKbgifIbxykf44FP4DJ24T7zWqizcBM1w',
  appId: '1:812998135027:android:f18ee97cc0964171f83b86',
  messagingSenderId: '812998135027',
  projectId: 'cronicar-cartonase-25647',
);
const _windows = FirebaseOptions(
  apiKey: 'AIzaSyByyhBX2msjwpTeimOuPatufqP9R1y_P9s',
  appId: '1:812998135027:web:b8ed9ee47b1cf770f83b86',
  messagingSenderId: '812998135027',
  projectId: 'cronicar-cartonase-25647',
  authDomain: 'cronicar-cartonase-25647.firebaseapp.com',
);

FirebaseOptions? get firebaseOptions =>
    Platform.isAndroid ? _android : (Platform.isWindows ? _windows : null);
