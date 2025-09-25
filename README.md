# SocialMesh - Social Graph Contract

**Where Relationships Meet Blockchain**

## Overview

SocialMesh is a decentralized smart contract that enables social networking and connection validation on the Stacks blockchain. Users can create connection requests that are validated by other community members through a reputation-based staking system.

## Features

- **Connection Requests**: Users can create social connection requests with reputation stakes
- **Peer Validation**: Community members can validate connections by staking their reputation
- **Trust Rewards**: Validated connections earn trust rewards based on performance
- **Reputation System**: Transparent reputation tracking for all participants

## Contract Functions

### Public Functions

- `create-connection-request(reputation-stake, trust-percentage, validation-period)`: Create a new connection request
- `validate-social-connection(connection-id)`: Validate an existing connection request
- `claim-trust-rewards(connection-id)`: Claim rewards from a matured connection

### Read-Only Functions

- `get-connection-details(connection-id)`: Retrieve connection information
- `get-reputation-score(profile)`: Check a user's reputation balance
- `get-socialmesh-metrics()`: View platform statistics

## Connection Status Flow

1. `SEEKING_VALIDATOR` - Connection request awaiting validation
2. `VALIDATED` - Connection has been validated and is active
3. `REWARDED` - Connection has matured and rewards have been distributed

## Getting Started

1. Deploy the contract to Stacks testnet or mainnet
2. Users call `create-connection-request` to propose new social connections
3. Validators use `validate-social-connection` to stake reputation and validate connections
4. After the validation period, use `claim-trust-rewards` to distribute rewards

## Error Codes

- `u100`: Not profile owner
- `u101`: Connection already established
- `u102`: Insufficient reputation
- `u103`: Connection inactive
- `u104`: Connection not mature

## Security Considerations

- Only connection creators can claim rewards
- Reputation balances are verified before transactions
- Time-locked validation periods prevent premature claims
- All state changes are atomic and reversible on failure