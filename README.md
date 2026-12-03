# Carnet Oficial de Subnormal 🪪

App de coña hecha en Flutter: muestra el *Carnet Oficial de Subnormal* (estilo DNI, tamaño 85,6 × 54 mm), deja poner tu foto desde la galería o la cámara y enseñarlo a pantalla completa en horizontal con brillo holográfico.

## Descargar el APK
Cada push a `main` compila el APK con GitHub Actions. Lo tienes en **Releases** o en la pestaña **Actions → último build → Artifacts**.

## Compilar en local
```bash
flutter create --platforms=android --org com.bocamo --project-name carnet_subnormal .
flutter pub get
flutter run
```

Los datos del carnet se cambian en las constantes del principio de `lib/main.dart`.
