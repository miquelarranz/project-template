import { useEffect, useState } from "react";

type Status = "loading" | "ok" | "error";

/** Calls the API's health endpoint and shows the result. */
export function Home() {
  const [status, setStatus] = useState<Status>("loading");

  useEffect(() => {
    let active = true;
    fetch("/health")
      .then((res) => {
        if (!res.ok) throw new Error(`health returned ${res.status}`);
        return res.json() as Promise<{ status: string }>;
      })
      .then((body) => active && setStatus(body.status === "ok" ? "ok" : "error"))
      .catch(() => active && setStatus("error"));
    return () => {
      active = false;
    };
  }, []);

  return (
    <main>
      <h1>Hello</h1>
      {status === "loading" && <p>Checking the API…</p>}
      {status === "ok" && <p>API is up.</p>}
      {status === "error" && <p role="alert">Cannot reach the API.</p>}
    </main>
  );
}
