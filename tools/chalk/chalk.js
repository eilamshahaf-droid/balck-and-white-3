// The chalk drawings of the street (assets/textures/street/chalk.webp): eight cells, four across, drawn here as
// strokes and rubbed over a rough road. `node tools/chalk/chalk.js <out.png>`, then `cwebp -q 80`. The Artist has redrawn
// that sheet since; with `wave` as a second argument it draws only the last cell of today's, the glove that waves.
const { chromium } = require('playwright');
const CELL = 448;
const W = '#fbf8ee', Y = '#ffe27a', P = '#ff9fc0', B = '#8fd0ff', G = '#a5e59a', O = '#ffb877', V = '#cbb0ff';
const line = (d, c = W, w = 15) => `<path d="${d}" stroke="${c}" stroke-width="${w}"/>`;
const ring = (x, y, r, c = W, w = 15) => `<circle cx="${x}" cy="${y}" r="${r}" stroke="${c}" stroke-width="${w}"/>`;
// A field rubbed in with the side of the chalk: slanted strokes cut to the shape.
let clips = 0;
const rub = (d, c, gap = 15, w = 11) => {
	const id = `c${clips++}`;
	let s = '';
	for (let x = -CELL; x < CELL * 2; x += gap) s += `M${x} ${CELL} L${x + 200} 0 `;
	return `<clipPath id="${id}"><path d="${d}"/></clipPath><g clip-path="url(#${id})"><path d="${s}" stroke="${c}" stroke-width="${w}" opacity=".72"/></g>`;
};
const box = (x, y, w, h) => `M${x} ${y} h${w} v${h} h${-w} Z`;
const disc = (x, y, r) => `M${x - r} ${y} a${r} ${r} 0 1 0 ${2 * r} 0 a${r} ${r} 0 1 0 ${-2 * r} 0`;

const glove = (() => {
	const hand = 'M150 424 L150 300 Q100 262 84 206 Q92 176 122 190 L158 232 L170 214 L170 58 Q194 22 220 58 L222 176 Q244 148 268 178 Q292 160 310 192 Q342 184 346 222 L330 306 L318 424 Z';
	return rub(hand, W, 13, 10) + line(hand, W, 17) + line('M152 336 H322 M152 362 H320', B, 12)
		+ line('M222 180 L222 226 M268 184 L266 230 M310 196 L306 238', W, 11)
		+ line('M66 60 L108 96 M196 2 L196 14 M330 60 L290 98 M36 140 L78 150 M366 140 L326 152', Y, 15);
})();
const sun = (() => {
	let rays = '';
	for (let k = 0; k < 12; k++) {
		const a = k * Math.PI / 6 + 0.1, far = k % 2 ? 196 : 168;
		rays += `M${224 + 122 * Math.cos(a)} ${224 + 122 * Math.sin(a)} L${224 + far * Math.cos(a)} ${224 + far * Math.sin(a)} `;
	}
	return rub(disc(224, 224, 92), Y, 13) + ring(224, 224, 94, Y, 17) + line(rays, O, 16)
		+ line('M192 200 v14 M256 200 v14 M184 242 Q224 284 264 242', W, 13);
})();
const house = rub('M90 210 L224 88 L360 210 Z', P) + line('M90 210 L224 88 L360 210 Z', P, 17) + line(box(116, 210, 220, 176), W, 16)
	+ rub(box(196, 290, 58, 96), G) + line(box(196, 290, 58, 96), G, 13) + line(box(138, 238, 44, 42), B, 12) + line(box(270, 238, 44, 42), B, 12)
	+ line('M292 126 v-52 h34 v82', W, 13) + line('M312 56 q-22 -16 2 -30 q24 -10 10 -24', W, 11) + line('M40 392 H410', G, 15);
const flower = (() => {
	let s = '';
	for (let k = 0; k < 6; k++) {
		const a = k * Math.PI / 3, x = 224 + 66 * Math.cos(a), y = 150 + 66 * Math.sin(a);
		s += rub(disc(x, y, 36), k % 2 ? P : V, 12) + ring(x, y, 38, k % 2 ? P : V, 14);
	}
	return s + rub(disc(224, 150, 28), Y, 10) + ring(224, 150, 28, Y, 14) + line('M224 254 Q214 340 226 424', G, 17)
		+ line('M222 352 Q150 344 128 288 Q206 286 222 352 M224 388 Q296 384 322 326 Q246 326 224 388', G, 14);
})();
const cat = rub('M120 200 L112 88 L180 138 H268 L336 88 L328 200 Q336 290 224 300 Q112 290 120 200 Z', O)
	+ line('M120 200 L112 88 L180 138 H268 L336 88 L328 200 Q336 290 224 300 Q112 290 120 200 Z', O, 17)
	+ line('M178 194 v18 M270 194 v18 M212 236 h24 l-12 14 Z M224 250 q-14 24 -34 12 M224 250 q14 24 34 12', W, 13)
	+ line('M60 222 L128 230 M56 262 L130 252 M388 222 L320 230 M392 262 L318 252', W, 10)
	+ line('M150 296 Q126 396 162 408 H286 Q322 396 298 296 M296 380 Q388 392 376 318', O, 16);
