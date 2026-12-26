const test = require('node:test');
const assert = require('node:assert/strict');
const rules = require('./ludo_rules');

test('create, join 2-player room, roll 6, and capture opponent', () => {
  const room = rules.createRoom({
    roomCode: 'TEST2P',
    hostName: 'Alice',
    hostAvatar: 0,
    mode: 'classic',
    maxPlayers: 2,
  });
  assert.equal(room.status, 'waiting');
  assert.equal(room.players[0].color, 'red');

  const joined = rules.joinRoom(room, { playerName: 'Bob', avatarIndex: 1 });
  assert.equal(joined.player.color, 'yellow');
  assert.equal(room.status, 'playing');

  // Red rolls 6 and leaves yard
  const roll6 = rules.rollDice(room, 'red', 6);
  assert.equal(roll6.rolled, 6);
  assert.equal(room.legalMoves.length, 4);

  const move1 = rules.executeMove(room, 'red', 'red_0');
  assert.equal(move1.bonusRoll, true);
  assert.equal(room.players[0].tokens[0].progress, 0);

  // Set up capture on non-safe track index 4
  room.players[0].tokens[0].progress = 1;
  room.players[1].tokens[0].progress = 30; // (26 + 30) % 52 = 4

  const roll3 = rules.rollDice(room, 'red', 3);
  assert.equal(roll3.rolled, 3);
  const move2 = rules.executeMove(room, 'red', 'red_0');
  assert.equal(move2.bonusRoll, true);
  assert.equal(room.players[0].capturesCount, 1);
  assert.equal(room.players[1].tokens[0].progress, -1);
});

test('three consecutive 6s forfeit turn', () => {
  const room = rules.createRoom({
    roomCode: 'SIXES1',
    hostName: 'Alice',
    mode: 'classic',
    maxPlayers: 2,
  });
  rules.joinRoom(room, { playerName: 'Bob' });

  rules.rollDice(room, 'red', 6);
  rules.executeMove(room, 'red', 'red_0');
  rules.rollDice(room, 'red', 6);
  rules.executeMove(room, 'red', 'red_0');
  const third = rules.rollDice(room, 'red', 6);

  assert.equal(third.skippedThreeSixes, true);
  assert.equal(room.currentPlayerIndex, 1);
});
