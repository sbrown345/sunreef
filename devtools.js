const W = 17, PLANE = 289, HEIGHT = 10, AIR = 0, BASE = 6, TURN_RADIUS = 5, UNIT = 1024;
const [NORTH_EAST, SOUTH_WEST] = [18, -18], DIRS = [W, NORTH_EAST, 1, -16, -W, SOUTH_WEST, -1, 16];
const HEADINGS = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"];
const SLOPES = [[0, "level"], [-165, "down"], [-30, "slightly down"], [120, "up"]];
const SCREEN = 466, CENTRE = 233, FOCAL = 150, NEAR = 100, HALF_VIEW = Math.atan(CENTRE / FOCAL);

const DARK = "#0b1020", PALE = "#d5deef", DIM = "#8190ae", GOLD = "#fff5b7", YOU = "#ff5fa8", YES = "#7dffb0", NO = "#ff8a75", BUILD = "#8fd0ff";

const css = (rgb) => `#${rgb.toString(16).padStart(6, "0")}`;
const plural = (n, word) => `${n.toLocaleString("en")} ${word}${n === 1 ? "" : "s"}`;
const opened = ({ ready, turnEnd }) => ready >= PLANE && turnEnd > 0;
const octant = (yaw) => Math.floor((yaw + 22) / 45) % 8;

function text(ctx, px, words, x, y, ink = PALE, align = "left", size = 12) {
  ctx.font = `${size * px}px sans-serif`;
  ctx.textAlign = align;
  ctx.lineJoin = "round";
  ctx.lineWidth = 3 * px;
  ctx.strokeStyle = DARK;
  ctx.strokeText(words, x, y);
  ctx.fillStyle = ink;
  ctx.fillText(words, x, y);
}

function path(ctx, points, close = false) {
  ctx.beginPath();
  for (const [x, y] of points) ctx.lineTo(x, y);
  if (close) ctx.closePath();
}

function shape(ctx, points, ink) {
  path(ctx, points, true);
  ctx.fillStyle = ink;
  ctx.fill();
}

function line(ctx, points, ink, width, dash = [], close = false) {
  path(ctx, points, close);
  ctx.setLineDash(dash);
  ctx.strokeStyle = ink;
  ctx.lineWidth = width;
  ctx.stroke();
  ctx.setLineDash([]);
}

function background(ctx, wide, high) {
  ctx.fillStyle = DARK;
  ctx.fillRect(0, 0, wide, high);
}

// ---- Island: the meadow lifted off the cavern, seen from the south-west ----

const ISLAND = [800, 690], GROUND = 4, ACROSS = 16, AWAY = 8, UP = 11;
const HALVES = [
  { from: 0, to: GROUND, x: 288, y: 668, name: "Under it: the cavern" },
  { from: GROUND, to: HEIGHT, x: 288, y: 345, name: "The meadow" },
];

const spotIn = ({ from, x, y }) => (east, north, up) => [x + (east - north) * ACROSS, y - (east + north) * AWAY - (up - from) * UP];

/** Where Meadow.draw puts an animal, and what it is up to. */
function animal({ names, homes, paths, phase, joy, pats, half, frames }, i, grid, pos, moving) {
  const home = homes[i], dest = home + paths[i], p = phase[i];
  const open = (cell) => grid[cell + GROUND * PLANE] !== AIR && grid[cell + (GROUND + 1) * PLANE] === AIR && cell !== pos;
  const safe = open(home), away = open(dest), roams = safe && away;
  const step = !safe ? 6 : !away ? 0 : p < 6 ? 0 : p < 12 ? p - 6 : p < 18 ? 6 : 24 - p;
  const mix = (a, b) => a + ((b - a) * step) / 6 + 0.5;
  const doing = !safe && !away ? "Gone: no clear ground" : joy[i] > 0 ? "Hopping for joy" : !roams ? "Its way is blocked" : !moving ? "Waiting to be seen" : step === 0 ? "Resting at home" : step === 6 ? "Resting far from home" : p < 12 ? "Setting out" : "Going home";
  return { name: names[i], picture: frames[i], pats: pats[i], seen: half[i] > 0, there: safe || away, home, dest, joy: joy[i], east: mix(home % W, dest % W), north: mix(Math.floor(home / W), Math.floor(dest / W)), doing };
}

