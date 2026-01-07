A decentralized autonomous organization for managing community farm land use rights democratically on the Stacks blockchain.

## Overview

The Land Use Rights DAO enables communities to collectively manage and govern agricultural land resources through a transparent, democratic voting system. Community members can propose land use plans, vote on proposals, and ensure equitable distribution of farming rights.

## Features

### Core Functionality
- **Land Registration**: Register and manage community farm plots
- **Membership System**: Community members with voting rights
- **Proposal System**: Submit proposals for land use changes
- **Democratic Voting**: Vote on land use proposals with weighted voting
- **Lease Management**: Manage temporary land use rights and leases
- **Resource Allocation**: Fair distribution of land resources among members

### Key Components
- **Land Registry**: Track all registered land plots with metadata
- **Member Management**: Handle community membership and voting power
- **Proposal Lifecycle**: Create, vote on, and execute land use proposals
- **Lease System**: Temporary land use rights with expiration dates
- **Governance**: Democratic decision-making for land management

## Smart Contract Architecture

### Main Contract: `land-dao.clar`
The core contract implementing:
- Land plot registration and management
- Community membership system
- Proposal creation and voting mechanisms
- Lease management and execution
- Democratic governance features

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Check contracts: `clarinet check`
4. Run tests: `npm test`

### Usage

#### For Community Organizers
1. Deploy the contract on Stacks
2. Register initial land plots
3. Add founding community members
4. Set up initial governance parameters

#### For Community Members
1. Join the DAO as a member
2. Submit proposals for land use
3. Vote on community proposals
4. Apply for land use leases

## Contract Functions

### Public Functions
- `register-land`: Register a new land plot
- `join-community`: Become a community member
- `create-proposal`: Submit a land use proposal
- `vote-on-proposal`: Vote on existing proposals
- `execute-proposal`: Execute approved proposals
- `request-lease`: Request temporary land use rights
- `approve-lease`: Approve lease requests

### Read-Only Functions
- `get-land-info`: Get details about a land plot
- `get-member-info`: Get member information
- `get-proposal-details`: Get proposal information
- `get-voting-results`: Get voting results for proposals
- `get-lease-status`: Check lease information

## Data Structures

- **Land Plot**: ID, owner, size, location, status, current user
- **Member**: Principal, voting power, join date, active status
- **Proposal**: ID, proposer, description, voting deadline, status
- **Vote**: Proposal ID, voter, vote (yes/no), voting power used
- **Lease**: ID, land plot, lessee, start date, end date, status

## Governance Model

The DAO operates on democratic principles:
- All community members have voting rights
- Voting power is distributed fairly among active members
- Proposals require majority approval to pass
- Members can propose changes to land use policies
- Transparent voting and decision-making process

## Use Cases

1. **Community Gardens**: Manage shared gardening spaces
2. **Agricultural Cooperatives**: Coordinate farming activities
3. **Urban Farming**: Organize city-based farming initiatives
4. **Rural Communities**: Manage traditional community farmlands
5. **Educational Farms**: Coordinate agricultural education programs

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest
- **Package Manager**: npm

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run `clarinet check` to validate contracts
6. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please open an issue on the GitHub repository or contact the development team.

## Roadmap

- [ ] Basic land registration and member management
- [ ] Proposal and voting system
- [ ] Lease management functionality
- [ ] Advanced governance features
- [ ] Integration with external mapping systems
- [ ] Mobile-friendly frontend interface
- [ ] Multi-language support