
A blockchain-based crowdfunding solution designed specifically for small business owners seeking capital through transparent, community-driven campaigns. This platform enables entrepreneurs to raise funds directly from supporters while maintaining full visibility of contributions and fund allocation on-chain.

## Overview

This smart contract system provides small businesses with a decentralized fundraising mechanism. Business owners can launch campaigns with specific financial goals and deadlines, while community members contribute funds knowing their investments are protected by smart contract logic that ensures accountability and proper fund distribution.

## Core Features

### Campaign Management
- Business owners create fundraising campaigns with defined goals and time limits
- Each campaign tracks its unique identifier, owner, target amount, deadline, and current funding status
- Campaign creators set their own parameters for funding goals and duration
- Real-time tracking of campaign progress and contributor engagement

### Transparent Contributions
- Supporters contribute STX tokens to campaigns they believe in
- All contributions are recorded on-chain with complete transparency
- Contributors can track their individual investment in each campaign
- Multiple contributions from the same supporter are aggregated and tracked

### Fund Protection Mechanisms
- Funds remain locked in the contract until campaign conditions are met
- If a campaign reaches its goal before the deadline, the owner can withdraw funds
- Failed campaigns allow contributors to reclaim their contributions
- No funds can be withdrawn prematurely or without meeting contract conditions

### Campaign States
- Active: Campaign is accepting contributions and deadline hasn't passed
- Successful: Goal reached and deadline passed, owner can claim funds
- Failed: Deadline passed without reaching goal, contributors can get refunds

## How It Works

1. **Campaign Creation**: A business owner initializes a new campaign by specifying a funding goal and deadline block height
2. **Community Support**: Supporters browse active campaigns and contribute STX tokens to businesses they want to support
3. **Progress Tracking**: Anyone can check campaign status, total funds raised, and contribution details
4. **Fund Distribution**: When a campaign succeeds, the owner withdraws raised funds; when it fails, contributors reclaim their investments

## Technical Specifications

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- STX token-based contributions
- Block height-based campaign deadlines
- Read-only functions for transparency and data access
- Secure fund custody with conditional release logic

## Use Cases

- Local restaurant expansion funding
- Retail store inventory financing
- Service business equipment purchases
- Community space renovations
- Small business startup capital
- Business technology upgrades

## Security Features

- Immutable campaign parameters once created
- Conditional fund release based on goal achievement
- Protected refund mechanism for failed campaigns
- Owner-only withdrawal restrictions
- Contribution tracking per supporter

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation
```bash
clarinet check
```

### Testing
Run the contract validation:
```bash
clarinet check
```

## Contract Functions

### Public Functions
- `create-campaign`: Launch a new crowdfunding campaign
- `contribute-to-campaign`: Add funds to an active campaign
- `withdraw-funds`: Campaign owner claims funds from successful campaign
- `refund-contribution`: Contributor reclaims funds from failed campaign

### Read-Only Functions
- `get-campaign`: Retrieve full campaign details
- `get-contribution`: Check specific supporter's contribution amount
- `get-campaign-status`: Determine if campaign is active, successful, or failed
- `get-total-contributions`: View total amount raised for a campaign

## Development

This project uses Clarinet for Clarity smart contract development and testing.

## License

MIT License
