# Deployment — AgentGuardVault

Verified on-chain on 2026-12-01.

- Network: HSK Chain Testnet, chainId 133
- RPC: https://testnet.hsk.xyz
- Contract: `0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb`
- Explorer: https://testnet-explorer.hskchain.net/address/0x3b6926511312560f7c2cdBcE45A0E56eE0749cAb
- Deployer / owner: `0x37ea93E0185e402C92c43b282cc4Fd8FBe92a339` (fresh hackathon dev wallet, no real assets)
- Runtime code size: 4,924 bytes (read back via eth_getCode)
- Faucet funding tx (0.1 test HSK): `0xa316c7873c88e26bf36323bdfc5995e927d7314e2b7ca8ad493e3b8c7238bcaa`
- Deposit test (0.01 HSK into vault): `0xd3f989ad6ea026198fc536e00b2270cd2334ef71e997f515697c8cbceb4d98f1`
- recordTrade test (+120 bps, "RSI oversold bounce, momentum turning up"): `0x6e392fd2fec42636e0b4f7d33db6a0533cf20e2222e3092a1678a4ad1fcfe875`
- Read-back after tests: cumulativePnlBps = 120, vault balance = 0.01 HSK

Mainnet (chainId 177, https://mainnet.hsk.xyz, https://hsk.blockscout.com) deployment is prepared in scripts/deploy.js via env RPC_URL and is only needed if the project is selected for demo / wins a prize, per the official hackathon rules.
