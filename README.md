# Monorepo-Regret-Chronicler

## Overview

The **Monorepo-Regret-Chronicler** is a blockchain-based system built on the Stacks blockchain using Clarity smart contracts. This project chronicles the journey from the optimistic "everything in one place!" approach of monorepos to the harsh reality of "why does changing a button rebuild 50 apps?"

This system provides transparency and tracking mechanisms for two critical metrics that define the monorepo experience:

1. **CI Pipeline Duration Explosion** - Tracking build times that evolved from 2 minutes to "go get coffee, lunch, maybe a nap"
2. **Workspace Dependency Nightmare Coefficient** - Measuring the cascade effect where one package update affects 900 files across 40 projects

## Architecture

The system consists of two independent Clarity smart contracts:

### 1. CI Pipeline Duration Explosion Contract (`ci-pipeline-duration-explosion.clar`)

This contract tracks and monitors CI/CD pipeline build times, documenting the exponential growth in build duration as monorepos scale.

**Key Features:**
- Record pipeline execution times with timestamps
- Track project identifiers and build metadata
- Query historical build duration data
- Calculate average build times
- Monitor build time trends

**Core Functions:**
- `record-build-time`: Log a new build execution with duration
- `get-build-record`: Retrieve specific build information
- `get-average-build-time`: Calculate average duration across all builds
- `get-build-count`: Get total number of recorded builds

### 2. Workspace Dependency Nightmare Coefficient Contract (`workspace-dependency-nightmare-coefficient.clar`)

This contract measures and tracks the cascading impact of dependency updates across the monorepo workspace.

**Key Features:**
- Record dependency update events
- Track files and projects affected by each update
- Monitor cascade coefficients
- Query dependency impact history
- Calculate dependency health metrics

**Core Functions:**
- `record-dependency-update`: Log a dependency change and its impact
- `get-dependency-record`: Retrieve specific dependency update information
- `get-average-cascade-impact`: Calculate average cascade effect
- `get-total-updates`: Get count of all dependency updates recorded

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) v2.0 or higher
- Node.js v18 or higher
- npm or yarn

## Installation

1. Clone the repository:
```bash
git clone https://github.com/k53648854-del/Monorepo-Regret-Chronicler.git
cd Monorepo-Regret-Chronicler
```

2. Install dependencies:
```bash
npm install
```

## Usage

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

### Deploying Contracts

```bash
clarinet deploy
```

### Interacting with Contracts

Use the Clarinet console to interact with contracts:

```bash
clarinet console
```

Example interactions:

```clarity
;; Record a build time (in seconds)
(contract-call? .ci-pipeline-duration-explosion record-build-time u120 "main-pipeline" "commit-abc123")

;; Record a dependency update impact
(contract-call? .workspace-dependency-nightmare-coefficient record-dependency-update "react" "18.2.0" "18.3.0" u900 u40)

;; Get average build time
(contract-call? .ci-pipeline-duration-explosion get-average-build-time)

;; Get average cascade impact
(contract-call? .workspace-dependency-nightmare-coefficient get-average-cascade-impact)
```

## Contract Details

### Data Structures

Both contracts use efficient data structures to store and retrieve information:

- **Maps**: For storing indexed records
- **Variables**: For maintaining counters and aggregates
- **Read-only functions**: For querying data without transaction costs

### Security

- All state-changing functions validate inputs
- Integer overflow protection
- Access control where necessary
- Immutable historical records

## Development

### Project Structure

```
Monorepo-Regret-Chronicler/
├── contracts/
│   ├── ci-pipeline-duration-explosion.clar
│   └── workspace-dependency-nightmare-coefficient.clar
├── tests/
│   ├── ci-pipeline-duration-explosion.test.ts
│   └── workspace-dependency-nightmare-coefficient.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Adding New Features

1. Create a new branch from `development`
2. Implement your changes in the appropriate contract
3. Add comprehensive tests
4. Run `clarinet check` to verify syntax
5. Submit a pull request

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes with clear commit messages
4. Ensure all tests pass
5. Submit a pull request to the `development` branch

## Humor Section

> "We wanted to share code between projects. Now we share pain between teams."  
> — Every Developer Who Lived Through a Monorepo Migration

### Classic Monorepo Moments:

- 🕐 Waiting 45 minutes for CI to tell you there's a typo
- 🔥 Breaking 17 apps you didn't know existed
- 📦 npm install taking longer than your coffee break
- 🤯 Merge conflicts in package-lock.json (again)
- 🎯 "This will make dependency management easier!" (Narrator: It didn't)

## License

MIT License - Feel free to chronicle your own regrets

## Support

For issues, questions, or to share your own monorepo horror stories:
- Open an issue on GitHub
- Contact the development team
- Join our community Discord

## Acknowledgments

Built with tears, caffeine, and a profound understanding that sometimes the old way was actually fine.

---

**Remember**: The best time to split your monorepo was before you created it. The second best time is now... or maybe after this 3-hour CI run finishes.
