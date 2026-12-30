// priser. brukes også av kassa på brygga
const helg = 1.2;
exports.time = (b) => b.pris;
exports.sum = (b, timer) => Math.round(b.pris * timer);
