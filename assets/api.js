// assets/api.js
window.API = {
  base: localStorage.getItem('API_BASE') || 'https://duniamu.my.id',
  token: () => localStorage.getItem('token') || '',
  async req(path, opts = {}) {
    const url = this.base + path;
    const headers = Object.assign({
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ' + this.token()
    }, opts.headers || {});
    try {
      const r = await fetch(url, Object.assign({}, opts, { headers }));
      const text = await r.text();
      let data; try { data = JSON.parse(text); } catch { data = { raw: text }; }
      if (!r.ok) throw new Error(data.error || data.message || ('HTTP ' + r.status));
      return data;
    } catch (e) {
      if (window.Toast && Toast.err) Toast.err('API Error: ' + e.message);
      throw e;
    }
  },
  get(p) { return this.req(p); },
  post(p, b) { return this.req(p, { method: 'POST', body: JSON.stringify(b) }); },
  put(p, b) { return this.req(p, { method: 'PUT', body: JSON.stringify(b) }); },
  del(p) { return this.req(p, { method: 'DELETE' }); }
};