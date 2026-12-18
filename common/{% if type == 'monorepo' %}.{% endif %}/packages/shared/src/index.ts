import { z } from "zod";

/** The body of `POST /notes`. The API validates with this; clients can reuse it. */
export const createNoteSchema = z.object({
  title: z.string().trim().min(1, "title is required").max(200),
});
export type CreateNote = z.infer<typeof createNoteSchema>;

export const noteSchema = z.object({
  id: z.string(),
  title: z.string(),
  createdAt: z.string(),
});
export type Note = z.infer<typeof noteSchema>;
