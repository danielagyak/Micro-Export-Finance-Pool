# 🏦 Micro Export Finance Pool

> 🚀 Empowering SMEs with pooled collateral-backed Bitcoin loans on Stacks

## 📖 Overview

The Micro Export Finance Pool is a decentralized lending platform that enables Small and Medium Enterprises (SMEs) to access Bitcoin loans through pooled collateral. This innovative system allows multiple lenders to contribute to funding pools while borrowers can access loans by depositing collateral.

## ✨ Key Features

- 💰 **Pooled Funding**: Multiple contributors can fund lending pools
- 🔒 **Collateralized Loans**: Secure loans backed by STX collateral
- 📊 **Flexible Interest Rates**: Pool creators set competitive rates
- ⚡ **Instant Loan Processing**: Automated loan approval and distribution
- 🎯 **Risk Management**: Configurable collateral ratios for safety
- 💸 **Platform Fees**: Sustainable revenue model with adjustable fees

## 🛠️ Smart Contract Functions

### 🏗️ Pool Management

#### `create-pool`
Creates a new lending pool with specified parameters.
```clarity
(create-pool target-amount collateral-ratio interest-rate duration-blocks)
```
- `target-amount`: Total amount to be raised (in microSTX)
- `collateral-ratio`: Required collateral percentage (e.g., 150 for 150%)
- `interest-rate`: Annual interest rate in basis points (e.g., 1000 for 10%)
- `duration-blocks`: Loan duration in blocks

#### `contribute-to-pool`
Add funds to an existing lending pool.
```clarity
(contribute-to-pool pool-id amount)
```

#### `close-pool`
Pool creator can close an active pool.
```clarity
(close-pool pool-id)
```

### 💎 Collateral Management

#### `deposit-collateral`
Deposit STX as collateral for future loans.
```clarity
(deposit-collateral amount)
```

#### `withdraw-collateral`
Withdraw unused collateral.
```clarity
(withdraw-collateral amount)
```

### 💳 Loan Operations

#### `request-loan`
Request a loan from a funded pool.
```clarity
(request-loan pool-id amount)
```

#### `repay-loan`
Make loan repayments (partial or full).
```clarity
(repay-loan loan-id amount)
```

### 📊 Read-Only Functions

#### `get-pool`
Retrieve pool information.
```clarity
(get-pool pool-id)
```

#### `get-loan`
Retrieve loan details.
```clarity
(get-loan loan-id)
```

#### `get-user-collateral`
Check user's available collateral.
```clarity
(get-user-collateral user-principal)
```

#### `calculate-loan-total`
Calculate total amount due for a loan.
```clarity
(calculate-loan-total loan-id)
```

## 🚀 Getting Started

### Prerequisites

- 📦 [Clarinet](https://github.com/hirosystems/clarinet) installed
- 🌐 Stacks wallet for testing
- 💻 Node.js for frontend integration

### Installation

1. Clone the repository:
```bash
git clone https://github.com/yourusername/Micro-Export-Finance-Pool.git
cd Micro-Export-Finance-Pool
```

2. Initialize Clarinet project:
```bash
clarinet new micro-export-finance
```

3. Deploy the contract:
```bash
clarinet deploy --network=testnet
```

## 🎮 Usage Examples

### Creating a Pool
```clarity
;; Create a pool for 100,000 microSTX with 150% collateral ratio and 10% interest
(contract-call? .micro-export-finance create-pool u100000000000 u150 u1000 u8640)
```

### Contributing to a Pool
```clarity
;; Contribute 50,000 microSTX to pool #1
(contract-call? .micro-export-finance contribute-to-pool u1 u50000000000)
```

### Depositing Collateral
```clarity
;; Deposit 200,000 microSTX as collateral
(contract-call? .micro-export-finance deposit-collateral u200000000000)
```

### Requesting a Loan
```clarity
;; Request 80,000 microSTX loan from pool #1
(contract-call? .micro-export-finance request-loan u1 u80000000000)
```

### Repaying a Loan
```clarity
;; Repay 90,000 microSTX for loan #1 (including interest)
(contract-call? .micro-export-finance repay-loan u1 u90000000000)
```

## 📋 Pool States

- 🟢 **active**: Pool is accepting contributions
- 🔵 **funded**: Pool has reached target amount and can issue loans
- 🔴 **closed**: Pool has been closed by creator

## 💰 Loan States

- 🟡 **active**: Loan is outstanding and accruing interest
- ✅ **repaid**: Loan has been fully repaid

## ⚙️ Configuration

### Platform Fee
Default platform fee is 2.5% (250 basis points), adjustable by contract owner.

### Minimum Values
- Pool target amount: > 0 microSTX
- Collateral ratio: > 100% (must be overcollateralized)
- Interest rate: > 0 basis points
- Duration: > 144 blocks (~1 day)

## 🔧 Development

### Testing
```bash
clarinet test
```

### Console Testing
```bash
clarinet console
```

## 🛡️ Security Features

- ✅ Overcollateralization requirements
- ✅ Owner-only administrative functions
- ✅ Comprehensive error handling
- ✅ Safe arithmetic operations
- ✅ Principal verification



## 📄 License

MIT License - feel free to use this code for your projects!

## 🌟 Support

If you find this project helpful, please consider starring the repository!

---

Made with ❤️ for the Stacks ecosystem

# Micro Export Finance Pool

