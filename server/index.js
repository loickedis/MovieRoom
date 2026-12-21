const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { spawn } = require('child_process');
const { WebSocketServer } = require('ws');
const { formidable } = require('formidable');

const PORT = Number(process.env.PORT || 3000);
const ROOT = __dirname;
const MEDIA_DIR = process.env.MEDIA_DIR || path.join(ROOT, 'media');
const UPLOAD_DIR = process.env.UPLOAD_DIR || path.join(ROOT, 'uploads');
fs.mkdirSync(MEDIA_DIR, { recursive: true });
fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const ffmpegPath = process.env.FFMPEG_PATH || 'ffmpeg';

const rooms = new Map();

function randomCode(length) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  const bytes = crypto.randomBytes(length);
  let result = '';
  for (let i = 0; i < length; i++) {
    result += alphabet[bytes[i] % alphabet.length];
  }
  return result;
}

function sendJson(res, status, payload) {
  res.writeHead(status, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(payload));
}

function readBody(req) {
  return new Promise((resolve) => {
    let body = '';
    req.on('data', (chunk) => (body += chunk));
    req.on('end', () => {
      try {
        resolve(JSON.parse(body || '{}'));
      } catch (_) {
        resolve({});
      }
    });
  });
}

function roomPayload(req, room, pseudo) {
  const host = req.headers.host;
  return {
    id: room.id,
    code: room.code,
    ws_url: `ws://${host}/ws?room=${room.id}&code=${room.code}&pseudo=${encodeURIComponent(pseudo)}`,
  };
}

function broadcast(room, message, except) {
  const data = JSON.stringify(message);
  for (const client of room.members.keys()) {
    if (client !== except && client.readyState === 1) {
      client.send(data);
    }
  }
}

function transcode(room, inputPath, callback) {
  const dir = path.join(MEDIA_DIR, room.id);
  fs.mkdirSync(dir, { recursive: true });
  const output = path.join(dir, 'index.m3u8');
  const ffmpeg = spawn(ffmpegPath, [
    '-y',
    '-i', inputPath,
    '-c:v', 'libx264',
    '-preset', 'veryfast',
    '-c:a', 'aac',
    '-hls_time', '4',
    '-hls_list_size', '0',
    '-f', 'hls',
    output,
  ]);
  let stderr = '';
  ffmpeg.stderr.on('data', (chunk) => (stderr += chunk));
  ffmpeg.on('close', (code) => {
    fs.unlink(inputPath, () => {});
    if (code !== 0) {
      return callback(new Error(`Échec FFmpeg : ${stderr.slice(-500)}`));
    }
    room.media = { manifest: `/media/${room.id}/index.m3u8` };
    callback(null);
  });
}

