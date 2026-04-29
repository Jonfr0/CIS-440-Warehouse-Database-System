# Warehouse Database Management System

This project implements a fully structured **Warehouse Database System** that simulates real-world logistics and supply chain operations.

## Overview

The system manages the complete workflow of a warehouse-based business, including:

* Suppliers & product sourcing
* Inventory management across multiple warehouses
* Customer order processing
* Shipment tracking
* Payment handling

## Key Features

* **Normalized relational schema** with strong data integrity constraints
* **Many-to-many relationships** (Products ↔ Suppliers, Products ↔ Warehouses)
* **Inventory tracking per warehouse** with automated **Reorder Point (ROP)** calculation
* **Order lifecycle enforcement** (Pending → Processing → Shipped → Delivered / Cancelled)
* **Triggers** for:

  * Auto-updating order totals
  * Deducting inventory on shipment
  * Flagging low stock levels
* **Stored procedures** for controlled order creation
* **Shipment tracking system** with real-time status updates
* **Payment system** with validated methods and statuses

## Tech Focus

* SQL (DDL & DML)
* Database constraints & normalization
* Triggers & stored procedures
* Business rule enforcement at the database level

## Use Case

Designed as an academic project for **CIS 440 – Database Management Systems**, this system demonstrates how to build a scalable and reliable backend for warehouse and logistics operations.

## Team

Group 4: Rochak, Trapper, Redwanul, Jon
