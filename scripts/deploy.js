/**
 * AgentGuard — compile + deploy script
 *
 * Uses ONLY `solc` (compile) and `ethers` v6 (deploy).
 *
 * Networks (verified live 2026-12-01 via chainid.network + direct RPC):
 *   testnet (default): chainId 133, RPC https://testnet.hsk.xyz,
 *                      explorer https://testnet-explorer.hskchain.net
 *   mainnet:           chainId 177, RPC https://mainnet.hsk.xyz,
 *                      explorer https://hsk.blockscout.com
 *
 * Usage:
 *   node scripts/deploy.js --compile-only     # compile only, writes artifacts/
 *   PRIVATE_KEY=0x... node scripts/deploy.js   # deploy to testnet
 *   HSK_NETWORK=mainnet PRIVATE_KEY=0x... node scripts/deploy.js
 *
 * Env:
 *   PRIVATE_KEY  deployer key (required only for an actual deploy)
 *   RPC_URL      override RPC endpoint
 *   AGENT_ADDRESS  agent wallet address for the vault constructor (default: deployer)
 */
const fs = require("fs");
const path = require("path");
const solc = require("solc");

const NETWORKS = {
  testnet: {
    chainId: 133,
    rpc: "https://testnet.hsk.xyz",
    explorer: "https://testnet-explorer.hskchain.net",
  },
  mainnet: {
    chainId: 177,
    rpc: "https://mainnet.hsk.xyz",
    explorer: "https://hsk.blockscout.com",
  },
};

function compile() {
  const sourcePath = path.join(__dirname, "..", "contracts", "AgentGuardVault.sol");
  const source = fs.readFileSync(sourcePath, "utf8");
  const input = {
    language: "Solidity",
    sources: { "AgentGuardVault.sol": { content: source } },
    settings: {
      optimizer: { enabled: true, runs: 200 },
      outputSelection: { "*": { "*": ["abi", "evm.bytecode.object"] } },
    },
  };
  const output = JSON.parse(solc.compile(JSON.stringify(input)));
  const errors = (output.errors || []).filter((e) => e.severity === "error");
  const warnings = (output.errors || []).filter((e) => e.severity === "warning");
  warnings.forEach((w) => console.warn("[solc warning]", w.formattedMessage.trim()));
  if (errors.length) {
    errors.forEach((e) => console.error("[solc error]", e.formattedMessage.trim()));
    throw new Error("Compilation failed");
  }
  const contract = output.contracts["AgentGuardVault.sol"].AgentGuardVault;
  const bytecode = contract.evm.bytecode.object;
  const outDir = path.join(__dirname, "..", "artifacts");
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(
    path.join(outDir, "AgentGuardVault.json"),
    JSON.stringify({ abi: contract.abi, bytecode }, null, 2)
  );
  console.log(`Compiled OK. Bytecode size: ${bytecode.length / 2} bytes (${((bytecode.length / 2) / 1024).toFixed(2)} KiB)`);
  console.log(`Warnings: ${warnings.length}`);
  return contract;
}

async function main() {
  const compileOnly = process.argv.includes("--compile-only");
  const contract = compile();
  if (compileOnly) {
    console.log("Compile-only mode: no deployment attempted.");
    return;
  }

  const networkName = (process.env.HSK_NETWORK || "testnet").toLowerCase();
  const net = NETWORKS[networkName];
  if (!net) throw new Error(`Unknown HSK_NETWORK "${networkName}" (use testnet|mainnet)`);
  const rpcUrl = process.env.RPC_URL || net.rpc;

  const privateKey = process.env.PRIVATE_KEY;
  if (!privateKey) {
    console.log("PRIVATE_KEY not set — skipping deploy. Set PRIVATE_KEY (and fund it with HSK) to deploy.");
    console.log(`Would deploy to ${networkName}: chainId ${net.chainId}, RPC ${rpcUrl}`);
    return;
  }

  const { ethers } = require("ethers");
  const provider = new ethers.JsonRpcProvider(rpcUrl, net.chainId);
  const onChainId = Number((await provider.getNetwork()).chainId);
  if (onChainId !== net.chainId) {
    throw new Error(`RPC chainId mismatch: expected ${net.chainId}, got ${onChainId} (${rpcUrl})`);
  }
  const wallet = new ethers.Wallet(privateKey, provider);
  const agentAddress = process.env.AGENT_ADDRESS || wallet.address;
  console.log(`Deploying from ${wallet.address} to ${networkName} (chainId ${net.chainId})...`);
  const factory = new ethers.ContractFactory(contract.abi, contract.evm.bytecode.object, wallet);
  const deployed = await factory.deploy(agentAddress);
  await deployed.waitForDeployment();
  const address = await deployed.getAddress();
  console.log(`Contract address: ${address}`);
  console.log(`Explorer: ${net.explorer}/address/${address}`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
