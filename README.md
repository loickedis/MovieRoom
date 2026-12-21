# MovieRoom

Application mobile (Flutter, Android/iOS) pour regarder des fichiers MP4, MKV et WAV en synchronisé entre plusieurs téléphones.

## Modes

- **Local** : aucun Internet requis, les téléphones sont sur le même réseau Wi-Fi. Un téléphone héberge le salon (ID + code secret) et diffuse le film choisi.
- **En ligne** : connexion Internet requise. Le film est transcodé en HLS sur un serveur VPS et diffusé en lecture synchronisée à tous les membres du salon.

## Fonctionnalités prévues

- Création et rejoindre d'un salon par ID + code secret
- Compte à rebours avant diffusion, interruptible et arrêtable par l'hôte
- Lecture synchronisée avec correction de dérive
- Contrôle play/pause/stop par l'hôte
- Commentaires publics ancrés à la position de lecture
