# MovieRoom

Application mobile (Flutter, Android/iOS) pour regarder des fichiers MP4, MKV et WAV en synchronisé entre plusieurs téléphones.

## Modes

- **Local** : aucun Internet requis, les téléphones sont sur le même réseau Wi-Fi. L'hôte héberge le salon (ID + code secret), le serveur de signalisation WebSocket et le serveur HTTP du film. Les spectateurs se connectent en direct avec l'adresse `IP:port` de l'hôte + ID + code.
- **En ligne** : **Supabase gratuit** pour les salons, la synchronisation et les commentaires (permanent, HTTPS/WSS inclus), et **YouTube non listé** pour le stockage et la lecture des films (gratuit, permanent, lien secret).

## Fonctionnalités

- Création et rejoindre d'un salon par ID + code secret
- Compte à rebours avant diffusion (5/10/30 s), interruptible et arrêtable par l'hôte
- Lecture synchronisée avec correction de dérive (250 ms) et estimation du décalage d'horloge
- Contrôle play/pause/stop par l'hôte
- Commentaires publics temps réel ancrés à la position de lecture
- Limites de membres : 10 en local / 50 en ligne

## Configuration du mode en ligne

### 1. Supabase (salons, synchro, commentaires)

1. Créer un projet gratuit sur [supabase.com](https://supabase.com) (connexion GitHub, aucune carte bancaire).
2. Exécuter le script `supabase/schema.sql` dans l'éditeur SQL du projet (table `rooms`).
3. Récupérer l'URL du projet et la clé `publishable` (anciennement `anon`).

### 2. YouTube (films)

1. Créer un projet sur [console.cloud.google.com](https://console.cloud.google.com).
2. Activer l'API **YouTube Data API v3**.
3. Configurer l'écran de consentement OAuth (External, mode test, ajouter tes emails comme utilisateurs tests).
4. Créer un client OAuth **Web application** et récupérer son Client ID.

### 3. Lancer l'application

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_KEY=<publishable_key> \
  --dart-define=GOOGLE_WEB_CLIENT_ID=<oauth_client_id>
```

Ne jamais utiliser la clé `service_role` Supabase dans l'app.

### Limites à connaître

- Le mode test OAuth est limité à des utilisateurs tests et les sessions expirent après 7 jours ; pour un usage permanent large, il faudra publier/vérifier l'app OAuth.
- L'upload d'un film de plusieurs Go depuis un téléphone peut prendre du temps.
- Les policies SQL Supabase fournies sont permissives (MVP) : les codes de salon constituent le contrôle d'accès applicatif.

## Backend auto-hébergé (alternative)

Le dossier `server/` contient une alternative Node.js (salons, relais WebSocket, transcodage HLS FFmpeg, commentaires) pour un déploiement sur ton propre VPS. Voir `server/README.md`.

## Tests

```bash
flutter analyze
flutter test
```
