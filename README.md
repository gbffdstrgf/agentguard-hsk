# AgentGuard — AI Trading Agent with On-Chain Risk Guardrails on HSK Chain

An autonomous AI trading agent for **HashKey Chain (HSK Chain)** whose risk
limits are not just promises in a UI, but rules enforced by a smart contract.
The agent proposes and records trades; the contract disposes — it enforces
maximum trade size, a trade-frequency cooldown, a daily trade limit, and an
automatic stop-loss pause, and the agent's address has **no withdrawal
rights** over user funds.

Built for the **HSK Chain Horizon Hackathon · Seoul (DoraHacks)**,
**Track 1: AI Agent Trading**. Submission deadline: **2026-12-03 13:00 KST**.

## What it does

- **Agent (frontend demo)** — watches a market feed, computes RSI + momentum
  signals, decides LONG / SHORT-EXIT / HOLD, and explains every decision in
  plain language in a conversational log. Users adjust position size, trade
  frequency, risk appetite and stop-loss with sliders — the exact controls
  Track 1 asks for.
  - ⚠️ Honesty note: the demo price feed is **simulated** (a deterministic
    pseudo price series generated in the browser, fixed seed) so the demo
    runs anywhere without a live DEX feed. The HSK testnet block number
    shown in the UI is **real**, read live via JSON-RPC. On-chain trade
    recording is **real** once a contract is deployed and configured.
- **Vault contract (`AgentGuardVault.sol`)** — the on-chain enforcement
  layer on HSK Chain:
  - Native HSK deposits / withdrawals (depositors withdraw their own funds;
    only the owner can withdraw from the vault or change parameters).
  - `recordTrade(int256 pnlBps, string signal)` — only the agent or owner
    can call it. Enforces cooldown blocks and a max-trades-per-day limit,
    tracks cumulative PnL on-chain.
  - `recordTradeSized(...)` — additionally enforces `maxTradeBps` per trade.
  - **Stop-loss**: when cumulative PnL falls to `-stopLossBps`, the vault
    auto-pauses and emits `RiskBreached`. The agent cannot record another
    trade until the owner unpauses (which resets the risk budget).
  - Events: `Deposit`, `Withdraw`, `TradeRecorded`, `RiskBreached`,
    `ParamsUpdated`, `AgentUpdated`, `Paused`, `Unpaused`.

## Architecture

```
frontend/index.html          Single-file demo dApp (no build step)
  ├─ simulated price/signal engine (RSI + momentum, deterministic)
  ├─ conversational agent log + risk sliders
  ├─ live HSK testnet block via plain JSON-RPC fetch
  └─ MetaMask connect (chainId 133) + recordTrade() tx when configured
contracts/AgentGuardVault.sol  Self-contained Solidity ^0.8.20, no imports
scripts/deploy.js            Compile (solc-js) + deploy (ethers v6)
artifacts/AgentGuardVault.json  Generated ABI + bytecode (after compile)
```

## Networks (verified live 2026-12-01)

| Network | Chain ID | RPC | Explorer |
|---|---|---|---|
| HSK Chain Testnet | 133 | https://testnet.hsk.xyz | https://testnet-explorer.hskchain.net (Blockscout) |
| HSK Chain Mainnet | 177 | https://mainnet.hsk.xyz | https://hsk.blockscout.com (Blockscout) |

Native currency: **HSK**, 18 decimals. Chain info: https://hskchain.net

## How to run

### 1. Just the demo (no wallet, no deploy)

Open `frontend/index.html` in any browser (or serve it:
`npx serve frontend`). The agent starts immediately in clearly-labelled
demo mode; the live testnet block number updates every 5 seconds.

### 2. Compile the contract

```bash
npm install
npm run compile        # = node scripts/deploy.js --compile-only
```

Verified result (2026-12-01): compilation succeeds, **bytecode 5,306 bytes,
0 warnings**. ABI + bytecode are written to `artifacts/AgentGuardVault.json`.

### 3. Deploy to HSK Chain testnet

Get testnet HSK from the HSK Chain testnet faucet, then:

```bash
PRIVATE_KEY=0x... node scripts/deploy.js
# optional: AGENT_ADDRESS=0x... (defaults to the deployer address)
```

The script checks the RPC really reports chainId 133, deploys, and prints
the contract address and its Blockscout URL
(`https://testnet-explorer.hskchain.net/address/<address>`).

Mainnet (chainId 177) — only when you mean it:

```bash
HSK_NETWORK=mainnet PRIVATE_KEY=0x... node scripts/deploy.js
```

### 4. Go live in the frontend

Paste the deployed address into `CONFIG.contractAddress` at the top of the
`<script>` in `frontend/index.html` and reload. Connect MetaMask (the page
offers to add/switch to HSK testnet, chainId 133), let the agent make a
simulated trade, then click **“Record last trade on-chain”** to send a real
`recordTrade(int256,string)` transaction (selector `0xb2cf7d64`, verified
against the compiled ABI with ethers v6).

## What we built ourselves (self-made parts)

Everything in this repository was written from scratch for this hackathon
by our team with AI assistance (Muse):

- `contracts/AgentGuardVault.sol` — original contract design and code
  (risk-params struct, cooldown/daily-limit enforcement, cumulative-PnL
  stop-loss auto-pause, agent-without-withdrawal-rights model).
- `frontend/index.html` — original single-file UI, simulated deterministic
  price/signal engine (RSI + momentum), conversational agent log, and the
  hand-written ABI encoder for `recordTrade`.
- `scripts/deploy.js` — original compile/deploy tooling.

Only third-party dependencies are the standard libraries `ethers` (v6) and
`solc` (solc-js), used for deployment/compilation. No contract code,
templates, or UI assets were copied from other projects.

## Live deployment (HSK Chain Testnet, chainId 133)

- Contract: `0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb`
- Explorer: https://testnet-explorer.hskchain.net/address/0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb
- Verified on-chain 2026-12-01: deposit of 0.01 HSK (tx
  `0xd3f989ad6ea026198fc536e00b2270cd2334ef71e997f515697c8cbceb4d98f1`) and a
  `recordTrade(+120 bps)` call (tx
  `0x6e392fd2fec42636e0b4f7d33db6a0533cf20e2222e3092a1678a4ad1fcfe875`);
  cumulative PnL read back from the contract as **+120 bps**. See
  `DEPLOYMENT.md` for details. The frontend is pre-configured with this
  address (LIVE mode).

## Status / limitations

- Contract compiles cleanly and is deployed and functionally verified on
  HSK Chain Testnet (see above).
- Price feed is simulated (labelled as such in the UI); wiring the agent to
  a live HSKSwap feed is the natural next step.
- Demo-day requirement note: per the hackathon rules, winning/demo-selected
  teams deploy to HSK Chain **mainnet** — the deploy script supports that
  via `HSK_NETWORK=mainnet`.