function drawBlocks(ctx, grid, colours, half, between) {
  const at = spotIn(half), { from, to } = half, solid = (x, z, y) => grid[x + W * z + PLANE * y] !== AIR;
  for (let far = 2 * W - 2; far >= 0; far--) {
    for (let z = Math.max(0, far - W + 1); z <= Math.min(far, W - 1); z++) {
      const x = far - z;
      for (let y = from; y < to; y++) {
        const kind = grid[x + W * z + PLANE * y];
        if (kind === AIR) continue;
        const shade = (x + z + y) & 1, [px, py] = at(x, z, y);
        if (x === 0 || !solid(x - 1, z, y)) shape(ctx, [[px, py], [px - ACROSS, py - AWAY], [px - ACROSS, py - AWAY - UP], [px, py - UP]], colours.edge[kind][shade]);
        if (z === 0 || !solid(x, z - 1, y)) shape(ctx, [[px, py], [px + ACROSS, py - AWAY], [px + ACROSS, py - AWAY - UP], [px, py - UP]], colours.wall[kind][shade]);
        if (y === to - 1 || !solid(x, z, y + 1)) shape(ctx, [[px, py - UP], [px + ACROSS, py - AWAY - UP], [px, py - 2 * AWAY - UP], [px - ACROSS, py - AWAY - UP]], colours.top[kind][shade]);
      }
    }
    between(far, at);
  }
}

const TINT = 0x0a0906;
const shades = (list) => list.map((rgb) => [css(rgb), css(Math.max(0, rgb - TINT))]);
const coloursOf = ({ top, wall, edge }) => ({ top: shades(top), wall: shades(wall), edge: shades(edge) });

function drawYou(ctx, px, at, { pos, feet, yaw }) {
  const east = (pos % W) + 0.5, north = Math.floor(pos / W) + 0.5, turn = (yaw * Math.PI) / 180;
  const ahead = (angle, far) => at(east + Math.sin(turn + angle) * far, north + Math.cos(turn + angle) * far, feet);
  shape(ctx, [at(east, north, feet), ahead(-HALF_VIEW, 4), ahead(-HALF_VIEW / 2, 4), ahead(0, 4), ahead(HALF_VIEW / 2, 4), ahead(HALF_VIEW, 4)], "#ffffff50");
  const [x, y] = at(east, north, feet), tall = 22;
  if (feet < GROUND) line(ctx, [[x, y], spotIn(HALVES[1])(east, north, GROUND + 1)], YOU, 1.5 * px, [2 * px, 4 * px]);
  ctx.fillStyle = YOU;
  ctx.strokeStyle = "#fff";
  ctx.lineWidth = 1.5 * px;
  ctx.beginPath();
  ctx.roundRect(x - 6, y - tall, 12, tall, 5);
  ctx.fill();
  ctx.stroke();
  text(ctx, px, "you", x + 11, y - tall + 6, "#ffb0d6");
}

function drawIsland(ctx, px, view) {
  const { blocks: grid, meadow, pos, feet, running, hit, rotating, motion } = view, colours = coloursOf(view);
  const herd = [0, 1, 2].map((i) => animal(meadow, i, grid, pos, running));
  const depth = Math.floor((pos % W) + Math.floor(pos / W)), target = rotating || motion > 0 ? -1 : hit;
  background(ctx, ...ISLAND);
  text(ctx, px, "The whole island, with the meadow lifted off the cavern", 14, 26, "#fff", "left", 15);
  for (const half of HALVES) {
    const at = spotIn(half), inside = feet >= half.from && feet < half.to;
    drawBlocks(ctx, grid, colours, half, (far) => {
      if (half.from === GROUND) for (const a of herd) if (a.there && Math.floor(a.east + a.north - 1) === far) drawAnimal(ctx, px, at, a);
      if (inside && feet >= GROUND && depth === far) drawYou(ctx, px, at, view);
    });
    if (inside && feet < GROUND) drawYou(ctx, px, at, view);
    if (target >= half.from * PLANE && target < half.to * PLANE) {
      const x = target % W, z = Math.floor((target % PLANE) / W), y = Math.floor(target / PLANE);
      line(ctx, [at(x, z, y), at(x + 1, z, y), at(x + 1, z, y + 1), at(x + 1, z + 1, y + 1), at(x, z + 1, y + 1), at(x, z + 1, y)], GOLD, 2 * px, [], true);
    }
    text(ctx, px, half.name, 14, half.y - 14 * AWAY - half.to * 2 + 96, DIM);
  }
  for (const [name, east, north] of [["N", W / 2, W + 0.6], ["E", W + 0.6, W / 2], ["S", W / 2, -1.5], ["W", -1.5, W / 2]]) text(ctx, px, name, ...spotIn(HALVES[1])(east, north, GROUND), DIM, "center");
  drawHerd(ctx, px, herd, view);
}

