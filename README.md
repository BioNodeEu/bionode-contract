<div align="center">

# 🌿 BioNode — $BIO

**Cyber-organic mining platform & ERC-20 token on Base**

[![Network](https://img.shields.io/badge/network-Base%20Mainnet-0052FF)](https://basescan.org/token/0x2C4b3019D5D8b19251Af82D18d4b7fa32511495e)
[![Standard](https://img.shields.io/badge/standard-ERC--20-00ff88)](#)
[![Max Supply](https://img.shields.io/badge/max%20supply-200%2C000%2C000%20BIO-39ff14)](#)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[Website](https://bionode.eu) · [Whitepaper](https://bionode.eu/whitepaper.html) · [Telegram](https://t.me/BioNodeEu) · [BaseScan](https://basescan.org/token/0x2C4b3019D5D8b19251Af82D18d4b7fa32511495e)

</div>

---

## Overview

BioNode is a cyber-organic mining platform built around **$BIO**, an ERC-20 token deployed on the Base network. Users earn $BIO through session-based mining with upgradeable multipliers, accessible via a native Android application and a Telegram Mini App. Every withdrawal mints fresh tokens directly to the user's wallet on Base — there is no pre-mine.

This repository contains the **verified smart contract source** for the $BIO token.

## Token Details

| Parameter | Value |
|---|---|
| Name | BioNode |
| Symbol | $BIO |
| Standard | ERC-20 |
| Decimals | 18 |
| Network | Base Mainnet |
| Max supply | 200,000,000 BIO |
| Transfer fee | 2% (1% burn + 1% creator) |
| Pre-mine | None |
| Minting | On demand, on withdrawal |
| Contract | [`0x2C4b3019D5D8b19251Af82D18d4b7fa32511495e`](https://basescan.org/token/0x2C4b3019D5D8b19251Af82D18d4b7fa32511495e) |

## Contract Mechanics

### Supply & Emission
- **Hard cap** of 200,000,000 BIO enforced at the contract level — minting can never exceed this ceiling.
- **No pre-mine.** Tokens are minted on demand when users withdraw their mined balance to Base.
- **Per-transaction mint limit** (`maxMintPerTx`) further constrains issuance.

### Transfer Fee & Burn
Every on-chain transfer carries a built-in **2% fee**, split as:
- **1% burn** — permanently removed from supply (deflationary).
- **1% creator** — routed to the project wallet.

Fee-exempt addresses (e.g. the minter hot wallet) can move tokens without fees, so minting and internal operations carry no fee.

### Roles
- `owner` — administrative control (pause, blacklist, role changes); can renounce ownership for decentralization.
- `minter` — the only address that can mint (the application's hot wallet); rotatable if keys are ever compromised.
- `creatorWallet` — receives the 1% creator fee; also rotatable.

### Safety Features
- Pausable transfers (`pause` / `unpause`)
- Address blacklist (owner cannot blacklist owner/minter)
- Rotatable minter and creator wallet (key-compromise recovery)
- Public `burn()` — holders can burn their own tokens
- View helpers: `remainingSupply()`, `previewFees(amount)`

## Repository Structure

```
.
├── contracts/
│   └── BioNode.sol      # Verified ERC-20 token contract
├── README.md
└── LICENSE
```

## Verification

The contract is **verified on BaseScan**. You can read the live source, query state, and review all transactions here:

➡️ **https://basescan.org/token/0x2C4b3019D5D8b19251Af82D18d4b7fa32511495e**

The Solidity source in this repository matches the verified on-chain bytecode.

## Compiler

- Solidity `^0.8.24`
- License: MIT

## Links

- 🌐 Website: https://bionode.eu
- 📄 Whitepaper: https://bionode.eu/whitepaper.html
- ✈️ Telegram: https://t.me/BioNodeEu
- 🔍 BaseScan: https://basescan.org/token/0x2C4b3019D5D8b19251Af82D18d4b7fa32511495e
- ✉️ Contact: contact@bionode.eu

## Disclaimer

This repository and its contents are provided for informational and transparency purposes only and do not constitute financial, investment, legal, or tax advice. $BIO is a utility token within the BioNode ecosystem. Cryptocurrency involves risk; do your own research and comply with the laws of your jurisdiction.

## License

MIT — see [LICENSE](LICENSE).
