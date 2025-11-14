
## Overview

DigiLearn is a blockchain-based incentive system designed to reward users for learning and mastering technology skills. The platform encourages continuous education by providing token rewards for completing courses, passing assessments, and contributing to the learning community.

## Features

### Core Functionality
- **User Registration**: Students and educators can register with unique profiles
- **Course Creation**: Educators can create courses with defined skill levels and reward points
- **Course Enrollment**: Students can enroll in available courses
- **Progress Tracking**: Track learning progress with milestone completion
- **Assessment System**: Complete assessments to prove skill mastery
- **Reward Distribution**: Automatic token rewards for completed courses and assessments
- **Skill Certification**: Earn verifiable certificates for completed courses
- **Leaderboard System**: Track top learners and contributors
- **Course Rating**: Students can rate courses to maintain quality

### Smart Contract Features
- Secure user management with role-based access
- Course catalog with metadata and requirements
- Automated reward calculation and distribution
- Skill progress tracking and certification
- Anti-abuse mechanisms (enrollment limits, completion verification)
- Transparent reward pool management

## Architecture

The DigiLearn smart contract is built on the Stacks blockchain using Clarity. It implements:

- User profiles with learning statistics
- Course catalog with educator attribution
- Enrollment and progress tracking system
- Token reward mechanism
- Certificate issuance system
- Rating and reputation system

## Use Cases

1. **Online Learning Platforms**: Integrate blockchain-based rewards into existing e-learning systems
2. **Corporate Training**: Incentivize employee skill development
3. **Educational Institutions**: Reward students for completing courses and achieving milestones
4. **Self-Directed Learning**: Motivate independent learners with tangible rewards
5. **Community Education**: Enable peer-to-peer learning with incentive structures

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Navigate to the project directory
```bash
cd DigiLearn
```

3. Check contract syntax
```bash
clarinet check
```

4. Run tests
```bash
clarinet test
```

## Contract Structure

The main contract (`digilearn-rewards.clar`) includes:

- **Constants**: Error codes, contract limits, and reward multipliers
- **Data Variables**: Reward pool, course counter, user statistics
- **Data Maps**: Users, courses, enrollments, certificates, ratings
- **Public Functions**: Registration, course management, enrollment, completion, rewards
- **Read-Only Functions**: Query user data, course info, statistics, leaderboard

## Security Considerations

- Only contract owner can initialize reward pool
- Educators must be registered to create courses
- Students must enroll before completing courses
- Completion requires valid enrollment
- Rewards are distributed only once per course completion
- Rate limiting prevents spam and abuse

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## Support

For issues and questions, please open an issue in the repository.