function drawAnimal(ctx, px, at, { east, north, home, dest, picture, joy }) {
  const middle = (cell) => at((cell % W) + 0.5, Math.floor(cell / W) + 0.5, GROUND + 1);
  line(ctx, [middle(home), middle(dest)], "#ffffffb0", 1.5 * px, [3 * px, 3 * px]);
  const [x, y] = at(east, north, GROUND + 1), size = 26, hop = (joy * (7 - joy)) / 2;
  ctx.drawImage(picture, x - size / 2, y - size + 3 - hop, size, size);
}

const CARD_X = 588;

function drawHerd(ctx, px, herd, { mined, built, running, stock, names, selected, top }) {
  herd.forEach(({ name, picture, pats, seen, doing }, i) => {
    const y = 60 + i * 74;
    ctx.fillStyle = "#17203a";
    ctx.beginPath();
    ctx.roundRect(CARD_X, y, 202, 66, 8);
    ctx.fill();
    ctx.drawImage(picture, CARD_X + 6, y + 9, 48, 48);
    text(ctx, px, name, CARD_X + 62, y + 20, "#fff", "left", 13);
    text(ctx, px, seen ? "on screen" : "off screen", CARD_X + 194, y + 20, seen ? YES : DIM, "right", 11);
    text(ctx, px, doing, CARD_X + 62, y + 38);
    text(ctx, px, pats >= 3 ? `${plural(pats, "pat")}: flower crown` : `${pats} of 3 pats for a crown`, CARD_X + 62, y + 55, pats >= 3 ? "#ff9fb8" : DIM);
  });
  text(ctx, px, running ? "They move while you can see one." : "They stop when you see none.", CARD_X, 296, DIM);
  text(ctx, px, "Your blocks", CARD_X, 476, "#fff", "left", 13);
  for (let kind = 1; kind <= 5; kind++) {
    const y = 486 + (kind - 1) * 24;
    ctx.fillStyle = css(top[kind]);
    ctx.fillRect(CARD_X, y, 18, 18);
    if (kind === selected) line(ctx, [[CARD_X - 2, y - 2], [CARD_X + 20, y - 2], [CARD_X + 20, y + 20], [CARD_X - 2, y + 20]], "#fff", 2 * px, [], true);
    text(ctx, px, `${stock[kind]} ${names[kind]}`, CARD_X + 28, y + 14, kind === selected ? "#fff" : PALE);
    if (kind === selected) text(ctx, px, "in hand", CARD_X + 194, y + 14, DIM, "right");
  }
  text(ctx, px, `${mined} mined and ${built} built this time`, CARD_X, 626, DIM);
}

const islandTab = {
  name: "Island",
  size: ({ view }) => (opened(view) ? ISLAND : null),
  draw: (ctx, { view }, px) => drawIsland(ctx, px, view),
};

// ---- Reach: a cut through the ground along the way you look ----

const REACH = [800, 690], BLOCK = 52, BEHIND = 3.2, AHEAD = 800 / BLOCK - BEHIND, CUT_TOP = 48, CUT_FLOOR = CUT_TOP + HEIGHT * BLOCK;
const EYE = 1.35, MOST_ACROSS = 4800, MOST_DOWN = 720000, RISE = 150000;

