interface Env {
  YNAB_CLIENT_ID: string;
  YNAB_CLIENT_SECRET: string;
}

const REDIRECT_URI = "youneedachart://oauth";

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(request.url);
    if (request.method !== "POST") return new Response("Not found", { status: 404 });

    const input = (await request.json().catch(() => null)) as Record<string, string> | null;
    if (!input) return new Response("Bad request", { status: 400 });

    const body = new URLSearchParams({
      client_id: env.YNAB_CLIENT_ID,
      client_secret: env.YNAB_CLIENT_SECRET,
    });

    if (pathname === "/token" && input.code && input.code_verifier) {
      body.set("grant_type", "authorization_code");
      body.set("code", input.code);
      body.set("code_verifier", input.code_verifier);
      body.set("redirect_uri", REDIRECT_URI);
    } else if (pathname === "/refresh" && input.refresh_token) {
      body.set("grant_type", "refresh_token");
      body.set("refresh_token", input.refresh_token);
    } else {
      return new Response("Bad request", { status: 400 });
    }

    const res = await fetch("https://app.ynab.com/oauth/token", { method: "POST", body });
    return new Response(res.body, {
      status: res.status,
      headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
    });
  },
};