# BatiManager

Application mobile Android de gestion de chantiers BTP, développée avec Flutter, Provider et SQLite.

## Lancer
```bash
flutter pub get
flutter run
```

## APK release
```bash
flutter build apk --release
```

Le premier lancement initialise automatiquement la base SQLite avec les données métier du prototype. Créez ensuite un compte depuis l'écran d'inscription. Les données restent stockées localement sur l'appareil.

## Modules
Accueil, Chantiers (délais et pénalités), Stocks (entrées et consommations), Équipes (pointage et journal), Factures (saisie et démonstration OCR), authentification locale.


Build verification is automated by GitHub Actions on pushes to `main` and can also be started manually from Actions → Build Android APK.