/** The columns under a straight line from the middle of the player's cell: [cell, from, to] in blocks along it. */
function columnsAlong(pos, east, north) {
  const x0 = (pos % W) + 0.5, z0 = Math.floor(pos / W) + 0.5, cuts = [-BEHIND, AHEAD];
  for (const [start, way] of [[x0, east], [z0, north]]) {
    if (Math.abs(way) > 1e-6) for (let edge = 0; edge <= W; edge++) { const t = (edge - start) / way; if (t > -BEHIND && t < AHEAD) cuts.push(t); }
  }
  cuts.sort((a, b) => a - b);
  const columns = [];
  for (let i = 1; i < cuts.length; i++) {
    const [from, to] = [cuts[i - 1], cuts[i]], mid = (from + to) / 2, x = Math.floor(x0 + east * mid), z = Math.floor(z0 + north * mid);
    if (to - from > 1e-6 && x >= 0 && x < W && z >= 0 && z < W) columns.push([x + W * z, from, to]);
  }
  return columns;
}

/** SunreefView.walk without moving: what the watch would say, or how far the step goes down. */
function stepTo({ blocks: grid, pos, feet, yaw }, sign) {
  const oct = octant(yaw), d = DIRS[oct] * sign, next = pos + d, nx = next % W, nz = Math.floor(next / W);
  const air = (cell, y) => grid[cell + y * PLANE] === AIR, free = (cell) => air(cell, feet) && air(cell, feet + 1);
  const way = HEADINGS[(oct + (sign < 0 ? 4 : 0)) % 8];
  if (nx < 1 || nx > 15 || nz < 1 || nz > 15) return { no: "Island edge" };
  if (oct % 2 === 1) {
    const dx = nx - (pos % W);
    if (!free(pos + dx) || !free(next - dx)) return { no: "Tight corner: a block juts in" };
  }
  if (!free(next)) return { no: air(next, feet) ? "Blocked at head height" : air(next, feet + 1) ? "Blocked at your feet" : "Blocked, feet and head" };
  const down = fall(grid, next, feet);
  return { yes: down ? `One ${way}, and ${down} down` : `One ${way}` };
}

function fall(grid, cell, from) {
  let y = from;
  while (y > 1 && grid[cell + (y - 1) * PLANE] === AIR) y--;
  return from - y;
}

/** What each button would do now, by the rules of SunreefView.change and tap. */
function choices(view, hit, beside) {
  const { blocks: grid, pos, feet, stock, selected, names } = view, kind = grid[hit], under = grid[pos + (feet - 1) * PLANE], hand = names[selected];
  const build = () => {
    const y = Math.floor(beside / PLANE);
    if (hit < 0) return { no: "Out of reach" };
    if (beside % PLANE === pos && (y === feet || y === feet + 1)) return { no: "No space: you stand there" };
    return stock[selected] ? { yes: `${hand} on that face` } : { no: `Need ${hand}` };
  };
  const climb = feet + 2 >= HEIGHT ? "as high as it goes" : grid[pos + (feet + 2) * PLANE] !== AIR ? "roof overhead" : stock[selected] === 0 ? `no ${hand} in hand` : null;
  return [
    ["Walk", stepTo(view, 1)], ["Back", stepTo(view, -1)],
    ["Mine", hit < 0 ? { no: "Out of reach" } : kind === BASE ? { no: "Bedrock never breaks" } : { yes: `1 ${names[kind]}` }], ["Build", build()],
    ["Dig", feet === 1 ? { no: "Bedrock never breaks" } : { yes: `1 ${names[under]}, and ${1 + fall(grid, pos, feet - 1)} down` }], ["Climb", climb ? { no: `No room: ${climb}` } : { yes: `Up 1, for 1 ${hand}` }],
  ];
}

const along = (t) => Math.round((t + BEHIND) * BLOCK);
const height = (y) => CUT_FLOOR - y * BLOCK;

function drawColumn(ctx, grid, colours, [cell, from, to]) {
  const x = along(from), wide = along(to) - x;
  ctx.fillStyle = "#182440";
  ctx.fillRect(x, CUT_TOP, wide + 1, HEIGHT * BLOCK);
  let open = 0;
  while (open < HEIGHT && grid[cell + (HEIGHT - 1 - open) * PLANE] === AIR) open++;
  ctx.fillStyle = "#3b7f9c";
  ctx.fillRect(x, CUT_TOP, wide + 1, open * BLOCK);
  for (let y = HEIGHT - 1; y >= 0; y--) {
    const kind = grid[cell + y * PLANE], shade = ((cell % W) + Math.floor(cell / W) + y) & 1;
    if (kind === AIR) continue;
    ctx.fillStyle = colours.wall[kind][shade];
    ctx.fillRect(x, height(y + 1), wide, BLOCK);
    if (y < HEIGHT - 1 && grid[cell + (y + 1) * PLANE] === AIR) {
      ctx.fillStyle = colours.top[kind][shade];
      ctx.fillRect(x, height(y + 1), wide, 9);
    }
    ctx.fillStyle = "#00000030";
    ctx.fillRect(x, height(y) - 1, wide, 1);
    ctx.fillRect(x, height(y + 1), 1, BLOCK);
  }
}