const hopscotch = (() => {
	const at = [[184, 356], [184, 276], [144, 196], [224, 196], [184, 116]], tint = [W, B, P, G, V];
	let s = '';
	at.forEach(([x, y], k) => { s += line(box(x, y, 80, 80), tint[k], 14); });
	const digits = ['M218 380 l10 -8 v48', 'M208 304 q16 -20 32 0 q2 14 -32 38 h36', 'M170 220 h30 l-18 18 q24 2 16 22 q-14 14 -32 0', 'M270 258 v-46 l-26 32 h38', 'M242 138 h-28 l-2 22 q34 -8 30 16 q-10 18 -32 6'];
	digits.forEach((d) => { s += line(d, W, 11); });
	return s + rub('M152 116 Q152 22 224 22 Q296 22 296 116 Z', Y) + line('M152 116 Q152 22 224 22 Q296 22 296 116 Z', Y, 15);
})();
const rainbow = [[188, P], [160, O], [132, Y], [104, G], [76, B]].map(([r, c]) => line(`M${224 - r} 320 A${r} ${r} 0 0 1 ${224 + r} 320`, c, 21)).join('')
	+ line('M18 334 q-8 -34 28 -34 q14 -30 44 -10 q38 -6 34 34 q-6 20 -34 18 h-46 q-24 2 -26 -8', W, 14)
	+ line('M316 334 q-8 -34 28 -34 q14 -30 44 -10 q38 -6 34 34 q-6 20 -34 18 h-46 q-24 2 -26 -8', W, 14);
const flying = line('M168 206 L262 262 M180 214 L112 268 M192 220 L224 134 M262 262 L330 218 M262 262 L286 346', W, 17)
	+ ring(130, 164, 54, W, 16) + line('M110 148 v12 M144 144 v12 M98 186 q16 -16 30 -2 q12 -18 32 -6', W, 12)
	+ rub('M182 82 L210 22 Q260 6 278 56 L276 112 Z', B, 11) + line('M182 82 L210 22 Q260 6 278 56 L276 112 Z M152 70 Q216 118 312 126', B, 15)
	+ line('M330 330 q32 -12 54 12 M318 372 q32 -12 54 12 M300 414 q32 -12 54 12', Y, 14)
	+ rub(box(346, 176, 74, 54), O) + line(box(346, 176, 74, 54), O, 14) + line('M366 176 v-16 h34 v16', O, 11);

// In the Artist's hand: firm lines, and only what is rubbed in between them is grainy.
const waving = (() => {
	const cream = '#fbf8ee', pink = '#ff74a5', blue = '#54b0f7', yellow = '#ffdd4c';
	const hand = 'M150 400 L148 322 Q96 290 58 238 Q44 206 78 198 Q104 200 144 240 L108 112 Q108 76 140 82 Q158 90 166 120 L190 204 L192 62 Q204 30 232 44 Q244 54 244 80 L244 202 L284 82 Q302 56 326 74 Q334 88 328 112 L298 220 L354 142 Q378 128 392 150 Q394 166 382 186 L324 304 L314 400 Z';
	let rubbed = '';
	for (let x = -CELL; x < CELL; x += 40) rubbed += `M${x} -40 L${x + 330} ${CELL} `;
	return `<g transform="translate(224 226) rotate(8) scale(1.08) translate(-224 -222)"><clipPath id="hand"><path d="${hand}"/></clipPath>`
		+ `<g filter="url(#f)" clip-path="url(#hand)"><path d="${rubbed}" stroke="${cream}" stroke-width="25"/></g><g filter="url(#b)">`
		+ line(hand, cream, 24) + line('M146 366 H318', pink, 21) + line('M190 252 L195 300 M232 246 L232 296 M272 256 L265 302', blue, 13)
		+ '</g></g><g filter="url(#b)">' + line('M42 128 Q22 88 44 44 M82 108 Q70 80 86 50 M424 262 Q442 224 428 184', yellow, 17) + '</g>';
})();

(async () => {
	const alone = process.argv[3] === 'wave';
	const cells = [glove, sun, house, flower, cat, hopscotch, rainbow, flying];
	const size = alone ? [CELL, CELL] : [CELL * 4, CELL * 2];
	const svg = alone ? waving : cells.map((c, k) => `<g transform="translate(${k % 4 * CELL} ${Math.floor(k / 4) * CELL}) translate(${CELL * 0.05} ${CELL * 0.05}) scale(.9)">${c}</g>`).join('');
	const browser = await chromium.launch();
	const page = await browser.newPage({ viewport: { width: size[0], height: size[1] } });
	await page.setContent(`<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="${size[0]}" height="${size[1]}">
<filter id="f" x="0" y="0" width="100%" height="100%" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
<feTurbulence type="fractalNoise" baseFrequency=".018" numOctaves="2" seed="4" result="bend"/>
<feDisplacementMap in="SourceGraphic" in2="bend" scale="16" xChannelSelector="R" yChannelSelector="G" result="bent"/>
<feTurbulence type="fractalNoise" baseFrequency=".34" numOctaves="3" seed="9" result="grit"/>
<feColorMatrix in="grit" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  5.5 0 0 0 -1.7" result="road"/>
<feComposite in="bent" in2="road" operator="in"/></filter>
<filter id="b" x="0" y="0" width="100%" height="100%" filterUnits="userSpaceOnUse">
<feTurbulence type="fractalNoise" baseFrequency=".018" numOctaves="2" seed="4" result="bend"/>
<feDisplacementMap in="SourceGraphic" in2="bend" scale="16" xChannelSelector="R" yChannelSelector="G"/></filter>
<g ${alone ? '' : 'filter="url(#f)"'} fill="none" stroke-linecap="round" stroke-linejoin="round">${svg}</g></svg></body>`);
	await page.screenshot({ path: process.argv[2], omitBackground: true });
	await browser.close();
})();
