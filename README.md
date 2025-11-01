# Meeting-Could-Have-Been-Email-Detector

A blockchain-based smart contract system designed to track and analyze the productivity cost of unnecessary meetings. This system calculates the minutes of life stolen by status update conferences and provides metrics on video call fatigue.

## Overview

The Meeting-Could-Have-Been-Email-Detector is a Clarity smart contract suite built on the Stacks blockchain that helps organizations and individuals measure the true cost of meeting culture. By tracking meeting participation, duration, and intensity metrics, this system provides transparent and immutable records of time spent in potentially unnecessary meetings.

## Features

### Core Functionality

- **Meeting Time Tracking**: Record and calculate cumulative time spent in meetings
- **Fatigue Intensity Metrics**: Measure the suffering levels of back-to-back video calls
- **Camera Anxiety Detection**: Alert mechanisms for common meeting mishaps
- **Productivity Analysis**: Data-driven insights into meeting effectiveness
- **Immutable Records**: Blockchain-based transparency and accountability

## Smart Contracts

### 1. zoom-fatigue-intensity-meter

Measures and tracks suffering levels associated with consecutive video calls.

**Key Features:**
- Track back-to-back meeting sequences
- Calculate fatigue scores based on meeting duration and frequency
- Store historical fatigue data
- Generate fatigue intensity reports
- Support for multiple participants

**Use Cases:**
- Monitor employee wellbeing
- Optimize meeting schedules
- Identify burnout patterns
- Improve work-life balance

### 2. camera-on-anxiety-predictor

Provides alerts and tracking for common video conferencing issues like forgotten unmute situations.

**Key Features:**
- Track mute/unmute patterns
- Alert users after prolonged mute periods
- Record anxiety-inducing meeting moments
- Calculate anxiety scores
- Historical pattern analysis

**Use Cases:**
- Improve meeting participation
- Reduce meeting-related stress
- Track communication effectiveness
- Provide awareness metrics

## Technical Architecture

### Built With

- **Clarity**: Smart contract language for Stacks blockchain
- **Clarinet**: Development environment and testing framework
- **Stacks Blockchain**: Layer-1 blockchain with Bitcoin finality

### Contract Structure

Both contracts follow clean, simple design principles:
- No cross-contract calls
- No trait usage
- Self-contained logic
- Clear data structures
- Efficient storage patterns

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Meeting-Could-Have-Been-Email-Detector
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

Run tests:
```bash
npm test
```

Check contracts:
```bash
clarinet check
```

Start local console:
```bash
clarinet console
```

## Usage Examples

### Recording Meeting Time

Track a meeting's impact on productivity by recording duration and participant data in the smart contracts.

### Checking Fatigue Levels

Query the fatigue intensity meter to get current suffering scores and patterns for specific users or teams.

### Monitoring Communication Issues

Use the anxiety predictor to identify when users are experiencing technical or communication difficulties during calls.

## Project Structure

```
Meeting-Could-Have-Been-Email-Detector/
├── contracts/
│   ├── zoom-fatigue-intensity-meter.clar
│   └── camera-on-anxiety-predictor.clar
├── tests/
│   ├── zoom-fatigue-intensity-meter.test.ts
│   └── camera-on-anxiety-predictor.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Data Privacy

All meeting data is stored on-chain with appropriate privacy considerations. Sensitive personal information is not recorded - only aggregate metrics and timestamps.

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## Roadmap

- [ ] Integration with calendar APIs
- [ ] Real-time alerting system
- [ ] Dashboard for visualization
- [ ] Multi-chain deployment
- [ ] Mobile app integration

## License

MIT License

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem. Inspired by the universal struggle against unnecessary meetings.

## Support

For questions, issues, or contributions, please open an issue in the repository.

---

**Remember**: Not every sync needs to be a meeting. Sometimes, it really could have been an email.