const furthest = (slope) => Math.min(MOST_ACROSS, slope ? MOST_DOWN / Math.abs(slope) : Infinity) / UNIT;

function box(ctx, px, columns, cell, ink, dash) {
  const found = columns.find(([c, , to]) => c === cell % PLANE && to > 0), y = Math.floor(cell / PLANE);
  if (!found) return false;
  const [x0, x1] = [along(found[1]), along(found[2])];
  line(ctx, [[x0, height(y)], [x1, height(y)], [x1, height(y + 1)], [x0, height(y + 1)]], ink, 3 * px, dash, true);
  return x1 - x0 > 28 && [(x0 + x1) / 2, height(y + 0.5)];
}

function drawReach(ctx, px, view) {
  const { blocks: grid, pos, feet, yaw, slope, sine, cosine, rotating, motion, names } = view, colours = coloursOf(view);
  const still = !rotating && motion === 0, hit = still ? view.hit : -1, beside = still ? view.beside : -1;
  const columns = columnsAlong(pos, sine / UNIT, cosine / UNIT), eyeY = height(feet + EYE), rise = (slope * UNIT) / RISE;
  background(ctx, ...REACH);
  text(ctx, px, `The ground cut open along your view: ${HEADINGS[octant(yaw)]}, ${yaw}°`, 14, 26, "#fff", "left", 15);
  text(ctx, px, `Aim: ${SLOPES.find(([s]) => s === slope)[1]}`, 786, 26, GOLD, "right", 13);
  for (const column of columns) drawColumn(ctx, grid, colours, column);

  ctx.save();
  ctx.beginPath();
  ctx.rect(0, CUT_TOP, 800, HEIGHT * BLOCK);
  ctx.clip();
  for (const [other] of SLOPES) if (other !== slope) line(ctx, [[along(0), eyeY], [along(furthest(other)), eyeY - ((other * UNIT) / RISE) * furthest(other) * BLOCK]], "#ffffff50", 1.5 * px, [2 * px, 6 * px]);
  let end = furthest(slope);
  if (hit >= 0) {
    const struck = columns.find(([c, , to]) => c === hit % PLANE && to > 0), y = Math.floor(hit / PLANE);
    if (struck) end = Math.max(struck[1], 0, rise ? ((rise < 0 ? y + 1 : y) - feet - EYE) / rise : 0);
  }
  line(ctx, [[along(0), eyeY], [along(end), eyeY - rise * end * BLOCK]], GOLD, 3 * px);
  ctx.restore();

  const x = along(0);
  ctx.fillStyle = YOU;
  ctx.strokeStyle = "#fff";
  ctx.lineWidth = 2 * px;
  ctx.beginPath();
  ctx.roundRect(x - 15, height(feet + 1.65), 30, 1.65 * BLOCK, 12);
  ctx.fill();
  ctx.stroke();
  ctx.fillStyle = "#fff";
  ctx.beginPath();
  ctx.arc(x + 6, eyeY, 5, 0, 2 * Math.PI);
  ctx.fill();

  if (hit >= 0) {
    const place = beside % PLANE === pos && [feet, feet + 1].includes(Math.floor(beside / PLANE)) ? false : box(ctx, px, columns, beside, BUILD, [5 * px, 4 * px]);
    const mine = box(ctx, px, columns, hit, GOLD, []);
    if (place) text(ctx, px, "Build", place[0], place[1] + 4, BUILD, "center");
    if (mine) text(ctx, px, "Mine", mine[0], mine[1] + 4, GOLD, "center");
  } else if (still) text(ctx, px, "nothing in reach", along(end) + 8, Math.max(CUT_TOP + 16, eyeY - rise * end * BLOCK + 4), GOLD);
  const last = columns.at(-1)?.[2] ?? 0;
  if (last < AHEAD - 2) text(ctx, px, "The island ends", along(last) + 10, height(5) + 4, DIM);

  choices(view, hit, beside).forEach(([name, { yes, no }], i) => {
    const cx = 14 + Math.floor(i / 2) * 262, cy = CUT_FLOOR + 30 + (i % 2) * 28;
    text(ctx, px, name, cx, cy, { Mine: GOLD, Build: BUILD }[name] ?? "#fff", "left", 13);
    text(ctx, px, still ? yes ?? no : "wait", cx + 46, cy, !still ? DIM : yes ? YES : NO, "left", 12);
  });
  text(ctx, px, `You are ${feet === 5 ? "on the meadow" : plural(Math.abs(feet - 5), "block") + (feet < 5 ? " down" : " up")}. A step needs two clear blocks. Dotted: the other aims, each as far as it reaches.`, 14, CUT_FLOOR + 94, DIM);
}

