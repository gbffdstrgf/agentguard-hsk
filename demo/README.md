# AgentGuard — Demo Video

**File:** [`agentguard-demo.mp4`](agentguard-demo.mp4) — 56 seconds, 1280×720, H.264, 30 fps, no audio, 980,797 bytes (~0.94 MB)

## Self-made note

This video was **made by us from scratch** for the HSK Chain Horizon Hackathon
submission: every slide was written as an HTML page by our team, the app
screenshots are real captures of our own `frontend/index.html`, and the video
was assembled locally with **ffmpeg** from **headless Google Chrome
screenshots**. No stock footage, templates, screen-recording tools, or
third-party assets were used, and nothing was uploaded anywhere.

## How it was made

1. Served `frontend/` locally (`python3 -m http.server`) and captured the
   live app with headless Chrome (`--headless=new --virtual-time-budget`),
   routed through the local egress relay so the page's real JSON-RPC call to
   HSK Chain testnet succeeded — the screenshot shows the **real live testnet
   block 36,467,540** and the badge “chain: HSK testnet live”.
2. Wrote 5 dark-theme HTML slides (1280×720) matching the app's design and
   screenshotted each the same way.
3. Assembled with ffmpeg: each still became a segment with 0.4 s fade-in /
   fade-out; the full-page app capture is shown as a slow vertical pan.
   Segments were concatenated into the final H.264 MP4.

## Contents (56 s total)

| Time | Segment | Content |
|---|---|---|
| 0:00–0:06 | Slide 1 — Title | **AgentGuard — AI Trading Agent with On-Chain Risk Guardrails.** HSK Chain Horizon Hackathon · Seoul, Track 1: AI Agent Trading, HashKey Chain. “The agent proposes. The contract disposes.” |
| 0:06–0:13 | Slide 2 — Problem | AI trading agents are easy to demo and hard to trust: risk controls living only in agent code/UI can be ignored or bugged away; a bad prompt or runaway loop can over-trade or drain a vault; users cannot verify the agent stayed inside their limits. |
| 0:13–0:21 | Slide 3 — Solution | Risk limits enforced by the **AgentGuardVault** contract on HSK Chain: `maxTradeBps` size cap, stop-loss auto-pause on `stopLossBps` breach (`RiskBreached`, owner-only unpause), cooldown blocks + daily trade limit on every `recordTrade`, agent address has **no withdrawal rights**, conversational UI sliders map 1:1 to on-chain params. |
| 0:21–0:31 | App screenshot (top) | The real demo UI: simulated HSK/USDT price (labelled **simulated**), RSI + momentum signal, **live testnet block 36,467,540 (real, via JSON-RPC)**, risk sliders, MetaMask connect + “Record last trade on-chain”, agent log explaining its decisions. Contract shown: `0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb`. |
| 0:31–0:41 | App screenshot (full page, slow pan) | Scroll through the wallet / on-chain recording panel and the full conversational agent log. |
| 0:41–0:49 | Slide 4 — Live proof | Deployed & tested on HSK Chain Testnet (chainId 133), verified on-chain 2026-12-01. Contract `0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb`; deposit 0.01 HSK tx `0xd3f989ad6ea026198fc536e00b2270cd2334ef71e997f515697c8cbceb4d98f1`; recordTrade (+120 bps) tx `0x6e392fd2fec42636e0b4f7d33db6a0533cf20e2222e3092a1678a4ad1fcfe875`; cumulative PnL read back **+120 bps**; vault balance 0.01 HSK; verifiable on Blockscout (testnet-explorer.hskchain.net). |
| 0:49–0:56 | Slide 5 — Track 1 fit & roadmap | Track 1 mapping (monitoring, RSI+momentum signals, autonomous on-chain recording, contract-enforced risk controls & stop-loss, conversational interface) and roadmap: HSKSwap live pool feed + real swaps behind the same vault limits, mainnet deployment (chainId 177) for the demo/prize stage per the rules, multi-agent risk budgets. Closing honesty note: the demo price feed is **simulated** and labelled as such; the testnet block number and on-chain trade recording are **real**. |

## Verification (ffprobe, 2026-12-01)

```
codec_name = h264
width      = 1280
height     = 720
avg_frame_rate = 30/1
duration   = 56.000000 s
size       = 980797 bytes
```

Frames extracted from the final MP4 and visually checked:
`thumb-app.png` (0:25, app UI), `thumb-pan.png` (0:39.5, scrolled app),
`thumb-proof.png` (0:45, live-proof slide) — all render correctly.

## Sources kept in this folder

- `src/slides/` — the 5 slide HTML files + their PNG screenshots
- `src/shots/` — app screenshots (`app-top.png`, `app-full.png`,
  `app-full-crop.png`)
- `src/segs/` — per-segment MP4s, `src/concat.txt` — concat list used for
  the final assembly
