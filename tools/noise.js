// Draws noise.png: smooth noise that repeats without a seam, a different field
// in each of red, green and blue. main.qml makes its rays and murk from it.
// Run: node tools/noise.js
var fs = require('fs'), path = require('path'), zlib = require('zlib');
var N = 256, TAU = Math.PI * 2, seed = 12;

// A seeded random, so the picture is the same every time.
function rnd() { seed = (seed * 16807) % 2147483647; return seed / 2147483647; }

var rgb = Buffer.alloc(N * N * 3);
for (var ch = 0; ch < 3; ch++) {
  var field = new Float64Array(N * N), lo = Infinity, hi = -Infinity, i;
  // Waves in every direction. Each fits a whole number of times: no seam.
  for (var k = 0; k < 26; k++) {
    var angle = rnd() * TAU, m = 2 + rnd() * 4.5;
    var kx = Math.round(Math.cos(angle) * m), ky = Math.round(Math.sin(angle) * m), phase = rnd() * TAU;
    var weight = 1 / (1 + Math.sqrt(kx * kx + ky * ky) * 0.35);
    for (i = 0; i < N * N; i++) field[i] += weight * Math.sin((kx * (i % N) + ky * Math.floor(i / N)) * TAU / N + phase);
  }
  for (i = 0; i < N * N; i++) { lo = Math.min(lo, field[i]); hi = Math.max(hi, field[i]); }
  for (i = 0; i < N * N; i++) rgb[i * 3 + ch] = Math.round(255 * (field[i] - lo) / (hi - lo));
}

function crc(buf) {
  var c = ~0;
  for (var i = 0; i < buf.length; i++) { c ^= buf[i]; for (var b = 0; b < 8; b++) c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0); }
  return ~c >>> 0;
}
function chunk(type, data) {
  var body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0); body.copy(out, 4); out.writeUInt32BE(crc(body), body.length + 4);
  return out;
}
var head = Buffer.alloc(13);
head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head[8] = 8; head[9] = 2;
var rows = [];
for (var y = 0; y < N; y++) rows.push(Buffer.from([0]), rgb.slice(y * N * 3, (y + 1) * N * 3));
var file = path.join(__dirname, '..', 'noise.png');
fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head),
  chunk('IDAT', zlib.deflateSync(Buffer.concat(rows), { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
console.log(file + '  ' + Math.ceil(fs.statSync(file).size / 1024) + ' KB');
