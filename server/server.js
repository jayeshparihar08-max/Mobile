const http = require('http');
const path = require('path');
const fs = require('fs');
const crypto = require('crypto');
const express = require('express');
const cors = require('cors');
const { WebSocketServer } = require('ws');
const admin = require('firebase-admin');
const { getFirestore } = require('firebase-admin/firestore');
const rules = require('./ludo_rules');

const PORT = Number(process.env.PORT || 8080);
const HOST = process.env.K_SERVICE ? '0.0.0.0' : '127.0.0.1';
const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

// Initialize Firestore Enterprise (ludo-king-db) when running in GCP / configured environment
let db = null;
try {
  const cfgPath = path.join(__dirname, '..', 'firebase-applet-config.json');
  const localCfgPath = path.join(__dirname, 'firebase-applet-config.json');
  const resolvedCfg = fs.existsSync(localCfgPath)
    ? JSON.parse(fs.readFileSync(localCfgPath, 'utf8'))
    : fs.existsSync(cfgPath)
      ? JSON.parse(fs.readFileSync(cfgPath, 'utf8'))
      : null;

  const databaseId = process.env.FIRESTORE_DATABASE_ID || resolvedCfg?.firestoreDatabaseId || 'ludo-king-db';
  const projectId = process.env.GOOGLE_CLOUD_PROJECT || resolvedCfg?.projectId;

  if (projectId) {
    const app = admin.apps.length ? admin.app() : admin.initializeApp({ projectId });
    db = getFirestore(app, databaseId);
  }
} catch (err) {
  console.warn('Firestore initialization skipped:', err.message);
}

const rooms = new Map(); // roomCode -> roomState
const roomSockets = new Map(); // roomCode -> Set<{ ws, color }>
const botTimers = new Map(); // roomCode -> Timeout

function generateRoomCode() {
  for (let attempt = 0; attempt < 20; attempt++) {
    let code = '';
    for (let i = 0; i < 6; i++) {
      code += CODE_ALPHABET[crypto.randomInt(0, CODE_ALPHABET.length)];
    }
    if (!rooms.has(code)) return code;
  }
  return crypto.randomBytes(3).toString('hex').toUpperCase();
}

function persistRoom(room) {
  if (!db) return;
  const doc = {
    ...rules.sanitizeRoom(room),
    updatedAtServer: admin.firestore.FieldValue.serverTimestamp(),
  };
  db.collection('online_rooms')
    .doc(room.roomCode)
    .set(doc, { merge: true })
    .catch((err) => {
      console.warn(`Firestore sync failed for ${room.roomCode}:`, err.message);
    });
}

function broadcast(room, extra = null) {
  const payload = JSON.stringify({
    type: 'state',
    state: rules.sanitizeRoom(room),
    ...(extra ? { event: extra } : {}),
  });
  const conns = roomSockets.get(room.roomCode);
  if (!conns) return;
  for (const client of conns) {
    if (client.ws.readyState === 1) {
      client.ws.send(payload);
    }
  }
}

function broadcastEmote(roomCode, color, text) {
  const conns = roomSockets.get(roomCode);
  if (!conns) return;
  const payload = JSON.stringify({
    type: 'emote',
    color,
    text: String(text || '').slice(0, 40),
  });
  for (const client of conns) {
    if (client.ws.readyState === 1) {
      client.ws.send(payload);
    }
  }
}

function scheduleBotIfNeeded(room) {
  const existing = botTimers.get(room.roomCode);
  if (existing) {
    clearTimeout(existing);
    botTimers.delete(room.roomCode);
  }
  if (room.status !== 'playing' || room.phase === 'gameOver') return;

  const active = room.players[room.currentPlayerIndex];
  if (!active || !active.isBot) return;

  const timer = setTimeout(() => {
    botTimers.delete(room.roomCode);
    if (room.status !== 'playing') return;
    const current = room.players[room.currentPlayerIndex];
    if (!current || !current.isBot) return;

    if (room.phase === 'waitingForRoll') {
      const res = rules.rollDice(room, current.color);
      broadcast(room, { kind: 'roll', color: current.color, value: res.rolled });
      persistRoom(room);
      if (room.phase === 'waitingForMove') {
        const moveTimer = setTimeout(() => {
          const choice = rules.chooseBotMove(room, current);
          if (choice) {
            rules.executeMove(room, current.color, choice.tokenId);
            broadcast(room);
            persistRoom(room);
            scheduleBotIfNeeded(room);
          }
        }, 550);
        botTimers.set(room.roomCode, moveTimer);
      } else {
        scheduleBotIfNeeded(room);
      }
    }
  }, 600);

  botTimers.set(room.roomCode, timer);
}

