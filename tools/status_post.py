SCRIPT = """
const boardFetch = async (path, options) => {
  const request = {...options, mode:"same-origin", redirect:"error"};
  try {
    let reply = await fetch(path, request);
    if (reply.status === 403 && reply.headers.get("X-Board-Error") === "expired-page") {
      const current = await fetch("/", {mode:"same-origin", redirect:"error", cache:"no-store"});
      if (!current.ok) return reply;
      const meta = 'meta[name="page-token"]';
      const next = new DOMParser().parseFromString(await current.text(), "text/html").querySelector(meta)?.content;
      const body = JSON.parse(request.body);
      if (!next || next === body.token) return reply;
      document.querySelector(meta).content = next;
      request.body = JSON.stringify({...body, token:next});
      reply = await fetch(path, request);
    }
    if (!reply.ok && !reply.headers.get("Content-Type")?.startsWith("text/plain"))
      return new Response("The board refused this request. Keep your draft and check the board address.", {status:reply.status});
    return reply;
  } catch {
    return new Response("Connection lost. Check the board before sending again.", {status:503});
  }
};
"""
