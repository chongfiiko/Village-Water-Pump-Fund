# 💧 Village Water Pump Fund Smart Contract

A decentralized funding platform built on Stacks blockchain to help villages raise funds for water pump infrastructure projects.

## 🌟 Features

- **🏘️ Community-driven fundraising** for village water pump projects
- **🎯 Milestone-based funding** with transparent progress tracking
- **💰 Automatic refunds** for unsuccessful campaigns
- **📊 Village reputation system** to build trust and accountability
- **🛡️ Emergency controls** for campaign management
- **⏰ Time-bound campaigns** with clear deadlines

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic knowledge of Clarity smart contracts

### Installation
```bash
git clone <your-repo-url>
cd Village-Water-Pump-Fund
clarinet check
```

## 📋 Contract Functions

### 🏗️ Campaign Management

#### Create Campaign
```clarity
(contract-call? .Village-Water-Pump-Fund create-campaign 
    "Riverside Village" 
    "Building water pump for 200 families" 
    u5000000000 
    u1440 
    'SP1ABC...RECIPIENT)
```

#### Get Campaign Details
```clarity
(contract-call? .Village-Water-Pump-Fund get-campaign u1)
```

### 💝 Donations

#### Make Donation
```clarity
(contract-call? .Village-Water-Pump-Fund donate u1 u1000000)
```

#### Check Donor Total
```clarity
(contract-call? .Village-Water-Pump-Fund get-donor-total u1 'SP1ABC...DONOR)
```

### 💸 Fund Management

#### Withdraw Successful Campaign Funds
```clarity
(contract-call? .Village-Water-Pump-Fund withdraw-funds u1)
```

#### Request Refund (Failed Campaigns)
```clarity
(contract-call? .Village-Water-Pump-Fund request-refund u1)
```

### 🎯 Milestone System

#### Create Milestone
```clarity
(contract-call? .Village-Water-Pump-Fund create-milestone 
    u1 
    u1 
    "Foundation completed" 
    u2000000000)
```

#### Complete Milestone
```clarity
(contract-call? .Village-Water-Pump-Fund complete-milestone u1 u1)
```

#### Withdraw Milestone Funds
```clarity
(contract-call? .Village-Water-Pump-Fund withdraw-milestone u1 u1)
```

## 📊 Data Structures

### Campaign
```clarity
{
    village-name: (string-ascii 50),
    description: (string-ascii 200),
    target-amount: uint,
    raised-amount: uint,
    end-block: uint,
    recipient: principal,
    is-active: bool,
    withdrawn: bool,
    created-by: principal
}
```

### Milestone
```clarity
{
    description: (string-ascii 100),
    amount: uint,
    completed: bool,
    withdrawn: bool
}
```

## 🎮 Usage Examples

### 1. 🏗️ Creating a New Campaign

A village representative creates a fundraising campaign:

```clarity
;; Create campaign for Lakeside Village water pump
(contract-call? .Village-Water-Pump-Fund create-campaign
    "Lakeside Village"
    "Emergency water pump replacement needed for 150 families affected by drought"
    u10000000000  ;; 10,000 STX target
    u2016         ;; 2 weeks duration
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; Village council wallet
```

### 2. 💰 Making Donations

Community members contribute to campaigns:

```clarity
;; Donate 100 STX to campaign #1
(contract-call? .Village-Water-Pump-Fund donate u1 u100000000)
```

### 3. 🎯 Managing Milestones

Campaign creators set up progress milestones:

```clarity
;; Create milestone for site preparation
(contract-call? .Village-Water-Pump-Fund create-milestone
    u1
    u1
    "Site cleared and foundation prepared"
    u3000000000)  ;; 30% of total funds

;; Mark milestone as completed
(contract-call? .Village-Water-Pump-Fund complete-milestone u1 u1)

;; Withdraw milestone funds
(contract-call? .Village-Water-Pump-Fund withdraw-milestone u1 u1)
```

## 🛡️ Security Features

- **✅ Input validation** for all parameters
- **🔒 Authorization checks** for sensitive operations
- **⚠️ Emergency pause/resume** functionality
- **💰 Automatic refund system** for failed campaigns
- **📊 Transparent fund tracking**

## 🔧 Error Codes

| Code | Description |
|------|-------------|
| `u100` | Not authorized |
| `u101` | Already exists |
| `u102` | Not found |
| `u103` | Insufficient funds |
| `u104` | Campaign ended |
| `u105` | Campaign active |
| `u106` | Invalid amount |
| `u107` | Milestone not reached |
| `u108` | Already withdrawn |

## 🧪 Testing

```bash
npm install
npm test
```

## 🌍 Village Impact

This smart contract enables:

- **💧 Water access** for underserved communities
- **🤝 Transparent fundraising** with community oversight
- **📈 Building village reputation** through successful projects
- **🔄 Sustainable funding model** with milestone-based releases



## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.


---

**Built with ❤️ for communities that need clean water access** 💧🌍
