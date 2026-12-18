import postgres from "postgres";
import { describe, expect, it } from "vitest";
import { createDb } from "./db/client";
import { runMigrations } from "./migrate";
import { PgNoteStore } from "./store/note-store.pg";

const url = process.env.DATABASE_URL;

// Runs only with a database (CI provides one); skipped locally otherwise.
describe.skipIf(!url)("postgres", () => {
  it("migrates (twice, safely) and stores a note", async () => {
    const sql = postgres(url as string);
    await sql`drop schema if exists drizzle cascade`;
    await sql`drop table if exists notes`;
    await sql.end();

    await runMigrations(url as string);
    await runMigrations(url as string);

    const { db, close } = createDb(url as string);
    try {
      const store = new PgNoteStore(db);
      await store.create({ id: "1", title: "hi", createdAt: new Date().toISOString() });
      expect(await store.list()).toHaveLength(1);
    } finally {
      await close();
    }
  });
});
