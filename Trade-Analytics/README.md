# E-Commerce Analytics Platform Smart Contract

## Overview

A decentralized marketplace smart contract built on the Stacks blockchain that enables product listings, purchase transactions, customer behavior tracking, merchant performance analytics, and comprehensive business intelligence reporting for retail and e-commerce operations.

## Features

### Core Functionality
- Product listing and inventory management
- Purchase transaction processing
- Customer behavior tracking and loyalty programs
- Merchant performance analytics
- Category-based product organization
- Commission-based revenue model
- Platform-wide analytics and reporting

### Analytics Capabilities
- Real-time sales tracking
- Customer lifetime value calculation
- Merchant reputation scoring
- Category performance metrics
- Transaction history
- Revenue reporting

## Contract Architecture

### Data Structures

**Products Map**
- Unique product ID
- Name, price, stock quantity
- Category classification
- Seller information
- Sales metrics (units sold, revenue)
- Activation status

**Transactions Map**
- Transaction ID
- Product and participant details
- Quantity and total amount
- Timestamp and payment method

**Customers Map**
- Purchase history
- Total spending
- Favorite category
- Loyalty points
- First and last purchase timestamps

**Sellers Map**
- Product count
- Sales statistics
- Total revenue
- Reputation score
- Account status

**Categories Map**
- Product count per category
- Sales and revenue aggregates
- Average price calculations

## Error Codes

- `ERR-OWNER-ONLY (u100)` - Operation restricted to contract owner
- `ERR-PRODUCT-DOES-NOT-EXIST (u101)` - Invalid product ID
- `ERR-DUPLICATE-RECORD (u102)` - Record already exists
- `ERR-INVALID-QUANTITY (u103)` - Invalid purchase quantity
- `ERR-INVALID-PRICE (u104)` - Invalid price value
- `ERR-INSUFFICIENT-STOCK (u105)` - Not enough inventory
- `ERR-NOT-AUTHORIZED (u106)` - Unauthorized access
- `ERR-PLATFORM-DISABLED (u107)` - Platform is inactive
- `ERR-INVALID-NAME (u108)` - Invalid product name
- `ERR-PRODUCT-DISABLED (u109)` - Product is inactive
- `ERR-INVALID-COMMISSION (u110)` - Invalid commission rate
- `ERR-INVALID-DATE-RANGE (u111)` - Invalid date range
- `ERR-INVALID-STOCK-AMOUNT (u112)` - Stock amount out of range
- `ERR-INVALID-CATEGORY (u113)` - Invalid category name

## Public Functions

### Product Management

**create-product**
```clarity
(create-product (name (string-ascii 50)) (price uint) (stock uint) (category (string-ascii 30)))
```
Creates a new product listing. Returns the product ID.

**update-product**
```clarity
(update-product (id uint) (new-price uint) (add-stock uint))
```
Updates product price and adds inventory. Only callable by product seller.

**deactivate-product**
```clarity
(deactivate-product (id uint))
```
Deactivates a product listing. Only callable by product seller.

### Transaction Processing

**purchase-product**
```clarity
(purchase-product (id uint) (quantity uint))
```
Processes a product purchase. Updates inventory, creates transaction record, and updates analytics.

### Platform Administration

**set-commission**
```clarity
(set-commission (rate uint))
```
Sets the platform commission rate (basis points). Owner only.

**toggle-platform**
```clarity
(toggle-platform)
```
Enables or disables the entire platform. Owner only.

**authorize-analyst**
```clarity
(authorize-analyst (address principal))
```
Grants analytics access to an address. Owner only.

**revoke-analyst**
```clarity
(revoke-analyst (address principal))
```
Revokes analytics access from an address. Owner only.

### Reporting Functions

**generate-sales-report**
```clarity
(generate-sales-report (start-block uint) (end-block uint))
```
Generates platform-wide sales report for specified block range. Requires owner or analyst authorization.

**generate-customer-report**
```clarity
(generate-customer-report (address principal))
```
Generates detailed customer insights and analytics. Requires owner or analyst authorization.

## Read-Only Functions

**get-platform-stats**
Returns platform-wide statistics including total revenue, transaction count, commission rate, and activation status.

**get-product**
Retrieves complete product information by ID.

**get-transaction**
Retrieves transaction details by ID.

**get-customer-profile**
Retrieves customer analytics profile.

**get-seller-stats**
Retrieves seller performance metrics.

**get-category-stats**
Retrieves category performance data.

**get-customer-average-order**
Calculates average purchase value for a customer.

**is-top-product**
Determines if a product meets high-performer threshold.

**is-analyst**
Checks if an address has analytics access.

## Configuration

### Platform Variables
- Commission percentage: Default 0.25% (25 basis points)
- Maximum commission: 10% (1000 basis points)
- Stock limit: 0 to 1,000,000 units
- Category name: 1-30 characters
- Product name: 1-50 characters

## Security Features

- Owner-only administrative functions
- Seller authorization for product modifications
- Analyst role-based access control
- Stock validation and limits
- Platform activation controls
- Input validation on all parameters

## Usage Examples

### Creating a Product
```clarity
(contract-call? .ecommerce-platform create-product "Wireless Headphones" u5000 u100 "Electronics")
```

### Making a Purchase
```clarity
(contract-call? .ecommerce-platform purchase-product u1 u2)
```

### Updating Product Details
```clarity
(contract-call? .ecommerce-platform update-product u1 u4500 u50)
```

### Checking Platform Statistics
```clarity
(contract-call? .ecommerce-platform get-platform-stats)
```

## Analytics and Metrics

The contract automatically tracks and updates:
- Customer loyalty points (1 point per 100 units spent)
- Seller reputation scores
- Category performance averages
- Product sales velocity
- Transaction volumes
- Revenue aggregations