// biome-ignore-all lint/suspicious/noExplicitAny: JSON-RPC replies are untyped in tests
import { describe, expect, it } from "vitest";
import { createMcpApp } from "./app";

const notes = [{ id: "1", title: "hello", createdAt: "2026-01-01T00:00:00.000Z" }];
const okFetch = async () => Response.json(notes);

const rpc = (app: ReturnType<typeof createMcpApp>, method: string, params: object = {}) =>
  app.request("/mcp", {
    method: "POST",
    headers: { "content-type": "application/json", accept: "application/json, text/event-stream" },
    body: JSON.stringify({ jsonrpc: "2.0", id: 1, method, params }),
  });

describe("mcp endpoint", () => {
  it("lists its example tool", async () => {
    const res = await rpc(createMcpApp("http://api", okFetch), "tools/list");
    expect(res.status).toBe(200);
    const body = (await res.json()) as any;
    expect(body.result.tools.map((t: { name: string }) => t.name)).toEqual(["list_notes"]);
  });

  it("calls the tool against the API", async () => {
    const res = await rpc(createMcpApp("http://api", okFetch), "tools/call", {
      name: "list_notes",
      arguments: {},
    });
    const body = (await res.json()) as any;
    expect(JSON.parse(body.result.content[0].text)).toEqual(notes);
  });

  it("returns a tool error when the API fails", async () => {
    const failing = async () => new Response("boom", { status: 500 });
    const res = await rpc(createMcpApp("http://api", failing), "tools/call", {
      name: "list_notes",
      arguments: {},
    });
    const body = (await res.json()) as any;
    expect(body.result.isError).toBe(true);
    expect(body.result.content[0].text).toContain("500");
  });

  it("answers GET /health", async () => {
    const res = await createMcpApp("http://api").request("/health");
    expect(res.status).toBe(200);
  });
});
