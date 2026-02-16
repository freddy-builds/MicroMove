# MicroMove

A decentralized protocol for managing micromobility vehicles and facilitating last-mile urban transport with transparent ride tracking, payments, and provider reputation management on the Stacks blockchain.

## Overview

MicroMove is a smart contract platform that enables peer-to-peer micromobility vehicle sharing including e-scooters, bikes, e-bikes, and skateboards. The protocol provides transparent ride tracking, automated payment processing, and reputation management for vehicle providers.

## Features

- **Vehicle Registration**: Providers can register multiple vehicle types with customizable rates
- **Ride Management**: Complete ride lifecycle from start to end with location tracking
- **Transparent Payments**: Automated payment distribution between providers and platform
- **Provider Profiles**: Track vehicle ownership, total rides, revenue, and reputation scores
- **Rider Profiles**: Monitor ride history, spending, and account balances
- **Real-time Availability**: Dynamic vehicle availability and location updates
- **Platform Fee System**: Configurable platform fee with owner controls
- **Multiple Vehicle Types**: Support for scooters, bikes, e-bikes, and skateboards

## Technical Specifications

### Blockchain Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: MicroMove
- **Version**: 1.0.0

### Vehicle Types

The contract supports the following vehicle types:

- **VEHICLE-TYPE-SCOOTER** (Type 1): Electric scooters
- **VEHICLE-TYPE-BIKE** (Type 2): Traditional bicycles
- **VEHICLE-TYPE-EBIKE** (Type 3): Electric bicycles
- **VEHICLE-TYPE-SKATEBOARD** (Type 4): Electric skateboards

### Data Structures

#### Vehicles Map
Stores vehicle information including:
- Owner principal
- Vehicle type
- Rate per minute
- Availability status
- GPS coordinates (latitude/longitude)
- Total rides count
- Total revenue earned

#### Rides Map
Tracks ride details including:
- Vehicle ID
- Rider principal
- Start/end timestamps
- Start/end GPS coordinates
- Duration in minutes
- Total cost
- Active status

#### Providers Map
Maintains provider statistics:
- Total vehicles owned
- Total rides provided
- Total revenue earned
- Reputation score (0-100 scale)
- Active status

#### Riders Map
Records rider activity:
- Total rides taken
- Total amount spent
- Current account balance

### Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Requested resource not found
- `u102`: Resource already exists
- `u103`: Unauthorized operation
- `u104`: Invalid amount provided
- `u105`: Vehicle unavailable for ride
- `u106`: Ride is not active
- `u107`: Insufficient balance for transaction

### Platform Economics

- Default platform fee: 5% of ride cost
- Maximum platform fee: 20%
- Payment split: (100 - platform-fee)% to provider, platform-fee% to platform
- Fees calculated per ride based on duration and vehicle rate

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MicroMove
```

2. Navigate to the contract directory:
```bash
cd MicroMove_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### For Vehicle Providers

#### Register a Vehicle

```clarity
;; Register an e-scooter at specific coordinates with rate of 50 units per minute
(contract-call? .MicroMove register-vehicle u1 u50 123456 -789012)
;; Returns: (ok u1) - Vehicle ID
```

#### Update Vehicle Availability

```clarity
;; Make vehicle unavailable (e.g., for maintenance)
(contract-call? .MicroMove update-vehicle-availability u1 false)
```

#### Update Vehicle Location

```clarity
;; Update vehicle coordinates after relocation
(contract-call? .MicroMove update-vehicle-location u1 123500 -789000)
```

#### Update Vehicle Rate

```clarity
;; Change rate to 60 units per minute
(contract-call? .MicroMove update-vehicle-rate u1 u60)
```

### For Riders

#### Add Balance to Account

```clarity
;; Add 1000 units to rider balance
(contract-call? .MicroMove add-balance u1000)
;; Returns: (ok u1000) - New total balance
```

#### Start a Ride

