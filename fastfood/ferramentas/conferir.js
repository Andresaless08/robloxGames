// Confere se um script do Studio está igual ao arquivo: node ferramentas/conferir.js <arquivo>
// Mostra "numero bytes"; o trecho Luau equivalente está em .claude/agents/artista-3d.md.
const fs = require("fs");
const s = fs.readFileSync(process.argv[2], "utf8").replace(/^\uFEFF/, "").replace(/\r\n/g, "\n").replace(/\s+$/, "");
let h = 0;
for (const b of Buffer.from(s, "utf8")) h = (h * 31 + b) % 1000000007;
console.log(h, Buffer.byteLength(s));
