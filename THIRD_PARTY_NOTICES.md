# Third-Party Notices

This repository (`GeminiCrew`) derives from upstream open-source MIT-licensed software and retains all original copyright and license notices verbatim.

## 1. `ginhoor/gemini-worker-mcp` (MIT License)

- Upstream repository: `https://github.com/ginhoor/gemini-worker-mcp`
- Original license text: preserved verbatim at [`LICENSE`](LICENSE).
- Derived components: macOS Swift core, queue store, MCP server, MCP App UI host, CLI entrypoint, and test harness (including local branch `feat/devspace-dual-mode` additions for DevSpace workspace pass-through, `GEMINI_WORKER_SUBAGENT=1` anti-recursion guard, and 4-skin live progress card).

## 2. `vorojar/gemini-ax` (MIT License)

- Upstream repository: `https://github.com/vorojar/gemini-ax`
- Original license text: preserved verbatim at [`App/LICENSE`](App/LICENSE).
- Derived components: macOS Accessibility (`AXUIElement`) driver primitives (`App/Desktop.swift` and related AX helpers).

## GeminiCrew Additions

- `App/YourGeminiAgent.swift`: live-probed `Gemini.app` persistent `Your Gemini` / `智能体` sidebar, anchor, reaction, and multi-bubble isolation/merge helpers.
- `gemini_agent` lane integration, dual-mode `gemini_chat` / `gemini_task`, and `io.github.harzva.geminicrew` packaging.
