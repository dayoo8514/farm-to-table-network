# Farm-to-Table Network

A direct-to-consumer agricultural platform that connects farmers with consumers while ensuring food safety and fair pricing. Farmers can tokenize their future harvests to secure upfront funding, while consumers get traceable, fresh produce with verified organic and sustainable farming practices. The platform includes weather insurance and crop yield prediction markets.

## 🌾 Overview

Farm-to-Table Network is a revolutionary blockchain-based platform that transforms the agricultural supply chain by creating direct connections between farmers and consumers. By leveraging smart contracts on the Stacks blockchain, the platform provides:

- **Pre-season Funding**: Farmers can tokenize future harvests to secure upfront capital
- **Consumer Transparency**: Full traceability of produce from farm to table
- **Quality Assurance**: Verified organic certifications and sustainable practices
- **Insurance Protection**: Weather-based crop insurance to mitigate farming risks
- **Fair Pricing**: Direct farmer-to-consumer pricing without middlemen

## 🏗️ Architecture

The platform consists of two main smart contracts:

### 1. Harvest Tokenizer (`harvest-tokenizer.clar`)

The Harvest Tokenizer contract manages the core tokenization and funding mechanisms:

- **Harvest Token Creation**: Farmers can create tokens representing future crop yields
- **Consumer Reservations**: Consumers can reserve produce and provide upfront funding
- **Quality Tracking**: Monitors farming practices, certifications, and sustainability scores
- **Settlement Management**: Handles automated payouts based on harvest completion
- **Farmer Profiles**: Maintains reputation scores and certification records

**Key Functions:**
- `create-harvest-token`: Create a new tokenized harvest opportunity
- `reserve-produce`: Consumer reserves portion of harvest with payment
- `complete-harvest`: Farmer reports harvest completion with quality metrics
- `process-settlement`: Distribute funds based on actual harvest results

### 2. Crop Insurer (`crop-insurer.clar`)

The Crop Insurer contract provides parametric insurance based on weather data:

- **Policy Management**: Create and manage weather-based crop insurance policies
- **Oracle Integration**: Receives weather data from multiple oracle sources
- **Automatic Claims**: Processes claims based on predefined weather conditions
- **Risk Pooling**: Community-funded insurance pools for shared risk
- **Premium Calculation**: Dynamic pricing based on location and crop risk factors

**Key Functions:**
- `purchase-insurance`: Buy parametric crop insurance coverage
- `file-claim`: Submit insurance claim with weather evidence
- `submit-weather-data`: Oracle reports weather conditions
- `process-claim-payout`: Automated payout processing

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) - For running tests
- [Git](https://git-scm.com/) - Version control

### Installation

1. Clone the repository:
```bash
git clone https://github.com/dayoo8514/farm-to-table-network.git
cd farm-to-table-network
```

2. Install dependencies:
```bash
npm install
```

3. Run contract checks:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## 🧪 Testing

The project includes comprehensive TypeScript tests for both smart contracts:

```bash
# Run all tests
npm test

# Run specific test file
npm test -- harvest-tokenizer.test.ts
npm test -- crop-insurer.test.ts
```

## 📊 Contract Details

### Harvest Tokenizer Contract

**Size**: 362 lines of Clarity code
**Functions**: 9 public functions, 7 read-only functions, 1 private function

**Data Structures:**
- Harvest records with farmer, crop type, quantities, and dates
- Consumer purchases with delivery details and payment tracking
- Farmer profiles with certifications and reputation scores
- Settlement records for completed harvests

### Crop Insurer Contract

**Size**: 491 lines of Clarity code  
**Functions**: 5 public functions, 6 read-only functions, 5 private functions

**Data Structures:**
- Insurance policies with coverage amounts and risk parameters
- Weather reports from oracle network
- Claims tracking with validation and payout records
- Pool contributor shares and risk tolerance settings

## 🌟 Key Features

### For Farmers
- **Pre-season Funding**: Secure capital before planting season
- **Risk Management**: Weather insurance protection against crop losses
- **Direct Sales**: Eliminate middlemen and increase profit margins
- **Reputation Building**: Build trust through verified delivery history
- **Certification Tracking**: Showcase organic and sustainable practices

### For Consumers  
- **Transparency**: Complete farm-to-table traceability
- **Quality Assurance**: Verified organic and quality certifications
- **Direct Relationships**: Build connections with local farmers
- **Pre-ordering**: Reserve seasonal produce in advance
- **Fair Pricing**: Support farmers with fair compensation

### For the Ecosystem
- **Decentralized**: No central authority controlling transactions
- **Trustless**: Smart contracts ensure automatic execution
- **Community-driven**: Shared insurance pools and governance
- **Sustainable**: Incentivizes environmentally friendly practices
- **Scalable**: Built on Stacks blockchain infrastructure

## 🔧 Technical Implementation

### Smart Contract Features

1. **Modular Design**: Separate contracts for different concerns
2. **Error Handling**: Comprehensive error codes and validation
3. **Security**: Input validation and authorization checks
4. **Efficiency**: Optimized for gas costs and performance
5. **Upgradability**: Designed for future enhancements

### Integration Points

- **Oracle Networks**: For weather data and satellite imagery
- **Payment Processing**: STX token transfers and fee collection
- **External APIs**: Integration with certification authorities
- **Mobile Apps**: Consumer and farmer mobile applications
- **Web Dashboard**: Administrative and analytics interface

## 📈 Economic Model

### Revenue Streams
- **Platform Fees**: 2.5% fee on harvest tokenization transactions
- **Insurance Premiums**: Risk-adjusted pricing for crop insurance
- **Settlement Fees**: Processing fees for completed transactions

### Token Economics
- **STX Payments**: All transactions denominated in STX tokens
- **Staking Rewards**: Oracle operators earn fees for data provision  
- **Insurance Pools**: Community members earn returns on risk capital

## 🛣️ Roadmap

### Phase 1: Core Platform (Current)
- [x] Smart contract development
- [x] Basic tokenization functionality
- [x] Insurance framework
- [ ] Initial testing and deployment

### Phase 2: Integration & Expansion
- [ ] Oracle network integration
- [ ] Mobile application development
- [ ] Farmer onboarding program
- [ ] Consumer marketplace launch

### Phase 3: Advanced Features
- [ ] AI-powered yield prediction
- [ ] Carbon credit integration
- [ ] Multi-chain expansion
- [ ] DAO governance implementation

## 🤝 Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on how to get involved.

### Development Workflow

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run the test suite
6. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro Systems for development tools
- Agricultural community partners
- Open source contributors

## 📞 Contact

- **Website**: [Coming Soon]
- **Email**: contact@farm-to-table-network.com
- **Twitter**: [@FarmToTableNet](https://twitter.com/FarmToTableNet)
- **Discord**: [Join our community](https://discord.gg/farm-to-table)

---

*Building the future of sustainable agriculture, one harvest at a time.* 🌱