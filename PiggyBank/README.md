# PiggyBank

A decentralized progressive wealth accumulation protocol built on Stacks that enables structured savings with automated incentive rewards.

## Overview

PiggyBank revolutionizes traditional savings by bringing the familiar piggy bank concept to the blockchain. Users can open personal savings accounts, set financial objectives, make periodic deposits, and earn bonus rewards—all secured by Bitcoin through the Stacks blockchain.

## Core Features

### Account Management
- **Personal Savings Accounts**: Open custom accounts with nicknames and specific financial objectives
- **Flexible Deposits**: Lock funds anytime with manual or scheduled periodic installments
- **Smart Withdrawals**: Release funds when needed with transparent penalty structure
- **Dynamic Objectives**: Adjust savings targets as your financial goals evolve
- **Account Controls**: Suspend or reactivate accounts to maintain discipline

### Rewards System
- **Incentive Bonuses**: Protocol owner can grant rewards to encourage consistent saving behavior
- **Auto-Reinvestment**: Optional automatic reinvestment of bonuses into locked balance
- **Lifetime Tracking**: Complete history of all deposits, exits, and bonus accumulation

### Analytics & Reporting
- **Real-Time Progress**: Instant calculation of objective completion percentage
- **Activity Journal**: Comprehensive log of all transactions with classifications
- **Statistical Insights**: Track all-time deposits, exits, and total bonuses earned

## Contract Architecture

### Data Structures

#### Piggy Accounts
Each account contains:
- `account-nickname`: Custom label for easy identification
- `objective-sum`: Target amount to achieve
- `balance-locked`: Current accumulated funds
- `periodic-installment`: Regular deposit amount
- `installment-cycle-blocks`: Frequency of scheduled deposits
- `most-recent-deposit-block`: Last deposit timestamp
- `account-opened-block`: Account creation timestamp
- `account-operational`: Active/suspended status
- `reinvest-bonuses`: Automatic bonus reinvestment setting

#### Owner Activity Stats
Lifetime metrics per user:
- `all-time-deposits`: Total funds locked
- `all-time-exits`: Total funds released
- `bonus-accumulation`: Total rewards received

#### Activity Journal
Complete transaction history:
- `record-sum`: Transaction amount
- `block-timestamp`: Block height of transaction
- `activity-classification`: Type (manual/recurring/reward)

## Function Reference

### User Functions

#### `open-piggy-account`
Create a new savings account with custom parameters.

```clarity
(contract-call? .piggybank open-piggy-account 
  "Emergency Fund"     ;; account-nickname
  u100000000          ;; objective-sum (100 STX)
  u5000000            ;; periodic-installment (5 STX)
  u144                ;; installment-cycle-blocks (~1 day)
  true                ;; reinvest-bonuses
)
```

#### `lock-funds`
Deposit funds into your account.

```clarity
(contract-call? .piggybank lock-funds u10000000) ;; Lock 10 STX
```

#### `release-funds`
Withdraw funds from your account (subject to exit penalty).

```clarity
(contract-call? .piggybank release-funds u5000000) ;; Release 5 STX
```

#### `modify-objective-sum`
Update your savings target.

```clarity
(contract-call? .piggybank modify-objective-sum u150000000) ;; New target: 150 STX
```

#### `toggle-account-operations`
Suspend or reactivate your account.

```clarity
(contract-call? .piggybank toggle-account-operations)
```

### Admin Functions

#### `grant-incentive-bonus`
Award bonuses to encourage user engagement (owner only).

```clarity
(contract-call? .piggybank grant-incentive-bonus 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  u2000000  ;; 2 STX bonus
)
```

#### `reconfigure-exit-penalty`
Adjust the withdrawal penalty rate (owner only, max 10%).

```clarity
(contract-call? .piggybank reconfigure-exit-penalty u75) ;; 0.75%
```

## Economic Model

### Exit Penalty Structure
Withdrawals incur a small penalty to discourage impulsive spending and fund the reward pool:

- **Default Rate**: 1% (100 basis points)
- **Adjustable Range**: 0% to 10% (0-1000 basis points)
- **Application**: Deducted before funds are released
- **Purpose**: Protocol sustainability and bonus pool funding

**Example**:
```
Withdrawal Request: 50 STX
Exit Penalty (1%): 0.5 STX
Net Disbursement: 49.5 STX
```

### Bonus System
The protocol owner can distribute incentive bonuses from collected penalties to:
- Reward consistent savers
- Incentivize long-term commitment
- Promote achievement of objectives
- Build community engagement

## Security Features

✅ **Single Account Per Address**: Prevents state conflicts and simplifies management  
✅ **Owner Authorization**: Bonus grants restricted to protocol owner  
✅ **Balance Validation**: Withdrawals cannot exceed locked balance  
✅ **Input Validation**: All parameters sanitized before processing  
✅ **Safe Transfers**: Uses native STX transfer functions  
✅ **Operational Controls**: Suspended accounts reject new deposits  

## Use Cases

### Personal Finance
- **Emergency Savings**: Build a financial safety net
- **Vacation Planning**: Save for trips and travel experiences
- **Major Purchases**: Accumulate funds for cars, homes, or appliances
- **Education Funds**: Plan for tuition and learning expenses
- **Wedding Savings**: Prepare for life events

### Business Applications
- **Employee Benefits**: Companies can offer matched savings programs
- **Customer Loyalty**: Reward repeat customers with bonus deposits
- **Operational Reserves**: Businesses can maintain rainy day funds
- **Salary Savings**: Automated paycheck deductions into savings

## Technical Specifications

| Item | Value |
|------|-------|
| **Language** | Clarity (Stacks Smart Contract) |
| **Blockchain** | Stacks (Bitcoin Layer-2) |
| **Token** | STX (native Stacks token) |
| **Precision** | Micro-STX (1 STX = 1,000,000 μSTX) |
| **Block Time** | ~10 minutes (Bitcoin-secured) |
| **Finality** | Bitcoin finality (~6 blocks) |

## Error Handling

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-privileged | Action requires protocol owner privileges |
| u101 | err-account-not-found | User hasn't opened an account |
| u102 | err-account-already-exists | User already has an active account |
| u103 | err-balance-too-low | Withdrawal exceeds locked balance |
| u104 | err-parameter-invalid | Invalid function parameter |
| u105 | err-account-suspended | Account is currently inactive |
| u106 | err-permission-denied | Insufficient permissions |

## Disclaimer

⚠️ **Important Notice**

This smart contract handles real financial assets. Users should:
- Review and understand the code before depositing
- Start with small amounts on testnet
- Be aware of exit penalties
- Understand blockchain transactions are irreversible
- Never share private keys or recovery phrases
- Consult financial advisors for investment decisions
