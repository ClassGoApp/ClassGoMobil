// Plantilla de configuración de Firebase.
// Copiar a firebase_options.dart y completar con los valores del proyecto.
// El archivo real no se versiona.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REEMPLAZAR',
    appId: 'REEMPLAZAR',
    messagingSenderId: 'REEMPLAZAR',
    projectId: 'REEMPLAZAR',
    storageBucket: 'REEMPLAZAR',
  );

  static FirebaseOptions get currentPlatform => android;
}
