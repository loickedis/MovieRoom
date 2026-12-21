# MovieRoom

Application mobile (Flutter, Android/iOS) pour regarder des fichiers MP4, MKV et WAV en synchronisé entre plusieurs téléphones.

## Modes

- **Local** : aucun Internet requis, les téléphones sont sur le même réseau Wi-Fi. L'hôte héberge le salon (ID + code secret), le serveur de signalisation WebSocket et le serveur HTTP du film. Les spectateurs se connectent en direct avec l'adresse `IP:port` de l'hôte + ID + code.
- **En ligne** : backend managé **Supabase gratuit** (permanent, HTTPS/WSS inclus). L'hôte publie le film sur le Storage Supabase et diffuse son URL ; la signalisation et les commentaires passent par les channels Realtime Supabase.

## Fonctionnalités

- Création et rejoindre d'un salon par ID + code secret
- Compte à rebours avant diffusion (5/10/30 s), interruptible et arrêtable par l'hôte
- Lecture synchronisée avec correction de dérive (250 ms) et estimation du décalage d'horloge
- Contrôle play/pause/stop par l'hôte
- Commentaires publics temps réel ancrés à la position de lecture
- Limites de membres : 10 en local / 50 en ligne

## Configuration du mode en ligne (Supabase)

1. Créer un projet gratuit sur [supabase.com](https://supabase.com) (connexion GitHub, aucune carte bancaire).
2. Exécuter le script `supabase/schema.sql` dans l'éditeur SQL du projet (table `rooms`, bucket Storage `videos`, policies).
3. Récupérer l'URL du projet et la clé `publishable` (anciennement `anon`) (Settings > API). Ne jamais utiliser la clé `service_role` dans l'app.
4. Lancer l'application avec :

```bash
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_KEY=<publishable_key>
```

### Limites à connaître

- En ligne, le film est diffusé **tel quel** : privilégie le **MP4** (le MKV n'est pas lu nativement sur iOS, pas de transcodage en ligne avec Supabase).
- Le Storage gratuit a un **quota limité** : plutôt adapté à des clips courts. Pour des films longs, utilise le mode local.
- Les policies SQL fournies sont permissives (MVP) : les codes de salon constituent le contrôle d'accès applicatif. À renforcer avec une authentification pour la production.

## Backend auto-hébergé (alternative)

Le dossier `server/` contient une alternative Node.js (salons, relais WebSocket, transcodage HLS FFmpeg, commentaires) pour un déploiement sur ton propre VPS. Voir `server/README.md`.

## Tests

```bash
flutter analyze
flutter test
```
