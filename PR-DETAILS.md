## Overview

This PR introduces a comprehensive royalty management system designed for agricultural applications on the Stacks blockchain. The implementation provides a secure, transparent, and composable solution for tracking and distributing royalties across multiple stakeholders.

## Key Features

### Registry Management
- Create and manage registries for different royalty programs
- Add beneficiaries with customizable percentage allocations
- Update beneficiary percentages dynamically
- Toggle registry active status
- Multi-admin support for decentralized control

### Royalty Instance Management
- Deploy multiple royalty instances per registry
- Track individual instance balances and distributions
- Activate/deactivate instances as needed
- Instance-level admin permissions

### Distribution System
- Automated royalty calculations based on percentage allocations
- Direct STX transfers to beneficiaries
- Complete audit trail of all distributions
- Global tracking of total royalties distributed

### Security Features
- Role-based access control (registry admins and instance admins)
- Input validation for all public functions
- Safe arithmetic operations
- Active status checks prevent unauthorized operations
- Balance verification before distributions

## Technical Implementation

### Data Structures
- **Registries**: Core organizational units containing beneficiary information
- **Royalty Instances**: Individual royalty pools linked to registries
- **Admin Maps**: Granular permission management for both registries and instances

### Core Functions
- `create-registry`: Initialize new royalty registries
- `add-beneficiary`: Register stakeholders with allocation percentages
- `create-instance`: Deploy new royalty tracking instances
- `deposit-royalties`: Fund instances with STX
- `distribute-to-beneficiary`: Execute royalty payments

### Read-Only Queries
- View registry details and beneficiary information
- Check instance balances and distribution history
- Verify admin permissions
- Query global statistics

## Contract Statistics
- **Total Lines**: 311
- **Public Functions**: 11
- **Read-Only Functions**: 7
- **Error Codes**: 9

## Testing
The contract passes all Clarinet validation checks with appropriate warnings for unchecked data (expected for user inputs).

## Use Cases
- Seed variety licensing royalties
- Agricultural technology patent fees
- Farming cooperative profit sharing
- Research institution licensing fees
