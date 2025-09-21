# 🗂️ Hemato - Blood Bank NFT System

A blockchain-based blood donation tracking and verification system built on the Stacks blockchain using Clarity smart contracts.

## 🩸 Overview

Hemato is a revolutionary Blood Bank NFT system that transforms how we track and verify blood donations. By leveraging blockchain technology, we create an immutable, transparent, and trustworthy record of blood donations that can be verified by hospitals, blood banks, and donors themselves.

## 🎯 Features

- **Digital Blood Donation Certificates**: Each donation is minted as an NFT with unique metadata
- **Donation History Tracking**: Complete transparent record of donation history
- **Blood Type Registry**: Secure tracking of donor blood types and compatibility
- **Verification System**: Instant verification of donation authenticity
- **Donor Rewards**: Incentivize regular donors with NFT collectibles
- **Hospital Integration**: Seamless verification for medical institutions

## 🏗️ System Architecture

### Core Contracts

1. **Blood-Bank-Registry** (`blood-bank-registry.clar`)
   - Main registry for blood donations
   - Manages donor profiles and donation records
   - Handles blood type compatibility checks
   - Issues donation certificates as NFTs

2. **Blood-Donation-NFT** (`blood-donation-nft.clar`)
   - NFT implementation for donation certificates
   - Stores donation metadata (date, location, blood type, volume)
   - Manages ownership and transfers
   - Provides verification functions

### Key Data Structures

- **Donor Profile**: Contains blood type, donation count, eligibility status
- **Donation Record**: Immutable record with timestamp, volume, location
- **Blood Bank**: Authorized institutions that can verify donations
- **NFT Metadata**: Rich data about each donation certificate

## 🔐 Security Features

- **Multi-signature verification**: Requires blood bank authorization
- **Eligibility checking**: Automatic validation of donation intervals
- **Immutable records**: Blockchain-based tamper-proof storage
- **Access control**: Role-based permissions for different user types

## 🚀 Getting Started

### Prerequisites

- Node.js 16+
- Clarinet CLI
- Stacks Wallet

### Installation

```bash
# Clone the repository
git clone https://github.com/zagadogara1/hemato.git

# Navigate to project directory
cd hemato

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
npm test
```

## 📱 Usage

### For Donors

1. **Register Profile**: Create donor profile with blood type
2. **Donation Process**: Visit authorized blood bank for donation
3. **Receive NFT**: Get unique donation certificate NFT
4. **Track History**: View all past donations and eligibility

### For Blood Banks

1. **Authorization**: Get registered as authorized blood bank
2. **Verify Donors**: Check donor eligibility and history
3. **Issue Certificates**: Mint NFT certificates for donations
4. **Track Inventory**: Monitor blood supply and donor statistics

### For Hospitals

1. **Verify Donations**: Instantly verify donation authenticity
2. **Check Compatibility**: Validate blood type compatibility
3. **Track Usage**: Record blood usage for transparency

## 🧪 Contract Functions

### Blood Bank Registry

- `register-donor`: Register new donor with blood type
- `record-donation`: Record new blood donation
- `check-eligibility`: Verify donor eligibility for donation
- `get-donor-profile`: Retrieve donor information
- `authorize-blood-bank`: Add authorized blood bank

### Blood Donation NFT

- `mint-donation-certificate`: Issue NFT for donation
- `transfer-certificate`: Transfer NFT ownership
- `get-donation-metadata`: Retrieve donation details
- `verify-certificate`: Validate certificate authenticity

## 🔬 Blood Type Compatibility

The system includes comprehensive blood type compatibility checking:

- **Universal Donors**: O- can donate to all types
- **Universal Recipients**: AB+ can receive from all types
- **Rh Factor Matching**: Proper Rh positive/negative handling
- **Emergency Protocols**: Special handling for emergency situations

## 🌟 Benefits

### For Healthcare System
- **Transparency**: Complete audit trail of blood supply
- **Efficiency**: Instant verification reduces processing time
- **Safety**: Immutable records prevent fraud and errors
- **Compliance**: Automated compliance with health regulations

### For Donors
- **Recognition**: NFT collectibles as proof of contribution
- **History**: Complete donation history in digital wallet
- **Incentives**: Potential rewards for regular donors
- **Trust**: Transparent system builds donor confidence

### For Blood Banks
- **Efficiency**: Streamlined donation processing
- **Verification**: Instant donor history access
- **Inventory**: Real-time blood supply tracking
- **Analytics**: Data-driven insights for operations

## 🛡️ Privacy & Compliance

- **HIPAA Compliance**: Designed with healthcare privacy regulations in mind
- **Data Minimization**: Only essential information stored on-chain
- **Consent Management**: Explicit donor consent for data sharing
- **Access Controls**: Granular permissions for data access

## 🌐 Future Roadmap

- **Mobile App**: Donor and blood bank mobile applications
- **Cross-Chain**: Multi-blockchain compatibility
- **AI Integration**: Predictive analytics for blood supply
- **Global Network**: International blood bank integration
- **Emergency System**: Priority handling for emergency situations

## 🤝 Contributing

We welcome contributions to improve the Hemato system. Please read our contributing guidelines and submit pull requests for any enhancements.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support, please contact:
- Email: support@hemato.health
- Documentation: [docs.hemato.health](https://docs.hemato.health)
- Community: [discord.gg/hemato](https://discord.gg/hemato)

---

**Disclaimer**: This system is designed for educational and development purposes. Always consult with healthcare professionals and regulatory authorities before implementing in production healthcare environments.
