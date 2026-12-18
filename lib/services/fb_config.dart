import 'package:firebase_core/firebase_core.dart';

// The app's own Firebase project is not made yet: these stay empty until it is, and the account pages wait for it.
const _key = '';
const _sender = '0';
const _project = 'alaudi-app';
const _bucket = '$_project.firebasestorage.app';
const fbIosClient = '';
const fbWebClient = '';
const fbProject = _project;

const fbWeb = FirebaseOptions(
    apiKey: _key, appId: '', messagingSenderId: _sender, projectId: _project, authDomain: '$_project.firebaseapp.com', storageBucket: _bucket);
const fbAndroid = FirebaseOptions(apiKey: _key, appId: '', messagingSenderId: _sender, projectId: _project, storageBucket: _bucket);
const fbIos = FirebaseOptions(
    apiKey: _key,
    appId: '',
    messagingSenderId: _sender,
    projectId: _project,
    storageBucket: _bucket,
    iosBundleId: 'com.abualathari.alaudi',
    iosClientId: fbIosClient);
