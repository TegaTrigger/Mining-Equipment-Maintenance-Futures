# Maintenance Futures Smart Contract

A blockchain-based futures market for heavy machinery maintenance services built on the Stacks blockchain using Clarity smart contracts. This contract enables service providers to issue pre-paid maintenance vouchers as NFTs to mining companies, creating predictable capital flow and operational flexibility.

## Overview

The Maintenance Futures contract implements a non-fungible token (NFT) system for pre-paid maintenance services. Service providers can issue vouchers representing future maintenance hours for specific equipment types. Mining companies can hold, trade, or redeem these vouchers when maintenance is needed, while providers gain upfront capital and guaranteed service contracts.

## Key Features

- **NFT-Based Vouchers**: Each maintenance commitment is a unique, tradeable token
- **Service Provider Control**: Centralized issuance and redemption by certified providers
- **Secondary Market**: Mining companies can trade vouchers before redemption
- **Immutable Service Records**: All redemptions permanently logged on-chain
- **Equipment-Specific**: Vouchers tied to specific machinery types
- **Flexible Capital Management**: Upfront payment model for service providers

## Use Case Example

**Scenario**: A mining company needs regular maintenance for its fleet of Caterpillar 797F haul trucks.

1. **Purchase**: Company buys 500-hour maintenance voucher from certified provider
2. **NFT Issued**: Provider mints NFT voucher with service details
3. **Hold or Trade**: Company holds voucher or trades it on secondary market if selling equipment
4. **Service Delivery**: When maintenance is needed, provider performs work
5. **Redemption**: Provider redeems voucher, burns NFT, and logs service completion
6. **Audit Trail**: Permanent on-chain record of maintenance history

## Contract Functions

### Administrative Functions

#### `set-service-provider`
Updates the certified service provider principal.

```clarity
(set-service-provider (new-provider principal))
```

**Parameters:**
- `new-provider`: The principal address of the new service provider

**Access**: Current service provider only

**Returns**: `(response bool uint)`

**Use Case**: Transfer provider certification or update company structure

---

### Voucher Management Functions

#### `issue-voucher`
Creates a new maintenance voucher NFT for a mining company.

```clarity
(issue-voucher 
  (company principal) 
  (service-hours uint) 
  (machine-type (string-ascii 64)) 
  (issue-date-term uint))
```

**Parameters:**
- `company`: Principal address of the mining company receiving the voucher
- `service-hours`: Number of pre-paid maintenance hours (e.g., 500 for 500 hours)
- `machine-type`: Equipment type covered (e.g., "Haul Truck 797F", "Excavator 6060")
- `issue-date-term`: Numeric representation of issue date (e.g., Unix timestamp)

**Access**: Service provider only

**Returns**: `(response uint uint)` - Returns the new voucher ID

**Example**:
```clarity
;; Issue 500-hour voucher for Haul Truck maintenance
(issue-voucher 'SP123...MINING-CO u500 "Haul Truck 797F" u1704067200)
```

---

#### `redeem-voucher`
Redeems a maintenance voucher after service completion.

```clarity
(redeem-voucher 
  (voucher-id uint) 
  (voucher-owner principal) 
  (work-order-uri (string-utf8 256)))
```

**Parameters:**
- `voucher-id`: The ID of the voucher to redeem
- `voucher-owner`: The current owner of the voucher
- `work-order-uri`: Link to service report (IPFS hash, cloud storage URL, etc.)

**Access**: Service provider only

**Returns**: `(response uint uint)` - Returns the redemption log ID

**Behavior**:
1. Validates provider is authorized
2. Confirms voucher ownership matches
3. Checks voucher hasn't been redeemed
4. Burns the NFT voucher
5. Marks voucher as redeemed in metadata
6. Creates permanent redemption log with work order reference
7. Returns log ID for tracking

**Validations**:
- Only service provider can redeem
- Voucher owner must match current NFT owner
- Voucher cannot be already redeemed
- Voucher must exist

**Example**:
```clarity
;; Redeem voucher after completing 500 hours of maintenance
(redeem-voucher 
  u42 
  'SP123...MINING-CO 
  u"ipfs://QmX7Y8Z.../maintenance-report-2024-Q4.pdf")
```

---

#### `transfer-voucher`
Transfers a voucher NFT to a new owner (enables secondary market).

```clarity
(transfer-voucher (voucher-id uint) (sender principal) (recipient principal))
```

**Parameters:**
- `voucher-id`: The voucher ID to transfer
- `sender`: Current owner (must be tx-sender)
- `recipient`: New owner

**Access**: Current voucher owner only

**Returns**: `(response bool uint)`

**Use Cases**:
- Selling equipment with remaining maintenance hours
- Trading vouchers between mining operations
- Gifting or reassigning maintenance contracts

---

### Read-Only Functions

#### `get-owner`
Returns the current owner of a voucher.

```clarity
(get-owner (voucher-id uint))
```

**Parameters:**
- `voucher-id`: The ID of the voucher

**Returns**: `(response (optional principal) uint)`

---

