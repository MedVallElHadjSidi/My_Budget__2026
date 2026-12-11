# MyBudget

Application mobile (Flutter + Firebase) pour gérer son budget personnel : comptes, opérations de crédit/débit, épargne et suivi des dépenses par projet. Les données sont stockées en ligne dans **Cloud Firestore** et se synchronisent en temps réel.

## Fonctionnalités

### Comptes
- Création de comptes avec un solde initial.
- Deux types de compte :
  - **Compte normal** : crédits et débits.
  - **Compte épargne** : uniquement des versements (crédits).
- Tableau de bord avec le **solde courant** (total des comptes normaux) et le **total épargne**.

### Opérations
- Ajout d'un **crédit** (entrée d'argent, avec sa provenance) ou d'un **débit** (dépense, avec son motif).
- Le solde du compte est mis à jour automatiquement.
- Les dépenses des comptes normaux sont classées par type : **Marché**, **Boubou**, **Enfant**.
- Total par type de dépense et filtre de l'historique par type.
- Historique daté de toutes les opérations du compte.

### Projets
- Création de projets (ex. : construction, mariage, voyage…).
- Chaque opération peut être rattachée à un projet (optionnel).
- Pour chaque projet : **total des crédits**, **total des dépenses** et **solde** (crédits − dépenses).
- Écran de détail avec toutes les opérations du projet.

### Sécurité
- Connexion **anonyme** automatique au démarrage (aucun écran de connexion).
- Les règles Firestore ([firestore.rules](firestore.rules)) refusent tout accès non authentifié.

## Structure du projet

```
lib/
├── main.dart                     # Initialisation Firebase + connexion anonyme
├── models/
│   ├── account.dart              # Compte (nom, type, solde)
│   ├── transaction.dart          # Opération (montant, crédit/débit, motif, type, projet, date)
│   └── project.dart              # Projet (nom)
├── services/
│   └── firestore_service.dart    # Lecture/écriture Firestore
└── screens/
    ├── home.dart                 # Accueil : soldes, comptes, historique
    ├── account_form.dart         # Création de compte
    ├── transaction_form.dart     # Nouvelle opération
    └── projects.dart             # Liste et détail des projets
firestore.rules                   # Règles de sécurité Firestore
firebase.json                     # Configuration du Firebase CLI
```

Collections Firestore utilisées : `accounts`, `transactions`, `projects`.

## Installation et lancement

### Prérequis
- [Flutter](https://docs.flutter.dev/get-started/install) (testé avec Flutter 3.35 / Dart 3.9)
- JDK 17 ou plus récent et Android SDK (installés avec Android Studio)
- [Firebase CLI](https://firebase.google.com/docs/cli) : `npm install -g firebase-tools`
- Un compte Google pour Firebase

### 1. Récupérer le projet
```bash
git clone <url-du-depot>
cd mybudget
flutter pub get
```

### 2. Configurer Firebase
1. Créer un projet sur https://console.firebase.google.com.
2. **Firestore Database** → *Créer une base de données*.
3. **Authentication** → *Commencer* → onglet *Mode de connexion* → activer **Anonyme**.
4. Ajouter une application **Android** avec le nom de package `com.mybudget.mybudget`.
5. Télécharger le fichier `google-services.json` et le placer dans `android/app/google-services.json`.

   Ou en ligne de commande :
   ```bash
   firebase login
   firebase apps:create ANDROID "mybudget (android)" --package-name com.mybudget.mybudget --project <id-du-projet>
   firebase apps:sdkconfig ANDROID <app-id> --project <id-du-projet> -o android/app/google-services.json
   ```
   > `google-services.json` n'est pas versionné dans Git : chaque développeur doit le récupérer depuis son projet Firebase.

### 3. Déployer les règles de sécurité
```bash
firebase deploy --only firestore:rules --project <id-du-projet>
```

### 4. Lancer l'application
Brancher un téléphone Android (débogage USB activé) ou démarrer un émulateur, puis :
```bash
flutter run
```

### 5. Générer l'APK
```bash
flutter build apk --release
```
L'APK est produit dans `build/app/outputs/flutter-apk/app-release.apk` ; il suffit de le copier sur le téléphone et de l'installer.

> L'APK de release est actuellement signé avec la clé de debug. Pour une publication sur le Play Store, configurer une clé de signature : https://docs.flutter.dev/deployment/android#sign-the-app

## Problèmes fréquents

| Erreur | Cause | Solution |
|---|---|---|
| `Failed to load FirebaseOptions from resource` | `google-services.json` absent ou mauvais package | Étape 2.4–2.5 |
| `[cloud_firestore/permission-denied]` | Règles non déployées ou utilisateur non connecté | Étapes 2.3 et 3 |
| `admin-restricted-operation` / `operation-not-allowed` | Connexion anonyme non activée | Étape 2.3 |
| `Timeout waiting to lock build logic queue` | Un autre build Gradle est en cours | `cd android && ./gradlew --stop` |
