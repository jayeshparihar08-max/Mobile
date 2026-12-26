const crypto = require('crypto');

const COLOR_START_INDEX = {
  red: 0,
  green: 13,
  yellow: 26,
  blue: 39,
};

const SAFE_TRACK_INDICES = new Set([0, 8, 13, 21, 26, 34, 39, 47]);

const SEAT_ORDERS = {
  2: ['red', 'yellow'],
  3: ['red', 'green', 'yellow'],
  4: ['red', 'green', 'yellow', 'blue'],
};

function globalTrackIndex(color, progress) {
  if (progress < 0 || progress > 50) return null;
  return (COLOR_START_INDEX[color] + progress) % 52;
}

function tokensRequiredToWin(mode) {
  return mode === 'quick' ? 2 : 4;
}

function createTokens(color, mode) {
  return [0, 1, 2, 3].map((slotIndex) => ({
    id: `${color}_${slotIndex}`,
    color,
    slotIndex,
    progress: mode === 'quick' && slotIndex === 0 ? 0 : -1,
  }));
}

function createPlayer({ color, name, avatarIndex, isBot, connected = true }) {
  return {
    color,
    name: String(name || color).slice(0, 14),
    avatarIndex: Number.isInteger(avatarIndex) ? avatarIndex % 8 : 0,
    isBot: Boolean(isBot),
    connected,
    seatToken: crypto.randomUUID(),
    tokens: [],
    finishRank: null,
    capturesCount: 0,
    sixesRolled: 0,
    turnsTaken: 0,
  };
}

function createRoom({ roomCode, hostName, hostAvatar, mode = 'classic', maxPlayers = 4, isPublic = false }) {
  const validMax = [2, 3, 4].includes(Number(maxPlayers)) ? Number(maxPlayers) : 4;
  const validMode = mode === 'quick' ? 'quick' : 'classic';
  const order = SEAT_ORDERS[validMax];
  const host = createPlayer({
    color: order[0],
    name: hostName || 'Host',
    avatarIndex: hostAvatar ?? 0,
    isBot: false,
    connected: true,
  });
  host.tokens = createTokens(host.color, validMode);

  return {
    roomCode,
    mode: validMode,
    maxPlayers: validMax,
    isPublic: Boolean(isPublic),
    status: 'waiting', // waiting | playing | finished
    phase: 'waitingForRoll', // waitingForRoll | waitingForMove | gameOver
    hostColor: host.color,
    players: [host],
    currentPlayerIndex: 0,
    diceValue: 1,
    consecutiveSixes: 0,
    legalMoves: [],
    statusBanner: 'Waiting for players to join...',
    nextRank: 1,
    lastEvent: null,
    createdAt: Date.now(),
    updatedAt: Date.now(),
  };
}

function joinRoom(room, { playerName, avatarIndex }) {
  if (room.status !== 'waiting') {
    return { error: 'Match has already started' };
  }
  const order = SEAT_ORDERS[room.maxPlayers];
  if (room.players.length >= order.length) {
    return { error: 'Room is full' };
  }
  const taken = new Set(room.players.map((p) => p.color));
  const nextColor = order.find((c) => !taken.has(c));
  if (!nextColor) {
    return { error: 'No available seat' };
  }

  const player = createPlayer({
    color: nextColor,
    name: playerName || `Player ${room.players.length + 1}`,
    avatarIndex: avatarIndex ?? room.players.length,
    isBot: false,
    connected: true,
  });
  player.tokens = createTokens(nextColor, room.mode);
  room.players.push(player);
  room.updatedAt = Date.now();
  room.statusBanner = `${player.name} joined! (${room.players.length}/${room.maxPlayers})`;

  if (room.players.length === room.maxPlayers) {
    startMatch(room, { fillBots: false });
  }
  return { player };
}

function startMatch(room, { fillBots = true } = {}) {
  if (room.status !== 'waiting') return { error: 'Match already started' };
  const order = SEAT_ORDERS[room.maxPlayers];

  if (fillBots) {
    const taken = new Set(room.players.map((p) => p.color));
    for (const color of order) {
      if (!taken.has(color)) {
        const bot = createPlayer({
          color,
          name: `Bot ${color[0].toUpperCase()}${color.slice(1)}`,
          avatarIndex: (order.indexOf(color) + 2) % 8,
          isBot: true,
          connected: true,
        });
        bot.tokens = createTokens(color, room.mode);
        room.players.push(bot);
      }
    }
  }

  if (room.players.length < 2) {
    return { error: 'At least 2 players required' };
  }

  // Sort players into clockwise board order
  room.players.sort((a, b) => order.indexOf(a.color) - order.indexOf(b.color));
  for (const p of room.players) {
    p.tokens = createTokens(p.color, room.mode);
  }
  room.status = 'playing';
  room.phase = 'waitingForRoll';
  room.currentPlayerIndex = 0;
  room.diceValue = 1;
  room.consecutiveSixes = 0;
  room.legalMoves = [];
  room.statusBanner = `${turnPrefix(room.players[0].name)} — Tap dice`;
  room.updatedAt = Date.now();
  return { ok: true };
}

