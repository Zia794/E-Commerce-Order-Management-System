# E-Commerce Order Management System (EOMS)

A Salesforce-based E-Commerce Order Management System built to manage products, customer orders, payments, and refunds using Salesforce declarative and programmatic features.

This project demonstrates practical Salesforce development skills through custom objects, Apex controllers, triggers, Lightning Web Components (LWC), SOQL, validation rules, and automation.

## Project Overview

The E-Commerce Order Management System provides an end-to-end workflow for managing an e-commerce order lifecycle within Salesforce.

Users can browse products, create orders, process payments, and manage full or partial refunds. Business logic is implemented using Apex, while Lightning Web Components provide an interactive user interface.

## Features

### Product Catalog
- Display active products.
- Search products by name or product code.
- Filter products by category.
- Sort products.
- Display product price and available stock.
- Show stock status, including low-stock and out-of-stock indicators.

### Order Management
- Select customer and contact information.
- Add products to an order.
- Select product quantities.
- Calculate order totals.
- Validate product availability.
- Prevent invalid product selections.
- Automatically reduce product stock when an order is created.
- Restore product stock when an order is cancelled.

### Payment Management
- Create payments for orders.
- Support multiple payment methods.
- Track payment status.
- Automatically confirm a draft order when its payment becomes Paid.
- Validate required order information before confirmation.

### Refund Management
- Create full or partial refunds.
- Select eligible paid payments.
- Display the remaining refundable amount.
- Prevent refunds from exceeding the payment amount.
- Update payment status to Refunded when processed refunds reach the payment amount.
- Keep the order status unchanged when a refund is processed.

## Technologies Used

- Salesforce Platform
- Apex
- SOQL
- Apex Triggers
- Lightning Web Components (LWC)
- JavaScript
- HTML
- Salesforce Lightning Design System (SLDS)
- Salesforce Flow
- Salesforce CLI
- Visual Studio Code

## Data Model

### Custom Objects

| Object | Purpose |
|---|---|
| Product__c | Stores product details, prices, categories, and stock |
| Order__c | Stores customer order information and status |
| Order_Item__c | Stores products and quantities associated with an order |
| Payment__c | Stores payment information and payment status |
| Refund__c | Stores full or partial refund information |

### Standard Objects

- Account — Customer information
- Contact — Customer contact information

## Order Lifecycle

1. Browse products in the Product Catalog.
2. Select products and quantities.
3. Create an order.
4. Product stock is reduced automatically.
5. Create a payment for the order.
6. When the payment status changes to Paid, the order is automatically confirmed.
7. Create a full or partial refund when required.
8. When processed refunds reach the payment amount, the payment status becomes Refunded.

## Business Logic and Automation

The project includes:

- Apex controllers for product, order, payment, and refund operations.
- Trigger handlers to separate trigger logic from trigger definitions.
- Apex validation for business rules.
- SOQL queries to retrieve Salesforce records.
- Record locking to help prevent concurrent stock and refund updates.
- Automatic stock restoration when an order is cancelled.
- Payment-to-order status synchronization.
- Refund amount validation and payment status synchronization.
- Salesforce Flow for order date automation.

## Lightning Web Components

| Component | Description |
|---|---|
| productCatalog | Displays products with search, category filtering, sorting, and stock status |
| orderForm | Provides product selection, cart functionality, quantity management, and order creation |
| refundManagement | Provides payment selection and full or partial refund management |

## Project Structure

```text
force-app/
└── main/
    └── default/
        ├── classes/
        ├── triggers/
        ├── lwc/
        │   ├── productCatalog/
        │   ├── orderForm/
        │   └── refundManagement/
        ├── objects/
        └── flows/
```

## Prerequisites

To work with this project, you need:

- Salesforce Developer Edition or another suitable Salesforce org
- Salesforce CLI
- Visual Studio Code
- Salesforce Extension Pack for VS Code
- Git

## Setup and Deployment

### 1. Clone the repository

```bash
git clone https://github.com/Zia794/E-Commerce-Order-Management-System.git
```

Navigate to the project directory:

```bash
cd E-Commerce-Order-Management-System
```

### 2. Authorize your Salesforce org

```bash
sf org login web --alias EcommerceOrg
```

### 3. Set the target org

```bash
sf config set target-org EcommerceOrg
```

### 4. Deploy the project

```bash
sf project deploy start --source-dir force-app/main/default
```

### 5. Run Apex tests

```bash
sf apex run test --test-level RunLocalTests --target-org EcommerceOrg --wait 30
```

**Note:** `EcommerceOrg` is a local Salesforce CLI alias. If you use a different alias, replace it in the commands above.

## Testing

The project includes Apex test classes for controllers, trigger handlers, and triggers.

The end-to-end workflow has been tested for:

- Product selection and order creation
- Product stock reduction
- Payment creation and order confirmation
- Partial refund processing
- Full refund processing
- Payment status updates after refunds

## Future Improvements

- Add automated CI/CD deployment.
- Add more advanced reporting and dashboards.
- Improve customer order history and tracking.
- Add additional payment and integration options.

## Author

**Zia Ullah**

Salesforce Administrator | Salesforce Developer

- [LinkedIn](https://www.linkedin.com/in/zia-ullah-373392243/)
- [Trailhead](https://www.salesforce.com/trailblazer/zizia2)
- [Portfolio](https://ziaullah-portfolio-smf4.vercel.app/)

## Repository

[View this project on GitHub](https://github.com/Zia794/E-Commerce-Order-Management-System)
