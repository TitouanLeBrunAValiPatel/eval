# Advanced Voting System - Blockchain Evaluation Project

A production-ready decentralized voting system built with Solidity and Foundry, featuring role-based access control, workflow state management, and NFT-based vote tracking.

## Features

✅ **Role-Based Access Control** (OpenZeppelin AccessControl)
- **ADMIN_ROLE**: Manage candidates and workflow phases
- **FOUNDER_ROLE**: Fund candidates with ETH

✅ **4-Phase Workflow Management**
1. `REGISTER_CANDIDATES` - Admins register candidates
2. `FOUND_CANDIDATES` - Founders fund candidates  
3. `VOTE` - Public voting (1-hour delay after phase activation)
4. `COMPLETED` - Winner determination

✅ **NFT-Based Vote Tracking**
- Each voter receives an ERC721 NFT upon voting
- Prevents double voting via NFT ownership check

✅ **Time-Locked Voting**
- 1-hour delay after VOTE phase activation ensures fairness

✅ **Transparent Winner Selection**
- Verifiable on-chain winner determination

## Deployed Contracts (Sepolia Testnet)

| Contract | Address | Deployment Transaction |
|----------|---------|------------------------|
| **VoteNFT** | [`0x58410b6c0AE6EBC1209f5A46264D99Bba7CbB0b2`](https://sepolia.etherscan.io/address/0x58410b6c0AE6EBC1209f5A46264D99Bba7CbB0b2) | [`0xf050531...`](https://sepolia.etherscan.io/tx/0xf0505310864125eb2d84cc77b5d75dea74e0eaeb2fdab8b597f2f09e485d19d1) |
| **SimpleVotingSystem** | [`0x2E1d93517749eB7A738dE96D47fc94219265aAfB`](https://sepolia.etherscan.io/address/0x2E1d93517749eB7A738dE96D47fc94219265aAfB) | [`0x7a4bdbc...`](https://sepolia.etherscan.io/tx/0x7a4bdbc8e3327a9a1c5aa626a2014940510532f666888b6899e7a71d63ce17b6) |

### Example Transactions on Sepolia

- **NFT Ownership Transfer**: [`0xf11fb9a...`](https://sepolia.etherscan.io/tx/0xf11fb9a7695fe5fb03b3cdc71466940fd52f4d8254d8b4cfbe6d39130b504376) - Transferred VoteNFT ownership to VotingSystem contract
- **Grant Founder Role**: [`0x921972d...`](https://sepolia.etherscan.io/tx/0x921972d35b93baf1ff175a19d058b3b65d3af99b8acbd4e62ff8e191cceb7a59) - Granted FOUNDER_ROLE to deployer

**Deployer Address**: `0x44CF67101E9E4729a889e409d57fe31Be8d330b1`

## Quick Start

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Sepolia ETH for deployment (get from [Sepolia Faucet](https://sepoliafaucet.com/))

### Installation

```bash
# Clone the repository
git clone <your-repo-url>
cd eval

# Install dependencies
forge install

# Build contracts
forge build
```

### Running Tests

```bash
# Run all tests
forge test

# Run with verbose output
forge test -vvv

# Run with gas report
forge test --gas-report

# Coverage report
forge coverage
```

**Test Results**: ✅ 27/27 tests passing

### Deployment

1. Configure environment variables:
```bash
cp .env.example .env
# Edit .env with your private key and RPC URL
```

2. Deploy to Sepolia:
```bash
source .env
forge script script/Deploy.s.sol:Deploy --rpc-url $SEPOLIA_RPC_URL --broadcast
```

### Contract Interaction Examples

#### As Admin

```bash
# Add a candidate
cast send $VOTING_CONTRACT "addCandidate(string)" "Alice" --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY

# Change workflow phase
cast send $VOTING_CONTRACT "changeWorkflowStatus(uint8)" 1 --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

#### As Founder

```bash
# Fund a candidate (requires FOUNDER_ROLE)
cast send $VOTING_CONTRACT "fundCandidate(uint256)" 1 --value 0.01ether --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

#### As Voter

```bash
# Vote for candidate (after 1-hour delay in VOTE phase)
cast send $VOTING_CONTRACT "vote(uint256)" 1 --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

## Project Structure

```
eval/
├── src/
│   ├── SimpleVotingSystem.sol  # Main voting contract
│   └── VoteNFT.sol             # ERC721 vote token
├── test/
│   └── VotingSystem.t.sol      # Comprehensive test suite
├── script/
│   ├── Deploy.s.sol            # Deployment script
│   └── Interact.s.sol          # Interaction examples
└── foundry.toml                # Foundry configuration
```

## Architecture

### Workflow State Machine

```
REGISTER_CANDIDATES → FOUND_CANDIDATES → VOTE → COMPLETED
```

Each phase transition is enforced on-chain and can only be triggered by admins in sequential order.

### Access Control Matrix

| Function | Public | ADMIN_ROLE | FOUNDER_ROLE |
|----------|--------|------------|--------------|
| `addCandidate()` | ❌ | ✅ | ❌ |
| `changeWorkflowStatus()` | ❌ | ✅ | ❌ |
| `fundCandidate()` | ❌ | ❌ | ✅ |
| `vote()` | ✅* | ✅* | ✅* |
| `getWinner()` | ✅** | ✅** | ✅** |

*Only in VOTE phase, 1 hour after activation, without NFT  
**Only in COMPLETED phase

## Security Considerations

- ✅ OpenZeppelin battle-tested contracts
- ✅ Reentrancy protection via checks-effects-interactions
- ✅ Role-based access control
- ✅ Time-locked voting period
- ✅ NFT-based sybil resistance (one vote per address)

## Gas Optimization

- Compiler: `solc 0.8.26`
- Optimizer: Enabled (200 runs)
- Average gas costs:
  - Deploy VoteNFT: ~1,049,865 gas
  - Deploy VotingSystem: ~1,375,143 gas
  - Add Candidate: ~101,032 gas
  - Vote: ~266,285 gas

## License

MIT

## Author

Built for Dev Blockchain - Evaluation Finale