// Clean up stale rooms older than 2 hours periodically
setInterval(() => {
  const cutoff = Date.now() - 2 * 60 * 60 * 1000;
  for (const [code, room] of rooms.entries()) {
    if (room.updatedAt < cutoff) {
      rooms.delete(code);
      roomSockets.delete(code);
    }
  }
}, 10 * 60 * 1000).unref();

const app = express();
app.use(cors());
app.use(express.json());

app.get('/api/health', (_req, res) => {
  res.json({
    ok: true,
    activeRooms: rooms.size,
    firestoreConnected: Boolean(db),
  });
});

app.get('/api/rooms/public', (_req, res) => {
  const list = [];
  for (const room of rooms.values()) {
    if (room.isPublic && room.status === 'waiting') {
      list.push({
        roomCode: room.roomCode,
        mode: room.mode,
        maxPlayers: room.maxPlayers,
        playerCount: room.players.length,
        hostName: room.players[0]?.name || 'Host',
      });
    }
  }
  res.json({ rooms: list.slice(0, 20) });
});

app.post('/api/rooms', (req, res) => {
  const { playerName, avatarIndex, mode, maxPlayers, isPublic } = req.body || {};
  const roomCode = generateRoomCode();
  const room = rules.createRoom({
    roomCode,
    hostName: playerName,
    avatarIndex,
    mode,
    maxPlayers,
    isPublic,
  });
  rooms.set(roomCode, room);
  persistRoom(room);

  const host = room.players[0];
  res.status(201).json({
    roomCode,
    seatToken: host.seatToken,
    playerColor: host.color,
    state: rules.sanitizeRoom(room),
  });
});

app.post('/api/rooms/:code/join', (req, res) => {
  const code = String(req.params.code || '').trim().toUpperCase();
  const room = rooms.get(code);
  if (!room) {
    return res.status(404).json({ error: 'Room not found. Check the 6-letter code.' });
  }
  const { playerName, avatarIndex } = req.body || {};
  const result = rules.joinRoom(room, { playerName, avatarIndex });
  if (result.error) {
    return res.status(400).json({ error: result.error });
  }

  broadcast(room);
  persistRoom(room);
  scheduleBotIfNeeded(room);

  return res.json({
    roomCode: room.roomCode,
    seatToken: result.player.seatToken,
    playerColor: result.player.color,
    state: rules.sanitizeRoom(room),
  });
});

app.post('/api/matchmake', (req, res) => {
  const { playerName, avatarIndex, mode = 'classic', maxPlayers = 2 } = req.body || {};
  const validMax = [2, 3, 4].includes(Number(maxPlayers)) ? Number(maxPlayers) : 2;
  const validMode = mode === 'quick' ? 'quick' : 'classic';

  for (const room of rooms.values()) {
    if (
      room.isPublic &&
      room.status === 'waiting' &&
      room.mode === validMode &&
      room.maxPlayers === validMax &&
      room.players.length < room.maxPlayers
    ) {
      const result = rules.joinRoom(room, { playerName, avatarIndex });
      if (!result.error) {
        broadcast(room);
        persistRoom(room);
        scheduleBotIfNeeded(room);
        return res.json({
          roomCode: room.roomCode,
          seatToken: result.player.seatToken,
          playerColor: result.player.color,
          state: rules.sanitizeRoom(room),
        });
      }
    }
  }

  const roomCode = generateRoomCode();
  const room = rules.createRoom({
    roomCode,
    hostName: playerName,
    avatarIndex,
    mode: validMode,
    maxPlayers: validMax,
    isPublic: true,
  });
  rooms.set(roomCode, room);
  persistRoom(room);

  const host = room.players[0];
  return res.status(201).json({
    roomCode,
    seatToken: host.seatToken,
    playerColor: host.color,
    state: rules.sanitizeRoom(room),
  });
});

