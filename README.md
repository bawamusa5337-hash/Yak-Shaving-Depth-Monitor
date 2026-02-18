# Yak-Shaving-Depth-Monitor

A Clarity smart contract system that tracks the recursive nature of task distraction and monitors how simple fixes escalate into architectural rewrites.

## Overview

The Yak-Shaving-Depth-Monitor is a blockchain-based tracking system designed to measure and analyze the phenomenon where developers start with a simple task (like fixing button alignment) and end up completely restructuring their entire codebase. This system provides quantifiable metrics for understanding productivity distraction patterns.

## Problem Statement

Software development frequently experiences "yak shaving" - the recursive process of solving prerequisite problems that keeps growing further from the original task. What starts as "fix a typo" can spiral into "questioning entire career path" through a cascade of increasingly tangential subtasks.

This system provides:
- **Quantifiable tracking** of how long it takes to forget the original task
- **Genealogical mapping** of distraction cascades
- **Pattern analysis** for understanding productivity blockers

## Smart Contracts

### 1. Original Task Memory Loss Timer (`original-task-memory-loss-timer.clar`)

Tracks the duration until developers lose sight of their initial objective. This contract monitors:
- Task initiation timestamps
- Memory check-ins to validate task awareness
- Time-to-forgetfulness metrics
- Task completion tracking
- Historical analysis of memory loss patterns

**Key Features:**
- Record original tasks with unique identifiers
- Track active work sessions
- Calculate elapsed time since task start
- Provide alerts when memory threshold is exceeded
- Generate reports on average time-to-distraction

### 2. Distraction Cascade Genealogy (`distraction-cascade-genealogy.clar`)

Maps the complete family tree of how tasks branch into increasingly distant subtasks. This contract provides:
- Parent-child task relationship mapping
- Depth tracking for task hierarchies
- Cascade visualization data
- Root cause analysis capabilities
- Pattern detection for common distraction paths

**Key Features:**
- Create hierarchical task relationships
- Track distraction depth (levels from original task)
- Query complete task ancestry
- Identify most common distraction branches
- Calculate total nodes in distraction tree

## Architecture

```
Yak-Shaving-Depth-Monitor
├── contracts/
│   ├── original-task-memory-loss-timer.clar
│   └── distraction-cascade-genealogy.clar
├── tests/
│   ├── original-task-memory-loss-timer.test.ts
│   └── distraction-cascade-genealogy.test.ts
└── settings/
    ├── Devnet.toml
    ├── Testnet.toml
    └── Mainnet.toml
```

## Data Structures

### Task Record
- `task-id`: Unique identifier (uint)
- `description`: Task description (string-utf8)
- `start-time`: Block height when task started (uint)
- `owner`: Principal address of task creator
- `status`: Current task status (active/completed/forgotten)

### Distraction Node
- `node-id`: Unique node identifier (uint)
- `parent-id`: Reference to parent task (optional)
- `task-description`: What the distraction involves
- `depth-level`: How many levels deep from root task
- `creator`: Principal who created this node

## Use Cases

1. **Personal Productivity Tracking**: Developers can monitor their own distraction patterns
2. **Team Analytics**: Project managers can analyze team-wide yak-shaving trends
3. **Process Improvement**: Identify common distraction paths to create preventive workflows
4. **Time Estimation**: Use historical data to better estimate task completion times
5. **Mental Health Awareness**: Recognize when distraction patterns indicate burnout

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks blockchain wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/bawamusa5337-hash/Yak-Shaving-Depth-Monitor.git

# Navigate to project directory
cd Yak-Shaving-Depth-Monitor

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development Workflow

```bash
# Start local development console
clarinet console

# Deploy to testnet
clarinet deploy --testnet

# Run specific contract tests
clarinet test --filter original-task-memory-loss-timer
```

## Contract Interaction Examples

### Recording a New Task
```clarity
(contract-call? .original-task-memory-loss-timer start-task u1 "Fix button alignment")
```

### Adding a Distraction
```clarity
(contract-call? .distraction-cascade-genealogy add-distraction 
  u1 
  (some u0) 
  "Need to update CSS variables first")
```

### Checking Time Elapsed
```clarity
(contract-call? .original-task-memory-loss-timer check-time-elapsed u1)
```

### Querying Distraction Depth
```clarity
(contract-call? .distraction-cascade-genealogy get-distraction-depth u1)
```

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run tests with coverage
npm run test:coverage
```

## Deployment

### Devnet (Local Testing)
```bash
clarinet integrate
```

### Testnet
```bash
clarinet deploy --testnet
```

### Mainnet
```bash
clarinet deploy --mainnet
```

## Configuration

Configuration files for different networks are located in the `settings/` directory:
- `Devnet.toml`: Local development configuration
- `Testnet.toml`: Testnet deployment settings
- `Mainnet.toml`: Production deployment settings

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Security Considerations

- All task operations are owner-restricted to prevent unauthorized modifications
- Data is immutable once recorded to maintain historical accuracy
- Principal validation ensures proper access control
- No cross-contract dependencies to minimize attack surface

## License

MIT License - see LICENSE file for details

## Acknowledgments

- Built with [Clarinet](https://github.com/hirosystems/clarinet)
- Inspired by every developer who's ever gone down a rabbit hole
- Dedicated to the art of productive distraction

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

## Roadmap

- [ ] Add visualization dashboard for distraction trees
- [ ] Implement machine learning predictions for distraction likelihood
- [ ] Create browser extension for automatic tracking
- [ ] Add team collaboration features
- [ ] Integrate with popular project management tools
- [ ] Develop mobile app for on-the-go tracking

---

**Remember**: The first step to solving a problem is admitting you have one. Start tracking your yak shaving today!
