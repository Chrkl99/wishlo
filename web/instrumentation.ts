// Serverfehler (Seiten, Server-Komponenten) an Sentry melden – nur mit DSN.
import { reportError } from "@/lib/sentry";

export async function onRequestError(error: unknown, _request: unknown, context: { routeType?: string }) {
  await reportError(error, { route_type: context?.routeType ?? "unknown", side: "server" });
}
