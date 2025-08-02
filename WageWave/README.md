# WageWave Smart Contract

![WageWave Logo](https://img.shields.io/badge/WageWave-Decentralized%20Payroll-blue?style=for-the-badge)

A comprehensive decentralized payroll management system built on the Stacks blockchain using Clarity smart contracts. WageWave enables organizations to manage employee wages, track work hours, and process payments in a transparent and secure manner.

## Overview

WageWave revolutionizes traditional payroll systems by leveraging blockchain technology to create a transparent, secure, and automated wage management platform. Built on Stacks, it utilizes Bitcoin's security while providing smart contract functionality through Clarity.

### Key Benefits

- **Transparency**: All payroll operations are recorded on the blockchain
- **Security**: Multi-level authorization and secure fund management
- **Automation**: Automated wage calculations and payment processing
- **Decentralization**: No single point of failure or control
- **Cost-Effective**: Reduces administrative overhead and processing fees

## Features

### 👥 Employee Management
- Add and remove employees from the payroll system
- Set individual hourly rates and department assignments
- Track employee hire dates and employment status
- Maintain comprehensive employee records

### ⏰ Time Tracking
- Record hours worked for each employee
- Track cumulative hours across pay periods
- Automatic hour reset after wage calculations

### 💰 Payroll Processing
- Create and manage pay periods
- Automated wage calculations based on hours and rates
- Secure STX token payments to employees
- Complete payment history tracking

### 🔐 Access Control
- Contract owner with supreme authority
- Authorized manager system for delegation
- Role-based permissions for all operations
- Secure authorization checks

### 📊 Reporting & Analytics
- Real-time contract balance monitoring
- Employee payment history
- Pay period summaries
- Total earnings tracking

## Architecture

### Data Structures

#### Employee Records
```clarity
{
  hourly-rate: uint,
  hours-worked: uint,
  total-earned: uint,
  active: bool,
  department: (string-ascii 50),
  hire-date: uint
}
```

#### Pay Periods
```clarity
{
  start-block: uint,
  end-block: uint,
  total-payroll: uint,
  processed: bool
}
```

#### Payment Records
```clarity
{
  amount: uint,
  paid: bool,
  pay-date: uint
}
```

### State Variables
- `contract-balance`: Total STX balance in the contract
- `total-employees`: Number of active employees
- `current-pay-period`: Current active pay period ID

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX tokens
- Node.js (for testing and deployment scripts)

### Setup

1. **Clone the repository**
```bash
git clone https://github.com/your-org/wagewage-contract
cd wagewave-contract
```

2. **Initialize Clarinet project**
```bash
clarinet new wagewave
cd wagewave
```

3. **Add the contract**
```bash
# Copy the WageWave contract to contracts/wagewave.clar
cp ../wagewave.clar contracts/
```

4. **Update Clarinet.toml**
```toml
[contracts.wagewave]
path = "contracts/wagewave.clar"
```

5. **Check syntax**
```bash
clarinet check
```

## Usage

### Basic Workflow

#### 1. Deploy the Contract
```bash
clarinet deploy --testnet
```

#### 2. Add Authorized Managers
```clarity
(contract-call? .wagewave add-manager 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### 3. Add Employees
```clarity
(contract-call? .wagewave add-employee 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX975CN35EH 
  u25 
  "Engineering")
```

#### 4. Fund the Contract
```clarity
(contract-call? .wagewave fund-contract u100000000) ;; 100 STX
```

#### 5. Start Pay Period
```clarity
(contract-call? .wagewave start-pay-period)
```

#### 6. Record Hours
```clarity
(contract-call? .wagewave record-hours 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX975CN35EH 
  u40) ;; 40 hours
```

#### 7. Calculate and Pay Wages
```clarity
;; Calculate wages
(contract-call? .wagewave calculate-wages 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX975CN35EH)

;; Pay employee
(contract-call? .wagewave pay-employee 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX975CN35EH 
  u1) ;; period-id
```

### Advanced Usage Examples

#### Batch Employee Addition
```javascript
// JavaScript example using Stacks.js
const employees = [
  { address: 'SP...', rate: 25, dept: 'Engineering' },
  { address: 'SP...', rate: 20, dept: 'Marketing' },
  { address: 'SP...', rate: 30, dept: 'Management' }
];

for (const emp of employees) {
  await contractCall({
    contractAddress: CONTRACT_ADDRESS,
    contractName: 'wagewave',
    functionName: 'add-employee',
    functionArgs: [
      principalCV(emp.address),
      uintCV(emp.rate),
      stringAsciiCV(emp.dept)
    ]
  });
}
```

#### Automated Payroll Processing
```javascript
// Process payroll for all employees
async function processPayroll(employeeList, periodId) {
  for (const employee of employeeList) {
    // Calculate wages
    await contractCall({
      contractAddress: CONTRACT_ADDRESS,
      contractName: 'wagewave',
      functionName: 'calculate-wages',
      functionArgs: [principalCV(employee)]
    });
    
    // Pay employee
    await contractCall({
      contractAddress: CONTRACT_ADDRESS,
      contractName: 'wagewave',
      functionName: 'pay-employee',
      functionArgs: [
        principalCV(employee),
        uintCV(periodId)
      ]
    });
  }
}
```

## API Reference

### Public Functions

#### Employee Management

##### `add-employee`
Adds a new employee to the payroll system.
- **Parameters**: `employee-address` (principal), `hourly-rate` (uint), `department` (string-ascii 50)
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized managers only

##### `update-hourly-rate`
Updates an employee's hourly rate.
- **Parameters**: `employee-address` (principal), `new-rate` (uint)
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized managers only

##### `deactivate-employee`
Deactivates an employee (removes from active payroll).
- **Parameters**: `employee-address` (principal)
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized managers only

#### Time Management

##### `record-hours`
Records hours worked for an employee.
- **Parameters**: `employee-address` (principal), `hours` (uint)
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized managers only

#### Payroll Operations

##### `start-pay-period`
Initiates a new pay period.
- **Returns**: `(response uint uint)`
- **Authorization**: Authorized managers only

##### `end-pay-period`
Closes the current pay period.
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized managers only

##### `calculate-wages`
Calculates wages for an employee based on recorded hours.
- **Parameters**: `employee-address` (principal)
- **Returns**: `(response uint uint)`
- **Authorization**: Authorized managers only

##### `pay-employee`
Processes payment to an employee for a specific pay period.
- **Parameters**: `employee-address` (principal), `period-id` (uint)
- **Returns**: `(response uint uint)`
- **Authorization**: Authorized managers only

#### Financial Management

##### `fund-contract`
Adds STX tokens to the contract balance.
- **Parameters**: `amount` (uint)
- **Returns**: `(response bool uint)`
- **Authorization**: Authorized managers only

#### Access Control

##### `add-manager`
Adds a new authorized manager.
- **Parameters**: `manager` (principal)
- **Returns**: `(response bool uint)`
- **Authorization**: Contract owner only

##### `remove-manager`
Removes an authorized manager.
- **Parameters**: `manager` (principal)
- **Returns**: `(response bool uint)`
- **Authorization**: Contract owner only

### Read-Only Functions

##### `get-employee`
Retrieves employee information.
- **Parameters**: `employee-address` (principal)
- **Returns**: `(optional employee-data)`

##### `get-payment`
Retrieves payment information for a specific employee and period.
- **Parameters**: `employee-address` (principal), `period-id` (uint)
- **Returns**: `(optional payment-data)`

##### `get-pay-period`
Retrieves pay period information.
- **Parameters**: `period-id` (uint)
- **Returns**: `(optional period-data)`

##### `get-contract-balance`
Returns the current contract STX balance.
- **Returns**: `uint`

##### `get-total-employees`
Returns the total number of employees.
- **Returns**: `uint`

##### `get-current-pay-period`
Returns the current pay period ID.
- **Returns**: `uint`

##### `is-manager`
Checks if an address is an authorized manager.
- **Parameters**: `address` (principal)
- **Returns**: `bool`

##### `get-pending-wages`
Calculates pending wages for an employee.
- **Parameters**: `employee-address` (principal)
- **Returns**: `(optional uint)`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR_UNAUTHORIZED` | Caller not authorized for this operation |
| 101 | `ERR_EMPLOYEE_NOT_FOUND` | Employee does not exist or is inactive |
| 102 | `ERR_EMPLOYEE_ALREADY_EXISTS` | Employee already exists in the system |
| 103 | `ERR_INSUFFICIENT_BALANCE` | Contract has insufficient STX balance |
| 104 | `ERR_INVALID_AMOUNT` | Invalid amount specified (must be > 0) |
| 105 | `ERR_PAYMENT_ALREADY_PROCESSED` | Payment has already been processed |
| 106 | `ERR_INVALID_PERIOD` | Invalid or non-existent pay period |

## Security

### Authorization Model
- **Contract Owner**: Has supreme authority, can add/remove managers
- **Authorized Managers**: Can perform all payroll operations
- **Employees**: Cannot directly interact with contract (receive payments only)

### Security Features
- Multi-signature support through manager authorization
- Immutable payment records on blockchain
- Automatic balance validation before payments
- Protection against double payments
- Input validation on all parameters

### Best Practices
1. **Regularly audit manager list**: Remove unused manager accounts
2. **Monitor contract balance**: Ensure sufficient funds before payroll processing
3. **Validate employee addresses**: Verify addresses before adding employees
4. **Use testnet first**: Test all operations on testnet before mainnet deployment

## Testing

### Unit Tests
```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/wagewave_test.ts
```

### Test Coverage
- Employee management operations
- Payroll processing workflows
- Authorization and access control
- Error handling scenarios
- Edge cases and boundary conditions

### Sample Test Structure
```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';

Clarinet.test({
    name: "Can add employee successfully",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const employee = accounts.get('wallet_1')!;
        
        let block = chain.mineBlock([
            Tx.contractCall('wagewave', 'add-employee', [
                types.principal(employee.address),
                types.uint(25),
                types.ascii("Engineering")
            ], deployer.address)
        ]);
        
        block.receipts[0].result.expectOk().expectBool(true);
    }
});
```

## Contributing

We welcome contributions to the WageWave project! Please follow these guidelines:

### Development Process
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write comprehensive tests for your changes
4. Ensure all tests pass (`clarinet test`)
5. Update documentation as needed
6. Submit a pull request

### Code Style
- Use clear, descriptive function names
- Add comprehensive comments for complex logic
- Follow Clarity best practices
- Maintain consistent formatting

### Reporting Issues
Please use GitHub Issues to report bugs or request features. Include:
- Clear description of the issue
- Steps to reproduce
- Expected vs actual behavior
- Environment details (Clarinet version, OS, etc.)