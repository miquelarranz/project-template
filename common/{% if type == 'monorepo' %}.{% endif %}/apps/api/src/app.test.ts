import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import { createApp } from "./app";
import { createNoteService } from "./services/notes";
import { MemoryNoteStore } from "./store/note-store.memory";

const app = () => createApp(createNoteService(new MemoryNoteStore()));
const post = (a: ReturnType<typeof app>, body: unknown) =>
  a.request("/notes", {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(body),
  });

describe("api", () => {
  it("answers GET /health with 200", async () => {
    const res = await app().request("/health");
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ status: "ok" });
  });

  it("creates and lists a note, normalizing the title", async () => {
    const a = app();
    const created = await post(a, { title: "  hello   world " });
    expect(created.status).toBe(201);
    expect(await created.json()).toMatchObject({ title: "hello world" });
    const list = await (await a.request("/notes")).json();
    expect(list).toHaveLength(1);
  });

  it("answers 400 naming the field when the body is invalid", async () => {
    const res = await post(app(), { title: "" });
    expect(res.status).toBe(400);
    const body = (await res.json()) as {
      error: string;
      message: string;
      issues: { field: string }[];
    };
    expect(body.error).toBe("invalid_request");
    expect(body.issues[0]?.field).toBe("title");
    expect(body.message).toContain("title");
  });

  it("answers 400 for a body that is not JSON", async () => {
    const res = await app().request("/notes", { method: "POST", body: "nope" });
    expect(res.status).toBe(400);
  });
});

describe("web app", () => {
  const dir = mkdtempSync(join(tmpdir(), "web-"));
  writeFileSync(join(dir, "index.html"), "<html>home</html>");
  const webApp = () => createApp(createNoteService(new MemoryNoteStore()), { webRoot: dir });

  it("serves the entry page and keeps the API routes", async () => {
    const a = webApp();
    expect(await (await a.request("/")).text()).toContain("home");
    expect(await (await a.request("/some/page")).text()).toContain("home");
    expect(await (await a.request("/health")).json()).toEqual({ status: "ok" });
  });
});
