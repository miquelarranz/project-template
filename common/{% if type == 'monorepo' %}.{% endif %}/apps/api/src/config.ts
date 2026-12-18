export interface Config {
  PORT: number;
  DATABASE_URL: string;
}

export function loadConfig(env: Record<string, string | undefined> = process.env): Config {
  const DATABASE_URL = env.DATABASE_URL;
  if (!DATABASE_URL) throw new Error("DATABASE_URL is required");
  return { PORT: Number(env.PORT ?? 3000), DATABASE_URL };
}