```clarity
;; Start ride on vehicle ID 1 at current location
(contract-call? .MicroMove start-ride u1 123456 -789012)
;; Returns: (ok u1) - Ride ID
```

#### End a Ride

```clarity
;; End ride ID 1 at new location after 15 minutes
(contract-call? .MicroMove end-ride u1 123600 -788900 u15)
;; Returns: (ok { total-cost: u750, provider-payment: u712, platform-fee: u38 })
```

### Read-Only Queries

#### Get Vehicle Information

```clarity
(contract-call? .MicroMove get-vehicle u1)
;; Returns vehicle details or none
```

#### Get Ride Details

```clarity
(contract-call? .MicroMove get-ride u1)
;; Returns ride information or none
```

#### Get Provider Profile

```clarity
(contract-call? .MicroMove get-provider 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns provider statistics or none
```

#### Get Rider Profile

```clarity
(contract-call? .MicroMove get-rider 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns rider statistics or none
```

#### Check Vehicle Availability

```clarity
(contract-call? .MicroMove is-vehicle-available u1)
;; Returns: (ok true) or (ok false)
```

#### Get Platform Fee

```clarity
(contract-call? .MicroMove get-platform-fee)
;; Returns: (ok u5) - Current platform fee percentage
```

### Administrative Functions

#### Update Platform Fee (Owner Only)

```clarity
;; Set platform fee to 7%
(contract-call? .MicroMove update-platform-fee u7)
;; Must be called by contract owner, max 20%
```

## Contract Functions Documentation

### Public Functions

#### register-vehicle
```clarity
(define-public (register-vehicle (vehicle-type uint) (rate-per-minute uint) (location-lat int) (location-lon int)))
```
Registers a new vehicle in the system. Automatically creates or updates the provider profile.

**Parameters:**
- `vehicle-type`: Vehicle type constant (1-4)
- `rate-per-minute`: Pricing in base units per minute
- `location-lat`: Latitude coordinate (integer)
- `location-lon`: Longitude coordinate (integer)

**Returns:** `(ok vehicle-id)` or error

---

#### start-ride
```clarity
(define-public (start-ride (vehicle-id uint) (start-lat int) (start-lon int)))
```
Initiates a new ride session. Vehicle must be available.

**Parameters:**
- `vehicle-id`: ID of the vehicle to ride
- `start-lat`: Starting latitude
- `start-lon`: Starting longitude

**Returns:** `(ok ride-id)` or error

---

#### end-ride
```clarity
(define-public (end-ride (ride-id uint) (end-lat int) (end-lon int) (duration-minutes uint)))
```
Completes an active ride and processes payment. Automatically distributes payment between provider and platform.

**Parameters:**
- `ride-id`: ID of the ride to end
- `end-lat`: Ending latitude
- `end-lon`: Ending longitude
- `duration-minutes`: Total ride duration

**Returns:** `(ok { total-cost, provider-payment, platform-fee })` or error

---

#### add-balance
```clarity
(define-public (add-balance (amount uint)))
```
Adds funds to the caller's rider account balance.

**Parameters:**
- `amount`: Amount to add (must be > 0)

**Returns:** `(ok new-balance)` or error

---

#### update-vehicle-availability
```clarity
(define-public (update-vehicle-availability (vehicle-id uint) (is-available bool)))
```
Updates vehicle availability status. Only callable by vehicle owner.

**Parameters:**
- `vehicle-id`: ID of the vehicle
- `is-available`: New availability status

**Returns:** `(ok true)` or error

---

#### update-vehicle-location
```clarity
(define-public (update-vehicle-location (vehicle-id uint) (location-lat int) (location-lon int)))
```
Updates vehicle GPS coordinates. Only callable by vehicle owner.

**Parameters:**
- `vehicle-id`: ID of the vehicle
- `location-lat`: New latitude
- `location-lon`: New longitude

**Returns:** `(ok true)` or error

---

