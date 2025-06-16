# 🏥 Medical Equipment Sharing Network

A decentralized platform built on Stacks blockchain that enables hospitals to list and lease underused medical equipment, maximizing resource utilization across healthcare networks.

## 🚀 Features

- 🏥 **Hospital Registration**: Secure registration and verification system for healthcare institutions
- 📋 **Equipment Listing**: List medical equipment with detailed specifications and pricing
- 💰 **Smart Leasing**: Automated lease agreements with STX payments
- 🔍 **Equipment Discovery**: Search and filter available medical equipment
- ⚡ **Real-time Availability**: Dynamic equipment availability tracking
- 📊 **Analytics Dashboard**: Contract statistics and usage metrics

## 🛠️ Core Functions

### Hospital Management
- `register-hospital` - Register your hospital on the network
- `verify-hospital` - Admin function to verify registered hospitals
- `get-hospital` - Retrieve hospital information

### Equipment Management
- `list-equipment` - List medical equipment for sharing
- `update-equipment-availability` - Toggle equipment availability
- `get-equipment` - Get equipment details
- `get-equipment-by-owner` - View equipment owned by a hospital

### Lease Management
- `create-lease` - Create a new equipment lease
- `complete-lease` - Mark lease as completed
- `get-lease` - Retrieve lease information
- `calculate-lease-cost` - Calculate total lease cost
- `is-lease-expired` - Check if lease has expired

## 📋 Usage Instructions

### 1. Hospital Registration
```clarity
(contract-call? .medical-equipment-sharing register-hospital 
    "City General Hospital" 
    "New York, NY" 
    "contact@citygeneral.com")
```

### 2. List Equipment
```clarity
(contract-call? .medical-equipment-sharing list-equipment
    "MRI Scanner"
    "Imaging"
    "High-resolution 3T MRI scanner with advanced imaging capabilities"
    u500
    "excellent"
    "Building A, Floor 2")
```

### 3. Create Lease
```clarity
(contract-call? .medical-equipment-sharing create-lease u1 u7)
```

### 4. Complete Lease
```clarity
(contract-call? .medical-equipment-sharing complete-lease u1)
```

## 🔧 Development Setup

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
```

```bash
cd medical-equipment-sharing
```

```bash
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy --testnet
```

## 📊 Contract Statistics

Use `get-contract-stats` to view:
- Total registered hospitals
- Total listed equipment
- Total completed leases
- Current equipment and lease IDs

## 🔐 Security Features

- ✅ Hospital verification system
- ✅ Owner-only equipment management
- ✅ Secure STX payment handling
- ✅ Lease status validation
- ✅ Authorization checks on all operations

## 🌟 Benefits

- **Cost Reduction**: Share expensive equipment across multiple hospitals
- **Improved Access**: Smaller hospitals can access advanced equipment
- **Resource Optimization**: Maximize utilization of underused equipment
- **Transparent Pricing**: Clear daily rates and automated payments
- **Decentralized Trust**: Blockchain-based verification and payments

## 📈 Future Enhancements

- Equipment maintenance tracking
- Rating and review system
- Insurance integration
- Multi-token payment support
- Advanced search filters
- Mobile application interface

## 🤝 Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## 📄 License

This project is open source and available under the MIT License.
```

**Git Commit Message:**
```
feat: implement medical equipment sharing network MVP with hospital registration and lease management
```

**GitHub Pull Request Title:**
```
🏥 Add Medical Equipment Sharing Network MVP
```

**GitHub Pull Request Description:**
```
## Summary
Implements a complete Medical Equipment Sharing Network smart contract that enables hospitals to list and lease underused medical equipment on the Stacks blockchain.

## What's Added
- Hospital registration and verification system
- Equipment listing with detailed specifications
- Automated lease creation and management
- STX payment integration for equipment rentals
- Comprehensive read-only functions for data retrieval
- Contract statistics and analytics

## Key Features
- Secure hospital verification process
- Real-time equipment availability tracking
- Automated lease cost calculations
- Owner authorization controls
- Lease expiration checking

## Contract Functions
- 8 public functions for core operations
- 8 read-only functions for data access
- Comprehensive error handling
- 150+ lines of clean Clarity code

This MVP provides a solid foundation for hospitals to efficiently share medical equipment resources while maintaining security and transparency through blockchain technology.
