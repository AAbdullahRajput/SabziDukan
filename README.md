<div align="center">

<img src="assets/logo/sabzidukan_logo.png" width="120" height="120" alt="SabziDukan Logo" />

# 🥦 SabziDukan
### Vegetable Shop Management System

**سبزی دکان مینجمنٹ سسٹم**

[![Firebase](https://img.shields.io/badge/Firebase-Auth-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)

*A comprehensive, role-based vegetable shop management app built for Pakistani shops — with full Urdu/English support, credit tracking, vendor consignment, and real-time reporting.*

---

</div>

## 📖 Table of Contents

- [Overview](#-overview)
- [Tech Stack](#-tech-stack)
- [User Roles](#-user-roles)
- [Key Features](#-key-features)
- [Screen Breakdown](#-screen-breakdown-65-screens)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [API Endpoints](#-api-endpoints)
- [Security](#-security)
- [Requirements Summary](#-requirements-summary)

---

## 🌿 Overview

**SabziDukan** is a full-stack mobile application designed to digitize and streamline the day-to-day operations of a single vegetable shop. It handles everything from recording sales and tracking credit (udhaar) to managing vendor consignments, employee salaries, and generating professional receipts — all in real time.

The app supports **five distinct user roles** with strict access control enforced at both the UI and server level. Every person in the system receives a **permanent auto-generated unique ID** that ties all their transactions, payments, and records together — even if two people share the same name.

> 🇵🇰 Built specifically for Pakistani shop workflows. All currency in **PKR**. Full **Urdu (RTL)** and **English** language support, switchable per user.

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| **Mobile App** | Flutter (Dart) |
| **Backend API** | Node.js + Express.js |
| **Database** | MySQL (via phpMyAdmin) |
| **Authentication** | Firebase Auth + JWT |
| **Local Storage** | SharedPreferences |
| **Notifications** | Firebase Cloud Messaging (FCM) |
| **Receipts** | PDF generation + WhatsApp sharing |

---

## 👥 User Roles

SabziDukan supports **5 roles**. A single person can hold multiple roles simultaneously (e.g. a vendor can also be a customer).

### 👑 Owner
The supreme authority. One owner per system. Full unrestricted access to every module, record, and report. Sets global commission rates, manages all managers and employees, and receives audit notifications for every edit made.

### 🧑‍💼 Manager
The operational backbone. Handles day-to-day sales, credit management, vendor stock intake, vendor payouts, employee management, and customer interactions. Multiple managers can work simultaneously. All managers share the same customer database.

### 👷 Employee
Ground-level staff under a specific manager. Read-only access to their own personal records, salary history, and work logs only. Cannot interact with any financial or customer data.

### 🛒 Customer (Registered)
Has their own app account. Can view their full purchase history, outstanding balance, due dates, payment history, and download/share receipts. Cannot modify any data.

### 🌾 Vendor
Brings vegetables to the shop for consignment selling. Can see their stock records, net earnings (commission amount hidden), and payout history. Can also simultaneously hold the customer role.

---

## ✨ Key Features

### 🛒 Sales & Cart System
- Multi-item cart with dynamic rows — add multiple vegetables per transaction
- Decimal quantity support (e.g. 1.5kg, 2.75kg)
- Auto-calculated line totals and grand total
- Cash or Credit (Udhaar) payment toggle
- Optional due date picker for credit sales
- **Parallel transaction parking** — handle multiple customers simultaneously without data loss

### 💳 Credit & Payment Tracking
- Automatic outstanding balance carry-forward
- Partial payment recording with real-time balance updates
- Due date notifications sent to both customer and manager
- Full payment history per customer
- Off-app (unregistered) credit customer tracking with persistent manager reminders
- Migration of off-app records to registered accounts when customers join the app

### 🌾 Vendor Consignment Module
- Stock intake recording (who brought what, in what quantity, at what price)
- Real-time stock tracking: brought / sold / remaining per vegetable
- Automatic commission deduction per sale (commission hidden from vendor)
- Full or partial vendor payouts with balance tracking
- Vendor payout receipts

### 📊 Reports & Analytics
- Daily end-of-day reports covering sales, credit, vendors, commission, and staff
- Filterable all-time sales records by date, manager, vegetable, or customer
- Vegetable-wise daily kg sold (for discrepancy detection)
- Manager activity summaries

### 🔔 Notifications
- Overdue customer alerts
- Due date reminders (advance warning + day-of alert)
- Off-app customer follow-up reminders
- Owner notified of every edit a manager makes (with before/after values)
- Salary credited alerts for employees
- Return processing alerts

### 🧾 Receipt Generation
- Single purchase receipt
- Full dues receipt (all unpaid balances + today's payment + new balance)
- Vendor payout receipt
- Download as PDF, Print, or Share via WhatsApp
- Commission info **never** appears on any customer or vendor-facing receipt

### 🌐 Bilingual Support
- Full **Urdu** (RTL rendering) and **English** language support
- Switchable per user account at any time
- Language preference saved to user profile

### 🔒 Audit & Fraud Prevention
- Immutable activity logs for every manager action (with timestamps and record references)
- No record can ever be permanently deleted from the database
- Every edit triggers an owner notification with before/after values
- One active session per device per account
- Removed employees/managers retain all historical records with removal tags

---

## 📱 Screen Breakdown (65 Screens)

| Role | Screens | Screen Numbers |
|------|---------|----------------|
| 🔐 Shared / Auth | 6 | 01 — 06 |
| 👑 Owner | 18 | 07 — 24 |
| 🧑‍💼 Manager | 22 | 25 — 46 |
| 👷 Employee | 5 | 47 — 51 |
| 🛒 Customer | 8 | 52 — 59 |
| 🌾 Vendor | 6 | 60 — 65 |
| **Total** | **65** | |

<details>
<summary><b>🔐 Shared / Auth Screens (6)</b></summary>

| # | Screen | Description |
|---|--------|-------------|
| 01 | Splash Screen | App logo, animations, auth token check, role-based routing |
| 02 | Login Screen | Phone/ID + password login, language toggle |
| 03 | Registration Screen | Customer/Vendor self-registration with dual-role option |
| 04 | Forgot Password | Phone number input for OTP-based reset |
| 05 | Reset Password | OTP + new password entry |
| 06 | Language Selection | First-launch language picker (Urdu / English) |

</details>

<details>
<summary><b>👑 Owner Screens (18)</b></summary>

| # | Screen | Description |
|---|--------|-------------|
| 07 | Owner Dashboard | Sales summary, credit totals, overdue alerts, recent activity feed |
| 08 | Manager List | All managers with status and add button |
| 09 | Manager Detail | Activity logs, transactions, employees, salary history |
| 10 | Add/Edit Manager | Name, phone, password, salary form |
| 11 | Employee List (Owner) | All employees across all managers, filterable |
| 12 | Employee Detail (Owner) | Salary history, work records, removal tags |
| 13 | Customer List (Owner) | All customers with balances, overdue highlights |
| 14 | Customer Detail (Owner) | Full purchase + payment history, receipt generation |
| 15 | Off-App Customer List | All unregistered credit customers shop-wide |
| 16 | Off-App Customer Detail | Manual records, purchases, payments, manager notes |
| 17 | All Sales Records | Complete filterable transaction history |
| 18 | Vendor List (Owner) | All vendors, stock totals, commission earned, payouts |
| 19 | Vendor Detail (Owner) | Full stock, sales breakdown, payout history |
| 20 | Daily Report | End-of-day report with PDF + WhatsApp export |
| 21 | Activity Log | Every manager action, filterable by manager/date/type |
| 22 | Commission Settings | Global commission rate editor + change history |
| 23 | Owner Profile & Settings | Password, language, session management, shop details |
| 24 | Notifications (Owner) | Edit alerts, overdue alerts, return alerts |

</details>

<details>
<summary><b>🧑‍💼 Manager Screens (22)</b></summary>

| # | Screen | Description |
|---|--------|-------------|
| 25 | Manager Dashboard | Today's transactions, cash, credit, payments, overdue count |
| 26 | Selling Screen ⭐ | Multi-item cart, parallel parking, cash/credit toggle |
| 27 | Customer Search | Search by name/nickname/phone/ID with balance preview |
| 28 | Transaction Confirmation | Full summary before save |
| 29 | Transaction Success | Receipt preview + share/PDF/print buttons |
| 30 | Customer List (Manager) | Shop customers with balances and overdue highlights |
| 31 | Customer Detail (Manager) | Purchases, payments, balance, due dates |
| 32 | Record Payment | Incoming payment form with auto-balance update |
| 33 | Full Dues Receipt | All unpaid balances + today's payment + new balance |
| 34 | Add Registered Customer | Name, phone, nickname form |
| 35 | Off-App Customer Entry | Manual credit entry for unregistered customers |
| 36 | Off-App Customer Detail | View/update manual records, mark settled |
| 37 | Link Off-App to App Account | Migrate manual records to registered account |
| 38 | Return Processing | 2-step return with refund calculation |
| 39 | Vendor List (Manager) | Vendors with stock status and payout amounts |
| 40 | Add Vendor Stock Intake | Multi-row vegetable intake form per vendor |
| 41 | Vendor Detail (Manager) | Stock, sales, earnings, payout history |
| 42 | Process Vendor Payout | Full/partial payout with receipt generation |
| 43 | My Employees | Employees under this manager |
| 44 | Add/Edit Employee | Name, phone, password, salary, start date |
| 45 | Employee Detail (Manager) | Work records, salary, advances, deductions |
| 46 | Manager Notifications | Overdue alerts, due dates, off-app reminders |

> ⭐ Screen 26 (Selling Screen) is the most complex screen in the entire app.

</details>

<details>
<summary><b>👷 Employee Screens (5)</b></summary>

| # | Screen | Description |
|---|--------|-------------|
| 47 | Employee Dashboard | Name, unique ID, manager name, today's date |
| 48 | My Work Records | Read-only personal activity log |
| 49 | My Salary | Salary amount, payment history, advances/deductions |
| 50 | Employee Notifications | Salary credited alerts, manager messages |
| 51 | Employee Profile | Contact info, language toggle, change password, logout |

</details>

<details>
<summary><b>🛒 Customer Screens (8)</b></summary>

| # | Screen | Description |
|---|--------|-------------|
| 52 | Customer Dashboard | Outstanding balance, recent purchases, notification badge |
| 53 | Purchase History | Full list of all purchases with status |
| 54 | Purchase Detail | Itemized breakdown, manager name, vendor tag, due date |
| 55 | My Dues | All unpaid transactions, partial payments, due dates |
| 56 | Payment History | Every payment with before/after balances |
| 57 | Receipt Screen | On-screen receipt with PDF/Print/WhatsApp options |
| 58 | Customer Notifications | Due date reminders and overdue alerts |
| 59 | Customer Profile | ID, nickname, language toggle, vendor switch button |

</details>

<details>
<summary><b>🌾 Vendor Screens (6)</b></summary>

| # | Screen | Description |
|---|--------|-------------|
| 60 | Vendor Dashboard | Stock in shop, sold today, pending earnings, payout total |
| 61 | My Stock | All intake records: brought / sold / remaining |
| 62 | Stock Detail | Daily sales breakdown per intake entry |
| 63 | My Earnings | Net earnings (commission hidden), pending payout |
| 64 | Payout History | All payouts with amounts and remaining balance |
| 65 | Vendor Profile | Vendor ID, name, registration date, role switch button |

</details>

---

## 📁 Project Structure

```
SabziDukan/
├── sabzidukan/                     # Flutter App
│   ├── lib/
│   │   ├── main.dart               # App entry point + Firebase init
│   │   ├── Screens/
│   │   │   ├── Splash_Screen.dart  # Splash + role-based routing
│   │   │   ├── Login_Screen.dart   # Login + SabziDukanApp widget
│   │   │   ├── Owner/
│   │   │   │   └── Owner_Dashboard_Screen.dart
│   │   │   ├── Manager_Screens/
│   │   │   │   └── Manager_Screens.dart    # Screens 25–46
│   │   │   ├── Customer_Screen/
│   │   │   │   └── Customer_Dashboard_Screen.dart
│   │   │   └── Vendor_Screen/
│   │   │       └── vendor_screens.dart
│   │   └── services/
│   │       ├── api_service.dart    # All API calls
│   │       └── auth_storage.dart  # Token + role storage
│   ├── assets/
│   │   └── logo/
│   │       └── sabzidukan_logo.png
│   └── pubspec.yaml
│
└── backend/                        # Node.js Server
    └── server.js                   # All API routes + MySQL queries
```

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK `>=3.x`
- Node.js `>=18.x`
- MySQL (via phpMyAdmin or direct)
- Firebase project configured for Android/iOS

### 1. Clone the Repository

```bash
git clone https://github.com/AAbdullahRajput/SabziDukan.git
cd SabziDukan
```

### 2. Set Up the Backend

```bash
cd sabzidukan/backend
npm install
```

Create a `.env` file in the backend folder:
```env
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=sabzidukan
JWT_SECRET=your_jwt_secret
PORT=3000
```

Start the server:
```bash
node server.js
```

### 3. Set Up the Flutter App

```bash
cd sabzidukan
flutter pub get
```

Update the API base URL in `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'http://YOUR_IP:3000/api';
```

### 4. Configure Firebase

- Add your `google-services.json` to `android/app/`
- Add your `GoogleService-Info.plist` to `ios/Runner/`

### 5. Run the App

```bash
flutter run
```

---

## 🔌 API Endpoints

The backend exposes role-protected REST endpoints. All routes require JWT authentication. Key endpoint groups:

| Group | Base Path | Description |
|-------|-----------|-------------|
| Auth | `/api/auth/*` | Login, register, password reset |
| Owner | `/api/owner/*` | Full shop management |
| Manager | `/api/manager/*` | Daily operations |
| Customer | `/api/customer/*` | Customer-facing data |
| Vendor | `/api/vendor/*` | Vendor-facing data |

Key manager endpoints include:
- `POST /api/manager/transactions` — Record a sale
- `GET /api/manager/customers` — Customer list
- `POST /api/manager/customers/:id/payment` — Record payment
- `POST /api/manager/vendor-stock` — Stock intake
- `POST /api/manager/vendor-payouts` — Process payout
- `GET /api/manager/dashboard` — Dashboard stats

---

## 🔐 Security

- **JWT Authentication** on every protected route
- **Role-Based Access Control** enforced at server level (not just UI)
- **One active session per device** — second login logs out the first
- **Bcrypt password hashing** for all user passwords
- **Immutable records** — no transaction, payment, or log can ever be deleted
- **Session timeout** for inactive users
- **Pakistan timezone (PKT/UTC+5)** used for all date/time calculations

---

## 📋 Requirements Summary

| ID | Requirement |
|----|-------------|
| FR-01 | Five user roles with multi-role support for a single person |
| FR-02 | Auto-generated permanent unique ID for every registered user |
| FR-03 | Multi-item cart with parallel transaction parking |
| FR-04 | Cash and credit sales with full item-level details |
| FR-05 | Automatic outstanding balance carry-forward |
| FR-06 | Price locking at exact time of sale |
| FR-07 | Full price change history per vegetable |
| FR-08 | Due dates with automatic customer + manager notifications |
| FR-09 | Off-app credit customer recording with manager reminders |
| FR-10 | Migration of off-app records to registered accounts |
| FR-11 | Vendor consignment with stock tracking + commission |
| FR-12 | Commission info hidden from all customer and vendor receipts |
| FR-13 | Multiple receipt types: PDF, print, and WhatsApp shareable |
| FR-14 | Immutable activity logs for all manager actions |
| FR-15 | Owner notified of every edit with before/after values |
| FR-16 | Comprehensive daily end-of-day reports |
| FR-17 | Urdu + English with RTL support |
| FR-18 | One active session per user per device |
| FR-19 | Removed staff records retained permanently with tags |
| FR-20 | Cached data when offline, auto-sync on reconnect |

---

## 👨‍💻 Author

**Abdullah Rajput**
GitHub: [@AAbdullahhRajput](https://github.com/AAbdullahRajput)

---

<div align="center">

Made with ❤️ for Pakistani Shops 🇵🇰

*SabziDukan — سبزی دکان مینجمنٹ*

</div>