function turnPrefix(name) {
  const trimmed = String(name || '').trim();
  if (trimmed.toLowerCase() === 'you') return 'Your turn';
  if (trimmed.toLowerCase().endsWith('s')) return `${trimmed}' turn`;
  return `${trimmed}'s turn`;
}

function findCapturableOpponents(room, moverColor, moverProgress) {
  if (moverProgress < 0 || moverProgress > 50) return [];
  const targetTrack = globalTrackIndex(moverColor, moverProgress);
  if (SAFE_TRACK_INDICES.has(targetTrack)) return [];

  const victims = [];
  for (const other of room.players) {
    if (other.color === moverColor || other.finishRank !== null) continue;
    for (const oppToken of other.tokens) {
      if (oppToken.progress >= 0 && oppToken.progress <= 50) {
        if (globalTrackIndex(other.color, oppToken.progress) === targetTrack) {
          victims.push(oppToken.id);
        }
      }
    }
  }
  return victims;
}

function computeLegalMoves(room, player, roll) {
  const options = [];
  for (const token of player.tokens) {
    if (token.progress >= 56) continue;
    if (token.progress < 0) {
      if (roll === 6) {
        const capturedIds = findCapturableOpponents(room, player.color, 0);
        options.push({
          tokenId: token.id,
          fromProgress: -1,
          toProgress: 0,
          capturedTokenIds: capturedIds,
          willReachHome: false,
          isLeavingYard: true,
        });
      }
      continue;
    }
    const target = token.progress + roll;
    if (target <= 56) {
      const capturedIds = target <= 50 ? findCapturableOpponents(room, player.color, target) : [];
      options.push({
        tokenId: token.id,
        fromProgress: token.progress,
        toProgress: target,
        capturedTokenIds: capturedIds,
        willReachHome: target === 56,
        isLeavingYard: false,
      });
    }
  }
  return options;
}

function rollDice(room, seatColor, forcedRoll = null) {
  if (room.status !== 'playing' || room.phase !== 'waitingForRoll') {
    return { error: 'Not waiting for roll' };
  }
  const player = room.players[room.currentPlayerIndex];
  if (player.color !== seatColor) {
    return { error: 'Not your turn' };
  }

  const rolled = forcedRoll ?? crypto.randomInt(1, 7);
  player.turnsTaken += 1;
  room.diceValue = rolled;
  room.updatedAt = Date.now();

  if (rolled === 6) {
    player.sixesRolled += 1;
    room.consecutiveSixes += 1;
  } else {
    room.consecutiveSixes = 0;
  }

  if (room.consecutiveSixes >= 3) {
    room.consecutiveSixes = 0;
    room.legalMoves = [];
    room.statusBanner = `${player.name} rolled three 6s! Turn skipped.`;
    advanceToNextPlayer(room, { keepBanner: true });
    return { rolled, skippedThreeSixes: true };
  }

  const options = computeLegalMoves(room, player, rolled);
  room.legalMoves = options;

  if (options.length === 0) {
    room.statusBanner = `${player.name} rolled ${rolled} — No valid moves`;
    advanceToNextPlayer(room, { keepBanner: true });
    return { rolled, noMoves: true };
  }

  room.phase = 'waitingForMove';
  room.statusBanner = `${player.name} rolled ${rolled} — Pick a glowing token`;
  return { rolled, legalMoves: options };
}

