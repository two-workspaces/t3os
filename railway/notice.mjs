import { createServer } from "node:http";
const msg = `t3os could not start: it needs 1 GB of memory and this service has about ${process.env.MB} MB (Railway's Free plan allows 0.5 GB).

Below 1 GB the T3 server is killed for memory as it starts, over and over. Use the Hobby plan or higher, set the memory limit in the service settings to 2 GB or more (agents and Chrome need it), then redeploy. Your data on the volume is untouched.
`;
createServer((q, r) => {
  if (q.url === "/healthcheck") return r.end("ok");
  r.writeHead(503, { "content-type": "text/plain; charset=utf-8" });
  r.end(msg);
}).listen(+process.env.PORT, "::");
