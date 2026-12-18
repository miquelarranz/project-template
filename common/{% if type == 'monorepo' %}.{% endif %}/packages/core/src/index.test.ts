import { describe, expect, it } from "vitest";
import { normalizeTitle } from "./index";

describe("normalizeTitle", () => {
  it("trims and collapses whitespace", () => {
    expect(normalizeTitle("  a   b \n c ")).toBe("a b c");
  });
});
