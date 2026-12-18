import { serve } from "@hono/node-server";
import { createMcpApp } from "./app";

const apiUrl = process.env.API_URL ?? "http://localhost:3000";
const port = Number(process.env.MCP_PORT ?? 3001);

const server = serve({ fetch: createMcpApp(apiUrl).fetch, port }, (info) => {
  console.log(`mcp listening on :${info.port}, API at ${apiUrl}`);
});

for (const signal of ["SIGINT", "SIGTERM"] as const) {
  process.on(signal, () => {
    server.close();
    process.exit(0);
  });
}
