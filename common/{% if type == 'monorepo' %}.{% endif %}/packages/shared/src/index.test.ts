import { describe, expect, it } from "vitest";
import { createNoteSchema } from "./index";

describe("createNoteSchema", () => {
  it("accepts a title and trims it", () => {
    expect(createNoteSchema.parse({ title: "  hello " })).toEqual({ title: "hello" });
  });

  it("rejects a missing title, naming the field", () => {
    const result = createNoteSchema.safeParse({});
    expect(result.success).toBe(false);
    expect(result.error?.issues[0]?.path).toEqual(["title"]);
  });
});
