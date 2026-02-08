# 🔄 UUPSProxy — Minimal Upgradeable Proxy

> EIP-1967 compliant UUPS proxy with initializer pattern. Upgrade logic lives in implementation.

## Contracts

- **UUPSProxy** — transparent delegating proxy with EIP-1967 storage slot
- **UUPSUpgradeable** — base for implementation contracts (initialize, upgradeTo, owner)

## Features

- EIP-1967 implementation slot
- Owner-only upgrades
- Initializer guard (no double-init)
- State preservation across upgrades
- Receives ETH

## Stats

- ✅ **15/15 tests**, 100% line coverage, 93% branch
- ✅ Slither clean

## License

MIT
