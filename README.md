# Hiraeth Fantasy Sports Platform

Hiraeth is a revolutionary DeFi-integrated fantasy sports platform built on the Stacks blockchain. It combines the excitement of traditional fantasy sports with innovative Web3 economics, featuring yield-generating prize pools, decentralized oracle systems, and novel tokenomics that reward both skill and participation.

## Overview

Hiraeth transforms fantasy sports by introducing DeFi mechanisms that enhance prize pools through yield generation while maintaining the competitive integrity of traditional fantasy leagues. The platform creates a sustainable ecosystem where players can earn rewards not just from winning, but from participating in a decentralized sports data economy.

## Core Features

### Fantasy Sports Engine
- Complete fantasy football league management system
- Salary cap constraints with realistic player valuations
- Position-based team composition enforcement (QB, RB, WR, TE, DEF, K)
- Weekly performance tracking and scoring
- Multi-week season support with cumulative rankings

### DeFi Integration
- **Yield-Enhanced Prize Pools**: Entry fees generate yield during league duration
- **Decentralized Rewards Distribution**: Smart contract-managed prize allocation
- **Platform Revenue Sharing**: Sustainable fee structure supporting ecosystem growth
- **Liquidity Mining**: Participants earn additional rewards through active engagement

### Oracle Network
- Decentralized sports data verification system
- Multi-oracle consensus for performance data integrity
- Reputation-based oracle scoring and authorization
- Real-time player performance updates with cryptographic verification

### Economic Innovation
- Prize pools automatically compound during league play
- Winners receive base prizes plus accumulated yield bonuses
- Platform fees fund continued development and oracle incentives
- Merit-based distribution favoring top performers

## Smart Contract Architecture

### Core Components

**League Management**
- Dynamic league creation with customizable parameters
- Automated lifecycle management (pending → active → ended)
- Participant tracking and team validation
- Prize pool management and yield integration

**Player Registry**
- Comprehensive player database with salary assignments
- Position-based organization and validation
- Performance tracking across multiple weeks
- Administrative controls for player activation/deactivation

**Oracle System**
- Authorization and reputation management for data providers
- Performance data verification and consensus mechanisms
- Timestamped data integrity with block-height tracking
- Decentralized governance for oracle network maintenance

**Yield Farming**
- Automated yield generation on locked prize pools
- Configurable APY rates with administrative controls
- Compound interest calculations based on block progression
- Transparent yield distribution to winners

## Key Functions

### League Operations
```clarity
(create-league name entry-fee max-participants duration-blocks)
(join-league league-id team-name qb rb1 rb2 wr1 wr2 wr3 te def k)
(start-league league-id)
(end-league-and-distribute league-id)
```

### Team Management
```clarity
(calculate-team-score league-id user week)
(claim-rewards league-id)
```

### Oracle Operations
```clarity
(authorize-oracle oracle-principal)
(update-player-performance player-id week points)
```

### Administrative Functions
```clarity
(add-player name team position salary)
(update-yield-rate new-rate)
(emergency-pause)
```

## Economic Model

### Fee Structure
- Platform fee: 0.5% of entry fees
- Yield generation: 5% APY base rate (adjustable)
- Revenue distribution: Platform sustainability and oracle incentives

### Reward Distribution
- **Winner**: 70% of total prize pool (base + yield)
- **Participants**: 30% distributed among other players
- **Platform**: 0.5% fee for operations and development

### Yield Generation
Prize pools generate yield through DeFi protocols during league duration:
- Annual yield rate configurable by administrators
- Compound calculations based on Stacks block progression (~10 minute blocks)
- Transparent yield tracking and distribution

## Security Features

### Access Control
- Contract owner privileges for critical functions
- Oracle authorization and reputation management
- Emergency pause functionality for crisis response
- Multi-layer validation for all state changes

### Data Integrity
- Cryptographic verification of player performance data
- Block-height timestamping for all critical events
- Immutable league state transitions
- Comprehensive error handling and validation

### Economic Security
- Salary cap enforcement preventing exploitation
- Position validation ensuring fair team composition
- Automated prize pool protection during yield generation
- Platform fee collection for sustainable operations

## Novel Use Cases

### Gamified DeFi
Transform traditional fantasy sports into yield-generating investment vehicles where entertainment meets financial returns.

### Sports Data Infrastructure
Create a decentralized, incentivized network for reliable sports performance data that can serve the broader Web3 ecosystem.

### Social Trading
Enable fantasy sports communities to pool resources while earning yield, creating new forms of social investment and competition.

### Cross-Chain Sports Betting
Provide verified sports data and prize distribution infrastructure that can integrate with betting platforms across multiple blockchains.

## Development Roadmap

### Phase 1: Core Platform
- Basic league and team management
- Oracle integration and yield generation
- Web interface for league participation

### Phase 2: Enhanced Features
- Multi-sport support (basketball, baseball, hockey)
- Advanced scoring systems and league types
- Mobile application development

### Phase 3: Ecosystem Expansion
- Cross-chain integrations
- Governance token launch
- Third-party oracle network expansion
- API for external platform integration

### Phase 4: Advanced DeFi
- Liquidity provision mechanisms
- Player card NFT marketplace
- Derivative trading on player performance
- Insurance products for league participation

## Technical Specifications

**Blockchain**: Stacks (Bitcoin Layer 2)
**Language**: Clarity Smart Contracts
**Consensus**: Proof of Transfer (PoX)
**Block Time**: ~10 minutes (following Bitcoin)
**Finality**: Bitcoin-level security through PoX

## Contract Deployment

The Hiraeth smart contract is designed for deployment on Stacks mainnet with the following initialization:
- Contract owner set to deployer address
- Initial league and player IDs set to 1
- Base yield rate configured to 5% APY
- Contract starts in unpaused state

## API Integration

Hiraeth provides comprehensive read-only functions for frontend integration:
- `get-league`: Retrieve league information
- `get-player`: Access player data and statistics
- `get-user-team`: View team composition and performance
- `get-platform-stats`: Monitor ecosystem metrics
- `get-player-performance`: Access historical performance data