const server = http.createServer((req, res) => {
  const url = new URL(req.url, `http://${req.headers.host}`);

  if (req.method === 'POST' && url.pathname === '/rooms') {
    readBody(req).then((body) => {
      const room = {
        id: randomCode(8),
        code: randomCode(6),
        members: new Map(),
        comments: [],
        media: null,
      };
      rooms.set(room.id, room);
      sendJson(res, 200, roomPayload(req, room, body.pseudo || 'Anonyme'));
    });
    return;
  }

  const joinMatch = url.pathname.match(/^\/rooms\/([A-Z0-9]+)\/join$/);
  if (req.method === 'POST' && joinMatch) {
    const room = rooms.get(joinMatch[1]);
    readBody(req).then((body) => {
      if (!room || body.code !== room.code) {
        return sendJson(res, 403, { error: 'Salon introuvable ou code invalide' });
      }
      sendJson(res, 200, roomPayload(req, room, body.pseudo || 'Anonyme'));
    });
    return;
  }

  const mediaMatch = url.pathname.match(/^\/rooms\/([A-Z0-9]+)\/media$/);
  if (req.method === 'POST' && mediaMatch) {
    const room = rooms.get(mediaMatch[1]);
    if (!room) {
      return sendJson(res, 404, { error: 'Salon introuvable' });
    }
    const form = formidable({ uploadDir: UPLOAD_DIR, keepExtensions: true });
    form.parse(req, (err, fields, files) => {
      if (err) {
        return sendJson(res, 400, { error: String(err) });
      }
      const code = Array.isArray(fields.code) ? fields.code[0] : fields.code;
      if (code !== room.code) {
        return sendJson(res, 403, { error: 'Code invalide' });
      }
      const file = Array.isArray(files.file) ? files.file[0] : files.file;
      if (!file) {
        return sendJson(res, 400, { error: 'Fichier manquant' });
      }
      transcode(room, file.filepath, (transcodeError) => {
        if (transcodeError) {
          return sendJson(res, 500, { error: String(transcodeError) });
        }
        sendJson(res, 200, {
          manifest_url: `http://${req.headers.host}/media/${room.id}/index.m3u8`,
        });
      });
    });
    return;
  }

  const staticMatch = url.pathname.match(/^\/media\/([A-Z0-9]+)\/(.+)$/);
  if (req.method === 'GET' && staticMatch) {
    const room = rooms.get(staticMatch[1]);
    const baseDir = room ? path.join(MEDIA_DIR, room.id) : null;
    const filePath = baseDir ? path.join(baseDir, staticMatch[2]) : null;
    if (!filePath || !filePath.startsWith(baseDir) || !fs.existsSync(filePath)) {
      return sendJson(res, 404, { error: 'Introuvable' });
    }
    const types = {
      '.m3u8': 'application/vnd.apple.mpegurl',
      '.ts': 'video/mp2t',
      '.mp4': 'video/mp4',
    };
    res.writeHead(200, {
      'Content-Type': types[path.extname(filePath)] || 'application/octet-stream',
    });
    fs.createReadStream(filePath).pipe(res);
    return;
  }

  sendJson(res, 404, { error: 'Route introuvable' });
});

const wss = new WebSocketServer({ noServer: true });

server.on('upgrade', (req, socket, head) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  if (url.pathname !== '/ws') {
    socket.destroy();
    return;
  }
  const room = rooms.get(url.searchParams.get('room'));
  const code = url.searchParams.get('code');
  const pseudo = url.searchParams.get('pseudo') || 'Anonyme';
  if (!room || code !== room.code) {
    socket.write('HTTP/1.1 403 Forbidden\r\n\r\n');
    socket.destroy();
    return;
  }
  wss.handleUpgrade(req, socket, head, (ws) => {
    ws.room = room;
    ws.pseudo = pseudo;
    room.members.set(ws, { pseudo });
    wss.emit('connection', ws, req);
    broadcast(room, { type: 'peer_joined', pseudo }, ws);
    ws.send(JSON.stringify({ type: 'welcome', room_id: room.id }));
  });
});

wss.on('connection', (ws) => {
  const room = ws.room;
  console.log('WS connexion:', ws.pseudo, 'salon', room.id);
  ws.on('message', (data) => {
    let message;
    try {
      message = JSON.parse(data.toString());
    } catch (_) {
      return;
    }
    console.log('WS message:', ws.pseudo, message.type);
    if (message.type === 'comment') {
      const comment = {
        pseudo: ws.pseudo,
        position: Number(message.position || 0),
        text: String(message.text || '').slice(0, 500),
        at: Date.now(),
      };
      room.comments.push(comment);
      broadcast(room, { type: 'comment', ...comment }, null);
      return;
    }
    broadcast(room, message, ws);
  });
  ws.on('close', () => {
    room.members.delete(ws);
    broadcast(room, { type: 'peer_left', pseudo: ws.pseudo }, null);
  });
});

server.listen(PORT, () => {
  console.log(`MovieRoom server écoute sur le port ${PORT}`);
  console.log(`Transcodeur : ${ffmpegPath}`);
});