#### update-vehicle-rate
```clarity
(define-public (update-vehicle-rate (vehicle-id uint) (new-rate uint)))
```
Changes the per-minute rate for a vehicle. Only callable by vehicle owner.

**Parameters:**
- `vehicle-id`: ID of the vehicle
- `new-rate`: New rate per minute (must be > 0)

**Returns:** `(ok true)` or error

---

#### update-platform-fee
```clarity
(define-public (update-platform-fee (new-fee uint)))
```
Updates the platform fee percentage. Only callable by contract owner.

**Parameters:**
- `new-fee`: New fee percentage (0-20)

**Returns:** `(ok true)` or error

---

### Read-Only Functions

All read-only functions are gas-free and can be called without a transaction:

- `get-vehicle`: Retrieve vehicle details by ID
- `get-ride`: Retrieve ride details by ID
- `get-provider`: Retrieve provider profile by principal
- `get-rider`: Retrieve rider profile by principal
- `get-platform-fee`: Get current platform fee percentage
- `get-next-vehicle-id`: Get the next vehicle ID to be assigned
- `get-next-ride-id`: Get the next ride ID to be assigned
- `is-vehicle-available`: Check if a specific vehicle is available

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet first

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the generated deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Verify contract deployment on Stacks explorer

### Devnet Deployment

For local development and testing:

```bash
clarinet integrate
```

This starts a local Stacks node with the contract deployed.

## Security Considerations

### Access Control

- Vehicle management functions enforce owner-only access
- Ride ending requires caller to be the ride initiator
- Platform fee updates restricted to contract owner
- Balance checks prevent overspending

### Best Practices

1. **Balance Management**: Riders should maintain sufficient balance before starting rides
2. **Vehicle Ownership**: Verify vehicle ownership before management operations
3. **Rate Setting**: Providers should set competitive but sustainable rates
4. **Location Updates**: Keep vehicle locations current for accurate user experience
5. **Ride Completion**: Always properly end rides to ensure payment processing

### Known Limitations

- GPS coordinates stored as integers (consider precision requirements)
- No built-in dispute resolution mechanism
- Ride duration is self-reported by rider (consider oracle integration)
- No vehicle maintenance tracking
- Platform fee changes apply to all future rides immediately

### Audit Recommendations

Before production deployment:

1. Conduct comprehensive security audit
2. Test edge cases (zero values, maximum values, concurrent rides)
3. Verify integer overflow/underflow protection
4. Test all error conditions
5. Review access control mechanisms
6. Validate payment calculation logic
7. Test platform fee boundary conditions

## Development

### Project Structure

```
MicroMove/
├── MicroMove_contract/
│   ├── contracts/
│   │   └── MicroMove.clar       # Main contract
│   ├── settings/
│   │   ├── Devnet.toml          # Development settings
│   │   ├── Testnet.toml         # Testnet settings
│   │   └── Mainnet.toml         # Mainnet settings
│   ├── Clarinet.toml            # Project configuration
│   ├── package.json             # Node dependencies
│   └── tsconfig.json            # TypeScript configuration
└── README.md                    # This file
```

### Testing

Create test files in the `tests/` directory:

```bash
clarinet test
```

### Console Testing

Interactive contract testing:

```bash
clarinet console
```

Example console commands:
```clarity
(contract-call? .MicroMove register-vehicle u1 u50 123456 -789012)
(contract-call? .MicroMove get-vehicle u1)
```

## Contributing

Contributions are welcome. Please ensure:

1. All tests pass
2. Code follows Clarity best practices
3. Functions are documented
4. Security considerations are addressed

## License

Please specify license terms for your project.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Roadmap

Potential future enhancements:

- Multi-token payment support
- Dynamic pricing based on demand
- Maintenance scheduling system
- Dispute resolution mechanism
- Oracle integration for GPS verification
- NFT-based vehicle ownership
- Rewards program for frequent riders
- Carbon credit tracking
- Insurance integration
- Cross-chain bridge support
