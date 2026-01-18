# RebelThrone

A competitive throne-claiming game built on BNB Chain using the Diamond proxy pattern (EIP-2535).

## Overview

RebelThrone is a gamified DeFi protocol where players compete to claim and defend the throne. The game uses Binance VRF Oracle for verifiable randomness, ensuring fair challenge outcomes.

### Core Mechanics

- **Challenge the Throne**: Stake tokens to challenge the current emperor
- **VRF-Based Outcomes**: Win probability is proportional to your stake vs. total staked power
- **Defense Period**: Successfully defend for the required duration to claim rewards
- **Dynasty System**: Each throne claim starts a new dynasty with fresh prize pools
- **Vesting Rewards**: Winners receive 50% immediately, 50% vested over 5 days

## Architecture

This project implements the Diamond pattern (EIP-2535) for upgradeable smart contracts:

```
contracts/
├── diamond/                    # Diamond proxy infrastructure
│   ├── Diamond.sol             # Main proxy contract
│   ├── interfaces/             # EIP-2535 interfaces
│   └── libraries/
│       └── LibDiamond.sol      # Diamond core library
│
├── storage/
│   └── AppStorage.sol          # Centralized game state (Diamond Storage)
│
├── interfaces/
│   └── IDiamondEvents.sol      # Event declarations
│
├── libraries/                  # Business logic
│   ├── LibErrors.sol           # Error definitions
│   ├── LibAccessControl.sol    # Role management
│   ├── LibPausable.sol         # Pause functionality
│   ├── LibGame.sol             # Core game logic
│   ├── LibVRF.sol              # VRF callback handling
│   ├── LibVesting.sol          # Vesting reward logic
│   ├── LibAdmin.sol            # Admin functions
│   └── LibView.sol             # Read-only queries
│
├── facets/                     # Facet contracts (routing)
│   ├── Modifiers.sol           # Common modifiers
│   ├── DiamondCutFacet.sol     # Facet upgrades
│   ├── DiamondLoupeFacet.sol   # Introspection
│   ├── OwnershipFacet.sol      # ERC-173 ownership
│   ├── AdminFacet.sol          # Admin entry point
│   ├── GameFacet.sol           # Game entry point
│   ├── VRFFacet.sol            # VRF entry point
│   ├── VestingFacet.sol        # Vesting entry point
│   └── ViewFacet.sol           # Query entry point
│
├── mocks/                      # Test mocks
└── test/                       # Solidity tests
```

### Design Principles

- **Facet-Library Pattern**: Facets handle routing and modifiers only; all business logic resides in libraries
- **Gas-Optimized Storage**: Tight packing of struct fields for minimal storage costs
- **Isolated Storage Slots**: Access control and pausable state use separate Diamond Storage slots
- **Reentrancy Protection**: Solady-style inline assembly guard

## Requirements

- Node.js >= 18
- pnpm (recommended) or npm
- Foundry (for forge-std test utilities)

## Installation

```bash
# Clone the repository
git clone https://github.com/your-org/rebel-throne-contracts.git
cd rebel-throne-contracts

# Install dependencies
pnpm install

# Compile contracts
pnpm compile
```

## Testing

The project uses Hardhat 3 with native Solidity tests (forge-std based):

```bash
# Run all tests
pnpm test
```

Test coverage includes:
- Access control (36 tests)
- Boundary conditions (38 tests)
- Diamond initialization (13 tests)
- Edge cases (22 tests)
- Upgrades (24 tests)
- Vesting (19 tests)
- View functions (35 tests)
- VRF handling (15 tests)
- VRF failover (11 tests)

## Deployment

### Configuration

Before deploying, configure the following variables using Hardhat 3's encrypted keystore:

