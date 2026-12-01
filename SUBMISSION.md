# DoraHacks Submission Draft — AgentGuard

## Project name
AgentGuard — AI Trading Agent with On-Chain Risk Guardrails

## Track
Track 1: AI Agent Trading

## One-liner
An AI trading agent for HSK Chain whose risk limits are not just UI settings — they are enforced by a smart contract on HashKey Chain, so the agent literally cannot exceed the position size, daily trade count, or stop-loss the user set.

## Description
AI trading agents are easy to demo and hard to trust. If risk controls live only in the agent's own code, a bug or a bad prompt can ignore them. AgentGuard moves the guardrails on-chain:

- `AgentGuardVault` (HSK Chain) holds the trading capital (native HSK) and the risk parameters: max trade size (bps), stop-loss (bps), cooldown blocks, and max trades per day.
- The agent address is set by the owner. Only the agent (or owner) can call `recordTrade` / `recordTradeSized`, and the contract enforces size, cooldown, and daily limits on every call.
- Cumulative PnL is tracked on-chain. The moment cumulative loss breaches the stop-loss, the contract auto-pauses and emits `RiskBreached`. The agent has **no withdrawal rights** — only the owner can withdraw.
- The web console is conversational: the agent explains every signal (RSI / momentum on a clearly-labelled simulated HSK/USDT feed for the demo) in plain language, shows positions and PnL, and lets the user adjust position size, trade frequency, risk appetite, and target stop-loss with sliders that map 1:1 to the on-chain parameters.

## What was built during the hackathon (self-made)
- `contracts/AgentGuardVault.sol` — original Solidity contract, no imports, written for this hackathon.
- `frontend/index.html` — original single-file demo console (live HSK testnet block via JSON-RPC, signal engine, conversational agent log, MetaMask connect + on-chain recordTrade).
- `scripts/deploy.js` — compile/deploy tooling using ethers v6 + solc-js.
- Simulated price feed is labelled as simulated in the UI and README; live mainnet price/DEX integration (HSKSwap) is the next step.

## Networks
- HSK Chain Testnet: chainId 133, RPC https://testnet.hsk.xyz, explorer https://testnet-explorer.hskchain.net
- HSK Chain Mainnet: chainId 177, RPC https://mainnet.hsk.xyz, explorer https://hsk.blockscout.com
- Contract address: `0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb` (HSK Chain Testnet, verified on-chain 2026-12-01: deposit + recordTrade test passed, cumulative PnL read back as +120 bps)
- Demo URL: https://gbffdstrgf.github.io/agentguard-hsk/frontend/
- GitHub: https://github.com/gbffdstrgf/agentguard-hsk
- Demo video: https://github.com/gbffdstrgf/agentguard-hsk/blob/master/demo/agentguard-demo.mp4

## Why it fits Track 1
Official track asks for: market monitoring, on-chain data analysis, signal identification, autonomous execution, arbitrage/spread awareness, sustained profitability with strict risk controls and stop-loss rules, and a conversational interface to view positions/PnL and adjust size, frequency, risk appetite and target assets. AgentGuard covers monitoring/signals/execution-recording, makes the risk controls and stop-loss **contract-enforced**, and provides the conversational parameter UI.

## Roadmap
1. Replace simulated feed with HSKSwap pool data + real swap execution behind the same vault limits.
2. Mainnet deployment (required for prize claim / demo selection per official rules) with small capped capital.
3. Multi-agent mode: several agents share one vault, each with its own on-chain risk budget (A2A-style budget allocation).
