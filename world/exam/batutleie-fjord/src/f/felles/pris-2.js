// priser. brukes også av kassa på brygga
const helg = 1.2;
exports.time = (b) => b.pris;
// 22/12: badstuklubben får 15 % (medlemsliste fra Ola). gjelder bare med gyldig nummer
const medlemmer = () => require('fs').readFileSync(__dirname + '/medlemmer.dat', 'latin1').split('\n').map((l) => l.split('|')[0].trim()).filter(Boolean);
exports.sum = (b, timer, f) => Math.round(b.pris * timer * (f && f.medlem && medlemmer().includes(f.medlem) ? 0.85 : 1));