const reachTab = {
  name: "Reach",
  size: ({ view }) => (opened(view) ? REACH : null),
  draw: (ctx, { view }, px) => drawReach(ctx, px, view),
};

// ---- Picture: which blocks are painted, and in what order ----

const PICTURE = [800, 690], MAP_CELL = 16, MAP = { x: 14, y: 62 };
const LENS = 236, STAGES = [[8, "1. The far blocks"], [4, "2. Nearer ones, over them"], [0, "3. The nearest"], [0, "4. Animals and buttons on top"]];
const [WEST, EAST, SOUTH, NORTH, TOP, UNDER] = [1, 2, 4, 8, 16, 32];

/** The scene list as columns, nearest first: a header follows the blocks of each. */
function columnsOf(scene, from) {
  const columns = [];
  for (let at = from; at > 0;) {
    const header = scene[at - 1], end = header >> 8;
    columns.push({ dx: (header & 15) - 8, dz: ((header >> 4) & 15) - 8, blocks: scene.slice(end, at - 1) });
    at = end;
  }
  return columns.reverse();
}

/** settle and onUpdate count motion down after drawing, so this is the value the frame on screen used. */
const motionDrawn = ({ motion, bakeFrom, cached, rotating }) => (motion > 0 ? motion + 1 : bakeFrom < 0 && !cached && !rotating ? 1 : 0);

/** SunreefView.world as faces to fill, farthest first. */
function facesOf(view, columns, colours) {
  const { sine: sn, cosine: cs, oldX, oldZ, pos, horizon, eye, hit, beside, rotating } = view, motion = motionDrawn(view);
  const ox = ((oldX * cs - oldZ * sn) * motion) / 5, oz = ((oldX * sn + oldZ * cs) * motion) / 5, a = (cs - sn) / 2, b = (cs + sn) / 2;
  const target = hit < 0 || motion > 0 || rotating ? -999 : (hit % PLANE) - pos, layer = Math.floor(hit / PLANE), apart = Math.abs(beside - hit);
  const faces = [];
  const add = (column, corners, ink, chosen) => {
    const points = [];
    corners.forEach(([x, z, y], i) => {
      const [px, pz, py] = corners[(i + corners.length - 1) % corners.length];
      if (z < NEAR !== pz < NEAR) { const k = (NEAR - z) / (pz - z); points.push([CENTRE + ((x + (px - x) * k) * FOCAL) / NEAR, horizon + ((y + (py - y) * k) * 1536) / NEAR]); }
      if (z >= NEAR) points.push([CENTRE + (x * FOCAL) / z, horizon + (y * 1536) / z]);
    });
    if (points.length < 3 || points.every(([x]) => x < 0) || points.every(([x]) => x > SCREEN) || points.every(([, y]) => y < 0) || points.every(([, y]) => y > SCREEN)) return;
    faces.push({ ...column, points, ink, chosen });
  };
  for (let i = columns.length - 1; i >= 0; i--) {
    const { dx, dz, blocks } = columns[i], x = dx * cs - dz * sn - ox, z = dx * sn + dz * cs - oz, column = { cell: pos + dx + W * dz, ring: Math.abs(dx) + Math.abs(dz) };
    if (z < -625 || Math.abs(x) * 10 > z * 16 + 13300) continue;
    const c = [[x - a, z - b], [x + b, z - a], [x + a, z + b], [x - b, z + a]], here = dx + W * dz === target;
    for (const block of blocks) {
      const h = block & 15, mask = (block >> 4) & 63, kind = block >> 10, off = eye - 100 * (h + 1), shade = (dx + dz + pos + h) & 1;
      const chosen = here && h === layer ? apart : 0;
      const side = (i0, i1, ink, focus) => add(column, [[...c[i0], off], [...c[i1], off], [...c[i1], off + 100], [...c[i0], off + 100]], ink, chosen === focus);
      if (mask & WEST) side(0, 3, colours.edge[kind][shade], 1);
      if (mask & EAST) side(1, 2, colours.edge[kind][shade], 1);
      if (mask & SOUTH) side(0, 1, colours.wall[kind][shade], W);
      if (mask & NORTH) side(3, 2, colours.wall[kind][shade], W);
      if (mask & TOP && off > 0) add(column, c.map(([cx, cz]) => [cx, cz, off]), colours.top[kind][shade], chosen === PLANE);
      else if (mask & UNDER && off < -100) add(column, c.map(([cx, cz]) => [cx, cz, off + 100]), colours.edge[kind][shade], chosen === PLANE);
    }
  }
  return faces;
}

