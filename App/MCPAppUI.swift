import Foundation

/// Zero-dependency SEP-1865 MCP App live dashboard (`ui://gemini-worker/panel.html`).
/// Renders worker health, usage quota bars, active queue / recent jobs, and safe 2-step controls
/// inside Antigravity or any SEP-1865 MCP App-compatible host without external runtime dependencies.
enum MCPAppUI {
  static let panelURI = "ui://gemini-worker/panel.html"
  static let cardURI = "ui://gemini-worker/card.html"
  static let mimeType = "text/html;profile=mcp-app"
  static let protocolVersion = "2026-01-26"

  static let resourceMeta: [String: Any] = [
    "ui": ["prefersBorder": false]
  ]

  static let cardResourceMeta: [String: Any] = [
    "ui": ["prefersBorder": false],
    "com.google.antigravity/ui": ["scrollable": false],
  ]

  static let resourceDefinition: [String: Any] = [
    "uri": panelURI,
    "name": "Gemini Worker Live Panel",
    "description":
      "Live macOS Gemini Worker queue monitor, rolling 5h/weekly usage bars, recent job history, and explicit 2-step UI blocker recovery.",
    "mimeType": mimeType,
    "_meta": resourceMeta,
  ]

  static let cardResourceDefinition: [String: Any] = [
    "uri": cardURI,
    "name": "Gemini Worker Live Card",
    "description":
      "Compact live inline Gemini Worker progress, 4-skin switcher, awaiting-question notice, and answer card (SEP-1865 MCP App).",
    "mimeType": mimeType,
    "_meta": cardResourceMeta,
  ]

  static let entrypointMeta: [String: Any] = [
    "ui": ["resourceUri": panelURI],
    "com.google.antigravity/ui": [
      "entrypoints": [
        ["type": "aux_pane", "title": "Gemini Worker"],
        ["type": "global", "title": "Gemini Worker"],
      ]
    ],
  ]

  static let panelMeta: [String: Any] = [
    "ui": ["resourceUri": panelURI]
  ]

  static let inlineCardMeta: [String: Any] = [
    "ui": ["resourceUri": cardURI]
  ]

  static let appOnlyMeta: [String: Any] = [
    "ui": ["visibility": ["app"]]
  ]

  static func readResource(
    uri: String,
    version: String,
    initialSkin: String = GeminiWorkerCardSkin.defaultSkin
  ) -> [String: Any]? {
    switch uri {
    case panelURI:
      return [
        "contents": [
          [
            "uri": panelURI,
            "mimeType": mimeType,
            "text": renderHTML(version: version),
            "_meta": resourceMeta,
          ]
        ]
      ]
    case cardURI:
      return [
        "contents": [
          [
            "uri": cardURI,
            "mimeType": mimeType,
            "text": renderInlineCardHTML(
              version: version,
              initialSkin: initialSkin,
              initialPayloadJSON: nil
            ),
            "_meta": cardResourceMeta,
          ]
        ]
      ]
    default:
      return nil
    }
  }

  private static func escapeHTML(_ raw: String) -> String {
    raw
      .replacingOccurrences(of: "&", with: "&amp;")
      .replacingOccurrences(of: "<", with: "&lt;")
      .replacingOccurrences(of: ">", with: "&gt;")
      .replacingOccurrences(of: "\"", with: "&quot;")
  }

  private static func escapeJSString(_ value: String) -> String {
    value
      .replacingOccurrences(of: "\\", with: "\\\\")
      .replacingOccurrences(of: "\"", with: "\\\"")
      .replacingOccurrences(of: "<", with: "\\u003c")
      .replacingOccurrences(of: ">", with: "\\u003e")
      .replacingOccurrences(of: "\n", with: "\\n")
      .replacingOccurrences(of: "\r", with: "\\r")
  }

  private static func safeScriptJSON(_ rawJSON: String) -> String {
    rawJSON
      .replacingOccurrences(of: "<", with: "\\u003c")
      .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
      .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
  }

  static func renderHTML(version: String) -> String {
    let safeVer = escapeHTML(version)
    return htmlTemplate.replacingOccurrences(of: "__WORKER_VERSION__", with: safeVer)
  }

