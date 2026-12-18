import react from "@vitejs/plugin-react";
import { defineConfig } from "vitest/config";

// In dev the web app runs on :5173 and forwards API calls to the API on :3000.
// In production the API process serves the built files, so the same paths just work.
const api = process.env.API_URL ?? "http://localhost:3000";

export default defineConfig({
  plugins: [react()],
  server: { proxy: { "/health": api, "/notes": api } },
  test: { environment: "jsdom" },
});