function drawBackdrop(ctx, { openBits, pos, feet, sine, horizon }) {
  const outside = openBits[pos] >> feet === (1 << (HEIGHT - feet)) - 1;
  ctx.fillStyle = outside ? "#80d6f5" : "#1e2d4b";
  ctx.fillRect(0, 0, SCREEN, SCREEN);
  ctx.fillStyle = "#fff4ab";
  if (outside) ctx.fillRect(302 - sine / 7, horizon - 94, 40, 40);
  ctx.fillStyle = outside ? "#42778a" : "#1e2d4b";
  ctx.fillRect(0, horizon, SCREEN, SCREEN - horizon);
}

function lens(ctx, px, x, y, wide, paint) {
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(wide / SCREEN, wide / SCREEN);
  const rim = () => { ctx.beginPath(); ctx.arc(CENTRE, CENTRE, CENTRE, 0, 2 * Math.PI); };
  ctx.save();
  rim();
  ctx.clip();
  paint();
  ctx.restore();
  rim();
  ctx.strokeStyle = "#ffffff60";
  ctx.lineWidth = (1.5 * px * SCREEN) / wide;
  ctx.stroke();
  ctx.restore();
}

function drawOnTop(ctx, { meadow, header, bar, menu }) {
  const { frames, center, middle, half } = meadow;
  frames.forEach((picture, i) => {
    const size = half[i] * 2.5;
    if (size) ctx.drawImage(picture, center[i] - size / 2, middle[i] - size / 2, size, size);
  });
  if (menu.screen !== 0) return;
  ctx.drawImage(header, 111, 34);
  ctx.drawImage(bar, 60, 294);
}

function drawPlan(ctx, px, { blocks: grid, visibleAir, openBits, pos, yaw, ring }, columns, painted, colours) {
  const { x, y } = MAP, px0 = pos % W, pz0 = Math.floor(pos / W), square = (cell, ink) => {
    ctx.fillStyle = ink;
    ctx.fillRect(x + (cell % W) * MAP_CELL, y + (W - 1 - Math.floor(cell / W)) * MAP_CELL, MAP_CELL - 0.5, MAP_CELL - 0.5);
  };
  for (let cell = 0; cell < PLANE; cell++) {
    const dx = Math.abs((cell % W) - px0), dz = Math.abs(Math.floor(cell / W) - pz0);
    square(cell, dx <= 7 && dz <= 7 && dx + dz < ring && visibleAir[cell] ? "#2f6f8c" : "#161f38");
  }
  for (const { dx, dz, blocks } of columns) {
    const kind = blocks.at(-1) >> 10;
    ctx.globalAlpha = painted.has(pos + dx + W * dz) ? 1 : 0.35;
    square(pos + dx + W * dz, colours.top[kind][0]);
  }
  ctx.globalAlpha = 1;
  const cx = x + (px0 + 0.5) * MAP_CELL, cy = y + (W - 0.5 - pz0) * MAP_CELL, turn = (yaw * Math.PI) / 180, side = W * MAP_CELL;
  ctx.save();
  ctx.beginPath();
  ctx.rect(x, y, side, side);
  ctx.clip();
  const ray = (angle) => [cx + Math.sin(turn + angle) * 400, cy - Math.cos(turn + angle) * 400];
  line(ctx, [ray(-HALF_VIEW), [cx, cy], ray(HALF_VIEW)], "#fff", 1.5 * px);
  const far = (TURN_RADIUS + 0.5) * MAP_CELL;
  line(ctx, [[cx, cy - far], [cx + far, cy], [cx, cy + far], [cx - far, cy]], GOLD, 1.5 * px, [4 * px, 3 * px], true);
  ctx.restore();
  ctx.fillStyle = YOU;
  ctx.beginPath();
  ctx.arc(cx, cy, 5, 0, 2 * Math.PI);
  ctx.fill();
}

