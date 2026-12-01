// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title AgentGuardVault
/// @notice On-chain risk guardrails for an autonomous AI trading agent on HashKey Chain (HSK Chain).
/// @dev HSK Chain Horizon Hackathon — Track 1: AI Agent Trading.
///
/// Track 1 asks for an AI agent that monitors markets, analyses on-chain data,
/// identifies signals and executes trades autonomously — with strict risk
/// controls and stop-loss rules, plus a conversational interface where users
/// can see positions / PnL and adjust position size, trade frequency, risk
/// appetite and target assets.
///
/// This contract is the on-chain enforcement layer for that agent:
/// - The agent can only *record* trades within owner-set limits
///   (max trade size, cooldown between trades, max trades per day).
/// - Cumulative PnL is tracked on-chain. If cumulative loss breaches the
///   stop-loss threshold, the vault auto-pauses and no further trade can be
///   recorded until the owner reviews and unpauses it.
/// - Funds (native HSK) stay in the vault; the agent address has NO
///   withdrawal rights. Only depositors can withdraw their own balance and
///   only the owner can withdraw from the vault / change risk parameters.
/// In short: the AI proposes and records, the contract disposes. Even a
/// malfunctioning or compromised agent cannot drain the vault or keep
/// trading through a stop-loss breach.
contract AgentGuardVault {
    /// @notice Risk parameters, set by the owner (via the conversational UI).
    /// @param maxTradeBps Maximum single-trade size, in basis points of vault balance (10000 = 100%).
    /// @param stopLossBps Stop-loss: auto-pause when cumulative PnL falls below -stopLossBps.
    /// @param cooldownBlocks Minimum blocks that must pass between recorded trades.
    /// @param maxTradesPerDay Maximum number of trades the agent may record per UTC day.
    struct RiskParams {
        uint256 maxTradeBps;
        uint256 stopLossBps;
        uint256 cooldownBlocks;
        uint256 maxTradesPerDay;
    }

    address public owner;
    address public agent;
    RiskParams public riskParams;
    bool public paused;

    /// @notice Deposited balance per address (native HSK, wei).
    mapping(address => uint256) public deposits;
    uint256 public totalDeposits;

    /// @notice Cumulative realised PnL of all recorded trades, in basis points (can be negative).
    int256 public cumulativePnlBps;
    /// @notice Number of trades recorded.
    uint256 public tradeCount;
    /// @notice Block number of the most recent recorded trade (for cooldown enforcement).
    uint256 public lastTradeBlock;
    /// @notice Day index (block.timestamp / 1 days) of the current daily counter.
    uint256 public currentDay;
    /// @notice Trades recorded within `currentDay`.
    uint256 public tradesToday;

    event Deposit(address indexed from, uint256 amount);
    event Withdraw(address indexed to, uint256 amount);
    event TradeRecorded(address indexed by, uint256 tradeSizeBps, int256 pnlBps, int256 cumulativePnlBps, string signal);
    event RiskBreached(int256 cumulativePnlBps, uint256 stopLossBps);
    event ParamsUpdated(uint256 maxTradeBps, uint256 stopLossBps, uint256 cooldownBlocks, uint256 maxTradesPerDay);
    event AgentUpdated(address indexed agent);
    event Paused(address indexed by);
    event Unpaused(address indexed by);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "AgentGuard: not owner");
        _;
    }

    modifier onlyAgentOrOwner() {
        require(msg.sender == agent || msg.sender == owner, "AgentGuard: not agent/owner");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "AgentGuard: paused");
        _;
    }

    /// @notice Deploy with conservative default risk parameters.
    /// @param _agent Address allowed to record trades (the AI agent's wallet). May be address(0) and set later.
    constructor(address _agent) {
        owner = msg.sender;
        agent = _agent;
        // Defaults: max 10% of vault per trade, stop-loss at -5% cumulative,
        // 1 block cooldown, max 24 trades per day.
        riskParams = RiskParams({
            maxTradeBps: 1000,
            stopLossBps: 500,
            cooldownBlocks: 1,
            maxTradesPerDay: 24
        });
        currentDay = block.timestamp / 1 days;
        emit AgentUpdated(_agent);
        emit ParamsUpdated(1000, 500, 1, 24);
    }

    // ------------------------------------------------------------------
    // Owner administration
    // ------------------------------------------------------------------

    function setAgent(address _agent) external onlyOwner {
        agent = _agent;
        emit AgentUpdated(_agent);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "AgentGuard: zero address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    /// @notice Update risk parameters. This is what the conversational UI writes:
    /// position size -> maxTradeBps, risk appetite / stop-loss -> stopLossBps,
    /// trade frequency -> cooldownBlocks + maxTradesPerDay.
    function setRiskParams(
        uint256 maxTradeBps,
        uint256 stopLossBps,
        uint256 cooldownBlocks,
        uint256 maxTradesPerDay
    ) external onlyOwner {
        require(maxTradeBps > 0 && maxTradeBps <= 10000, "AgentGuard: bad maxTradeBps");
        require(stopLossBps > 0 && stopLossBps <= 10000, "AgentGuard: bad stopLossBps");
        require(maxTradesPerDay > 0, "AgentGuard: bad maxTradesPerDay");
        riskParams = RiskParams(maxTradeBps, stopLossBps, cooldownBlocks, maxTradesPerDay);
        emit ParamsUpdated(maxTradeBps, stopLossBps, cooldownBlocks, maxTradesPerDay);
    }

    function pause() external onlyOwner {
        paused = true;
        emit Paused(msg.sender);
    }

    /// @notice Unpause after a stop-loss breach or manual pause.
    /// @dev Unpausing also resets cumulative PnL to 0, so the owner consciously
    /// restarts the agent with a clean risk budget.
    function unpause() external onlyOwner {
        paused = false;
        cumulativePnlBps = 0;
        emit Unpaused(msg.sender);
    }

    // ------------------------------------------------------------------
    // Funds (native HSK)
    // ------------------------------------------------------------------

    /// @notice Deposit native HSK into the vault.
    function deposit() external payable {
        require(msg.value > 0, "AgentGuard: zero deposit");
        deposits[msg.sender] += msg.value;
        totalDeposits += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    receive() external payable {
        deposits[msg.sender] += msg.value;
        totalDeposits += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice Withdraw your own deposited balance.
    function withdrawOwn(uint256 amount) external {
        require(amount > 0 && deposits[msg.sender] >= amount, "AgentGuard: insufficient");
        deposits[msg.sender] -= amount;
        totalDeposits -= amount;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "AgentGuard: transfer failed");
        emit Withdraw(msg.sender, amount);
    }

    /// @notice Owner withdrawal (e.g. closing the vault / skimming realised profit).
    function withdraw(uint256 amount) external onlyOwner {
        require(amount > 0 && address(this).balance >= amount, "AgentGuard: insufficient vault balance");
        if (deposits[msg.sender] >= amount) {
            deposits[msg.sender] -= amount;
            totalDeposits -= amount;
        }
        (bool ok, ) = payable(owner).call{value: amount}("");
        require(ok, "AgentGuard: transfer failed");
        emit Withdraw(owner, amount);
    }

    // ------------------------------------------------------------------
    // Agent trade recording — the core of Track 1
    // ------------------------------------------------------------------

    /// @notice Record a trade executed by the AI agent, with its realised PnL.
    /// @param pnlBps Realised PnL of the trade in basis points (negative = loss).
    /// @param signal Human-readable signal explanation from the agent
    ///        (e.g. "RSI 28 oversold + momentum turning up -> LONG").
    /// @dev Enforces cooldown and daily trade limit, tracks cumulative PnL,
    /// and auto-pauses (stop-loss) when cumulative loss breaches stopLossBps.
    /// Trade size is assumed to be the owner's configured maximum; use
    /// recordTradeSized when the agent trades below the maximum.
    function recordTrade(int256 pnlBps, string calldata signal) external onlyAgentOrOwner whenNotPaused {
        _recordTrade(riskParams.maxTradeBps, pnlBps, signal);
    }

    /// @notice Record a trade with an explicit size, enforced against maxTradeBps.
    /// @param tradeSizeBps Trade size in basis points of vault balance.
    /// @param pnlBps Realised PnL of the trade in basis points.
    /// @param signal Human-readable signal explanation from the agent.
    function recordTradeSized(uint256 tradeSizeBps, int256 pnlBps, string calldata signal)
        external
        onlyAgentOrOwner
        whenNotPaused
    {
        require(tradeSizeBps > 0 && tradeSizeBps <= riskParams.maxTradeBps, "AgentGuard: trade too large");
        _recordTrade(tradeSizeBps, pnlBps, signal);
    }

    function _recordTrade(uint256 tradeSizeBps, int256 pnlBps, string calldata signal) internal {
        // Cooldown (trade-frequency control).
        if (lastTradeBlock != 0) {
            require(block.number >= lastTradeBlock + riskParams.cooldownBlocks, "AgentGuard: cooldown");
        }
        // Daily trade limit (trade-frequency control).
        uint256 today = block.timestamp / 1 days;
        if (today != currentDay) {
            currentDay = today;
            tradesToday = 0;
        }
        require(tradesToday < riskParams.maxTradesPerDay, "AgentGuard: daily limit");

        tradesToday += 1;
        tradeCount += 1;
        lastTradeBlock = block.number;
        cumulativePnlBps += pnlBps;

        emit TradeRecorded(msg.sender, tradeSizeBps, pnlBps, cumulativePnlBps, signal);

        // Stop-loss: cumulative loss beyond the threshold halts the agent.
        if (cumulativePnlBps < 0 && uint256(-cumulativePnlBps) >= riskParams.stopLossBps) {
            paused = true;
            emit RiskBreached(cumulativePnlBps, riskParams.stopLossBps);
            emit Paused(address(this));
        }
    }

    // ------------------------------------------------------------------
    // Views
    // ------------------------------------------------------------------

    function vaultBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function getRiskParams() external view returns (RiskParams memory) {
        return riskParams;
    }
}
