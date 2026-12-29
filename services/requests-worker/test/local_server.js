// The Worker on a local port over an in-memory D1 (test/d1_sqlite.js) and R2 (test/r2_memory.js), for tools/finds.py pull without wrangler:
//   node test/local_server.js [PORT]      (ADMIN_TOKEN and TOKEN_SECRET from the environment, else "local-admin"/"local-secret")
// `wrangler dev` runs the same Worker on real local D1 once wrangler is installed (README.md).
import { createServer } from "node:http";
import worker from "../src/index.js";
import { LocalD1 } from "./d1_sqlite.js";
import { MemoryR2 } from "./r2_memory.js";

const env = { DB: new LocalD1(), PICTURES: new MemoryR2(), TOKEN_SECRET: process.env.TOKEN_SECRET || "local-secret",
  ADMIN_TOKEN: process.env.ADMIN_TOKEN || "local-admin", MAX_PER_HOUR: "60", MAX_PER_DAY: "300",
  MAX_REQUESTS_PER_HOUR: "200", MAX_REQUESTS_PER_DAY: "1000", MAX_REGISTER_PER_DAY: "50",
  MAX_INSTALLS_PER_DAY: "200", MAX_RECORDS_PER_DAY: "5000" };
const port = Number(process.argv[2] || 8787);

createServer(async (req, res) => {
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  const body = ["GET", "HEAD"].includes(req.method) ? undefined : Buffer.concat(chunks);
  const response = await worker.fetch(new Request(`http://127.0.0.1:${port}${req.url}`,
    { method: req.method, headers: req.headers, body }), env);
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
}).listen(port, "127.0.0.1", () => console.log(`LISTENING http://127.0.0.1:${port}`));