app.post('/api/rooms/:code/start', (req, res) => {
  const code = String(req.params.code || '').trim().toUpperCase();
  const room = rooms.get(code);
  if (!room) return res.status(404).json({ error: 'Room not found' });

  const { seatToken, fillBots = true } = req.body || {};
  const host = room.players.find((p) => p.color === room.hostColor);
  if (!host || host.seatToken !== seatToken) {
    return res.status(403).json({ error: 'Only the host can start the match' });
  }

  const result = rules.startMatch(room, { fillBots });
  if (result.error) {
    return res.status(400).json({ error: result.error });
  }

  broadcast(room);
  persistRoom(room);
  scheduleBotIfNeeded(room);
  return res.json({ state: rules.sanitizeRoom(room) });
});

app.get('/api/rooms/:code', (req, res) => {
  const code = String(req.params.code || '').trim().toUpperCase();
  const room = rooms.get(code);
  if (!room) return res.status(404).json({ error: 'Room not found' });
  return res.json({ state: rules.sanitizeRoom(room) });
});

// Serve Flutter Web build if present in ./public
const publicDir = path.join(__dirname, 'public');
if (fs.existsSync(publicDir)) {
  app.use(express.static(publicDir));
  app.get('*', (_req, res) => {
    res.sendFile(path.join(publicDir, 'index.html'));
  });
}

const server = http.createServer(app);
const wss = new WebSocketServer({ server, path: '/ws' });

wss.on('connection', (ws, req) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  const roomCode = (url.searchParams.get('room') || '').trim().toUpperCase();
  const seatToken = url.searchParams.get('seat') || '';

  const room = rooms.get(roomCode);
  if (!room) {
    ws.send(JSON.stringify({ type: 'error', message: 'Room not found' }));
    ws.close(4004, 'Room not found');
    return;
  }

  const player = room.players.find((p) => p.seatToken === seatToken);
  if (!player) {
    ws.send(JSON.stringify({ type: 'error', message: 'Invalid seat token' }));
    ws.close(4003, 'Invalid seat');
    return;
  }

  player.connected = true;
  if (!roomSockets.has(roomCode)) {
    roomSockets.set(roomCode, new Set());
  }
  const clientEntry = { ws, color: player.color };
  roomSockets.get(roomCode).add(clientEntry);

  // Send immediate snapshot on connect
  ws.send(
    JSON.stringify({
      type: 'state',
      state: rules.sanitizeRoom(room),
    })
  );
  broadcast(room);

  ws.on('message', (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    if (msg.type === 'ping') {
      ws.send(JSON.stringify({ type: 'pong' }));
      return;
    }

    if (msg.type === 'emote') {
      broadcastEmote(roomCode, player.color, msg.text);
      return;
    }

    if (msg.type === 'roll') {
      const res = rules.rollDice(room, player.color);
      if (res.error) {
        ws.send(JSON.stringify({ type: 'error', message: res.error }));
        return;
      }
      broadcast(room, { kind: 'roll', color: player.color, value: res.rolled });
      persistRoom(room);

      // Auto-move if only 1 distinct choice exists
      if (room.phase === 'waitingForMove') {
        const firstFrom = room.legalMoves[0]?.fromProgress;
        const singleChoice =
          room.legalMoves.length === 1 ||
          room.legalMoves.every((m) => m.fromProgress === firstFrom);
        if (singleChoice) {
          setTimeout(() => {
            if (room.phase === 'waitingForMove' && room.players[room.currentPlayerIndex]?.color === player.color) {
              rules.executeMove(room, player.color, room.legalMoves[0].tokenId);
              broadcast(room);
              persistRoom(room);
              scheduleBotIfNeeded(room);
            }
          }, 260);
          return;
        }
      }

      scheduleBotIfNeeded(room);
      return;
    }

    if (msg.type === 'move') {
      const res = rules.executeMove(room, player.color, msg.tokenId);
      if (res.error) {
        ws.send(JSON.stringify({ type: 'error', message: res.error }));
        return;
      }
      broadcast(room);
      persistRoom(room);
      scheduleBotIfNeeded(room);
    }
  });

  ws.on('close', () => {
    const set = roomSockets.get(roomCode);
    if (set) {
      set.delete(clientEntry);
      if (set.size === 0) roomSockets.delete(roomCode);
    }
    player.connected = false;
    broadcast(room);
  });
});

if (require.main === module) {
  server.listen(PORT, HOST, () => {
    console.log(`Ludo King multiplayer server listening on http://localhost:${PORT}`);
  });
}

module.exports = { app, server, rooms, rules };
