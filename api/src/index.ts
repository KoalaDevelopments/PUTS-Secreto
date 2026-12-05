import { Hono } from "hono";
import { cors } from "hono/cors";
import type { AppEnv } from "./env";
import { ApiError } from "./errors";
import { admin } from "./routes/admin";
import { me } from "./routes/me";
import { publicRoutes } from "./routes/public";
import { wellKnown } from "./wellknown";

const app = new Hono<AppEnv>();

// The admin panel runs in a browser on localhost, so /admin needs CORS. The mobile app doesn't.
app.use("/admin/*", async (c, next) => {
  const origins = c.env.ADMIN_ORIGINS.split(",").map((s) => s.trim()).filter(Boolean);
  return cors({ origin: origins, allowHeaders: ["Authorization", "Content-Type"], maxAge: 600 })(c, next);
});

app.get("/health", (c) => c.json({ ok: true }));
app.route("/admin", admin);
app.route("/public", publicRoutes);
app.route("/me", me);
app.route("/", wellKnown);

app.notFound((c) => c.json({ error: { code: "not_found", message: "Rota não encontrada." } }, 404));

app.onError((err, c) => {
  if (err instanceof ApiError) {
    return c.json(
      { error: { code: err.code, message: err.message, ...(err.details ? { details: err.details } : {}) } },
      err.status,
    );
  }
  console.error(err);
  return c.json({ error: { code: "internal_error", message: "Erro interno." } }, 500);
});

export default app;
