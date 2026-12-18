import { serve } from "@hono/node-server";
import { createApp } from "./app";
import { loadConfig } from "./config";
import { createDb } from "./db/client";
import { createNoteService } from "./services/notes";
import { PgNoteStore } from "./store/note-store.pg";

const config = loadConfig();
const { db, close } = createDb(config.DATABASE_URL);
const app = createApp(createNoteService(new PgNoteStore(db)));

const server = serve({ fetch: app.fetch, port: config.PORT }, (info) => {
  console.log(`api listening on :${info.port}`);
});

for (const signal of ["SIGINT", "SIGTERM"] as const) {
  process.on(signal, () => {
    server.close();
    void close().finally(() => process.exit(0));
  });
}
