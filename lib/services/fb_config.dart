import 'package:firebase_core/firebase_core.dart';

// The app's own Firebase project «alaudi-app» (accounts, letters, forum), made 2026-12-18.
const _key = 'AIzaSyDNy--yWh8w6Q2SK0XtCKLAE-6eHsIiHN4';
const _sender = '841982927863';
const _project = 'alaudi-app';
const _bucket = '$_project.firebasestorage.app';
const fbIosClient = '841982927863-r3s7tilj2fjjap4gtf3mgkbeomm1hs66.apps.googleusercontent.com';
const fbWebClient = '841982927863-c8b5sl2e43nofs642m22v1thg92edsn5.apps.googleusercontent.com';
const fbProject = _project;

const fbWeb = FirebaseOptions(
    apiKey: _key, appId: '1:841982927863:web:7b4f79ccd28af75aa284f2', messagingSenderId: _sender, projectId: _project, authDomain: '$_project.firebaseapp.com', storageBucket: _bucket);
const fbAndroid = FirebaseOptions(apiKey: _key, appId: '1:841982927863:android:a7bcaed6c38e54a4a284f2', messagingSenderId: _sender, projectId: _project, storageBucket: _bucket);
const fbIos = FirebaseOptions(
    apiKey: _key,
    appId: '1:841982927863:ios:a452cd459166ba1ea284f2',
    messagingSenderId: _sender,
    projectId: _project,
    storageBucket: _bucket,
    iosBundleId: 'com.abualathari.alaudi',
    iosClientId: fbIosClient);