const KEY = [
  [GOLD, "Turning paints only what is inside this line"],
  ["#a4d952", "Painted"],
  ["#4a6340", "Found, but off screen"],
  ["#2f6f8c", "Open air, with no block to paint"],
  ["#161f38", "Never looked at: no air leads there"],
];

function drawKept(ctx, px, { cached, bakeFrom, rotating, scene, scenery }) {
  KEY.forEach(([ink, words], i) => {
    ctx.fillStyle = ink;
    ctx.fillRect(MAP.x, 352 + i * 20, 12, 12);
    text(ctx, px, words, MAP.x + 20, 362 + i * 20);
  });
  text(ctx, px, "The kept picture", MAP.x, 486, "#fff", "left", 13);
  const done = cached ? 1 : bakeFrom < 0 ? 0 : 1 - bakeFrom / scene.length;
  lens(ctx, px, MAP.x, 498, 130, () => {
    ctx.fillStyle = "#161f38";
    ctx.fillRect(0, 0, SCREEN, SCREEN);
    if (done > 0) ctx.drawImage(scenery, 0, 0);
  });
  const words = cached ? ["Ready. Until you move, only", "the animals are painted", "again, over this copy."] : rotating ? ["None while you turn:", "every frame is painted", "from nothing."] : done > 0 ? ["You stopped, so a copy is", "painted a slice at a time,", `${Math.round(done * 100)}% so far.`] : ["None yet: every frame", "is painted from nothing", "until you stop."];
  words.forEach((row, i) => text(ctx, px, row, MAP.x + 142, 548 + i * 18));
}

function drawPicture(ctx, px, view) {
  const { blocks: grid, scene, turnEnd, rotating, oldY } = view, colours = coloursOf(view);
  const near = rotating || (motionDrawn(view) > 0 && oldY !== 0), columns = columnsOf(scene, near ? turnEnd : scene.length), faces = facesOf(view, columns, colours);
  const solid = grid.reduce((n, kind) => n + (kind !== AIR), 0);
  background(ctx, ...PICTURE);
  text(ctx, px, `${plural(solid, "block")}, but only ${plural(faces.length, "face")} to paint`, 14, 26, "#fff", "left", 15);
  text(ctx, px, "From above, north up", MAP.x, 52, DIM);
  drawPlan(ctx, px, view, columns, new Set(faces.map(({ cell }) => cell)), colours);

  drawKept(ctx, px, view);
  STAGES.forEach(([nearest, name], i) => {
    const x = 308 + (i % 2) * (LENS + 12), y = 40 + Math.floor(i / 2) * (LENS + 40);
    lens(ctx, px, x, y, LENS, () => {
      drawBackdrop(ctx, view);
      for (const { ring, points, ink, chosen } of faces) {
        if (ring < nearest) break;
        shape(ctx, points, ink);
        if (chosen) line(ctx, points, GOLD, 3, [], true);
      }
      if (i === STAGES.length - 1) drawOnTop(ctx, view);
    });
    text(ctx, px, name, x + LENS / 2, y + LENS + 18, PALE, "center");
  });
}

const pictureTab = {
  name: "Picture",
  size: ({ view }) => (opened(view) ? PICTURE : null),
  draw: (ctx, { view }, px) => drawPicture(ctx, px, view),
};

export default [islandTab, reachTab, pictureTab];