#### `get-voucher-metadata`
Retrieves complete metadata for a voucher.

```clarity
(get-voucher-metadata (voucher-id uint))
```

**Parameters:**
- `voucher-id`: The ID of the voucher

**Returns**: 
```clarity
(response (optional {
  service-hours: uint,
  machine-type: (string-ascii 64),
  issue-date-term: uint,
  is-redeemed: bool
}) uint)
```

---

#### `get-redemption-details`
Retrieves details of a specific redemption event.

```clarity
(get-redemption-details (log-id uint))
```

**Parameters:**
- `log-id`: The ID of the redemption log entry

**Returns**: 
```clarity
(response (optional {
  voucher-id: uint,
  redeemed-by: principal,
  original-owner: principal,
  work-order-uri: (string-utf8 256)
}) uint)
```

---

#### `get-service-provider`
Returns the current certified service provider.

```clarity
(get-service-provider)
```

**Returns**: `(response principal uint)`

---

#### `get-last-voucher-id`
Returns the total number of vouchers ever issued.

```clarity
(get-last-voucher-id)
```

**Returns**: `(response uint uint)`

---

## Data Structures

### Voucher Metadata
```clarity
{
  service-hours: uint,           ;; Pre-paid maintenance hours
  machine-type: (string-ascii 64), ;; Equipment type (e.g., "Haul Truck 797F")
  issue-date-term: uint,         ;; Issue date (Unix timestamp or similar)
  is-redeemed: bool              ;; Redemption status
}
```

### Redemption Log
```clarity
{
  voucher-id: uint,                    ;; Reference to original voucher
  redeemed-by: principal,              ;; Service provider who redeemed
  original-owner: principal,           ;; Mining company that owned voucher
  work-order-uri: (string-utf8 256)    ;; Link to service documentation
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_UNAUTHORIZED` | Caller not authorized for this operation |
| u101 | `ERR_VOUCHER_NOT_FOUND` | Voucher ID does not exist |
| u102 | `ERR_NOT_VOUCHER_OWNER` | Caller is not the voucher owner |
| u103 | `ERR_VOUCHER_ALREADY_REDEEMED` | Voucher has already been redeemed |
| u104 | `ERR_INVALID_REDEEMER` | Only service provider can redeem |
| u105 | `ERR_OWNER_MISMATCH` | Provided owner doesn't match actual owner |

## Business Benefits

### For Service Providers
- **Upfront Capital**: Receive payment before service delivery
- **Guaranteed Contracts**: Lock in future maintenance agreements
- **Reduced Risk**: Payment received regardless of market conditions
- **Operational Planning**: Better workforce and parts inventory management
- **Transparent Records**: Immutable service history for quality assurance

### For Mining Companies
- **Budget Predictability**: Lock in maintenance costs in advance
- **Operational Flexibility**: Trade vouchers if equipment needs change
- **Asset Value**: Transferable vouchers increase equipment resale value
- **Service Guarantee**: Pre-paid service ensures priority scheduling
- **Audit Trail**: Complete maintenance history on-chain

### For the Industry
- **Market Efficiency**: Secondary market for maintenance services
- **Price Discovery**: Transparent pricing for maintenance futures
- **Reduced Counterparty Risk**: Smart contract enforcement
- **Compliance**: Immutable records for regulatory requirements

## Deployment

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) v0.31.1 or higher
- Stacks wallet for deployment
- Service provider principal address

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd maintenance-futures
```

2. Configure service provider:
```bash
# Update CONTRACT_OWNER in the contract or use set-service-provider after deployment
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

5. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Testing

### Sample Test Suite

