// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * ██████╗ ██╗ ██████╗ ███╗   ██╗ ██████╗ ██████╗ ███████╗
 * ██╔══██╗██║██╔═══██╗████╗  ██║██╔═══██╗██╔══██╗██╔════╝
 * ██████╔╝██║██║   ██║██╔██╗ ██║██║   ██║██║  ██║█████╗
 * ██╔══██╗██║██║   ██║██║╚██╗██║██║   ██║██║  ██║██╔══╝
 * ██████╔╝██║╚██████╔╝██║ ╚████║╚██████╔╝██████╔╝███████╗
 * ╚═════╝ ╚═╝ ╚═════╝ ╚═╝  ╚═══╝ ╚═════╝ ╚═════╝ ╚══════╝
 *
 * BioNode Token ($BIO)
 * Cyber Organic Network
 * https://bionode.eu
 * Max Supply  : 200,000,000 BIO
 * Burn Fee    : 1% per transfer
 * Creator Fee : 1% per transfer
 * Network     : Base Mainnet
 */

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}

contract BioNode is IERC20 {

    // ─── Metadata ────────────────────────────────────────────────────────────
    string  public constant name     = "BioNode";
    string  public constant symbol   = "BIO";
    uint8   public constant decimals = 18;

    // ─── Supply ──────────────────────────────────────────────────────────────
    uint256 public constant MAX_SUPPLY = 200_000_000 * 10**18;
    uint256 private _totalSupply;

    // ─── Balances & Allowances ───────────────────────────────────────────────
    mapping(address => uint256)                     private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    // ─── Roles ───────────────────────────────────────────────────────────────
    address public owner;
    address public minter;
    address public creatorWallet;

    // ─── Fees ────────────────────────────────────────────────────────────────
    uint256 public constant BURN_FEE    = 100; // 1.00%
    uint256 public constant CREATOR_FEE = 100; // 1.00%

    // ─── Blacklist ───────────────────────────────────────────────────────────
    mapping(address => bool) public blacklisted;

    // ─── Pause ───────────────────────────────────────────────────────────────
    bool public paused;

    // ─── Exemptions ──────────────────────────────────────────────────────────
    mapping(address => bool) public feeExempt;

    // ─── Mint limit per tx ───────────────────────────────────────────────────
    uint256 public maxMintPerTx = 1_000_000 * 10**18;

    // ─── Events ──────────────────────────────────────────────────────────────
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event MinterChanged(address indexed previousMinter, address indexed newMinter);
    event CreatorWalletChanged(address indexed previousWallet, address indexed newWallet);
    event Mint(address indexed to, uint256 amount);
    event Burn(address indexed from, uint256 amount);
    event Paused(address indexed by);
    event Unpaused(address indexed by);
    event Blacklisted(address indexed account);
    event Unblacklisted(address indexed account);
    event FeeExemptSet(address indexed account, bool exempt);
    event MaxMintPerTxUpdated(uint256 newLimit);

    // ─── Constructor ─────────────────────────────────────────────────────────
    constructor(address _minter, address _creatorWallet) {
        require(_minter        != address(0), "BIO: minter zero address");
        require(_creatorWallet != address(0), "BIO: creator zero address");

        owner         = msg.sender;
        minter        = _minter;
        creatorWallet = _creatorWallet;

        feeExempt[_minter]        = true;
        feeExempt[_creatorWallet] = true;
        feeExempt[msg.sender]     = true;
    }

    // ─── Modifiers ───────────────────────────────────────────────────────────
    modifier onlyOwner() {
        require(msg.sender == owner, "BIO: not owner");
        _;
    }

    modifier onlyMinter() {
        require(msg.sender == minter, "BIO: not minter");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "BIO: transfers paused");
        _;
    }

    modifier notBlacklisted(address account) {
        require(!blacklisted[account], "BIO: address blacklisted");
        _;
    }

    // ════════════════════════════════════════════════════════════════════════
    //  ERC-20 Standard
    // ════════════════════════════════════════════════════════════════════════

    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) external view override returns (uint256) {
        return _balances[account];
    }

    function allowance(address _owner, address spender) external view override returns (uint256) {
        return _allowances[_owner][spender];
    }

    function approve(address spender, uint256 amount) external override returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount)
        external override
        whenNotPaused
        notBlacklisted(msg.sender)
        notBlacklisted(to)
        returns (bool)
    {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount)
        external override
        whenNotPaused
        notBlacklisted(from)
        notBlacklisted(to)
        returns (bool)
    {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "BIO: insufficient allowance");
        unchecked { _allowances[from][msg.sender] = currentAllowance - amount; }
        _transfer(from, to, amount);
        return true;
    }

    // ════════════════════════════════════════════════════════════════════════
    //  Internal Transfer (with fee)
    // ════════════════════════════════════════════════════════════════════════

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "BIO: transfer from zero");
        require(to   != address(0), "BIO: transfer to zero");
        require(_balances[from] >= amount, "BIO: insufficient balance");

        uint256 burnAmount    = 0;
        uint256 creatorAmount = 0;
        uint256 sendAmount    = amount;

        if (!feeExempt[from] && !feeExempt[to]) {
            burnAmount    = (amount * BURN_FEE)    / 10_000;
            creatorAmount = (amount * CREATOR_FEE) / 10_000;
            sendAmount    = amount - burnAmount - creatorAmount;
        }

        unchecked {
            _balances[from] -= amount;
        }

        if (burnAmount > 0) {
            unchecked { _totalSupply -= burnAmount; }
            emit Transfer(from, address(0), burnAmount);
            emit Burn(from, burnAmount);
        }

        if (creatorAmount > 0) {
            unchecked { _balances[creatorWallet] += creatorAmount; }
            emit Transfer(from, creatorWallet, creatorAmount);
        }

        unchecked { _balances[to] += sendAmount; }
        emit Transfer(from, to, sendAmount);
    }

    function _approve(address _owner, address spender, uint256 amount) internal {
        require(_owner   != address(0), "BIO: approve from zero");
        require(spender  != address(0), "BIO: approve to zero");
        _allowances[_owner][spender] = amount;
        emit Approval(_owner, spender, amount);
    }

    // ════════════════════════════════════════════════════════════════════════
    //  Mint (minter only)
    // ════════════════════════════════════════════════════════════════════════

    function mint(address to, uint256 amount) external onlyMinter {
        require(to != address(0),                        "BIO: mint to zero address");
        require(amount > 0,                              "BIO: mint amount zero");
        require(amount <= maxMintPerTx,                  "BIO: exceeds maxMintPerTx");
        require(_totalSupply + amount <= MAX_SUPPLY,     "BIO: max supply exceeded");

        _totalSupply        += amount;
        _balances[to]       += amount;

        emit Transfer(address(0), to, amount);
        emit Mint(to, amount);
    }

    // ════════════════════════════════════════════════════════════════════════
    //  Burn (public)
    // ════════════════════════════════════════════════════════════════════════

    function burn(uint256 amount) external whenNotPaused {
        require(_balances[msg.sender] >= amount, "BIO: insufficient balance");
        unchecked {
            _balances[msg.sender] -= amount;
            _totalSupply          -= amount;
        }
        emit Transfer(msg.sender, address(0), amount);
        emit Burn(msg.sender, amount);
    }

    // ════════════════════════════════════════════════════════════════════════
    //  Admin — Owner
    // ════════════════════════════════════════════════════════════════════════

    function setMinter(address newMinter) external onlyOwner {
        require(newMinter != address(0), "BIO: zero address");
        emit MinterChanged(minter, newMinter);
        feeExempt[minter]    = false;
        feeExempt[newMinter] = true;
        minter = newMinter;
    }

    function setCreatorWallet(address newWallet) external onlyOwner {
        require(newWallet != address(0), "BIO: zero address");
        emit CreatorWalletChanged(creatorWallet, newWallet);
        feeExempt[creatorWallet] = false;
        feeExempt[newWallet]     = true;
        creatorWallet = newWallet;
    }

    function setMaxMintPerTx(uint256 newLimit) external onlyOwner {
        require(newLimit > 0, "BIO: zero limit");
        maxMintPerTx = newLimit;
        emit MaxMintPerTxUpdated(newLimit);
    }

    function setFeeExempt(address account, bool exempt) external onlyOwner {
        feeExempt[account] = exempt;
        emit FeeExemptSet(account, exempt);
    }

    function blacklist(address account) external onlyOwner {
        require(account != owner,  "BIO: cannot blacklist owner");
        require(account != minter, "BIO: cannot blacklist minter");
        blacklisted[account] = true;
        emit Blacklisted(account);
    }

    function unblacklist(address account) external onlyOwner {
        blacklisted[account] = false;
        emit Unblacklisted(account);
    }

    function pause() external onlyOwner {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyOwner {
        paused = false;
        emit Unpaused(msg.sender);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "BIO: zero address");
        emit OwnershipTransferred(owner, newOwner);
        feeExempt[newOwner] = true;
        owner = newOwner;
    }

    function renounceOwnership() external onlyOwner {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }

    // ════════════════════════════════════════════════════════════════════════
    //  View helpers
    // ════════════════════════════════════════════════════════════════════════

    function remainingSupply() external view returns (uint256) {
        return MAX_SUPPLY - _totalSupply;
    }

    function previewFees(uint256 amount) external pure returns (
        uint256 burnAmount,
        uint256 creatorAmount,
        uint256 receivedAmount
    ) {
        burnAmount    = (amount * BURN_FEE)    / 10_000;
        creatorAmount = (amount * CREATOR_FEE) / 10_000;
        receivedAmount = amount - burnAmount - creatorAmount;
    }
}
