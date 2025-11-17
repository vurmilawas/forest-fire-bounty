
A decentralized bounty platform that incentivizes early wildfire detection and rapid emergency response through blockchain-verified rewards.

## Overview

This smart contract establishes a transparent bounty mechanism where authorities can post rewards for fire detection, validators can confirm sightings, and responders get compensated for their quick action. The system tracks fire incidents from initial detection through full resolution, ensuring accountability at every step.

## Core Features

### Bounty Management
- Authorities post bounties with specific reward amounts and geographic zones
- Each bounty includes location data, severity level, and verification requirements
- Bounties remain active until fires are contained or expire naturally

### Detection Reporting
- Witnesses submit fire sightings with precise coordinates and timestamps
- Multiple detectors can report the same fire, with first reporter receiving priority
- Reports include evidence hashes for off-chain verification

### Validation System
- Authorized validators verify the legitimacy of fire reports
- Validators stake their reputation on accurate confirmations
- False reports are flagged and detectors penalized

### Response Tracking
- Emergency responders claim active fires and receive assignments
- Response times are recorded on-chain for performance metrics
- Completion confirmations trigger automatic reward distribution

### Reward Distribution
- First detector receives the largest share of the bounty
- Responders split rewards based on participation level
- Validators earn fees for accurate verification work

## Data Structures

**Bounty**: Contains reward amount, location zone, severity level, status, posting authority, and expiration block

**Fire Report**: Includes detector address, coordinates, timestamp, evidence hash, validation status, and associated bounty ID

**Response Record**: Tracks responder address, assignment time, completion time, and verification details

**Zone**: Defines geographic coverage areas with boundaries and active bounty counts

## User Roles

- **Authorities**: Government agencies or organizations funding fire prevention
- **Detectors**: Citizens or automated systems reporting fire sightings
- **Validators**: Trained professionals verifying report authenticity
- **Responders**: Emergency teams assigned to contain fires

## Security Model

- Only contract owner can designate authorities and validators
- Multi-signature validation prevents single-point manipulation
- Time-locks prevent premature reward claims
- Reward pools are escrowed until successful fire containment

## Technical Specifications

- Built with Clarity smart contract language
- No external contract dependencies
- Pure on-chain logic for complete transparency
- Optimized for Stacks blockchain deployment

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Configure your deployment network in `Clarinet.toml` then deploy using Clarinet or Hiro Platform.

## License

MIT License