function executeMove(room, seatColor, tokenId) {
  if (room.status !== 'playing' || room.phase !== 'waitingForMove') {
    return { error: 'Not waiting for move' };
  }
  const player = room.players[room.currentPlayerIndex];
  if (player.color !== seatColor) {
    return { error: 'Not your turn' };
  }

  const option = room.legalMoves.find((m) => m.tokenId === tokenId);
  if (!option) {
    return { error: 'Illegal move' };
  }

  const token = player.tokens.find((t) => t.id === tokenId);
  token.progress = option.toProgress;
  room.legalMoves = [];
  room.updatedAt = Date.now();

  const didCapture = option.capturedTokenIds.length > 0;
  if (didCapture) {
    player.capturesCount += option.capturedTokenIds.length;
    for (const victimId of option.capturedTokenIds) {
      for (const other of room.players) {
        const victim = other.tokens.find((t) => t.id === victimId);
        if (victim) victim.progress = -1;
      }
    }
  }

  room.lastEvent = {
    id: crypto.randomUUID(),
    color: player.color,
    tokenId: token.id,
    fromProgress: option.fromProgress,
    toProgress: option.toProgress,
    capturedTokenIds: option.capturedTokenIds,
    willReachHome: option.willReachHome,
  };

  const homeCount = player.tokens.filter((t) => t.progress >= 56).length;
  if (homeCount >= tokensRequiredToWin(room.mode) && player.finishRank === null) {
    player.finishRank = room.nextRank++;
    room.consecutiveSixes = 0;

    const remaining = room.players.filter((p) => p.finishRank === null);
    if (remaining.length <= 1) {
      if (remaining.length === 1) {
        remaining[0].finishRank = room.nextRank++;
      }
      room.phase = 'gameOver';
      room.status = 'finished';
      const winner = [...room.players].sort((a, b) => (a.finishRank ?? 99) - (b.finishRank ?? 99))[0];
      room.statusBanner = `${winner.name} wins the crown!`;
      return { ok: true, gameOver: true };
    }
    room.statusBanner = `${player.name} finished #${player.finishRank}!`;
    advanceToNextPlayer(room, { keepBanner: true });
    return { ok: true };
  }

  const bonusRoll = room.diceValue === 6 || didCapture || option.willReachHome;
  if (bonusRoll) {
    room.phase = 'waitingForRoll';
    if (didCapture) {
      room.statusBanner = `${player.name} captured! Bonus roll!`;
    } else if (option.willReachHome) {
      room.statusBanner = `${player.name} reached Home! Bonus roll!`;
    } else {
      room.statusBanner = `${player.name} rolled 6 — Bonus roll!`;
    }
    return { ok: true, bonusRoll: true };
  }

  advanceToNextPlayer(room);
  return { ok: true };
}

function advanceToNextPlayer(room, { keepBanner = false } = {}) {
  room.consecutiveSixes = 0;
  room.legalMoves = [];
  for (let offset = 1; offset <= room.players.length; offset++) {
    const idx = (room.currentPlayerIndex + offset) % room.players.length;
    if (room.players[idx].finishRank === null) {
      room.currentPlayerIndex = idx;
      break;
    }
  }
  room.phase = 'waitingForRoll';
  if (!keepBanner) {
    const next = room.players[room.currentPlayerIndex];
    room.statusBanner = next.isBot
        ? turnPrefix(next.name)
        : `${turnPrefix(next.name)} — Tap dice`;
  }
  room.updatedAt = Date.now();
}

function chooseBotMove(room, player) {
  const options = room.legalMoves;
  if (!options || options.length === 0) return null;
  if (options.length === 1) return options[0];

  let best = options[0];
  let bestScore = -Infinity;
  for (const opt of options) {
    let score = 0;
    if (opt.willReachHome) score += 1200;
    if (opt.capturedTokenIds.length > 0) score += 950;
    if (opt.isLeavingYard) score += 650;
    if (opt.fromProgress <= 50 && opt.toProgress >= 51 && opt.toProgress < 56) score += 550;
    if (opt.toProgress >= 0 && opt.toProgress <= 50) {
      const track = globalTrackIndex(player.color, opt.toProgress);
      if (SAFE_TRACK_INDICES.has(track)) score += 340;
    }
    score += opt.toProgress * 2.1 + Math.random() * 15;
    if (score > bestScore) {
      bestScore = score;
      best = opt;
    }
  }
  return best;
}

function sanitizeRoom(room) {
  return {
    roomCode: room.roomCode,
    mode: room.mode,
    maxPlayers: room.maxPlayers,
    isPublic: room.isPublic,
    status: room.status,
    phase: room.phase,
    hostColor: room.hostColor,
    currentPlayerIndex: room.currentPlayerIndex,
    diceValue: room.diceValue,
    consecutiveSixes: room.consecutiveSixes,
    legalMoves: room.legalMoves,
    statusBanner: room.statusBanner,
    lastEvent: room.lastEvent,
    updatedAt: room.updatedAt,
    players: room.players.map((p) => ({
      color: p.color,
      name: p.name,
      avatarIndex: p.avatarIndex,
      isBot: p.isBot,
      connected: p.connected,
      tokens: p.tokens,
      finishRank: p.finishRank,
      capturesCount: p.capturesCount,
      sixesRolled: p.sixesRolled,
      turnsTaken: p.turnsTaken,
    })),
  };
}

module.exports = {
  SEAT_ORDERS,
  SAFE_TRACK_INDICES,
  globalTrackIndex,
  createRoom,
  joinRoom,
  startMatch,
  rollDice,
  executeMove,
  chooseBotMove,
  sanitizeRoom,
};
