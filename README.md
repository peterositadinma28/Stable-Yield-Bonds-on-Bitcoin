# 🏛️ Stable Yield Bonds on Bitcoin

> 💰 Tokenized community bonds pegged to BTC, paying out small fixed yields to holders—ideal for cooperatives or village savings groups.

## 🌟 Overview

This Clarity smart contract enables communities to create and manage stable yield bonds on the Bitcoin blockchain via Stacks. Perfect for:

- 🏘️ Village savings groups
- 🤝 Cooperatives 
- 👥 Community investment pools
- 💡 Micro-finance initiatives

## ✨ Features

- 📄 **Bond Issuance**: Create bonds with custom yield rates and maturity periods
- 💎 **Yield Claims**: Claim periodic yield payments based on block time
- 🔄 **Bond Redemption**: Redeem principal amount at maturity
- 🏦 **Community Pools**: Create shared investment pools for groups
- 📊 **Transparent Tracking**: Monitor all bonds and community pool stats

## 🚀 Usage

### Issue a Bond

```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin issue-bond u1000000 u50 u2016)
```

- Principal: 1 STX (1,000,000 microSTX)
- Yield rate: 50 (0.005% per block) 
- Maturity: 2016 blocks (~2 weeks)

### Create Community Pool

```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin create-community-pool "Village Fund" u10000000 u25 u4032)
```

- Pool name: "Village Fund"
- Target: 10 STX
- Yield: 25 (0.0025% per block)
- Maturity: 4032 blocks (~1 month)

### Claim Yield

```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin claim-yield u1)
```

### Redeem Bond at Maturity

```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin redeem-bond u1)
```

## 📖 Read-Only Functions

### Get Bond Details
```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin get-bond u1)
```

### Check Your Bonds
```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin get-user-bonds 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Calculate Current Yield
```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin calculate-yield u1)
```

### View Contract Stats
```clarity
(contract-call? .Stable-Yield-Bonds-on-Bitcoin get-contract-stats)
```

## 🔧 Development

### Prerequisites
- 📦 Clarinet CLI
- 🦀 Rust toolchain
- 🌐 Node.js (for testing)

### Setup
```bash
# Clone and install
npm install

# Run tests
npm test

# Check contract
clarinet check
```

### Deploy
```bash
clarinet deploy --testnet
```

## 📊 Yield Calculation

Yield is calculated per block:
```
yield = (principal × yield_rate × blocks_since_last_claim) ÷ 1,000,000
```

- Yield rate of 50 = 0.005% per block
- ~2016 blocks per 2 weeks
- Example: 1 STX at 50 rate = ~0.1 STX yield over 2016 blocks

## 🛡️ Security

- ✅ Principal verification for all operations
- ✅ Bond maturity validation
- ✅ Overflow protection
- ✅ Reentrancy guards via Clarity design

## 📝 Error Codes

- `u100`: Unauthorized access
- `u101`: Invalid amount
- `u102`: Bond not found  
- `u103`: Insufficient funds
- `u104`: Bond already mature
- `u105`: Already claimed
- `u106`: Bond not yet mature

## 🤝 Contributing

1. 🍴 Fork the repository
2. 🌿 Create your feature branch
3. 📝 Commit your changes
4. 🚀 Push and create a PR

## 📄 License

MIT License - see LICENSE file for details.

---

*Built with ❤️ for Bitcoin communities worldwide* 🌍
