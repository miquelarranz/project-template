import { Hono } from "hono";
import { notesRoutes } from "./handlers/notes";
import type { NoteService } from "./services/notes";

export function createApp(notes: NoteService): Hono {
  const app = new Hono();
  app.get("/health", (c) => c.json({ status: "ok" }));
  app.route("/notes", notesRoutes(notes));
  app.notFound((c) => c.json({ error: "not_found", message: "not found" }, 404));
  app.onError((err, c) => {
    console.error(err);
    return c.json({ error: "internal", message: "internal error" }, 500);
  });
  return app;
}
