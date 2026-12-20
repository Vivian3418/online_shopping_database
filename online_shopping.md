---
title: "Online Shopping Database"
tags: [mysql, database-design]
---

# 🛒 Online Shopping Database

One customer places two orders. The first has shipped and the second awaits payment. How does the store preserve the original price and still show orders without a payment? Follow both orders through the eight related tables in `online_shopping`.

## 📦 Deliverables

| #   | Deliverable                         | Document                         | Coverage                                         |
| --- | ----------------------------------- | -------------------------------- | ------------------------------------------------ |
| 1.0 | Database Design Specification (DDS) | [[1.0 DDS Overview]]             | Scope, checkout workflow and acceptance criteria |
| 1.1 | Conceptual model                    | [[1.1 Conceptual Design]]        | ER diagram, cardinality and participation        |
| 1.2 | Logical model                       | [[1.2 Logical Design]]           | Relations, composite keys and normalization      |
| 1.3 | Physical design                     | [[1.3 Physical Design]]          | InnoDB, character set, indexes and partitioning  |
| 1.4 | Security and access control         | [[1.4 Security and Permissions]] | Accounts, data access and auditing               |
| 2.0 | Data dictionary                     | [[2.0 Data Dictionary]]          | Eight tables, 43 columns and status values       |
| 3.1 | Schema creation (DDL)               | [[3.1 DDL Schema Script]]        | Create the database and eight related tables     |
| 3.2 | Sample data (DML)                   | [[3.2 DML Sample Data]]          | Two orders, repeat runs and reconciliation       |

## 🗂️ Directory structure

```text
online_shopping/
├── online_shopping.md    ← Start here
├── 1_DDS/
│   ├── 1.0 DDS Overview.md
│   ├── 1.1 Conceptual Design.md
│   ├── 1.2 Logical Design.md
│   ├── 1.3 Physical Design.md
│   └── 1.4 Security and Permissions.md
├── 2_Data_Dictionary/
│   └── 2.0 Data Dictionary.md
└── 3_Database_Scripts/
    ├── 3.1 DDL Schema Script.md
    ├── 3.2 DML Sample Data.md
    ├── 01_schema.sql
    └── 02_demo.sql
```

## 🧭 Core entities at a glance

| Business question | Relationship path | Key columns |
|---|---|---|
| Who ordered and where should it go? | `customer` → `orders` → `address` | customer_id, address_id |
| Which category contains this product? | `category` → `product` | category_id |
| What did the customer buy and at what price? | `orders` → `order_item` ← `product` | quantity, unit_price |
| Has the order been paid for and shipped? | `payment` ← `orders` → `shipment` | order_id |

## 🚀 Quick start

1. In Obsidian, open the extracted folder as a vault or copy the folder into an existing vault. Open this note in Reading view.
2. Start with the ER diagram in section 1.1. Look up individual columns in section 2.0.
3. On a test server, run `01_schema.sql` followed by `02_demo.sql` in the empty schema. Expect orders 101 and 102 with subtotals of $130.00 and $29.00.