Create `tests/maintenance-futures_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Service provider can issue vouchers",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const provider = accounts.get('deployer')!;
        const miningCo = accounts.get('wallet_1')!;

        let block = chain.mineBlock([
            Tx.contractCall('maintenance-futures', 'issue-voucher',
                [
                    types.principal(miningCo.address),
                    types.uint(500),
                    types.ascii("Haul Truck 797F"),
                    types.uint(1704067200)
                ],
                provider.address)
        ]);

        block.receipts[0].result.expectOk().expectUint(1);
    }
});

Clarinet.test({
    name: "Provider can redeem voucher after service",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const provider = accounts.get('deployer')!;
        const miningCo = accounts.get('wallet_1')!;

        let block = chain.mineBlock([
            // Issue voucher
            Tx.contractCall('maintenance-futures', 'issue-voucher',
                [
                    types.principal(miningCo.address),
                    types.uint(500),
                    types.ascii("Excavator 6060"),
                    types.uint(1704067200)
                ],
                provider.address),
            // Redeem voucher
            Tx.contractCall('maintenance-futures', 'redeem-voucher',
                [
                    types.uint(1),
                    types.principal(miningCo.address),
                    types.utf8("ipfs://QmTest123.../report.pdf")
                ],
                provider.address)
        ]);

        block.receipts[0].result.expectOk().expectUint(1);
        block.receipts[1].result.expectOk().expectUint(1);
    }
});

Clarinet.test({
    name: "Mining company can transfer voucher",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const provider = accounts.get('deployer')!;
        const miningCo1 = accounts.get('wallet_1')!;
        const miningCo2 = accounts.get('wallet_2')!;

        let block = chain.mineBlock([
            // Issue voucher
            Tx.contractCall('maintenance-futures', 'issue-voucher',
                [
                    types.principal(miningCo1.address),
                    types.uint(300),
                    types.ascii("Drill Rig PV271"),
                    types.uint(1704067200)
                ],
                provider.address),
            // Transfer to another company
            Tx.contractCall('maintenance-futures', 'transfer-voucher',
                [
                    types.uint(1),
                    types.principal(miningCo1.address),
                    types.principal(miningCo2.address)
                ],
                miningCo1.address)
        ]);

        block.receipts[1].result.expectOk().expectBool(true);
    }
});

Clarinet.test({
    name: "Cannot redeem already redeemed voucher",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const provider = accounts.get('deployer')!;
        const miningCo = accounts.get('wallet_1')!;

        let block = chain.mineBlock([
            Tx.contractCall('maintenance-futures', 'issue-voucher',
                [
                    types.principal(miningCo.address),
                    types.uint(400),
                    types.ascii("Loader 994K"),
                    types.uint(1704067200)
                ],
                provider.address),
            Tx.contractCall('maintenance-futures', 'redeem-voucher',
                [
                    types.uint(1),
                    types.principal(miningCo.address),
                    types.utf8("ipfs://QmFirst.../report.pdf")
                ],
                provider.address),
            // Try to redeem again
            Tx.contractCall('maintenance-futures', 'redeem-voucher',
                [
                    types.uint(1),
                    types.principal(miningCo.address),
                    types.utf8("ipfs://QmSecond.../report.pdf")
                ],
                provider.address)
        ]);

        block.receipts[2].result.expectErr().expectUint(103); // ERR_VOUCHER_ALREADY_REDEEMED
    }
});
```

## Integration Example

### Issuing Vouchers (Service Provider)

```javascript
import { openContractCall } from '@stacks/connect';

async function issueMaintenanceVoucher(companyAddress, hours, machineType) {
  await openContractCall({
    contractAddress: 'SP2...',
    contractName: 'maintenance-futures',
    functionName: 'issue-voucher',
    functionArgs: [
      principalCV(companyAddress),
      uintCV(hours),
      stringAsciiCV(machineType),
      uintCV(Date.now() / 1000)
    ],
    network: 'mainnet'
  });
}
```

### Redeeming Vouchers (Service Provider)

```javascript
async function redeemVoucher(voucherId, ownerAddress, workOrderIpfsHash) {
  await openContractCall({
    contractAddress: 'SP2...',
    contractName: 'maintenance-futures',
    functionName: 'redeem-voucher',
    functionArgs: [
      uintCV(voucherId),
      principalCV(ownerAddress),
      stringUtf8CV(`ipfs://${workOrderIpfsHash}/report.pdf`)
    ],
    network: 'mainnet'
  });
}
```

## Security Considerations

1. **Provider Trust**: The service provider has significant control. Consider implementing:
   - Multi-signature provider accounts
   - DAO governance for provider certification
   - Third-party escrow for high-value contracts

2. **Redemption Authority**: Only the provider can redeem vouchers, preventing:
   - Unauthorized redemptions
   - Double-spending of service hours
   - Fraudulent service claims

3. **Immutable Records**: All redemptions are permanently logged, providing:
   - Complete audit trail
   - Dispute resolution evidence
   - Regulatory compliance documentation

4. **Owner Validation**: The contract validates voucher ownership at redemption to prevent:
   - Redemption by wrong parties
   - Timing attacks during transfers
   - Front-running vulnerabilities

5. **No Expiration**: Vouchers don't expire. Consider adding:
   - Expiration date functionality
   - Service term limits
   - Refund mechanisms for unused vouchers

## Future Enhancements

- [ ] Expiration dates for vouchers
- [ ] Partial redemption (use subset of hours)
- [ ] Multi-provider certification
- [ ] Automated pricing mechanisms
- [ ] Equipment condition tracking
- [ ] Integration with IoT sensors for automated service triggers
- [ ] Marketplace UI for secondary trading
- [ ] Bulk voucher operations
- [ ] Service quality ratings
- [ ] Insurance integration

## Common Equipment Types

Suggested machine type strings for consistency:

- `"Haul Truck 797F"`
- `"Excavator 6060"`
- `"Loader 994K"`
- `"Drill Rig PV271"`
- `"Dozer D11T"`
- `"Grader 24M"`
- `"Crusher HP6"`

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Submit a pull request

## Support

For questions or support:
- Open an issue on GitHub
- Contact: maintenance-futures@example.com
- Documentation: https://docs.example.com/maintenance-futures

---

**Disclaimer**: This smart contract is provided for demonstration purposes. Conduct thorough security audits and legal review before using in production for real maintenance service agreements. Always verify service provider credentials and maintain appropriate insurance coverage.