import { serveStatic } from "@hono/node-server/serve-static";
import { Hono } from "hono";
import { notesRoutes } from "./handlers/notes";
import type { NoteService } from "./services/notes";

export interface AppOptions {
  /** Folder with the built web app (relative to the working directory). Omit to serve no UI. */
  webRoot?: string;
}

export function createApp(notes: NoteService, options: AppOptions = {}): Hono {
  const app = new Hono();
  app.get("/health", (c) => c.json({ status: "ok" }));
  app.route("/notes", notesRoutes(notes));
  if (options.webRoot) {
    const root = options.webRoot;
    app.use("*", serveStatic({ root }));
    // Single-page app: any other GET returns the entry page.
    app.get("*", serveStatic({ root, path: "index.html" }));
  }
  app.notFound((c) => c.json({ error: "not_found", message: "not found" }, 404));
  app.onError((err, c) => {
    console.error(err);
    return c.json({ error: "internal", message: "internal error" }, 500);
  });
  return app;
}
