import { cleanup, render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { Home } from "./home";

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
});

describe("Home", () => {
  it("shows the API as up when /health is ok", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(Response.json({ status: "ok" })));
    render(<Home />);
    expect(await screen.findByText("API is up.")).toBeTruthy();
  });

  it("shows an error when the API is unreachable", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("network")));
    render(<Home />);
    expect((await screen.findByRole("alert")).textContent).toBe("Cannot reach the API.");
  });

  it("shows an error when the API answers with a failure", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(new Response("boom", { status: 500 })));
    render(<Home />);
    expect(await screen.findByRole("alert")).toBeTruthy();
  });
});