```bash
# 1. RPC URLs (Required)
npx hardhat keystore set BSC_TESTNET_RPC_URL
# Enter: https://data-seed-prebsc-1-s1.binance.org:8545

npx hardhat keystore set BSC_MAINNET_RPC_URL
# Enter: https://bsc-dataseed.binance.org

# 2. Private Keys (Required)
npx hardhat keystore set BSC_TESTNET_PRIVATE_KEY
npx hardhat keystore set BSC_MAINNET_PRIVATE_KEY

# 3. BscScan API Key (Optional, for contract verification)
npx hardhat keystore set BSCSCAN_API_KEY
```

View configured keys:
```bash
npx hardhat keystore list
```

During deployment, you'll be prompted for the keystore password, or set an environment variable:
```bash
export HARDHAT_KEYSTORE_PASSWORD="your_password"
```

### Deploy Commands

```bash
# Deploy to BSC Testnet
pnpm deploy:bscTestnet

# Deploy to BSC Mainnet
pnpm deploy:bscMainnet
```

## Contract Verification

After deployment, verify contracts on BscScan using `@nomicfoundation/hardhat-verify`:

### Verify Individual Contracts

```bash
# Verify a contract without constructor arguments
npx hardhat verify --network bscTestnet <CONTRACT_ADDRESS>

# Verify a contract with constructor arguments
npx hardhat verify --network bscTestnet <CONTRACT_ADDRESS> <ARG1> <ARG2>
```

### Verify Diamond Contracts

For the Diamond pattern, verify each contract separately:

```bash
# 1. Verify DiamondCutFacet (no constructor args)
npx hardhat verify --network bscTestnet <DIAMOND_CUT_FACET_ADDRESS>

# 2. Verify Diamond (with constructor args: owner, diamondCutFacet)
npx hardhat verify --network bscTestnet <DIAMOND_ADDRESS> <OWNER_ADDRESS> <DIAMOND_CUT_FACET_ADDRESS>

# 3. Verify all Facets (no constructor args)
npx hardhat verify --network bscTestnet <DIAMOND_LOUPE_FACET_ADDRESS>
npx hardhat verify --network bscTestnet <OWNERSHIP_FACET_ADDRESS>
npx hardhat verify --network bscTestnet <ADMIN_FACET_ADDRESS>
npx hardhat verify --network bscTestnet <GAME_FACET_ADDRESS>
npx hardhat verify --network bscTestnet <VRF_FACET_ADDRESS>
npx hardhat verify --network bscTestnet <VESTING_FACET_ADDRESS>
npx hardhat verify --network bscTestnet <VIEW_FACET_ADDRESS>

# 4. Verify DiamondInit (no constructor args)
npx hardhat verify --network bscTestnet <DIAMOND_INIT_ADDRESS>
```

### Verify with Ignition

If using Hardhat Ignition, you can verify all deployed contracts at once:

```bash
npx hardhat ignition verify <DEPLOYMENT_ID> --network bscTestnet
```

The deployment ID can be found in the `ignition/deployments` directory after deployment.

## Key Features

### VRF Integration

Uses Binance Oracle VRF for verifiable randomness:
- Each challenge requires 0.0005 BNB for VRF fees
- Automatic refund if VRF callback arrives after dynasty ends
- 10-block delay before users can cancel pending challenges

### Failed Challenge Distribution

Configurable distribution of failed challenge stakes:
- Emperor share (default: 30%)
- Burn share (default: 10%)
- Treasury share (default: 60%)

### Vesting System

Winners receive rewards in two parts:
- 50% immediate payout
- 50% vested over 5 portions, claimable daily

### BNB Distribution

When claiming the throne:
- 50% of accumulated BNB goes to the winner
- 50% of BNB stays in contract for next dynasty bootstrap

## Security

- Role-based access control (DEFAULT_ADMIN_ROLE, ADMIN_ROLE, UPGRADER_ROLE)
- Emergency pause functionality
- Reentrancy protection on all state-changing functions
- Support for fee-on-transfer tokens

## License

MIT License - see [LICENSE](LICENSE) for details.

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting pull requests.

## Disclaimer

This software is provided "as is" without warranty of any kind. Use at your own risk. Always conduct thorough security audits before deploying to mainnet.
