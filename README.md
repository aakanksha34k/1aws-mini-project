# KuCL Mini Project

A small demo **e-commerce** application in PHP that shows how to combine two
AWS data stores in one app:

| Data                     | Store                  | Why                                                              |
|---------------------------|-------------------------|-------------------------------------------------------------------|
| Products & Orders         | **AWS RDS (MySQL)**     | Structured, relational data — products link to orders via foreign keys |
| User details / profiles   | **AWS DynamoDB**        | Semi-structured, key-value data — flexible per-user attributes, fast lookups |

Full CRUD (Create, Read, Update, Delete) is implemented for all three
resources: **products**, **orders**, and **users**.

---

## 1. Project structure

```
kucl-mini-project/
├── api/
│   ├── products.php       # REST endpoint - product CRUD (RDS)
│   ├── orders.php         # REST endpoint - order CRUD (RDS)
│   ├── users.php          # REST endpoint - user CRUD (DynamoDB)
│   ├── setup_dynamo.php   # One-time script to create the DynamoDB table
│   └── helpers.php        # Shared response/validation helpers
├── config/
│   ├── config.php         # Loads .env and defines constants
│   ├── Database.php       # PDO singleton (RDS MySQL)
│   └── DynamoClient.php   # AWS SDK DynamoDB client singleton
├── models/
│   ├── Product.php        # Product CRUD logic (RDS)
│   ├── Order.php          # Order CRUD logic (RDS)
│   └── User.php           # User CRUD logic (DynamoDB)
├── sql/
│   ├── schema.sql          # RDS table definitions + seed data
│   └── dynamodb_setup.md   # DynamoDB table setup instructions
├── index.html              # Simple demo UI (vanilla JS, calls the API)
├── composer.json
└── .env.example
```

---

## 2. Prerequisites

- PHP 7.4+ with the `pdo_mysql` extension enabled
- [Composer](https://getcomposer.org/)
- An AWS account with:
  - An **RDS MySQL** instance (or MariaDB-compatible)
  - A **DynamoDB** table (created via script or CLI — see below)
  - An IAM user/role with `dynamodb:PutItem`, `GetItem`, `UpdateItem`,
    `DeleteItem`, `Scan`, `DescribeTable`, `CreateTable` permissions

---

## 3. Setup

### 3.1 Install dependencies

```bash
composer install
```

This pulls in the **AWS SDK for PHP** and `vlucas/phpdotenv`.

### 3.2 Configure environment variables

```bash
cp .env.example .env
```

Edit `.env` and fill in:
- Your AWS region + credentials (or leave blank and use an IAM role if
  running on EC2/ECS/Elastic Beanstalk — recommended over hardcoded keys)
- Your RDS endpoint, database name, username, password
- Your DynamoDB table name

### 3.3 Create the RDS schema

```bash
mysql -h <RDS_HOST> -u <RDS_USER> -p < sql/schema.sql
```

This creates the `products` and `orders` tables and inserts a few sample
products.

> **Security group note:** make sure your RDS instance's security group
> allows inbound traffic on port 3306 from wherever this PHP app runs.

### 3.4 Create the DynamoDB table

Either run the helper script once:

```bash
php api/setup_dynamo.php
```

or use the AWS CLI command documented in `sql/dynamodb_setup.md`.

### 3.5 Run the app locally

```bash
php -S localhost:8000
```

Then open `http://localhost:8000/index.html` in your browser.

---

## 4. API reference

### Products (`api/products.php`) — RDS

| Method | URL                              | Body                                             |
|--------|-----------------------------------|---------------------------------------------------|
| GET    | `api/products.php`                | —                                                   |
| GET    | `api/products.php?id=1`           | —                                                   |
| POST   | `api/products.php`                | `{ "name", "price", "description", "stock_qty", "category" }` |
| PUT    | `api/products.php?id=1`           | any subset of the above fields                     |
| DELETE | `api/products.php?id=1`           | —                                                   |

### Orders (`api/orders.php`) — RDS

| Method | URL                                  | Body                                      |
|--------|----------------------------------------|---------------------------------------------|
| GET    | `api/orders.php`                       | —                                            |
| GET    | `api/orders.php?user_id=<id>`          | —                                            |
| POST   | `api/orders.php`                       | `{ "user_id", "product_id", "quantity" }`  |
| PUT    | `api/orders.php?id=1`                  | `{ "status": "SHIPPED" }`                  |
| DELETE | `api/orders.php?id=1`                  | —                                            |

Placing an order automatically decrements the product's `stock_qty`
inside a MySQL transaction, and rolls back if stock is insufficient.

### Users (`api/users.php`) — DynamoDB

| Method | URL                                  | Body                                                |
|--------|-----------------------------------------|--------------------------------------------------------|
| GET    | `api/users.php`                         | —                                                        |
| GET    | `api/users.php?user_id=<id>`            | —                                                        |
| POST   | `api/users.php`                         | `{ "name", "email", "phone", "city", ... }` (flexible)  |
| PUT    | `api/users.php?user_id=<id>`            | any subset of user attributes                            |
| DELETE | `api/users.php?user_id=<id>`            | —                                                        |

`user_id` is auto-generated (UUID v4) if not supplied on create.

All endpoints return JSON in the shape:

```json
{ "success": true, "message": "...", "data": { ... } }
```

---

## 5. Design notes / talking points for your demo

- **Why two databases?** Products/orders have a fixed, relational shape and
  benefit from joins and transactions (RDS/MySQL). User profile fields vary
  a lot (address, preferences, loyalty data) and are looked up mostly by a
  single key — a good fit for DynamoDB's schemaless key-value model.
- **Security:** credentials are read from `.env` (never hardcoded), prepared
  statements are used everywhere in the RDS layer (no SQL injection), and
  DynamoDB writes use `ConditionExpression` to avoid accidentally
  overwriting existing users.
- **Extending this demo:** you could add a `cart` concept in DynamoDB (fast
  read/write per session), keep `orders` in RDS for reporting/analytics, and
  add API Gateway + Lambda in front of this if you want a serverless variant.

---

## 6. Cleaning up AWS resources

To avoid ongoing charges after the demo:

```bash
aws dynamodb delete-table --table-name KuCL_Users --region <your-region>
```

and delete/stop the RDS instance from the AWS Console or:

```bash
aws rds delete-db-instance --db-instance-identifier <your-id> --skip-final-snapshot
```
