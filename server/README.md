# MovieRoom Server (mode en ligne)

Serveur Node.js du mode en ligne : création/rejoindre de salons, relais des
messages de diffusion via WebSocket, transcodage HLS du film avec FFmpeg et
commentaires temps réel.

## Déploiement sur le VPS

Prérequis : Node.js 20+, npm et FFmpeg.

```bash
sudo apt update && sudo apt install -y ffmpeg
cd server
npm install
npm start
```

Le chemin du binaire FFmpeg peut être surchargé via la variable `FFMPEG_PATH`.

Le serveur écoute sur le port `3000` (modifiable via la variable `PORT`).
Les vidéos transcodées sont stockées dans `server/media/`, les uploads
temporaires dans `server/uploads/`.

## Configuration de l'application

Lancer l'application Flutter avec l'URL publique du serveur :

```bash
flutter run --dart-define=API_URL=http://VPS_IP:3000
```

## API

- `POST /rooms` avec `{ "pseudo": "..." }` → `{ id, code, ws_url }`
- `POST /rooms/:id/join` avec `{ "code": "...", "pseudo": "..." }` → `{ id, code, ws_url }`
- `POST /rooms/:id/media` (multipart : champ `code` + fichier `file`) →
  transcode le film en HLS puis `{ manifest_url }`
- `GET /media/:roomId/index.m3u8` et segments `.ts` : flux HLS du salon
- WebSocket `/ws?room=...&code=...&pseudo=...` : relais des messages de
  diffusion entre les membres du salon (hôte inclus) et diffusion des
  commentaires (`{ "type": "comment", "position": ms, "text": "..." }`)

## Notes pour la production

- Le transcodage est synchrone avec la requête d'upload (MVP) : prévoir une
  file de travail pour de gros fichiers.
- Limiter la taille des uploads et ajouter l'authentification des salons.
- Pour passer à l'échelle : stockage S3/R2 + CDN pour les segments HLS.
