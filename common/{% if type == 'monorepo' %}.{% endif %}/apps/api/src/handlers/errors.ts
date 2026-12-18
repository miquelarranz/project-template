import type { ZodError } from "zod";

/** Every error body is `{ error, message }`; validation errors also list the failing fields. */
export function validationError(err: ZodError) {
  const issues = err.issues.map((i) => ({ field: i.path.join("."), message: i.message }));
  const message = issues.map((i) => `${i.field}: ${i.message}`).join("; ");
  return { error: "invalid_request", message, issues };
}
