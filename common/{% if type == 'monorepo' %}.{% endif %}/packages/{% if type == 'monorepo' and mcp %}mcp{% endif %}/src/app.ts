import { WebStandardStreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/webStandardStreamableHttp.js";
import { Hono } from "hono";
import { createMcpServer, type Fetch } from "./tools";

/** `POST /mcp` is the MCP endpoint (stateless streamable HTTP, JSON responses). */
export function createMcpApp(apiUrl: string, fetchFn?: Fetch): Hono {
  const app = new Hono();
  app.get("/health", (c) => c.json({ status: "ok" }));
  app.all("/mcp", async (c) => {
    const server = createMcpServer(apiUrl, fetchFn);
    const transport = new WebStandardStreamableHTTPServerTransport({
      sessionIdGenerator: undefined,
      enableJsonResponse: true,
    });
    await server.connect(transport);
    return transport.handleRequest(c.req.raw);
  });
  return app;
}