  static func renderInlineCardHTML(
    version: String = "0.1.0",
    initialSkin: String = GeminiWorkerCardSkin.defaultSkin,
    initialPayloadJSON: String? = nil
  ) -> String {
    let safeVer = escapeJSString(version)
    let skin = GeminiWorkerCardSkin.normalize(initialSkin)
    var lines = [
      "window.__GW_VERSION__ = \"\(safeVer)\";",
      "window.__GW_INITIAL_SKIN__ = \"\(skin)\";",
    ]
    if let raw = initialPayloadJSON?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
      lines.append("window.__GW_INITIAL_DATA__ = \(safeScriptJSON(raw));")
    }
    return cardTemplate
      .replacingOccurrences(of: "<html lang=\"zh-CN\">", with: "<html lang=\"zh-CN\" data-skin=\"\(skin)\">")
      .replacingOccurrences(of: "/*__GW_INITIAL_SKIN__*/", with: skin)
      .replacingOccurrences(of: "/*__GW_CARD_BOOTSTRAP__*/", with: lines.joined(separator: "\n"))
  }

  private static let htmlTemplate = ###"""
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>Gemini Worker</title>
<style>
  :root {
    --bg: var(--color-background-primary, #ffffff);
    --bg-card: var(--color-background-secondary, #f6f7f9);
    --bg-subtle: var(--color-background-tertiary, #eef0f4);
    --fg: var(--color-text-primary, #17191c);
    --fg-muted: var(--color-text-secondary, #5a6270);
    --fg-faint: var(--color-text-tertiary, #7a8394);
    --border: var(--color-border-primary, #dfe3ea);
    --border-subtle: var(--color-border-secondary, #eceff4);
    --accent: var(--color-ring-primary, #2563eb);
    --ok-bg: var(--color-background-success, #e8f7ee);
    --ok-fg: var(--color-text-success, #157347);
    --warn-bg: var(--color-background-warning, #fef3c7);
    --warn-fg: var(--color-text-warning, #92400e);
    --err-bg: var(--color-background-danger, #fee2e2);
    --err-fg: var(--color-text-danger, #b91c1c);
    --info-bg: var(--color-background-info, #e0edff);
    --info-fg: var(--color-text-info, #1d4ed8);
    --font: var(--font-sans, -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", sans-serif);
    --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    --radius: 12px;
  }
  @media (prefers-color-scheme: dark) {
    :root:not([data-theme="light"]) {
      --bg: var(--color-background-primary, #14161a);
      --bg-card: var(--color-background-secondary, #1c1f26);
      --bg-subtle: var(--color-background-tertiary, #252932);
      --fg: var(--color-text-primary, #f1f3f7);
      --fg-muted: var(--color-text-secondary, #9aa3b2);
      --fg-faint: var(--color-text-tertiary, #737c8c);
      --border: var(--color-border-primary, #2e3440);
      --border-subtle: var(--color-border-secondary, #242933);
      --accent: var(--color-ring-primary, #60a5fa);
      --ok-bg: var(--color-background-success, rgba(22, 163, 74, 0.18));
      --ok-fg: var(--color-text-success, #4ade80);
      --warn-bg: var(--color-background-warning, rgba(217, 119, 6, 0.2));
      --warn-fg: var(--color-text-warning, #fbbf24);
      --err-bg: var(--color-background-danger, rgba(220, 38, 38, 0.2));
      --err-fg: var(--color-text-danger, #f87171);
      --info-bg: var(--color-background-info, rgba(59, 130, 246, 0.2));
      --info-fg: var(--color-text-info, #93c5fd);
    }
  }
  :root[data-theme="dark"] {
    --bg: var(--color-background-primary, #14161a);
    --bg-card: var(--color-background-secondary, #1c1f26);
    --bg-subtle: var(--color-background-tertiary, #252932);
    --fg: var(--color-text-primary, #f1f3f7);
    --fg-muted: var(--color-text-secondary, #9aa3b2);
    --fg-faint: var(--color-text-tertiary, #737c8c);
    --border: var(--color-border-primary, #2e3440);
    --border-subtle: var(--color-border-secondary, #242933);
    --accent: var(--color-ring-primary, #60a5fa);
    --ok-bg: var(--color-background-success, rgba(22, 163, 74, 0.18));
    --ok-fg: var(--color-text-success, #4ade80);
    --warn-bg: var(--color-background-warning, rgba(217, 119, 6, 0.2));
    --warn-fg: var(--color-text-warning, #fbbf24);
    --err-bg: var(--color-background-danger, rgba(220, 38, 38, 0.2));
    --err-fg: var(--color-text-danger, #f87171);
    --info-bg: var(--color-background-info, rgba(59, 130, 246, 0.2));
    --info-fg: var(--color-text-info, #93c5fd);
  }
  * { box-sizing: border-box; }
  html, body {
    margin: 0;
    padding: 0;
    background: var(--bg);
    color: var(--fg);
    font-family: var(--font);
    font-size: 13px;
    line-height: 1.45;
  }
  .wrap {
    max-width: 560px;
    margin: 0 auto;
    padding: 12px;
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .card {
    background: var(--bg-card);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 11px 12px;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    flex-wrap: wrap;
  }
  .title {
    font-size: 14px;
    font-weight: 650;
    letter-spacing: -0.01em;
  }
  .section-title {
    font-size: 12px;
    font-weight: 600;
    color: var(--fg-muted);
    text-transform: uppercase;
    letter-spacing: 0.04em;
  }
  .muted { color: var(--fg-muted); font-size: 12px; }
  .faint { color: var(--fg-faint); font-size: 11px; }
  .mono { font-family: var(--mono); font-size: 11.5px; }
  .pill {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 2px 8px;
    border-radius: 999px;
    font-size: 11.5px;
    font-weight: 600;
    white-space: nowrap;
  }
  .pill.ok { background: var(--ok-bg); color: var(--ok-fg); }
  .pill.warn { background: var(--warn-bg); color: var(--warn-fg); }
  .pill.err { background: var(--err-bg); color: var(--err-fg); }
  .pill.info { background: var(--info-bg); color: var(--info-fg); }
  .pill.neutral { background: var(--bg-subtle); color: var(--fg-muted); }
  .metrics {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 8px;
  }
  .metric {
    background: var(--bg-subtle);
    border: 1px solid var(--border-subtle);
    border-radius: 9px;
    padding: 7px 9px;
  }
  .metric-val {
    font-size: 15px;
    font-weight: 650;
    line-height: 1.25;
  }
  .metric-lbl {
    font-size: 11px;
    color: var(--fg-muted);
  }
  .btn-row {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
  }
  button {
    appearance: none;
    border: 1px solid var(--border);
    background: var(--bg);
    color: var(--fg);
    border-radius: 8px;
    padding: 5px 10px;
    font-size: 12px;
    font-weight: 550;
    cursor: pointer;
    font-family: inherit;
  }
  button:hover:not(:disabled) { border-color: var(--accent); }
  button:disabled { opacity: 0.55; cursor: default; }
  button.primary { background: var(--accent); border-color: var(--accent); color: #ffffff; }
  button.danger { background: var(--err-bg); border-color: var(--err-fg); color: var(--err-fg); }
  button.sm { padding: 3px 8px; font-size: 11.5px; }
  .banner {
    border-radius: 10px;
    padding: 9px 11px;
    font-size: 12px;
    display: flex;
    flex-direction: column;
    gap: 7px;
  }
  .banner.warn { background: var(--warn-bg); color: var(--warn-fg); border: 1px solid var(--warn-fg); }
  .banner.err { background: var(--err-bg); color: var(--err-fg); border: 1px solid var(--err-fg); }
  .banner.info { background: var(--info-bg); color: var(--info-fg); border: 1px solid var(--info-fg); }
  .quota-row {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .bar-track {
    width: 100%;
    height: 7px;
    background: var(--bg-subtle);
    border-radius: 999px;
    overflow: hidden;
  }
  .bar-fill {
    height: 100%;
    border-radius: 999px;
    background: var(--accent);
    transition: width 0.2s ease;
  }
  .bar-fill.high { background: var(--warn-fg); }
  .bar-fill.crit { background: var(--err-fg); }
  .job-list {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .job-item {
    background: var(--bg);
    border: 1px solid var(--border-subtle);
    border-radius: 9px;
    padding: 7px 9px;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .kv {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
    font-size: 11.5px;
    color: var(--fg-muted);
  }
  .controls-grid {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 6px;
  }
  .field {
    display: flex;
    flex-direction: column;
    gap: 3px;
  }
  .field label {
    font-size: 11px;
    color: var(--fg-muted);
  }
  select, input[type="text"] {
    width: 100%;
    border: 1px solid var(--border);
    background: var(--bg);
    color: var(--fg);
    border-radius: 7px;
    padding: 4px 7px;
    font-size: 12px;
    font-family: inherit;
  }
  .q-box {
    margin-top: 4px;
    padding: 8px 9px;
    border-radius: 8px;
    background: var(--bg-subtle);
    border: 1px solid var(--border);
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .q-title {
    font-size: 12px;
    font-weight: 600;
    color: var(--fg);
  }
  .q-opts {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .q-opt-btn {
    text-align: left;
    white-space: normal;
    line-height: 1.35;
  }
  .q-custom {
    display: flex;
    gap: 6px;
    align-items: center;
  }
  .tip-bar {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 8px;
    padding: 7px 10px;
    border-radius: 9px;
    background: var(--bg-subtle);
    border: 1px solid var(--border-subtle);
    font-size: 11.5px;
    color: var(--fg-muted);
  }
  .foot {
    text-align: center;
    font-size: 11px;
    color: var(--fg-faint);
    padding: 2px 4px 6px;
  }
</style>
</head>
<body>
<div id="root" class="wrap"></div>
<script>
(() => {
  const PROTOCOL_VERSION = '2026-01-26';
  const APP_VERSION = '__WORKER_VERSION__';
  const RPC_TIMEOUT_MS = 20000;
  const root = document.getElementById('root');

  let lang = (navigator.language || '').toLowerCase().startsWith('zh') ? 'zh' : 'en';
  const t = (zh, en) => (lang === 'zh' ? zh : en);

  const idPrefix = (() => {
    try {
      const b = new Uint32Array(2);
      crypto.getRandomValues(b);
      return b[0].toString(36) + b[1].toString(36) + '-';
    } catch {
      return Math.random().toString(36).slice(2, 10) + '-';
    }
  })();

  let nextId = 1;
  let initialized = false;
  let disposed = false;
  let receivedInitialResult = false;
  let trustedHostOrigin = null;
  let pollTimer = null;
  let bootstrapTimer = null;
  let resizeObserver = null;
  const pendingRpc = new Map();

  const state = {
    loading: true,
    busy: false,
    autoRefresh: true,
    health: null,
    controls: null,
    usage: null,
    history: null,
    banner: null,
    confirmClearBlocker: false,
    confirmCancelJobId: null,
    customAnswers: {},
    showHygieneTip: true,
    lastUpdatedAt: null,
  };

  function el(tag, props, ...children) {
    const node = document.createElement(tag);
    if (props && typeof props === 'object') {
      for (const [k, v] of Object.entries(props)) {
        if (v === undefined || v === null || v === false) continue;
        if (k === 'class') node.className = v;
        else if (k === 'style' && typeof v === 'string') node.style.cssText = v;
        else if (k.startsWith('on') && typeof v === 'function') node.addEventListener(k.slice(2), v);
        else if (k === 'disabled') node.disabled = Boolean(v);
        else if (k === 'value') node.value = String(v);
        else node.setAttribute(k, String(v));
      }
    }
    for (const child of children.flat()) {
      if (child === null || child === undefined || child === false) continue;
      node.appendChild(typeof child === 'string' ? document.createTextNode(child) : child);
    }
    return node;
  }

  function postRpc(payload) {
    if (disposed || !window.parent) return;
    window.parent.postMessage(payload, trustedHostOrigin || '*');
  }

  function sendRequest(method, params) {
    return new Promise((resolve, reject) => {
      if (disposed) return reject(new Error('Panel disposed'));
      const id = idPrefix + String(nextId++);
      const timer = setTimeout(() => {
        pendingRpc.delete(id);
        reject(new Error('Host RPC timeout: ' + method));
      }, RPC_TIMEOUT_MS);
      pendingRpc.set(id, {
        resolve: (val) => { clearTimeout(timer); resolve(val); },
        reject: (err) => { clearTimeout(timer); reject(err); },
      });
      postRpc({ jsonrpc: '2.0', id, method, params: params || {} });
    });
  }

  function sendNotification(method, params) {
    postRpc({ jsonrpc: '2.0', method, params: params || {} });
  }

  function reportSize() {
    if (!initialized || disposed) return;
    const rect = document.documentElement.getBoundingClientRect();
    const height = Math.ceil(Math.max(document.body.scrollHeight, rect.height));
    const width = Math.ceil(rect.width);
    if (height > 0) sendNotification('ui/notifications/size-changed', { width, height });
  }

  function applyHostContext(ctx) {
    if (!ctx || typeof ctx !== 'object') return;
    if (ctx.theme === 'dark' || ctx.theme === 'light') {
      document.documentElement.setAttribute('data-theme', ctx.theme);
    }
    if (typeof ctx.locale === 'string' && ctx.locale.trim()) {
      const nextLang = ctx.locale.toLowerCase().startsWith('zh') ? 'zh' : 'en';
      if (nextLang !== lang) {
        lang = nextLang;
        render();
      }
    }
    const vars = ctx.styles && ctx.styles.variables;
    if (vars && typeof vars === 'object') {
      for (const [k, v] of Object.entries(vars)) {
        if (typeof k === 'string' && k.startsWith('--') && typeof v === 'string') {
          document.documentElement.style.setProperty(k, v);
        }
      }
    }
  }

  function extractPayload(res) {
    if (!res || typeof res !== 'object') return null;
    if (res.structuredContent && typeof res.structuredContent === 'object') {
      return res.structuredContent;
    }
    const first = Array.isArray(res.content) ? res.content[0] : null;
    if (first && typeof first.text === 'string') {
      try { return JSON.parse(first.text); } catch { return { raw_text: first.text }; }
    }
    return null;
  }

  function ingestPayload(payload) {
    if (!payload || typeof payload !== 'object') return;
    state.loading = false;
    state.lastUpdatedAt = new Date();
    if ('queue_preview' in payload || 'client_version' in payload) {
      state.health = payload;
      if (payload.usage && typeof payload.usage === 'object') {
        state.usage = payload.usage;
      }
      if ('mcp_tools' in payload || 'defaults' in payload) {
        state.controls = {
          paused: Boolean(payload.paused),
          max_running: payload.max_running,
          defaults: payload.defaults || (state.controls && state.controls.defaults) || {},
          available_models: payload.available_models || (state.controls && state.controls.available_models) || null,
          mcp_tools: payload.mcp_tools || (state.controls && state.controls.mcp_tools) || { generate_image: true },
        };
      }
    } else if ('mcp_tools' in payload && 'defaults' in payload) {
      state.controls = payload;
      if (state.health && typeof state.health === 'object') {
        state.health.paused = payload.paused;
        state.health.defaults = payload.defaults;
        state.health.mcp_tools = payload.mcp_tools;
        if (typeof payload.max_running === 'number') state.health.max_running = payload.max_running;
      }
    } else if ('items' in payload || 'summary' in payload || 'source' in payload) {
      state.usage = payload;
    } else if ('total_jobs' in payload || 'by_state' in payload) {
      state.history = payload;
    }
  }

  async function callTool(name, args, { silent = false } = {}) {
    if (!silent) {
      state.busy = true;
      state.banner = null;
      render();
    }
    try {
      const res = await sendRequest('tools/call', { name, arguments: args || {} });
      if (res && res.isError) {
        const msg = (res.content && res.content[0] && res.content[0].text) || t('操作失败', 'Operation failed');
        state.banner = { kind: 'err', text: msg };
      } else {
        const payload = extractPayload(res);
        ingestPayload(payload);
      }
      return res;
    } catch (err) {
      state.banner = { kind: 'err', text: (err && err.message) || String(err) };
      return null;
    } finally {
      if (!silent) state.busy = false;
      render();
      schedulePoll();
    }
  }

  async function refreshAll({ silent = false } = {}) {
    if (!silent) {
      state.busy = true;
      state.banner = null;
      render();
    }
    try {
      await callTool('health_check', {}, { silent: true });
      await callTool('list_jobs', { limit: 10 }, { silent: true });
    } finally {
      if (!silent) state.busy = false;
      state.loading = false;
      render();
      schedulePoll();
    }
  }

  function clearPoll() {
    if (pollTimer) { clearTimeout(pollTimer); pollTimer = null; }
  }

  function schedulePoll() {
    clearPoll();
    if (disposed || !initialized || !state.autoRefresh || document.hidden) return;
    const h = state.health || {};
    const active = Number(h.running || 0) + Number(h.queued || 0);
    const delay = active > 0 ? 5000 : 15000;
    pollTimer = setTimeout(() => {
      pollTimer = null;
      if (!disposed && !state.busy && !document.hidden) {
        refreshAll({ silent: true });
      } else {
        schedulePoll();
      }
    }, delay);
  }

  function stateBadge(st) {
    const s = String(st || 'unknown');
    if (s === 'ready' || s === 'done') return el('span', { class: 'pill ok' }, s);
    if (s === 'busy' || s === 'running' || s === 'starting' || s === 'sending') return el('span', { class: 'pill info' }, s);
    if (s === 'queued' || s === 'paused' || s === 'user_interacting' || s === 'unconfirmed') return el('span', { class: 'pill warn' }, s);
    if (s === 'canceled') return el('span', { class: 'pill neutral' }, s);
    return el('span', { class: 'pill err' }, s);
  }

  function baseName(path) {
    if (!path || typeof path !== 'string') return '';
    const clean = path.replace(/\/+$/, '');
    const idx = clean.lastIndexOf('/');
    return idx >= 0 ? clean.slice(idx + 1) : clean;
  }

  function formatDuration(sec) {
    const n = Number(sec);
    if (!Number.isFinite(n) || n < 0) return '-';
    if (n < 60) return n + 's';
    const m = Math.floor(n / 60);
    const r = n % 60;
    return m + 'm' + (r ? ' ' + r + 's' : '');
  }

  function renderUsageCard() {
    const u = state.usage;
    const items = (u && Array.isArray(u.items)) ? u.items : [];
    const body = [];

    if (items.length > 0) {
      for (const item of items) {
        const pct = Math.max(0, Math.min(100, Number(item.percent_used || 0)));
        const fillCls = pct >= 90 ? 'bar-fill crit' : pct >= 70 ? 'bar-fill high' : 'bar-fill';
        body.push(
          el('div', { class: 'quota-row' },
            el('div', { class: 'row' },
              el('span', { style: 'font-weight:550;' }, item.label || item.window || 'Quota'),
              el('span', { class: 'mono' }, pct + '% ' + t('已用', 'used')),
            ),
            el('div', { class: 'bar-track' }, el('div', { class: fillCls, style: 'width:' + pct + '%' })),
            item.reset_text ? el('div', { class: 'faint' }, String(item.reset_text)) : null,
          )
        );
      }
    } else if (u && u.summary) {
      body.push(el('div', { class: 'muted' }, String(u.summary)));
    } else {
      body.push(el('div', { class: 'muted' }, t('尚无额度缓存，可点击右侧实时刷新。', 'No cached usage yet. Click Refresh Live to probe Gemini Settings.')));
    }

    const meta = [];
    if (u && typeof u.credits_remaining === 'number') {
      meta.push(t('AI 点数: ', 'Credits: ') + u.credits_remaining);
    }
    if (u && typeof u.age_s === 'number') {
      meta.push(t('缓存于 ', 'Age: ') + formatDuration(u.age_s));
    }
    if (u && u.source) {
      meta.push(String(u.source));
    }

    return el('div', { class: 'card' },
      el('div', { class: 'row' },
        el('span', { class: 'section-title' }, t('用量限额', 'Usage Limits')),
        el('button', {
          type: 'button',
          class: 'sm',
          disabled: state.busy,
          onclick: () => callTool('usage_limits', { refresh: true }),
        }, state.busy ? t('刷新中…', 'Refreshing…') : t('实时刷新', 'Refresh Live')),
      ),
      ...body,
      meta.length ? el('div', { class: 'faint' }, meta.join(' · ')) : null,
    );
  }

  function renderControlsCard() {
    const h = state.health || {};
    const c = state.controls || h || {};
    const defaults = (c.defaults && typeof c.defaults === 'object') ? c.defaults : {};
    const chatDef = defaults.chat || {};
    const taskDef = defaults.task || {};
    const avail = (c.available_models && typeof c.available_models === 'object') ? c.available_models : {};
    const chatModels = Array.isArray(avail.chat) && avail.chat.length ? avail.chat : ['auto', 'hydrogen', 'neon', 'carbon'];
    const taskModels = Array.isArray(avail.task) && avail.task.length ? avail.task : ['hydrogen', 'neon', 'carbon'];
    const curChat = String(chatDef.model || 'carbon');
    const curThink = chatDef.thinking ? String(chatDef.thinking) : 'default';
    const curTask = String(taskDef.model || 'carbon');
    const paused = Boolean(c.paused || (h.worker_state === 'paused' || h.state === 'paused'));
    const genImgOn = !(c.mcp_tools && c.mcp_tools.generate_image === false);

    const makeSelect = (options, selected, onchange) => {
      const sel = el('select', { disabled: state.busy, onchange });
      for (const opt of options) {
        const val = typeof opt === 'string' ? opt : opt.value;
        const lbl = typeof opt === 'string' ? opt : opt.label;
        const o = el('option', { value: val }, lbl);
        if (val === selected) o.selected = true;
        sel.appendChild(o);
      }
      return sel;
    };

    const thinkOptions = [
      { value: 'default', label: t('默认', 'default') },
      { value: 'low', label: 'low' },
      { value: 'medium', label: 'medium' },
      { value: 'high', label: 'high' },
    ];

    return el('div', { class: 'card' },
      el('div', { class: 'row' },
        el('span', { class: 'section-title' }, t('快速控制与路由', 'Quick Controls & Routing')),
        el('div', { class: 'btn-row' },
          el('button', {
            type: 'button',
            class: paused ? 'sm primary' : 'sm',
            disabled: state.busy,
            onclick: async () => {
              await callTool('worker_ui_action', { action: 'toggle_pause', paused: !paused });
              await refreshAll({ silent: true });
            },
          }, paused ? t('恢复派单', 'Resume Dispatch') : t('暂停派单', 'Pause Dispatch')),
          el('button', {
            type: 'button',
            class: 'sm',
            disabled: state.busy,
            onclick: async () => {
              await callTool('worker_ui_action', {
                action: 'set_defaults',
                generate_image_enabled: !genImgOn,
              });
            },
          }, t('生图工具: ', 'Image Tool: ') + (genImgOn ? 'ON' : 'OFF')),
        ),
      ),
      el('div', { class: 'controls-grid' },
        el('div', { class: 'field' },
          el('label', {}, t('Chat 默认模型', 'Chat Model')),
          makeSelect(chatModels, curChat, (ev) => {
            callTool('worker_ui_action', { action: 'set_defaults', chat_model: ev.target.value });
          }),
        ),
        el('div', { class: 'field' },
          el('label', {}, t('思考等级', 'Thinking')),
          makeSelect(thinkOptions, curChat === 'auto' ? 'default' : curThink, (ev) => {
            callTool('worker_ui_action', { action: 'set_defaults', chat_thinking: ev.target.value });
          }),
        ),
        el('div', { class: 'field' },
          el('label', {}, t('Task 默认模型', 'Task Model')),
          makeSelect(taskModels, curTask, (ev) => {
            callTool('worker_ui_action', { action: 'set_defaults', task_model: ev.target.value });
          }),
        ),
      ),
    );
  }

  function renderQueueAndHistory() {
    const h = state.health || {};
    const activePreview = Array.isArray(h.queue_preview) ? h.queue_preview : [];
    const recentJobs = (state.history && Array.isArray(state.history.jobs)) ? state.history.jobs : [];

    const activeById = new Map();
    for (const j of activePreview) {
      if (j && j.job_id) activeById.set(j.job_id, j);
    }

    const combined = [];
    const seen = new Set();
    for (const j of activePreview) {
      if (j && j.job_id && !seen.has(j.job_id)) { seen.add(j.job_id); combined.push(j); }
    }
    for (const j of recentJobs) {
      if (j && j.job_id && !seen.has(j.job_id)) { seen.add(j.job_id); combined.push(j); }
    }

    const nodes = [];
    if (combined.length === 0) {
      nodes.push(el('div', { class: 'muted' }, t('当前无在途或近期任务。', 'No active or recent jobs.')));
    } else {
      for (const job of combined.slice(0, 10)) {
        const jid = String(job.job_id || '');
        const st = String(job.state || '');
        const isBusy = ['queued', 'starting', 'sending', 'running'].includes(st);
        const confirming = state.confirmCancelJobId === jid;
        const details = [];
        if (job.mode) details.push(String(job.mode));
        if (job.model) details.push(String(job.model));
        if (job.project) details.push(baseName(job.project));
        if (typeof job.idle_s === 'number') details.push(t('静默 ', 'idle ') + formatDuration(job.idle_s));
        else if (typeof job.elapsed_s === 'number') details.push(formatDuration(job.elapsed_s));
        else if (typeof job.age_s === 'number') details.push(formatDuration(job.age_s));
        if (job.wait_reason) details.push('wait: ' + job.wait_reason);
        if (job.awaiting_question) {
          details.push(t('等待回答', 'awaiting question') + (job.question ? ': ' + String(job.question) : (job.approval_prompt ? ': ' + String(job.approval_prompt) : '')));
        } else if (job.awaiting_approval) {
          details.push(t('等待授权', 'awaiting approval') + (job.approval_prompt ? ': ' + String(job.approval_prompt) : ''));
        }
        if (job.cancel_requested) details.push(t('已请求取消', 'cancel requested'));
        if (job.error) details.push('err: ' + job.error);

        const actions = [];
        if (isBusy) {
          const isForce = !!job.cancel_requested;
          if (confirming) {
            actions.push(
              el('button', {
                type: 'button',
                class: 'sm danger',
                disabled: state.busy,
                onclick: async () => {
                  state.confirmCancelJobId = null;
                  await callTool('cancel_job', isForce ? { job_id: jid, force: true } : { job_id: jid });
                  await refreshAll({ silent: true });
                },
              }, isForce ? t('确认强制结束', 'Confirm Force Cancel') : t('确认取消', 'Confirm Cancel')),
              el('button', {
                type: 'button',
                class: 'sm',
                disabled: state.busy,
                onclick: () => { state.confirmCancelJobId = null; render(); },
              }, t('放弃', 'Keep')),
            );
          } else {
            actions.push(
              el('button', {
                type: 'button',
                class: isForce ? 'sm danger' : 'sm',
                disabled: state.busy,
                onclick: () => { state.confirmCancelJobId = jid; render(); },
              }, isForce ? t('强制结束', 'Force Cancel') : t('取消', 'Cancel')),
            );
          }
        }

        const badges = [stateBadge(st), el('span', { class: 'mono' }, jid.slice(0, 12))];
        if (job.model_downgraded) {
          badges.push(
            el('span', { class: 'pill warn' },
              t('模型降级 ', 'downgraded: ') + String(job.model || '?') + ' → ' + String(job.actual_model || '?')
            )
          );
        }
        if (job.incomplete) {
          badges.push(el('span', { class: 'pill warn' }, t('部分输出', 'incomplete')));
        }

        let questionBox = null;
        if (isBusy && job.awaiting_question) {
          const opts = Array.isArray(job.question_options) ? job.question_options : [];
          const optButtons = opts.map((optText, idx) =>
            el('button', {
              type: 'button',
              class: 'sm q-opt-btn',
              disabled: state.busy,
              onclick: async () => {
                await callTool('worker_ui_action', {
                  action: 'answer_question',
                  job_id: jid,
                  choice: idx + 1,
                });
                await refreshAll({ silent: true });
              },
            }, String(optText))
          );
          const customInput = el('input', {
            type: 'text',
            placeholder: t('输入自定义回答…', 'Type custom answer…'),
            value: state.customAnswers[jid] || '',
            disabled: state.busy,
            oninput: (ev) => { state.customAnswers[jid] = ev.target.value; },
          });
          const sendCustomBtn = el('button', {
            type: 'button',
            class: 'sm primary',
            disabled: state.busy,
            onclick: async () => {
              const txt = (state.customAnswers[jid] || '').trim();
              if (!txt) return;
              state.customAnswers[jid] = '';
              await callTool('worker_ui_action', {
                action: 'answer_question',
                job_id: jid,
                text: txt,
              });
              await refreshAll({ silent: true });
            },
          }, t('提交', 'Submit'));
          const dismissBtn = el('button', {
            type: 'button',
            class: 'sm',
            disabled: state.busy,
            onclick: async () => {
              await callTool('worker_ui_action', {
                action: 'answer_question',
                job_id: jid,
                dismiss: true,
              });
              await refreshAll({ silent: true });
            },
          }, t('关闭卡片', 'Dismiss'));

          questionBox = el('div', { class: 'q-box' },
            el('div', { class: 'row' },
              el('span', { class: 'q-title' }, String(job.question || t('Gemini 正在等待选择', 'Gemini needs your answer'))),
              dismissBtn,
            ),
            optButtons.length ? el('div', { class: 'q-opts' }, ...optButtons) : null,
            job.question_allows_custom_answer !== false
              ? el('div', { class: 'q-custom' }, customInput, sendCustomBtn)
              : null,
          );
        }

        nodes.push(
          el('div', { class: 'job-item' },
            el('div', { class: 'row' },
              el('div', { class: 'btn-row' }, ...badges),
              actions.length ? el('div', { class: 'btn-row' }, ...actions) : null,
            ),
            details.length ? el('div', { class: 'kv' }, details.join(' · ')) : null,
            questionBox,
          )
        );
      }
    }

    const totalInfo = state.history && typeof state.history.total_jobs === 'number'
      ? t('总计 ', 'Total ') + state.history.total_jobs
      : '';

    return el('div', { class: 'card' },
      el('div', { class: 'row' },
        el('span', { class: 'section-title' }, t('队列与近期任务', 'Queue & Recent Jobs')),
        totalInfo ? el('span', { class: 'faint' }, totalInfo) : null,
      ),
      el('div', { class: 'job-list' }, ...nodes),
    );
  }

  function render() {
    root.textContent = '';
    const h = state.health || {};
    const wState = h.worker_state || h.state || (state.loading ? 'loading' : 'unknown');
    const running = h.running !== undefined ? h.running : '-';
    const queued = h.queued !== undefined ? h.queued : '-';
    const maxRun = h.max_running !== undefined ? h.max_running : '-';
    const rss = typeof h.gemini_rss_mb === 'number' ? h.gemini_rss_mb + ' MB' : '-';

    root.appendChild(
      el('div', { class: 'card' },
        el('div', { class: 'row' },
          el('div', { class: 'btn-row' },
            el('span', { class: 'title' }, 'Gemini Worker'),
            stateBadge(wState),
          ),
          el('div', { class: 'btn-row' },
            el('button', {
              type: 'button',
              class: 'sm',
              onclick: () => {
                lang = lang === 'zh' ? 'en' : 'zh';
                render();
              },
            }, lang === 'zh' ? 'EN' : '简'),
            el('button', {
              type: 'button',
              class: 'sm',
              disabled: state.busy,
              onclick: () => {
                state.autoRefresh = !state.autoRefresh;
                render();
                schedulePoll();
              },
            }, state.autoRefresh ? t('自动刷新: 开', 'Auto: ON') : t('自动刷新: 关', 'Auto: OFF')),
            el('button', {
              type: 'button',
              class: 'sm primary',
              disabled: state.busy,
              onclick: () => refreshAll(),
            }, state.busy ? t('加载中…', 'Loading…') : t('刷新', 'Refresh')),
          ),
        ),
        el('div', { class: 'metrics' },
          el('div', { class: 'metric' },
            el('div', { class: 'metric-val' }, String(running) + ' / ' + String(maxRun)),
            el('div', { class: 'metric-lbl' }, t('并发运行', 'Running / Max')),
          ),
          el('div', { class: 'metric' },
            el('div', { class: 'metric-val' }, String(queued)),
            el('div', { class: 'metric-lbl' }, t('排队中', 'Queued')),
          ),
          el('div', { class: 'metric' },
            el('div', { class: 'metric-val' }, rss),
            el('div', { class: 'metric-lbl' }, 'Gemini RSS'),
          ),
        ),
      )
    );

    if (state.banner) {
      root.appendChild(el('div', { class: 'banner ' + (state.banner.kind || 'info') }, String(state.banner.text || '')));
    }

    if (h.mcp_restart_recommended) {
      root.appendChild(
        el('div', { class: 'banner warn' },
          el('div', { style: 'font-weight:600;' }, t('检测到本机已升级，建议重启宿主客户端', 'App Upgraded — Restart MCP Host Recommended')),
          el('div', {}, String(h.client_version_notice || t('本机 Gemini Worker.app 版本高于当前 MCP 子进程，重启宿主客户端即可加载新工具与指令。', 'Installed Gemini Worker.app is newer than this MCP subprocess. Restart your MCP host to load updated tools and instructions.'))),
        )
      );
    }

    if (h.update && h.update.update_available && h.update.latest_version) {
      root.appendChild(
        el('div', { class: 'banner info' },
          el('div', { style: 'font-weight:600;' }, t('发现新版本 v', 'Update Available: v') + String(h.update.latest_version)),
          el('div', {}, String(h.update.notice || '')),
          h.update.release_url ? el('div', { class: 'mono faint' }, String(h.update.release_url)) : null,
        )
      );
    }

    if (h.self_heal && (h.self_heal.circuit_open || (h.self_heal.liveness_stalled_s || 0) > 0)) {
      const shReason = h.self_heal.circuit_open
        ? String(h.self_heal.circuit_reason || 'self_heal_circuit_open')
        : ('serial_queue_stalled (' + String(h.self_heal.liveness_stalled_s) + 's)');
      root.appendChild(
        el('div', { class: 'banner warn' },
          el('div', { style: 'font-weight:600;' },
            h.self_heal.circuit_open
              ? t('队列自愈已触发熔断保护（L4）', 'Queue Self-Heal Circuit Breaker Open (L4)')
              : t('看门狗检测到串行调度队列短暂阻塞', 'Watchdog Detected Serial Queue Stall')),
          el('div', {}, shReason),
          h.self_heal.incident_file ? el('div', { class: 'mono faint' }, String(h.self_heal.incident_file)) : null,
        )
      );
    }

    if (h.blocked_reason) {
      const clearBtns = state.confirmClearBlocker
        ? [
            el('button', {
              type: 'button',
              class: 'sm danger',
              disabled: state.busy,
              onclick: async () => {
                state.confirmClearBlocker = false;
                await callTool('worker_ui_action', { action: 'clear_blocker', confirm_clear: true, clear_draft: true, cancel_queued: false });
                await refreshAll({ silent: true });
              },
            }, t('我已确认 · 清空草稿/还原窗口', 'Confirm · Clear Draft / Unminimize')),
            el('button', {
              type: 'button',
              class: 'sm',
              disabled: state.busy,
              onclick: () => { state.confirmClearBlocker = false; render(); },
            }, t('取消', 'Cancel')),
          ]
        : [
            el('button', {
              type: 'button',
              class: 'sm',
              disabled: state.busy,
              onclick: () => { state.confirmClearBlocker = true; render(); },
            }, t('解除 UI 阻塞…', 'Clear Blocker…')),
          ];
      root.appendChild(
        el('div', { class: 'banner warn' },
          el('div', { style: 'font-weight:600;' }, t('检测到 Gemini 界面阻塞', 'Gemini UI Blocker Detected') + ' (' + String(h.worker_state || h.state || '') + ')'),
          el('div', {}, String(h.blocked_reason)),
          el('div', { class: 'btn-row' }, ...clearBtns),
        )
      );
    }

    root.appendChild(renderControlsCard());
    root.appendChild(renderUsageCard());
    root.appendChild(renderQueueAndHistory());

    if (state.showHygieneTip) {
      root.appendChild(
        el('div', { class: 'tip-bar' },
          el('span', {}, t(
            '提示：保持 Gemini 历史记录开启以防模型静默回退 Auto；并行编码时建议关闭 Gemini 记忆以防跨会话串台。',
            'Tip: Keep Gemini History ON so explicit models do not fall back to Auto; disable Gemini Memory during parallel coding to avoid context bleed.'
          )),
          el('button', {
            type: 'button',
            class: 'sm',
            onclick: () => { state.showHygieneTip = false; render(); },
          }, '×'),
        )
      );
    }

    const defaults = (h.defaults && typeof h.defaults === 'object') ? h.defaults : null;
    if (defaults) {
      const chatDef = defaults.chat || {};
      const taskDef = defaults.task || {};
      const parts = [
        'Chat: ' + (chatDef.model || '-') + (chatDef.thinking ? ' (' + chatDef.thinking + ')' : ''),
        'Task: ' + (taskDef.model || '-') + (taskDef.fixed_home ? ' · fixed_home' : ''),
      ];
      if (Array.isArray(h.custom_models) && h.custom_models.length) {
        parts.push('custom: ' + h.custom_models.join(', '));
      }
      root.appendChild(el('div', { class: 'faint', style: 'text-align:center;' }, parts.join(' · ')));
    }

    root.appendChild(
      el('div', { class: 'foot' },
        'Gemini Worker v' + APP_VERSION + ' · ' + t('原生 macOS 辅助功能桥接 · 默认零网络监听', 'Native macOS Accessibility bridge · Zero default network listeners'),
      )
    );
    reportSize();
  }

  function teardown() {
    if (disposed) return;
    disposed = true;
    clearPoll();
    if (bootstrapTimer) { clearTimeout(bootstrapTimer); bootstrapTimer = null; }
    if (resizeObserver) { resizeObserver.disconnect(); resizeObserver = null; }
    for (const waiter of pendingRpc.values()) {
      waiter.reject(new Error('Panel closed'));
    }
    pendingRpc.clear();
  }

  window.addEventListener('message', (event) => {
    if (disposed) return;
    if (event.source !== window.parent) return;
    if (trustedHostOrigin && event.origin && event.origin !== trustedHostOrigin) return;
    const msg = event.data;
    if (!msg || typeof msg !== 'object' || msg.jsonrpc !== '2.0') return;
    if (!trustedHostOrigin && event.origin && event.origin !== 'null') {
      trustedHostOrigin = event.origin;
    }

    if (Object.prototype.hasOwnProperty.call(msg, 'id') && !msg.method) {
      const waiter = pendingRpc.get(msg.id);
      if (!waiter) return;
      pendingRpc.delete(msg.id);
      if (msg.error) waiter.reject(new Error((msg.error && msg.error.message) || 'Host RPC error'));
      else waiter.resolve(msg.result);
      return;
    }
    if (msg.method === 'ping' && Object.prototype.hasOwnProperty.call(msg, 'id')) {
      postRpc({ jsonrpc: '2.0', id: msg.id, result: {} });
      return;
    }
    if (msg.method === 'ui/resource-teardown' && Object.prototype.hasOwnProperty.call(msg, 'id')) {
      postRpc({ jsonrpc: '2.0', id: msg.id, result: {} });
      teardown();
      return;
    }
    if (msg.method === 'ui/notifications/host-context-changed') {
      applyHostContext(msg.params);
      return;
    }
    if (msg.method === 'ui/notifications/tool-input') {
      state.loading = true;
      render();
      return;
    }
    if (msg.method === 'ui/notifications/tool-result') {
      receivedInitialResult = true;
      const params = msg.params;
      if (params && params.isError) {
        state.loading = false;
        const text = (params.content && params.content[0] && params.content[0].text) || t('操作失败', 'Operation failed');
        state.banner = { kind: 'err', text };
        render();
      } else {
        ingestPayload(extractPayload(params));
        render();
        if (!state.history) callTool('list_jobs', { limit: 10 }, { silent: true });
      }
      schedulePoll();
      return;
    }
    if (msg.method === 'ui/notifications/tool-cancelled') {
      state.loading = false;
      state.busy = false;
      state.banner = { kind: 'info', text: t('操作已取消。', 'Operation cancelled.') };
      render();
    }
  });

  document.addEventListener('visibilitychange', () => {
    if (document.hidden) clearPoll();
    else schedulePoll();
  });
  window.addEventListener('pagehide', teardown);

  if (typeof ResizeObserver === 'function') {
    resizeObserver = new ResizeObserver(() => reportSize());
    resizeObserver.observe(document.documentElement);
  }

  render();

  sendRequest('ui/initialize', {
    appInfo: { name: 'gemini-worker-panel', version: APP_VERSION },
    appCapabilities: {},
    protocolVersion: PROTOCOL_VERSION,
  })
    .then((res) => {
      if (disposed) return;
      initialized = true;
      if (res && res.hostContext) applyHostContext(res.hostContext);
      sendNotification('ui/notifications/initialized', {});
      reportSize();
      bootstrapTimer = setTimeout(() => {
        bootstrapTimer = null;
        if (!disposed && !receivedInitialResult) {
          refreshAll({ silent: true });
        }
      }, 150);
    })
    .catch((err) => {
      if (disposed) return;
      state.loading = false;
      state.banner = { kind: 'err', text: 'Failed to connect to host: ' + ((err && err.message) || 'unknown error') };
      render();
    });
})();
</script>
</body>
</html>
"""###

  private static let cardTemplate = ##"""
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<title>Gemini Worker · Live Card</title>
<style>
:root {
  color-scheme: light dark;
  --bg-page: var(--color-background-primary, #f4f6f9);
  --bg-surface: var(--color-background-secondary, #ffffff);
  --bg-surface-alt: #eef1f5;
  --bg-surface-hover: #e8edf4;
  --bg-surface-selected: #dfe6f0;
  --ink-primary: var(--color-text-primary, #171a21);
  --ink-body: var(--color-text-secondary, #4b5565);
  --ink-muted: #697487;
  --hairline: var(--color-border-primary, rgba(15, 23, 42, 0.11));
  --border-strong: rgba(15, 23, 42, 0.2);
  --accent: #4169d8;
  --accent-soft: rgba(65, 105, 216, 0.1);
  --accent-hover: rgba(65, 105, 216, 0.17);
  --accent-ink: #2c4fb3;
  --ok-fg: #4169d8;
  --ok-bg: transparent;
  --neutral-tint: rgba(15, 23, 42, 0.055);
  --warn-fg: #8b5207;
  --warn-bg: rgba(217, 119, 6, 0.1);
  --danger-fg: #b4232d;
  --danger-bg: rgba(220, 38, 38, 0.09);
  --danger-cta-bg: #b4232d;
  --danger-cta-ink: #ffffff;
  --focus: #4169d8;
  --font-ui: var(--font-sans, -apple-system, BlinkMacSystemFont, "PingFang SC", "Hiragino Sans GB", "Noto Sans CJK SC", sans-serif);
  --font-mono: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Monaco, Consolas, monospace;
}

@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --bg-page: var(--color-background-primary, #0e1117);
    --bg-surface: var(--color-background-secondary, #151920);
    --bg-surface-alt: #1b2029;
    --bg-surface-hover: #222834;
    --bg-surface-selected: #2a3140;
    --ink-primary: var(--color-text-primary, #f0f2f7);
    --ink-body: var(--color-text-secondary, #b9c0cd);
    --ink-muted: #858fa1;
    --hairline: var(--color-border-primary, rgba(225, 232, 255, 0.09));
    --border-strong: rgba(225, 232, 255, 0.17);
    --accent: #8c9bea;
    --accent-soft: rgba(140, 155, 234, 0.14);
    --accent-hover: rgba(140, 155, 234, 0.22);
    --accent-ink: #c7d0f9;
    --ok-fg: #69d99a;
    --ok-bg: transparent;
    --neutral-tint: rgba(225, 232, 255, 0.065);
    --warn-fg: #e8c76b;
    --warn-bg: rgba(251, 191, 36, 0.11);
    --danger-fg: #f19aa5;
    --danger-bg: rgba(248, 113, 113, 0.11);
    --danger-cta-bg: #d95a67;
    --danger-cta-ink: #0e1117;
    --focus: #8c9bea;
  }
}

:root[data-theme="dark"] {
  color-scheme: dark;
  --bg-page: var(--color-background-primary, #0e1117);
  --bg-surface: var(--color-background-secondary, #151920);
  --bg-surface-alt: #1b2029;
  --bg-surface-hover: #222834;
  --bg-surface-selected: #2a3140;
  --ink-primary: var(--color-text-primary, #f0f2f7);
  --ink-body: var(--color-text-secondary, #b9c0cd);
  --ink-muted: #858fa1;
  --hairline: var(--color-border-primary, rgba(225, 232, 255, 0.09));
  --border-strong: rgba(225, 232, 255, 0.17);
  --accent: #8c9bea;
  --accent-soft: rgba(140, 155, 234, 0.14);
  --accent-hover: rgba(140, 155, 234, 0.22);
  --accent-ink: #c7d0f9;
  --ok-fg: #69d99a;
  --ok-bg: transparent;
  --neutral-tint: rgba(225, 232, 255, 0.065);
  --warn-fg: #e8c76b;
  --warn-bg: rgba(251, 191, 36, 0.11);
  --danger-fg: #f19aa5;
  --danger-bg: rgba(248, 113, 113, 0.11);
  --danger-cta-bg: #d95a67;
  --danger-cta-ink: #0e1117;
  --focus: #8c9bea;
}

:root[data-theme="light"] { color-scheme: light; }

*, *::before, *::after { box-sizing: border-box; }
[hidden] { display: none !important; }
.theme-switching, .theme-switching * { transition: none !important; }

html, body {
  margin: 0;
  padding: 0;
  background: var(--bg-page);
  color: var(--ink-body);
  font-family: var(--font-ui);
  font-size: 13px;
  line-height: 1.5;
  -webkit-font-smoothing: antialiased;
  overflow-x: clip;
}

body { padding: 12px; }
html.in-iframe, html.in-iframe body { background: transparent; }
html.in-iframe body { padding: 2px; }

.card {
  position: relative;
  width: 100%;
  max-width: 720px;
  margin: 0 auto;
  padding: 0;
  border-radius: 10px;
  border: 1px solid var(--hairline);
  background: var(--bg-surface);
  overflow: hidden;
}

.card-stream-bar {
  position: absolute;
  inset: 0 0 auto;
  height: 2px;
  overflow: hidden;
  background: var(--accent-soft);
  pointer-events: none;
  z-index: 2;
}

.card-stream-bar::after {
  content: "";
  position: absolute;
  inset: 0 auto 0 0;
  width: 34%;
  border-radius: 999px;
  background: var(--accent);
  opacity: 0.72;
  animation: stream-sweep 2.1s ease-in-out infinite;
}

@keyframes stream-sweep {
  from { transform: translateX(-110%); }
  to { transform: translateX(390%); }
}

.tabular { font-variant-numeric: tabular-nums; }

button {
  font: inherit;
  color: inherit;
  background: transparent;
  border: 0;
  box-shadow: none;
  margin: 0;
  padding: 4px 9px;
  min-height: 28px;
  border-radius: 6px;
  cursor: pointer;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 5px;
  white-space: nowrap;
  transition: background-color 140ms ease, color 140ms ease;
}

button:hover:not(:disabled) {
  background: var(--bg-surface-hover);
  color: var(--ink-primary);
}

button:disabled { opacity: 0.45; cursor: default; }

:where(button, a, [tabindex="0"]):focus-visible {
  outline: 2px solid var(--focus);
  outline-offset: 2px;
}

/* Header */
.card-head {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 6px 10px;
  padding: 10px 14px;
  border-bottom: 1px solid var(--hairline);
}

.head-left {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 4px 8px;
  min-width: 0;
  flex: 1 1 200px;
}

.head-right {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 10px;
  flex: 0 1 auto;
}

.brand-mark {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  min-width: 0;
}

.status-dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  flex: 0 0 auto;
  background: var(--ink-muted);
}

.status-dot[data-tone="active"] {
  background: var(--accent);
  animation: pulse-active-dot 1.6s ease-in-out infinite;
}

.status-dot[data-tone="ready"] { background: var(--ok-fg); }
.status-dot[data-tone="warn"] { background: var(--warn-fg); }
.status-dot[data-tone="error"] { background: var(--danger-fg); }

@keyframes pulse-active-dot {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.45; }
}

/* Animated Progress Ring (flat solid strokes on pseudo-elements, zero DOM border) */
.progress-ring {
  position: relative;
  display: inline-block;
  flex: 0 0 auto;
  width: 22px;
  height: 22px;
  border: 0;
  background: transparent;
  border-radius: 50%;
}

.progress-ring.active { animation: ring-breathe 1.8s ease-in-out infinite; }

.progress-ring.active::before {
  content: "";
  position: absolute;
  inset: 0;
  border: 2px solid var(--accent-soft);
  border-top-color: var(--accent);
  border-right-color: var(--accent);
  border-radius: 50%;
  animation: ring-spin 1.15s linear infinite;
}

.progress-ring.active::after {
  content: "";
  position: absolute;
  inset: -3px;
  border: 1.5px solid var(--accent-soft);
  border-radius: 50%;
  animation: ring-halo 1.8s ease-in-out infinite;
  pointer-events: none;
}

.progress-ring.complete::before {
  content: "";
  position: absolute;
  inset: 0;
  border: 2px solid var(--ok-fg);
  border-radius: 50%;
}

.progress-ring.complete::after {
  content: "";
  position: absolute;
  left: 8px;
  top: 4.5px;
  width: 5.5px;
  height: 9.5px;
  border: solid var(--ok-fg);
  border-width: 0 2px 2px 0;
  transform: rotate(45deg);
}

.progress-ring.review::before {
  content: "";
  position: absolute;
  inset: 0;
  border: 2px solid var(--warn-fg);
  background: var(--warn-bg);
  border-radius: 50%;
}

.progress-ring.review::after {
  content: "!";
  position: absolute;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 12px;
  font-weight: 700;
  line-height: 1;
  color: var(--warn-fg);
}

.progress-ring.error::before {
  content: "";
  position: absolute;
  inset: 0;
  border: 2px solid var(--danger-fg);
  background: var(--danger-bg);
  border-radius: 50%;
}

.progress-ring.error::after {
  content: "×";
  position: absolute;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 13px;
  font-weight: 700;
  line-height: 1;
  color: var(--danger-fg);
}

@keyframes ring-spin { to { transform: rotate(360deg); } }
@keyframes ring-breathe { 0%, 100% { opacity: 1; } 50% { opacity: 0.72; } }
@keyframes ring-halo {
  0%, 100% { opacity: 0.45; transform: scale(0.94); }
  50% { opacity: 0.9; transform: scale(1.1); }
}

/* Staged Header Progress Bar (flat solid fills) */
.header-progress {
  position: relative;
  height: 3px;
  width: 100%;
  overflow: hidden;
  background: var(--accent-soft);
  pointer-events: none;
}

.header-progress-fill {
  position: relative;
  display: block;
  height: 100%;
  width: 0%;
  border-radius: 0 999px 999px 0;
  background: var(--accent);
  overflow: hidden;
  transition: width 420ms cubic-bezier(0.22, 1, 0.36, 1), background-color 200ms ease;
}

.header-progress.is-active .header-progress-fill::after {
  content: "";
  position: absolute;
  inset: 0 auto 0 0;
  width: 28%;
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.28);
  animation: header-shimmer 1.5s ease-in-out infinite;
}

.header-progress.is-indeterminate .header-progress-fill {
  width: 36% !important;
  border-radius: 999px;
  background: var(--accent);
  animation: header-sweep 1.8s ease-in-out infinite;
}

.header-progress.is-complete .header-progress-fill { background: var(--ok-fg); border-radius: 0; }
.header-progress.is-warn .header-progress-fill { background: var(--warn-fg); }
.header-progress.is-danger .header-progress-fill { background: var(--danger-fg); border-radius: 0; }

@keyframes header-sweep {
  from { transform: translateX(-110%); }
  to { transform: translateX(300%); }
}
@keyframes header-shimmer {
  from { transform: translateX(-120%); }
  to { transform: translateX(420%); }
}

.card-title {
  margin: 0;
  font-size: 13px;
  font-weight: 650;
  line-height: 1.3;
  color: var(--ink-primary);
  letter-spacing: -0.01em;
}

.pill {
  display: inline-flex;
  align-items: center;
  padding: 1px 7px;
  border-radius: 5px;
  font-size: 11px;
  font-weight: 600;
  line-height: 1.5;
  background: var(--neutral-tint);
  color: var(--ink-body);
  max-width: 100%;
  overflow-wrap: anywhere;
}

.pill-quiet {
  padding: 0;
  background: transparent;
  color: var(--ink-muted);
  font-size: 11.5px;
  font-weight: 500;
}

.pill-quiet::before {
  content: "·";
  margin-right: 7px;
  color: var(--border-strong);
}

.pill[data-tone="active"],
.pill[data-tone="info"] {
  background: var(--accent-soft);
  color: var(--accent-ink);
}

.pill-quiet[data-tone="info"] { background: transparent; color: var(--ink-muted); }
.pill[data-tone="ready"] { background: var(--ok-bg); color: var(--ok-fg); padding-left: 2px; padding-right: 2px; }
.pill[data-tone="warn"] { background: var(--warn-bg); color: var(--warn-fg); }
.pill[data-tone="error"] { background: var(--danger-bg); color: var(--danger-fg); }

.elapsed-txt {
  font-family: var(--font-mono);
  font-size: 11.5px;
  font-weight: 500;
  color: var(--ink-muted);
}

.theme-btn, .skin-trigger {
  font-size: 11.5px;
  color: var(--ink-muted);
  padding: 2px 7px;
  min-height: 24px;
  border-radius: 5px;
}

.skin-trigger { color: var(--ink-body); font-weight: 550; }
.skin-trigger:hover:not(:disabled), .skin-trigger[aria-expanded="true"] {
  background: var(--accent-soft);
  color: var(--accent-ink);
}

/* Bot Studio-style 4-Skin Menu (zero DOM nested borders) */
.skin-menu {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 6px;
  padding: 8px 14px 10px;
  border-bottom: 1px solid var(--hairline);
  background: var(--bg-surface-alt);
}

.skin-option {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  justify-content: flex-start;
  gap: 2px;
  width: 100%;
  padding: 7px 9px;
  min-height: 0;
  border: 0;
  border-radius: 7px;
  box-shadow: none;
  background: var(--bg-surface);
  color: var(--ink-primary);
  text-align: left;
  white-space: normal;
}

.skin-option:hover:not(:disabled) { background: var(--bg-surface-hover); color: var(--ink-primary); }
.skin-option.is-active { background: var(--accent-soft); color: var(--accent-ink); }
.skin-option-head { display: flex; align-items: center; justify-content: space-between; gap: 6px; width: 100%; }
.skin-option-label { font-size: 11.5px; font-weight: 650; line-height: 1.3; color: var(--ink-primary); }
.skin-option.is-active .skin-option-label { color: var(--accent-ink); }
.skin-option-dot { width: 6px; height: 6px; border-radius: 50%; background: transparent; flex: 0 0 auto; }
.skin-option.is-active .skin-option-dot { background: var(--accent); }
.skin-option-desc { font-size: 10.5px; line-height: 1.32; color: var(--ink-muted); }
.skin-option.is-active .skin-option-desc { color: var(--ink-body); }

/* Inner Body */
.card-inner {
  padding: 10px 14px 12px;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.card-inner:empty { display: none; }

/* 3-Step Flexbox Stepper (lines strictly between labels & dots) */
.stepper {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 2px 0 3px;
}

.step-item {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  flex: 0 0 auto;
  min-width: 0;
  color: var(--ink-muted);
  font-size: 11px;
  font-weight: 500;
}

.step-item:not(:last-child) { flex: 1 1 auto; }
.step-item:not(:last-child)::after {
  content: "";
  flex: 1 1 14px;
  min-width: 10px;
  height: 1px;
  margin-left: 2px;
  background: var(--border-strong);
}

.step-item.done:not(:last-child)::after { background: var(--ok-fg); opacity: 0.72; }

.step-dot {
  position: relative;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 15px;
  height: 15px;
  border: 0;
  border-radius: 50%;
  background: var(--bg-surface-alt);
  flex: 0 0 auto;
}

.step-dot::before {
  content: "";
  position: absolute;
  inset: 0;
  border-radius: 50%;
  border: 1px solid var(--border-strong);
  pointer-events: none;
}

.step-item.done, .step-item.current { color: var(--ink-body); }
.step-item.current { font-weight: 600; color: var(--ink-primary); }
.step-item.done .step-dot { background: var(--ok-fg); }
.step-item.done .step-dot::before { display: none; }
.step-item.done .step-dot::after {
  content: "";
  position: absolute;
  left: 5.5px;
  top: 3px;
  width: 4px;
  height: 7px;
  border: solid var(--bg-surface);
  border-width: 0 1.6px 1.6px 0;
  transform: rotate(45deg);
}

.step-item.current .step-dot { background: var(--accent); }
.step-item.current .step-dot::before {
  inset: -4px;
  border: 1.5px solid var(--accent-soft);
  animation: ring-halo 1.8s ease-in-out infinite;
}

.step-item.is-warn { color: var(--warn-fg); font-weight: 600; }
.step-item.is-warn .step-dot { background: var(--warn-fg); }
.step-item.is-warn .step-dot::before { display: none; }
.step-item.is-warn .step-dot::after {
  content: "!";
  font-size: 9.5px;
  font-weight: 800;
  line-height: 1;
  color: var(--bg-surface);
}

.step-item.is-error { color: var(--danger-fg); font-weight: 600; }
.step-item.is-error .step-dot { background: var(--danger-fg); }
.step-item.is-error .step-dot::before { display: none; }
.step-item.is-error .step-dot::after {
  content: "×";
  font-size: 11px;
  font-weight: 800;
  line-height: 1;
  color: var(--bg-surface);
}

.step-label {
  flex: 0 1 auto;
  min-width: 0;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

/* Meta strip */
.meta-strip {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 3px 12px;
  font-size: 11.5px;
  color: var(--ink-muted);
}

.meta-item { min-width: 0; overflow-wrap: anywhere; }

.meta-id-btn {
  display: inline-flex;
  align-items: center;
  min-height: 20px;
  padding: 1px 5px;
  border: 0;
  border-radius: 4px;
  box-shadow: none;
  background: transparent;
  color: var(--ink-body);
  font-family: var(--font-mono);
  font-size: 11px;
  line-height: 1.4;
}

.meta-id-btn:hover:not(:disabled) { background: var(--bg-surface-hover); color: var(--ink-primary); }
.meta-id-btn[data-copied] { background: var(--accent-soft); color: var(--accent-ink); }
.meta-id-btn[data-failed] { background: var(--danger-bg); color: var(--danger-fg); }

/* Dot Matrix & Status Strip */
.dot-matrix { display: inline-flex; align-items: center; gap: 3px; flex: 0 0 auto; }
.dot-cell { width: 4.5px; height: 4.5px; border-radius: 50%; background: var(--accent); opacity: 0.35; }
.dot-matrix.is-active .dot-cell { animation: dot-matrix-pulse 1.3s ease-in-out infinite; }
.dot-matrix.is-active .dot-cell:nth-child(2) { animation-delay: 180ms; }
.dot-matrix.is-active .dot-cell:nth-child(3) { animation-delay: 360ms; }

@keyframes dot-matrix-pulse {
  0%, 100% { opacity: 0.3; transform: scale(0.82); }
  45% { opacity: 1; transform: scale(1.1); }
}

.prog-row, .loading-row { display: inline-flex; flex-wrap: wrap; align-items: center; gap: 6px 8px; }

.strip {
  padding: 7px 10px;
  border-radius: 7px;
  font-size: 12px;
  line-height: 1.48;
  background: var(--bg-surface-alt);
  color: var(--ink-body);
  overflow-wrap: anywhere;
}

.strip[data-tone="active"] {
  padding: 1px 0 1px 9px;
  border-radius: 0;
  border-left: 2px solid var(--border-strong);
  background: transparent;
  color: var(--ink-muted);
}

.strip[data-tone="warn"] { background: var(--warn-bg); color: var(--warn-fg); }
.strip[data-tone="error"] { background: var(--danger-bg); color: var(--danger-fg); }
.strip[data-tone="info"] { background: var(--accent-soft); color: var(--accent-ink); }

/* Answer & Media */
.answer-box { padding: 10px 12px; border-radius: 8px; background: var(--bg-surface-alt); }
.answer-head { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 4px 8px; margin-bottom: 6px; }
.answer-label { font-size: 11.5px; font-weight: 600; color: var(--ink-muted); }
.answer-tools { display: inline-flex; flex-wrap: wrap; align-items: center; gap: 4px 6px; }

.mini-btn { font-size: 11.5px; font-weight: 500; color: var(--ink-body); padding: 2px 8px; min-height: 24px; background: transparent; }
.copy-btn { font-size: 11.5px; font-weight: 550; color: var(--ink-primary); background: var(--bg-surface-hover); padding: 2px 8px; min-height: 24px; min-width: 68px; }
.copy-btn:hover:not(:disabled) { background: var(--bg-surface-selected); }
.copy-btn[data-copied] { background: var(--accent-soft); color: var(--accent-ink); }
.copy-btn[data-failed] { background: var(--danger-bg); color: var(--danger-fg); }

.answer-pre {
  margin: 0;
  font-family: var(--font-ui);
  font-size: 13px;
  line-height: 1.58;
  color: var(--ink-primary);
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  word-break: break-word;
  user-select: text;
}

.answer-pre[data-collapsed="true"] {
  display: -webkit-box;
  -webkit-line-clamp: 5;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

.answer-empty { padding: 10px 12px; border-radius: 8px; background: var(--bg-surface-alt); font-size: 12.5px; color: var(--ink-muted); overflow-wrap: anywhere; }

.media-gallery { display: flex; flex-direction: column; gap: 6px; }
.media-item { display: flex; flex-direction: column; gap: 6px; padding: 8px 10px; border-radius: 8px; background: var(--bg-surface-alt); }
.media-thumb { display: block; width: 100%; max-height: 160px; border: 0; border-radius: 6px; object-fit: cover; background: var(--bg-surface-hover); }
.media-meta-row { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 4px 8px; }
.media-meta-text { display: inline-flex; flex-wrap: wrap; align-items: center; gap: 2px 6px; min-width: 0; font-size: 11.5px; color: var(--ink-muted); overflow-wrap: anywhere; }
.media-meta-name { font-family: var(--font-mono); font-size: 11.5px; font-weight: 550; color: var(--ink-primary); }

/* Action Bar */
.action-bar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 6px 8px;
  padding: 8px 14px 10px;
  border-top: 1px solid var(--hairline);
}

.action-group { display: flex; flex-wrap: wrap; align-items: center; gap: 4px 6px; }
.btn-flat { font-size: 12px; font-weight: 500; color: var(--ink-body); padding: 4px 9px; min-height: 28px; }
.btn-primary { font-size: 12px; font-weight: 600; background: var(--accent-soft); color: var(--accent-ink); padding: 4px 11px; min-height: 28px; }
.btn-primary:hover:not(:disabled) { background: var(--accent-hover); color: var(--ink-primary); }
.sync-hint { font-size: 11.5px; color: var(--ink-muted); margin-left: 4px; white-space: nowrap; }

.banner { padding: 6px 10px; border-radius: 7px; background: var(--accent-soft); color: var(--ink-body); font-size: 12px; overflow-wrap: anywhere; }
.banner[data-tone="warn"] { background: var(--warn-bg); color: var(--warn-fg); }
.banner[data-tone="error"] { background: var(--danger-bg); color: var(--danger-fg); }

.sr-only {
  position: absolute !important;
  width: 1px !important;
  height: 1px !important;
  padding: 0 !important;
  margin: -1px !important;
  overflow: hidden !important;
  clip-path: inset(50%) !important;
  white-space: nowrap !important;
  border: 0 !important;
}

/* Skin: kimi */
:root[data-skin="kimi"] .progress-ring,
:root[data-skin="kimi"] .header-progress,
:root[data-skin="kimi"] .card-stream-bar { display: none !important; }
:root[data-skin="kimi"] .stepper { counter-reset: gw-kimi; gap: 10px; padding: 0 0 2px; }
:root[data-skin="kimi"] .step-item { flex: 0 0 auto !important; gap: 4px; font-size: 11px; font-weight: 450; }
:root[data-skin="kimi"] .step-item:not(:last-child)::after { content: "·"; flex: 0 0 auto; min-width: 0; height: auto; margin-left: 6px; background: transparent; color: var(--border-strong); font-weight: 700; }
:root[data-skin="kimi"] .step-dot { display: none; }
:root[data-skin="kimi"] .step-item::before { counter-increment: gw-kimi; content: "0" counter(gw-kimi); font-family: var(--font-mono); font-size: 10.5px; font-weight: 600; color: var(--ink-muted); }
:root[data-skin="kimi"] .step-item.done, :root[data-skin="kimi"] .step-item.done::before { color: var(--ok-fg); }
:root[data-skin="kimi"] .step-item.current, :root[data-skin="kimi"] .step-item.current::before { color: var(--accent-ink); font-weight: 650; }
:root[data-skin="kimi"] .step-item.is-warn, :root[data-skin="kimi"] .step-item.is-warn::before { color: var(--warn-fg); }
:root[data-skin="kimi"] .step-item.is-error, :root[data-skin="kimi"] .step-item.is-error::before { color: var(--danger-fg); }
:root[data-skin="kimi"] .answer-box, :root[data-skin="kimi"] .media-item { background: transparent; border-radius: 0; border-top: 1px solid var(--hairline); padding: 9px 2px 2px; }

/* Skin: rail */
:root[data-skin="rail"] .progress-ring,
:root[data-skin="rail"] .stepper,
:root[data-skin="rail"] .meta-strip,
:root[data-skin="rail"] .card-stream-bar { display: none !important; }
:root[data-skin="rail"] .card-head { padding: 6px 12px; gap: 4px 8px; }
:root[data-skin="rail"] .header-progress { height: 2px; }
:root[data-skin="rail"] .card-inner { padding: 6px 12px; gap: 5px; }
:root[data-skin="rail"] .strip[data-tone="active"] { font-size: 11.5px; padding: 0 0 0 7px; }
:root[data-skin="rail"] .answer-box { padding: 6px 10px; border-radius: 6px; }
:root[data-skin="rail"] .answer-head { margin-bottom: 3px; }
:root[data-skin="rail"] .answer-pre { font-size: 12.5px; line-height: 1.44; }
:root[data-skin="rail"] .answer-pre[data-collapsed="true"] { -webkit-line-clamp: 2; }
:root[data-skin="rail"] .media-item { flex-direction: row; align-items: center; gap: 8px; padding: 5px 8px; border-radius: 6px; }
:root[data-skin="rail"] .media-thumb { width: 44px; height: 44px; max-height: 44px; flex: 0 0 auto; border-radius: 4px; }
:root[data-skin="rail"] .action-bar { padding: 5px 12px 6px; }
:root[data-skin="rail"] .action-bar button { min-height: 24px; padding: 2px 8px; font-size: 11.5px; }

/* Skin: terminal */
:root[data-skin="terminal"] .card { border-radius: 5px; font-family: var(--font-mono); }
:root[data-skin="terminal"] .card-title,
:root[data-skin="terminal"] .pill,
:root[data-skin="terminal"] .meta-strip,
:root[data-skin="terminal"] .strip,
:root[data-skin="terminal"] .stepper,
:root[data-skin="terminal"] .action-bar button,
:root[data-skin="terminal"] .skin-trigger,
:root[data-skin="terminal"] .skin-option-label,
:root[data-skin="terminal"] .answer-label,
:root[data-skin="terminal"] .copy-btn,
:root[data-skin="terminal"] .mini-btn { font-family: var(--font-mono); }
:root[data-skin="terminal"] .card-title { font-size: 12px; letter-spacing: 0.02em; }
:root[data-skin="terminal"] .pill,
:root[data-skin="terminal"] .strip,
:root[data-skin="terminal"] .answer-box,
:root[data-skin="terminal"] .answer-empty,
:root[data-skin="terminal"] .banner,
:root[data-skin="terminal"] .media-item,
:root[data-skin="terminal"] .media-thumb,
:root[data-skin="terminal"] .skin-option,
:root[data-skin="terminal"] button { border-radius: 3px; }
:root[data-skin="terminal"] .header-progress-fill,
:root[data-skin="terminal"] .header-progress.is-active .header-progress-fill::after,
:root[data-skin="terminal"] .header-progress.is-indeterminate .header-progress-fill { border-radius: 0; }
:root[data-skin="terminal"] .stepper { counter-reset: gw-term; gap: 6px; }
:root[data-skin="terminal"] .step-dot { display: none; }
:root[data-skin="terminal"] .step-item::before { counter-increment: gw-term; content: "[" counter(gw-term) "]"; font-size: 10.5px; font-weight: 600; color: var(--ink-muted); }
:root[data-skin="terminal"] .step-item.done::before { content: "[✓]"; color: var(--ok-fg); }
:root[data-skin="terminal"] .step-item.current::before { content: "[>]"; color: var(--accent); }
:root[data-skin="terminal"] .step-item.is-warn::before { content: "[!]"; color: var(--warn-fg); }
:root[data-skin="terminal"] .step-item.is-error::before { content: "[×]"; color: var(--danger-fg); }

@media (max-width: 460px) {
  .skin-menu { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}

@media (max-width: 380px) {
  body { padding: 8px; }
  .card-head { padding: 9px 11px; }
  .card-inner { padding: 9px 11px 10px; }
  .action-bar { padding: 8px 11px 9px; }
  .skin-prefix { display: none; }
  .skin-menu { padding: 7px 10px 8px; }
  .pill-quiet::before { margin-right: 5px; }
  .stepper { gap: 5px; }
  .step-item { gap: 4px; font-size: 10.5px; }
  .step-item:not(:last-child)::after { min-width: 6px; margin-left: 1px; }
  .step-dot { width: 14px; height: 14px; }
  .step-item.done .step-dot::after { left: 5px; top: 2.5px; width: 3.5px; height: 6.5px; }
}

@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    transition-duration: 0.01ms !important;
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
  }
  .card-stream-bar::after { width: 100%; transform: none; background: var(--accent); opacity: 0.45; }
  .progress-ring.active::before { transform: rotate(45deg); }
  .progress-ring.active::after,
  .header-progress.is-active .header-progress-fill::after,
  .step-item.current .step-dot::before { display: none; }
  .header-progress.is-indeterminate .header-progress-fill { width: 42% !important; transform: none; }
  .dot-matrix.is-active .dot-cell { opacity: 0.72; transform: none; }
}

@media (pointer: coarse) { button { min-height: 36px; } }

@media (forced-colors: active) {
  .card { border-color: CanvasText; }
  .status-dot, .progress-ring, .header-progress, .step-dot, .dot-cell { forced-color-adjust: none; }
  .card-stream-bar { display: none; }
  :where(button, a, [tabindex="0"]):focus-visible { outline: 2px solid Highlight; }
}
</style>
</head>
<body>
<main class="card" id="card-root">
  <div class="card-stream-bar" id="card-stream-bar" hidden aria-hidden="true"></div>
  <header class="card-head">
    <div class="head-left">
      <span class="brand-mark">
        <span class="status-dot" id="card-dot" data-tone="neutral" aria-hidden="true"></span>
        <span class="progress-ring" id="card-ring" hidden aria-hidden="true"></span>
        <h1 class="card-title" id="card-title">Gemini Worker</h1>
      </span>
      <span class="pill pill-quiet" id="card-mode-pill" hidden></span>
      <span class="pill pill-quiet" id="card-model-pill" hidden></span>
    </div>
    <div class="head-right tabular">
      <span class="pill" id="card-state-pill">准备中</span>
      <span class="elapsed-txt" id="card-elapsed" hidden></span>
      <button type="button" class="skin-trigger" id="btn-card-skin" aria-haspopup="menu" aria-expanded="false" aria-controls="card-skin-menu" aria-label="切换卡片皮肤"><span class="skin-prefix">皮肤 · </span>Studio</button>
      <button type="button" class="theme-btn" id="btn-card-theme" aria-label="切换浅色或深色主题">深色</button>
    </div>
  </header>
  <div class="skin-menu" id="card-skin-menu" role="menu" aria-label="选择卡片皮肤" hidden>
    <button type="button" class="skin-option is-active" role="menuitemradio" data-skin-option="studio" aria-checked="true">
      <span class="skin-option-head"><span class="skin-option-label">Studio 经典</span><span class="skin-option-dot" aria-hidden="true"></span></span>
      <span class="skin-option-desc">进度环与三步阶段</span>
    </button>
    <button type="button" class="skin-option" role="menuitemradio" data-skin-option="kimi" aria-checked="false">
      <span class="skin-option-head"><span class="skin-option-label">Kimi 极简</span><span class="skin-option-dot" aria-hidden="true"></span></span>
      <span class="skin-option-desc">编号进度与静谧阅读</span>
    </button>
    <button type="button" class="skin-option" role="menuitemradio" data-skin-option="rail" aria-checked="false">
      <span class="skin-option-head"><span class="skin-option-label">紧凑胶囊</span><span class="skin-option-dot" aria-hidden="true"></span></span>
      <span class="skin-option-desc">低高度条状，适合密集对话</span>
    </button>
    <button type="button" class="skin-option" role="menuitemradio" data-skin-option="terminal" aria-checked="false">
      <span class="skin-option-head"><span class="skin-option-label">极客终端</span><span class="skin-option-dot" aria-hidden="true"></span></span>
      <span class="skin-option-desc">等宽遥测标尺与锐利圆角</span>
    </button>
  </div>
  <div class="header-progress" id="card-header-progress" hidden aria-hidden="true">
    <span class="header-progress-fill" id="card-header-progress-fill"></span>
  </div>

  <div class="card-inner">
    <div class="stepper" id="card-stepper" hidden role="list" aria-label="执行阶段"></div>
    <div class="meta-strip tabular" id="card-meta" hidden></div>
    <div class="strip" id="card-progress" hidden></div>
    <div class="strip" id="card-notice" hidden></div>
    <div id="card-body"></div>
    <div class="banner" id="card-banner" role="status" aria-live="polite" hidden></div>
  </div>

  <div class="action-bar" id="card-actions" role="toolbar" aria-label="任务操作">
    <div class="action-group" id="card-actions-left"></div>
    <div class="action-group" id="card-actions-right">
      <button type="button" class="btn-primary" id="btn-card-open-panel">打开总控台</button>
    </div>
  </div>
  <span class="sr-only" id="card-copy-tip" role="status" aria-live="polite"></span>
</main>

<script id="gw-card-bootstrap">
/*__GW_CARD_BOOTSTRAP__*/
</script>
<script>
(() => {
  'use strict';

  const APP_VERSION = window.__GW_VERSION__ || '0.1.0';
  const INITIAL_SKIN = "/*__GW_INITIAL_SKIN__*/";
  const VALID_SKINS = ['studio', 'kimi', 'rail', 'terminal'];
  const SKIN_SHORT_LABELS = { studio: 'Studio', kimi: 'Kimi', rail: '胶囊', terminal: '终端' };
  const POLL_INTERVAL_MS = 1200;
  const COLLAPSE_CHAR_THRESHOLD = 280;
  const COLLAPSE_LINE_THRESHOLD = 6;
  const PROTOCOL_VERSION = '2026-01-26';

  const isIframe = (() => {
    try { return window.parent && window.parent !== window; } catch { return false; }
  })();
  if (isIframe) document.documentElement.classList.add('in-iframe');

  const STATE_LABELS = {
    queued: '排队中',
    starting: '准备中',
    sending: '发送中',
    running: '执行中',
    awaiting_question: '待回复',
    done: '已完成',
    completed: '已完成',
    unconfirmed: '待核对',
    blocked: '已阻塞',
    canceled: '已取消',
    cancelled: '已取消',
    error: '执行失败',
    failed: '执行失败'
  };

  const state = {
    kind: 'loading', // loading | job | error
    job: null,
    errorInfo: null,
    loadingHint: '正在连接本机 Gemini Worker…',
    answerExpanded: false,
    answerJobId: null,
    busyOp: null,
    lastSyncedLabel: '',
    pollInFlight: false,
    pollTimer: null,
    elapsedTimer: null,
    baseElapsedSec: 0,
    baseElapsedAtMs: 0,
    hostConnected: false,
    themeOverride: null,
    skin: 'studio',
    skinLockedByUser: false,
    skinMenuOpen: false,
    sizeQueued: false
  };

  function el(tag, attrs, children) {
    const node = document.createElement(tag);
    if (attrs) {
      for (const [k, v] of Object.entries(attrs)) {
        if (v === null || v === undefined || v === false) continue;
        if (k === 'class') node.className = v;
        else if (k === 'text') node.textContent = String(v);
        else if (k.startsWith('on') && typeof v === 'function') node.addEventListener(k.slice(2), v);
        else node.setAttribute(k, v === true ? '' : String(v));
      }
    }
    if (children) {
      for (const c of (Array.isArray(children) ? children : [children])) {
        if (c === null || c === undefined) continue;
        node.appendChild(typeof c === 'string' ? document.createTextNode(c) : c);
      }
    }
    return node;
  }

  function normalizedJobState(job) {
    const raw = String((job && (job.state || job.worker_state)) || 'queued').trim().toLowerCase();
    if (raw === 'completed') return 'done';
    if (raw === 'cancelled') return 'canceled';
    if (raw === 'failed') return 'error';
    if (job && job.awaiting_question && raw === 'running') return 'awaiting_question';
    return raw;
  }

  function isActiveState(st) {
    return st === 'queued' || st === 'starting' || st === 'sending' || st === 'running' || st === 'awaiting_question';
  }

  function isTerminalState(st) {
    return st === 'done' || st === 'error' || st === 'canceled' || st === 'unconfirmed' || st === 'blocked';
  }

  function stateTone(st) {
    if (st === 'done') return 'ready';
    if (st === 'queued' || st === 'starting' || st === 'sending' || st === 'running') return 'active';
    if (st === 'awaiting_question' || st === 'unconfirmed') return 'warn';
    if (st === 'blocked' || st === 'error' || st === 'canceled') return 'error';
    return 'neutral';
  }

  function isImageJob(job) {
    if (!job) return false;
    const k = String(job.kind || job.task_kind || '').toLowerCase();
    return Boolean(job.expect_image || k === 'image' || k === 'generate_image');
  }

  function isVideoJob(job) {
    if (!job) return false;
    const k = String(job.kind || job.task_kind || '').toLowerCase();
    return Boolean(job.expect_video || k === 'video' || k === 'generate_video');
  }

  function formatElapsed(sec) {
    const n = Math.max(0, Math.floor(Number(sec) || 0));
    if (n < 60) return `${n}s`;
    const m = Math.floor(n / 60);
    const rem = n % 60;
    if (m < 60) return `${m}m ${String(rem).padStart(2, '0')}s`;
    return `${Math.floor(m / 60)}h ${m % 60}m`;
  }

  function formatShortJobId(rawId) {
    const full = String(rawId || '').trim().replace(/[-_]+$/g, '');
    if (!full) return '';
    if (full.length <= 12) return full;
    const head = full.slice(0, 6).replace(/[-_]+$/g, '');
    const tail = full.slice(-4).replace(/^[-_]+/g, '');
    return (head && tail) ? `${head}…${tail}` : full.slice(0, 8);
  }

  function basenameOf(p) {
    const s = String(p || '').trim();
    if (!s) return '';
    const parts = s.split(/[\\/]/);
    return parts[parts.length - 1] || s;
  }

  function formatByteSize(bytes) {
    const n = Math.max(0, Number(bytes) || 0);
    if (n < 1024) return `${n} B`;
    if (n < 1024 * 1024) return `${(n / 1024).toFixed(n < 10240 ? 1 : 0)} KB`;
    return `${(n / (1024 * 1024)).toFixed(1)} MB`;
  }

  function formatSyncTime(d) {
    const dt = d instanceof Date ? d : new Date();
    return `已同步 ${String(dt.getHours()).padStart(2, '0')}:${String(dt.getMinutes()).padStart(2, '0')}`;
  }

  function normalizeSkin(raw) {
    const k = String(raw || '').trim().toLowerCase();
    return VALID_SKINS.includes(k) ? k : 'studio';
  }

  function readStoredSkin() {
    try {
      const v = window.localStorage.getItem('gemini-worker.card.skin');
      return VALID_SKINS.includes(v) ? v : null;
    } catch { return null; }
  }

  function writeStoredSkin(skin) {
    try { window.localStorage.setItem('gemini-worker.card.skin', skin); } catch {}
  }

  // --- Theme & Host Vars ---
  const darkMQ = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
  const themeBtn = document.getElementById('btn-card-theme');

  function systemTheme() { return darkMQ && darkMQ.matches ? 'dark' : 'light'; }
  function effectiveTheme() { return state.themeOverride || systemTheme(); }

  function applyTheme(theme) {
    document.documentElement.classList.add('theme-switching');
    if (theme === 'dark' || theme === 'light') {
      document.documentElement.setAttribute('data-theme', theme);
    } else {
      document.documentElement.removeAttribute('data-theme');
    }
    void document.documentElement.offsetHeight;
    document.documentElement.classList.remove('theme-switching');
    if (themeBtn) {
      const cur = effectiveTheme();
      themeBtn.textContent = cur === 'dark' ? '浅色' : '深色';
      themeBtn.setAttribute('aria-label', cur === 'dark' ? '切换到浅色主题' : '切换到深色主题');
    }
  }

  if (darkMQ && typeof darkMQ.addEventListener === 'function') {
    darkMQ.addEventListener('change', () => { if (!state.themeOverride) applyTheme(null); });
  }
  if (themeBtn) {
    themeBtn.addEventListener('click', () => {
      const target = effectiveTheme() === 'dark' ? 'light' : 'dark';
      state.themeOverride = target === systemTheme() ? null : target;
      applyTheme(state.themeOverride);
    });
  }

  function applyHostStyleVariables(vars) {
    if (!vars || typeof vars !== 'object') return;
    for (const k of ['--color-background-primary', '--color-background-secondary', '--color-text-primary', '--color-text-secondary', '--color-border-primary', '--font-sans']) {
      if (typeof vars[k] === 'string' && vars[k].trim()) {
        document.documentElement.style.setProperty(k, vars[k].trim());
      }
    }
  }

  function applyHostContext(ctx) {
    if (!ctx || typeof ctx !== 'object') return;
    if (ctx.theme === 'dark' || ctx.theme === 'light') {
      state.themeOverride = ctx.theme;
      applyTheme(ctx.theme);
      if (themeBtn) themeBtn.hidden = true;
    }
    if (ctx.styles && ctx.styles.variables) applyHostStyleVariables(ctx.styles.variables);
  }

  // --- Copy Helper (zero jitter in-place) ---
  const copyTimers = new WeakMap();
  let lastCopyMsg = '';

  function legacyCopy(text) {
    const prev = document.activeElement;
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.setAttribute('readonly', '');
    ta.style.cssText = 'position:fixed;inset-block-start:0;opacity:0';
    document.body.appendChild(ta);
    ta.select();
    try { return document.execCommand('copy'); } catch { return false; }
    finally {
      ta.remove();
      if (prev && typeof prev.focus === 'function') prev.focus({ preventScroll: true });
    }
  }

  function reportCopy(button, ok) {
    const srTip = document.getElementById('card-copy-tip');
    clearTimeout(copyTimers.get(button));
    if (!button.dataset.origLabel) button.dataset.origLabel = button.textContent || '复制';
    const w = button.getBoundingClientRect ? Math.ceil(button.getBoundingClientRect().width) : 0;
    if (w > 0 && !button.style.minWidth) button.style.minWidth = `${w}px`;
    const msg = ok ? '已复制' : '复制失败';
    button.textContent = msg;
    button.setAttribute(ok ? 'data-copied' : 'data-failed', '');
    if (srTip) {
      let announce = msg;
      if (announce === lastCopyMsg) announce += '\u00A0';
      lastCopyMsg = announce;
      requestAnimationFrame(() => { srTip.textContent = announce; });
    }
    copyTimers.set(button, setTimeout(() => {
      button.removeAttribute('data-copied');
      button.removeAttribute('data-failed');
      button.textContent = button.dataset.origLabel || '复制';
      button.style.minWidth = '';
      if (srTip) srTip.textContent = '';
    }, 1800));
  }

  async function copyRawText(button, text) {
    const raw = String(text || '');
    if (!raw.trim()) return;
    try {
      if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
        await navigator.clipboard.writeText(raw);
        reportCopy(button, true);
        return;
      }
      throw new Error('no_clipboard');
    } catch {
      reportCopy(button, legacyCopy(raw));
    }
  }

  // --- SEP-1865 RPC Bridge ---
  let rpcNextId = 1;
  const rpcPending = new Map();

  function postRPC(msg) { if (isIframe) window.parent.postMessage(msg, '*'); }
  function notifyHost(method, params) { postRPC({ jsonrpc: '2.0', method, params: params || {} }); }

  function callHostRequest(method, params) {
    return new Promise((resolve, reject) => {
      if (!isIframe) { reject(new Error('standalone')); return; }
      const id = rpcNextId++;
      rpcPending.set(id, { resolve, reject });
      postRPC({ jsonrpc: '2.0', id, method, params: params || {} });
      setTimeout(() => {
        if (rpcPending.has(id)) { rpcPending.delete(id); reject(new Error('rpc_timeout')); }
      }, 15000);
    });
  }

  function scheduleReportSize() {
    if (!isIframe || !state.hostConnected || state.sizeQueued) return;
    state.sizeQueued = true;
    requestAnimationFrame(() => {
      state.sizeQueued = false;
      if (!isIframe || !state.hostConnected) return;
      notifyHost('ui/notifications/size-changed', {
        width: Math.ceil(document.documentElement.clientWidth),
        height: Math.ceil(document.documentElement.scrollHeight)
      });
    });
  }

  function extractPayload(params) {
    if (!params || typeof params !== 'object') return null;
    if (params.structuredContent && typeof params.structuredContent === 'object') return params.structuredContent;
    if (Array.isArray(params.content)) {
      for (const item of params.content) {
        if (item && item.type === 'text' && typeof item.text === 'string') {
          try { return JSON.parse(item.text); } catch {}
        }
      }
    }
    return params;
  }

  function showBanner(msg, tone) {
    const box = document.getElementById('card-banner');
    if (!box) return;
    if (!msg) { box.hidden = true; box.textContent = ''; box.removeAttribute('data-tone'); }
    else {
      box.textContent = msg;
      if (tone) box.setAttribute('data-tone', tone); else box.removeAttribute('data-tone');
      box.hidden = false;
    }
    scheduleReportSize();
  }

  // --- Skin Switcher ---
  function syncSkinUI(skin) {
    const btn = document.getElementById('btn-card-skin');
    if (btn) {
      btn.textContent = '';
      btn.appendChild(el('span', { class: 'skin-prefix', text: '皮肤 · ' }));
      btn.appendChild(document.createTextNode(SKIN_SHORT_LABELS[skin] || 'Studio'));
    }
    document.querySelectorAll('#card-skin-menu [data-skin-option]').forEach((opt) => {
      const active = opt.getAttribute('data-skin-option') === skin;
      opt.classList.toggle('is-active', active);
      opt.setAttribute('aria-checked', active ? 'true' : 'false');
    });
  }

  function applyRingState(dot, ring, mode) {
    if (!ring || !dot) return;
    const toneMap = { active: 'active', complete: 'ready', review: 'warn', error: 'error' };
    if (mode && toneMap[mode]) dot.setAttribute('data-tone', toneMap[mode]);
    if (!mode || state.skin === 'kimi' || state.skin === 'rail') {
      ring.hidden = true;
      ring.className = 'progress-ring';
      dot.hidden = false;
      return;
    }
    dot.hidden = true;
    ring.hidden = false;
    ring.className = `progress-ring ${mode}`;
  }

  function applySkin(rawSkin, opts) {
    const skin = normalizeSkin(rawSkin);
    const o = opts || {};
    state.skin = skin;
    document.documentElement.setAttribute('data-skin', skin);
    syncSkinUI(skin);
    if (o.userInitiated) { state.skinLockedByUser = true; writeStoredSkin(skin); }
    if (o.notifyServer && isIframe && state.hostConnected) {
      callHostRequest('tools/call', {
        name: 'worker_ui_action',
        arguments: { action: 'set_card_skin', skin }
      }).catch(() => {});
    }
    const dot = document.getElementById('card-dot');
    const ring = document.getElementById('card-ring');
    if (state.kind === 'job' && state.job) applyRingState(dot, ring, computeJobProgress(state.job).ring);
    else if (state.kind === 'loading') applyRingState(dot, ring, 'active');
    else if (state.kind === 'error') applyRingState(dot, ring, 'error');
    scheduleReportSize();
  }

  function setSkinMenuOpen(open, restoreFocus) {
    const btn = document.getElementById('btn-card-skin');
    const menu = document.getElementById('card-skin-menu');
    if (!btn || !menu) return;
    state.skinMenuOpen = Boolean(open);
    menu.hidden = !state.skinMenuOpen;
    btn.setAttribute('aria-expanded', state.skinMenuOpen ? 'true' : 'false');
    if (restoreFocus) btn.focus();
    scheduleReportSize();
  }

  const skinBtn = document.getElementById('btn-card-skin');
  const skinMenu = document.getElementById('card-skin-menu');
  if (skinBtn && skinMenu) {
    skinBtn.addEventListener('click', (e) => {
      e.stopPropagation();
      setSkinMenuOpen(!state.skinMenuOpen, false);
      if (state.skinMenuOpen) {
        const cur = skinMenu.querySelector(`[data-skin-option="${state.skin}"]`) || skinMenu.querySelector('[data-skin-option]');
        if (cur) cur.focus();
      }
    });
    skinMenu.addEventListener('click', (e) => {
      e.stopPropagation();
      const opt = e.target && e.target.closest ? e.target.closest('[data-skin-option]') : null;
      if (!opt) return;
      applySkin(opt.getAttribute('data-skin-option'), { userInitiated: true, notifyServer: true });
      setSkinMenuOpen(false, true);
    });
    skinMenu.addEventListener('keydown', (e) => {
      const items = Array.from(skinMenu.querySelectorAll('[data-skin-option]'));
      const idx = items.indexOf(document.activeElement);
      if (e.key === 'ArrowRight' || e.key === 'ArrowDown') { e.preventDefault(); items[(idx + 1 + items.length) % items.length].focus(); }
      else if (e.key === 'ArrowLeft' || e.key === 'ArrowUp') { e.preventDefault(); items[(idx - 1 + items.length) % items.length].focus(); }
      else if (e.key === 'Home') { e.preventDefault(); items[0].focus(); }
      else if (e.key === 'End') { e.preventDefault(); items[items.length - 1].focus(); }
    });
    document.addEventListener('click', () => { if (state.skinMenuOpen) setSkinMenuOpen(false, false); });
  }

  // --- Polling ---
  function stopPolling() {
    if (state.pollTimer) { clearInterval(state.pollTimer); state.pollTimer = null; }
    if (state.elapsedTimer) { clearInterval(state.elapsedTimer); state.elapsedTimer = null; }
  }

  function currentElapsedSec() {
    if (!state.job) return 0;
    const st = normalizedJobState(state.job);
    if (!isActiveState(st)) return state.baseElapsedSec;
    return state.baseElapsedSec + Math.max(0, Math.floor((Date.now() - state.baseElapsedAtMs) / 1000));
  }

  function updateElapsed() {
    const node = document.getElementById('card-elapsed');
    if (!node || state.kind !== 'job' || !state.job) return;
    node.textContent = formatElapsed(currentElapsedSec());
    node.hidden = false;
  }

  async function pollJobStatusOnce(manual) {
    const jid = state.job && (state.job.job_id || state.job.id);
    if (state.kind !== 'job' || !jid || state.pollInFlight || (manual && state.busyOp)) return;
    if (!isIframe || !state.hostConnected) {
      if (manual) {
        state.busyOp = 'refresh';
        render();
        setTimeout(() => {
          state.busyOp = null;
          state.lastSyncedLabel = formatSyncTime(new Date());
          render();
          showBanner('静态预览模式：真实会话中将按 1.2s 自动轮询最新进度。');
        }, 260);
      }
      return;
    }
    state.pollInFlight = true;
    if (manual) { state.busyOp = 'refresh'; render(); }
    try {
      const res = await callHostRequest('tools/call', {
        name: 'worker_ui_action',
        arguments: { action: 'job_status', job_id: jid }
      });
      const data = extractPayload(res);
      if (res && res.isError) {
        if (manual) showBanner((data && (data.error || data.message)) || '刷新状态失败', 'error');
      } else if (data) {
        if (manual) state.lastSyncedLabel = formatSyncTime(new Date());
        ingestPayload(data);
        if (manual) showBanner('');
      }
    } catch (err) {
      if (manual) showBanner('状态同步失败：' + ((err && err.message) || '连接中断'), 'error');
    } finally {
      state.pollInFlight = false;
      if (manual) { state.busyOp = null; render(); }
    }
  }

  function syncPolling() {
    const st = state.job ? normalizedJobState(state.job) : '';
    if (state.kind !== 'job' || !state.job || !isActiveState(st) || isTerminalState(st)) {
      stopPolling();
      return;
    }
    if (isIframe && state.hostConnected) {
      if (!state.elapsedTimer) {
        state.elapsedTimer = setInterval(() => { if (!document.hidden) updateElapsed(); }, 1000);
      }
      if (!state.pollTimer) {
        state.pollTimer = setInterval(() => {
          if (document.hidden || state.busyOp) return;
          pollJobStatusOnce(false);
        }, POLL_INTERVAL_MS);
      }
    }
  }

  function ingestPayload(raw) {
    if (!raw || typeof raw !== 'object') return;
    if (typeof raw.card_skin === 'string' && !state.skinLockedByUser) {
      applySkin(raw.card_skin, { userInitiated: false, notifyServer: false });
    }
    const candidate = (raw.job && typeof raw.job === 'object') ? raw.job : raw;
    if (candidate.job_id || candidate.id || candidate.state || candidate.worker_state) {
      const normalized = Object.assign({}, candidate);
      if (!normalized.job_id && normalized.id) normalized.job_id = normalized.id;
      const prevId = state.answerJobId;
      if (prevId !== normalized.job_id) {
        state.answerJobId = normalized.job_id;
        state.answerExpanded = false;
      }
      state.kind = 'job';
      state.job = normalized;
      state.baseElapsedSec = Number(normalized.elapsed_s) || 0;
      state.baseElapsedAtMs = Date.now();
      render();
      syncPolling();
      return;
    }
    if (raw.error || raw.error_message) {
      state.kind = 'error';
      state.errorInfo = raw;
      stopPolling();
      render();
    }
  }

  function createDotMatrix(active) {
    return el('span', { class: active ? 'dot-matrix is-active' : 'dot-matrix', 'aria-hidden': 'true' }, [
      el('span', { class: 'dot-cell' }),
      el('span', { class: 'dot-cell' }),
      el('span', { class: 'dot-cell' })
    ]);
  }

  function applyHeaderProgress(track, fill, mode, pct) {
    if (!track || !fill) return;
    if (!mode) { track.hidden = true; track.className = 'header-progress'; fill.style.width = '0%'; return; }
    track.hidden = false;
    track.className = `header-progress ${mode}`;
    if (mode !== 'is-indeterminate') {
      fill.style.width = `${Math.max(0, Math.min(100, Number(pct) || 0))}%`;
    }
  }

  function computeJobProgress(job) {
    const st = normalizedJobState(job);
    const hasStreaming = Boolean(typeof job.partial_answer === 'string' && job.partial_answer.trim().length > 0);
    if (st === 'queued') return { mode: 'is-active', pct: 18, ring: 'active' };
    if (st === 'starting') return { mode: 'is-active', pct: 32, ring: 'active' };
    if (st === 'sending') return { mode: 'is-active', pct: 48, ring: 'active' };
    if (st === 'awaiting_question') return { mode: 'is-warn', pct: 74, ring: 'review' };
    if (st === 'running') return { mode: 'is-active', pct: hasStreaming ? 84 : 66, ring: 'active' };
    if (st === 'done') return { mode: 'is-complete', pct: 100, ring: 'complete' };
    if (st === 'unconfirmed') return { mode: 'is-warn', pct: 88, ring: 'review' };
    if (st === 'blocked' || st === 'error' || st === 'canceled') return { mode: 'is-danger', pct: 100, ring: 'error' };
    return { mode: 'is-active', pct: 18, ring: 'active' };
  }

  function isAgentJob(job) {
    if (!job || typeof job !== 'object') return false;
    const mode = String(job.mode || '').toLowerCase();
    const route = String(job.route_lane || '').toLowerCase();
    return mode === 'agent' || mode === 'gemini_agent' || route === 'gemini_agent';
  }

  function renderStepper(container, job) {
    if (!container) return;
    const st = normalizedJobState(job);
    const agent = isAgentJob(job);
    let step1Label = agent ? '送达智能体' : '送达 Gemini';
    let step2Label = agent ? '智能体处理中' : 'Gemini 生成中';
    if (st === 'awaiting_question') step2Label = '等待回复提问';
    else if (isImageJob(job)) step2Label = 'Gemini 生图中';
    else if (isVideoJob(job)) step2Label = 'Gemini 生视频中';

    let s1 = 'pending', s2 = 'pending', s3 = 'pending', s3Label = '结果就绪';
    if (st === 'queued' || st === 'starting' || st === 'sending') {
      s1 = 'current';
    } else if (st === 'running') {
      s1 = 'done'; s2 = 'current';
    } else if (st === 'awaiting_question') {
      s1 = 'done'; s2 = 'is-warn';
    } else if (st === 'done') {
      s1 = 'done'; s2 = 'done'; s3 = 'done';
    } else if (st === 'unconfirmed') {
      s1 = 'done'; s2 = 'is-warn'; s3 = 'is-warn'; s3Label = '待核对';
    } else if (st === 'blocked') {
      s1 = 'done'; s2 = 'is-error'; s3 = 'is-error'; s3Label = '已阻塞';
    } else if (st === 'error') {
      s1 = 'done'; s2 = 'is-error'; s3 = 'is-error'; s3Label = '执行失败';
    } else if (st === 'canceled') {
      s1 = 'done'; s2 = 'is-error'; s3 = 'is-error'; s3Label = '已取消';
    }
    container.textContent = '';
    [{ label: step1Label, cls: s1 }, { label: step2Label, cls: s2 }, { label: s3Label, cls: s3 }].forEach((it) => {
      container.appendChild(el('div', { class: it.cls ? `step-item ${it.cls}` : 'step-item', role: 'listitem' }, [
        el('span', { class: 'step-dot', 'aria-hidden': 'true' }),
        el('span', { class: 'step-label', text: it.label })
      ]));
    });
    container.hidden = false;
  }

  function laneLabel(job) {
    const mode = String(job.mode || '').toLowerCase();
    const route = String(job.route_lane || '').toLowerCase();
    if (isAgentJob(job)) return 'Agent · 常驻流';
    if (job.devspace_project || route === 'gemini_chat_devspace') return 'Chat · DevSpace';
    if (mode === 'task' || mode === 'gemini_task' || route === 'gemini_task') return 'Task';
    return 'Chat';
  }

  function render() {
    const streamBar = document.getElementById('card-stream-bar');
    const dot = document.getElementById('card-dot');
    const ring = document.getElementById('card-ring');
    const hProg = document.getElementById('card-header-progress');
    const hProgFill = document.getElementById('card-header-progress-fill');
    const stepper = document.getElementById('card-stepper');
    const modePill = document.getElementById('card-mode-pill');
    const modelPill = document.getElementById('card-model-pill');
    const statePill = document.getElementById('card-state-pill');
    const elapsedEl = document.getElementById('card-elapsed');
    const metaStrip = document.getElementById('card-meta');
    const progStrip = document.getElementById('card-progress');
    const noticeStrip = document.getElementById('card-notice');
    const bodyEl = document.getElementById('card-body');
    const actionsLeft = document.getElementById('card-actions-left');

    if (streamBar) streamBar.hidden = state.kind !== 'loading';
    applyRingState(dot, ring, null);
    applyHeaderProgress(hProg, hProgFill, null, 0);
    stepper.hidden = true; stepper.textContent = '';
    modePill.hidden = true; modelPill.hidden = true; elapsedEl.hidden = true;
    metaStrip.hidden = true; metaStrip.textContent = '';
    progStrip.hidden = true; progStrip.textContent = ''; progStrip.removeAttribute('data-tone');
    noticeStrip.hidden = true; noticeStrip.textContent = ''; noticeStrip.removeAttribute('data-tone');
    bodyEl.textContent = ''; actionsLeft.textContent = '';

    if (state.kind === 'loading') {
      applyRingState(dot, ring, 'active');
      applyHeaderProgress(hProg, hProgFill, 'is-indeterminate', 36);
      statePill.textContent = '执行中';
      statePill.setAttribute('data-tone', 'active');
      bodyEl.appendChild(el('div', { class: 'answer-empty' }, [
        el('span', { class: 'loading-row' }, [createDotMatrix(true), el('span', { text: state.loadingHint })])
      ]));
      scheduleReportSize();
      return;
    }

    if (state.kind === 'error') {
      const err = state.errorInfo || {};
      applyRingState(dot, ring, 'error');
      applyHeaderProgress(hProg, hProgFill, 'is-danger', 100);
      statePill.textContent = '调用失败';
      statePill.setAttribute('data-tone', 'error');
      noticeStrip.textContent = err.error_message || err.error || '执行失败，请检查本机 Gemini Worker 状态。';
      noticeStrip.setAttribute('data-tone', 'error');
      noticeStrip.hidden = false;
      scheduleReportSize();
      return;
    }

    const job = state.job;
    if (!job) { scheduleReportSize(); return; }
    const st = normalizedJobState(job);
    const active = isActiveState(st);
    const tone = stateTone(st);
    const prog = computeJobProgress(job);

    applyRingState(dot, ring, prog.ring);
    applyHeaderProgress(hProg, hProgFill, prog.mode, prog.pct);
    renderStepper(stepper, job);

    const titleEl = document.getElementById('card-title');
    if (titleEl) titleEl.textContent = isAgentJob(job) ? 'GeminiCrew' : 'Gemini Worker';
    modePill.textContent = laneLabel(job);
    modePill.hidden = false;
    const model = String(job.actual_model || job.model || '').trim();
    if (model) { modelPill.textContent = model; modelPill.hidden = false; }

    statePill.textContent = STATE_LABELS[st] || st;
    statePill.setAttribute('data-tone', tone);
    elapsedEl.textContent = formatElapsed(currentElapsedSec());
    elapsedEl.hidden = false;

    // Meta row
    const metaNodes = [];
    const jid = String(job.job_id || job.id || '').trim();
    if (jid) {
      metaNodes.push(el('button', {
        type: 'button',
        class: 'meta-item meta-id-btn',
        id: 'btn-card-copy-id',
        title: `点击复制完整任务 ID：${jid}`,
        'aria-label': `复制完整任务 ID ${jid}`,
        text: `#${formatShortJobId(jid)}`,
        onclick: (ev) => copyRawText(ev.currentTarget, jid)
      }));
    }
    const dsProj = String(job.devspace_project || '').trim();
    if (dsProj) {
      metaNodes.push(el('span', { class: 'meta-item', title: `DevSpace 工作区：${dsProj}`, text: `工作区：${basenameOf(dsProj)}` }));
    } else if (job.project) {
      metaNodes.push(el('span', { class: 'meta-item', text: `项目：${job.project}` }));
    }
    const atts = Array.isArray(job.attachments) ? job.attachments : [];
    if (atts.length > 0) {
      metaNodes.push(el('span', { class: 'meta-item', title: `附件：${atts.map(basenameOf).join('、')}`, text: `${atts.length} 个附件` }));
    }
    const imgs = Array.isArray(job.images) ? job.images : [];
    const vids = Array.isArray(job.videos) ? job.videos : [];
    if (imgs.length > 0) metaNodes.push(el('span', { class: 'meta-item', text: `${imgs.length} 张图片` }));
    if (vids.length > 0) metaNodes.push(el('span', { class: 'meta-item', text: `${vids.length} 个视频` }));
    if (metaNodes.length) {
      metaNodes.forEach((n) => metaStrip.appendChild(n));
      metaStrip.hidden = false;
    }

    // Awaiting question / blocker / error banners
    if (st === 'awaiting_question' || job.awaiting_question) {
      noticeStrip.textContent = job.question ? `Gemini 正在等待回复提问：${job.question}` : 'Gemini 正在等待你回复提问，请调用 answer_question 或在 Gemini.app 中确认。';
      noticeStrip.setAttribute('data-tone', 'warn');
      noticeStrip.hidden = false;
    } else if (st === 'blocked' && job.blocked_reason) {
      noticeStrip.textContent = `已阻塞：${job.blocked_reason}`;
      noticeStrip.setAttribute('data-tone', 'error');
      noticeStrip.hidden = false;
    } else if (st === 'unconfirmed') {
      noticeStrip.textContent = '提交点后状态未确认，已拦截重复发送。请使用只读 recover_answer 核对。';
      noticeStrip.setAttribute('data-tone', 'warn');
      noticeStrip.hidden = false;
    } else if (st === 'error' || job.error_message || job.error) {
      noticeStrip.textContent = String(job.error_message || job.error || '任务执行异常');
      noticeStrip.setAttribute('data-tone', 'error');
      noticeStrip.hidden = false;
    }

    // Active progress line
    if (active && st !== 'awaiting_question') {
      const partialLen = typeof job.partial_answer === 'string' ? job.partial_answer.trim().length : 0;
      let msg = '任务已入队，等待调度执行…';
      if (st === 'starting') msg = isAgentJob(job) ? '正在切换至 Your Gemini / 智能体视图…' : '正在准备本机 Gemini.app 会话…';
      else if (st === 'sending') msg = isAgentJob(job) ? '正在送达智能体…' : '正在送达 Gemini.app…';
      else if (st === 'running') {
        if (partialLen > 0) msg = `正在接收回复 · 约 ${partialLen} 字…`;
        else if (isImageJob(job)) msg = '正在生成图片，请稍候…';
        else if (isVideoJob(job)) msg = '正在生成视频，请稍候…';
        else msg = isAgentJob(job) ? '等待智能体回复（支持多气泡合并）…' : '等待 Gemini 首字回复…';
      }
      progStrip.appendChild(el('span', { class: 'prog-row' }, [createDotMatrix(true), el('span', { text: msg })]));
      progStrip.setAttribute('data-tone', 'active');
      progStrip.hidden = false;
    }

    // Images / videos gallery
    const mediaList = imgs.map((im) => ({ item: im, kind: 'image' })).concat(vids.map((vd) => ({ item: vd, kind: 'video' })));
    if (mediaList.length > 0) {
      const gallery = el('section', { class: 'media-gallery', 'aria-label': '生成媒体' });
      mediaList.forEach(({ item, kind }, idx) => {
        if (!item || typeof item !== 'object') return;
        const fname = String(item.filename || basenameOf(item.path) || `${kind}-${idx + 1}`);
        const children = [];
        if (typeof item.preview_data_url === 'string' && /^data:image\//i.test(item.preview_data_url)) {
          children.push(el('img', { class: 'media-thumb', src: item.preview_data_url, alt: `预览：${fname}`, loading: 'eager' }));
        }
        const meta = [];
        if (Number(item.width) > 0 && Number(item.height) > 0) meta.push(`${item.width}×${item.height}`);
        if (Number(item.size_bytes) > 0) meta.push(formatByteSize(item.size_bytes));
        const copyPath = String(item.copied_to || item.path || '').trim();
        children.push(el('div', { class: 'media-meta-row' }, [
          el('div', { class: 'media-meta-text tabular' }, [
            el('span', { class: 'media-meta-name', text: fname }),
            meta.length ? el('span', { text: `· ${meta.join(' · ')}` }) : null
          ]),
          copyPath ? el('button', {
            type: 'button',
            class: 'copy-btn',
            title: `复制路径：${copyPath}`,
            text: '复制路径',
            onclick: (ev) => copyRawText(ev.currentTarget, copyPath)
          }) : null
        ]));
        gallery.appendChild(el('div', { class: 'media-item' }, children));
      });
      bodyEl.appendChild(gallery);
    }

    // Answer or partial text
    const hasVerified = st === 'done' && typeof job.answer === 'string' && job.answer.trim().length > 0;
    const hasPartial = !hasVerified && typeof job.partial_answer === 'string' && job.partial_answer.trim().length > 0;
    const contentText = hasVerified ? job.answer : (hasPartial ? job.partial_answer : '');
    if (contentText) {
      const isLong = contentText.length > COLLAPSE_CHAR_THRESHOLD || contentText.split('\n').length > COLLAPSE_LINE_THRESHOLD;
      const collapsed = isLong && !state.answerExpanded;
      const tools = [];
      if (isLong) {
        tools.push(el('button', {
          type: 'button',
          class: 'mini-btn',
          id: 'btn-card-expand',
          'aria-expanded': collapsed ? 'false' : 'true',
          text: collapsed ? `展开全部（${contentText.length} 字）` : '收起正文',
          onclick: () => { state.answerExpanded = !state.answerExpanded; render(); }
        }));
      }
      tools.push(el('button', {
        type: 'button',
        class: 'copy-btn',
        id: 'btn-card-copy',
        text: '复制回复',
        onclick: (ev) => copyRawText(ev.currentTarget, contentText)
      }));
      bodyEl.appendChild(el('section', { class: 'answer-box' }, [
        el('div', { class: 'answer-head' }, [
          el('span', { class: 'answer-label', text: hasVerified ? '回复正文' : '实时预览（等待终态确认）' }),
          el('div', { class: 'answer-tools' }, tools)
        ]),
        el('pre', { class: 'answer-pre', id: 'card-answer-text', 'data-collapsed': collapsed ? 'true' : null, text: contentText })
      ]));
    } else if (active && mediaList.length === 0 && st !== 'awaiting_question') {
      bodyEl.appendChild(el('div', {
        class: 'answer-empty',
        text: isImageJob(job) ? '任务已派发至 Gemini.app，等待生成图片返回…'
          : (isVideoJob(job) ? '任务已派发至 Gemini.app，等待生成视频返回…' : '任务已在 Gemini.app 中处理，等待回复抵达…')
      }));
    }

    // Footer actions
    const isRefreshing = state.busyOp === 'refresh';
    actionsLeft.appendChild(el('button', {
      type: 'button',
      class: 'btn-flat',
      id: 'btn-card-refresh',
      disabled: isRefreshing,
      text: isRefreshing ? '刷新中…' : '刷新',
      onclick: () => pollJobStatusOnce(true)
    }));
    if (state.lastSyncedLabel) {
      actionsLeft.appendChild(el('span', { class: 'sync-hint tabular', id: 'card-sync-hint', text: state.lastSyncedLabel }));
    }

    scheduleReportSize();
  }

  const openPanelBtn = document.getElementById('btn-card-open-panel');
  if (openPanelBtn) {
    openPanelBtn.addEventListener('click', () => {
      if (isIframe && state.hostConnected) {
        callHostRequest('tools/call', { name: 'health_check', arguments: {} }).catch(() => {});
      } else {
        showBanner('静态预览模式：在真实会话中将打开 Gemini Worker 总控台。');
      }
    });
  }

  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && state.skinMenuOpen) setSkinMenuOpen(false, true);
  });

  if (isIframe) {
    window.addEventListener('message', (ev) => {
      const msg = ev.data;
      if (!msg || typeof msg !== 'object' || msg.jsonrpc !== '2.0') return;
      if (msg.id !== undefined && (msg.result !== undefined || msg.error !== undefined)) {
        const p = rpcPending.get(msg.id);
        if (p) { rpcPending.delete(msg.id); if (msg.error) p.reject(new Error(msg.error.message || 'rpc_error')); else p.resolve(msg.result); }
        return;
      }
      if (msg.method === 'ping' && msg.id !== undefined) { postRPC({ jsonrpc: '2.0', id: msg.id, result: {} }); return; }
      if (msg.method === 'ui/notifications/host-context-changed') applyHostContext(msg.params);
      else if (msg.method === 'ui/notifications/tool-input') {
        const args = (msg.params && msg.params.arguments) || {};
        if (typeof args.prompt === 'string' && args.prompt.trim()) {
          const clipped = args.prompt.trim().slice(0, 80);
          state.loadingHint = `正在派发至 Gemini.app：“${clipped}${args.prompt.trim().length > 80 ? '…' : ''}”`;
        }
        if (state.kind === 'loading') render();
      } else if (msg.method === 'ui/notifications/tool-result') {
        const incoming = extractPayload(msg.params);
        if (msg.params && msg.params.isError) {
          state.kind = 'error';
          state.errorInfo = incoming || { error: '工具执行失败' };
          stopPolling();
          render();
        } else if (incoming) ingestPayload(incoming);
      } else if (msg.method === 'ui/notifications/tool-cancelled') {
        stopPolling();
        showBanner('工具调用已取消。', 'warn');
      }
    });

    callHostRequest('ui/initialize', {
      protocolVersion: PROTOCOL_VERSION,
      appInfo: { name: 'gemini-worker-card', version: APP_VERSION },
      appCapabilities: {}
    }).then((res) => {
      state.hostConnected = true;
      if (res && res.hostContext) applyHostContext(res.hostContext);
      notifyHost('ui/notifications/initialized', {});
      scheduleReportSize();
      if (typeof ResizeObserver !== 'undefined') {
        new ResizeObserver(() => scheduleReportSize()).observe(document.documentElement);
      }
      syncPolling();
    }).catch(() => {});
  }

  window.__GW_CARD_UPDATE__ = (payload) => ingestPayload(payload);

  const initialSkin = (() => {
    const serverSkin = normalizeSkin(window.__GW_INITIAL_SKIN__ || INITIAL_SKIN);
    if (serverSkin !== 'studio' || isIframe) return serverSkin;
    return readStoredSkin() || serverSkin;
  })();
  applySkin(initialSkin, { userInitiated: false, notifyServer: false });
  applyTheme(state.themeOverride);
  if (window.__GW_INITIAL_DATA__) ingestPayload(window.__GW_INITIAL_DATA__);
  else render();
})();
</script>
</body>
</html>
"""##
}
