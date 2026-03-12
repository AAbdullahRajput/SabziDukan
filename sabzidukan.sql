-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Mar 12, 2026 at 04:23 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `sabzidukan`
--
CREATE DATABASE IF NOT EXISTS `sabzidukan` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `sabzidukan`;

-- --------------------------------------------------------

--
-- Table structure for table `activity_log`
--

CREATE TABLE `activity_log` (
  `id` int(10) UNSIGNED NOT NULL,
  `performed_by` int(10) UNSIGNED NOT NULL,
  `action_type` varchar(60) NOT NULL,
  `record_type` varchar(60) DEFAULT NULL,
  `record_id` int(10) UNSIGNED DEFAULT NULL,
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`old_values`)),
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`new_values`)),
  `description` text DEFAULT NULL,
  `performed_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `activity_log`
--

INSERT INTO `activity_log` (`id`, `performed_by`, `action_type`, `record_type`, `record_id`, `old_values`, `new_values`, `description`, `performed_at`) VALUES
(1, 1, 'manager_added', 'users', 2, NULL, '{\"uniqueId\":\"MGR-0001\",\"fullName\":\"Ahmed Ali\"}', 'Manager Ahmed Ali (MGR-0001) added', '2026-01-05 09:00:00'),
(2, 1, 'manager_added', 'users', 3, NULL, '{\"uniqueId\":\"MGR-0002\",\"fullName\":\"Bilal Hussain\"}', 'Manager Bilal Hussain (MGR-0002) added', '2026-01-10 09:00:00'),
(3, 2, 'employee_added', 'user', 4, NULL, '{\"uniqueId\":\"EMP-0001\",\"fullName\":\"Usman Raza\"}', 'Employee Usman Raza added', '2026-01-12 10:00:00'),
(4, 2, 'employee_added', 'user', 5, NULL, '{\"uniqueId\":\"EMP-0002\",\"fullName\":\"Kamran Shah\"}', 'Employee Kamran Shah added', '2026-01-12 10:00:00'),
(5, 3, 'employee_added', 'user', 6, NULL, '{\"uniqueId\":\"EMP-0003\",\"fullName\":\"Tariq Mehmood\"}', 'Employee Tariq Mehmood added', '2026-01-15 10:00:00'),
(6, 3, 'employee_added', 'user', 7, NULL, '{\"uniqueId\":\"EMP-0004\",\"fullName\":\"Zain Ul Abideen\"}', 'Employee Zain Ul Abideen added', '2026-01-15 10:00:00'),
(7, 1, 'price_changed', 'vegetables', 1, '{\"price\":60}', '{\"price\":80}', 'Tomato price: Rs 60 → Rs 80', '2026-02-15 10:00:00'),
(8, 1, 'price_changed', 'vegetables', 3, '{\"price\":50}', '{\"price\":70}', 'Onion price: Rs 50 → Rs 70', '2026-02-20 10:00:00'),
(9, 1, 'price_changed', 'vegetables', 9, '{\"price\":150}', '{\"price\":200}', 'Garlic price: Rs 150 → Rs 200', '2026-03-01 10:00:00'),
(10, 1, 'commission_changed', 'shop_settings', 1, '{\"rate\":7.00}', '{\"rate\":5.00}', 'Commission rate: 7% → 5%', '2026-03-01 08:00:00'),
(11, 2, 'vendor_stock_added', 'vendor_stock', 14, NULL, '{\"items\":3}', 'Stock intake from Arif Sabzi Farm (3 items)', '2026-03-10 07:00:00'),
(12, 3, 'vendor_stock_added', 'vendor_stock', 15, NULL, '{\"items\":3}', 'Stock intake from Mustafa Fresh Farms (3 items)', '2026-03-10 07:00:00'),
(13, 2, 'vendor_stock_added', 'vendor_stock', 16, NULL, '{\"items\":2}', 'Stock intake from Khalid Traders (2 items)', '2026-03-09 07:00:00'),
(14, 2, 'vendor_payout_given', 'vendor', 14, NULL, '{\"amountPaid\":3000}', 'Payout Rs.3000 to Arif Sabzi Farm', '2026-03-08 16:00:00'),
(15, 3, 'vendor_payout_given', 'vendor', 15, NULL, '{\"amountPaid\":2000}', 'Payout Rs.2000 to Mustafa Fresh Farms', '2026-03-08 16:00:00'),
(16, 2, 'vendor_payout_given', 'vendor', 16, NULL, '{\"amountPaid\":1500}', 'Payout Rs.1500 to Khalid Traders', '2026-03-09 16:00:00'),
(17, 2, 'sale_recorded', 'transaction', 11, NULL, '{\"txnRef\":\"TXN-20260312-001\",\"type\":\"cash\",\"totalAmount\":400}', 'Sale TXN-20260312-001 Rs 400 — Rashid cash', '2026-03-12 07:30:00'),
(18, 2, 'sale_recorded', 'transaction', 12, NULL, '{\"txnRef\":\"TXN-20260312-002\",\"type\":\"cash\",\"totalAmount\":350}', 'Sale TXN-20260312-002 Rs 350 — Nadia cash', '2026-03-12 08:00:00'),
(19, 2, 'sale_recorded', 'transaction', 13, NULL, '{\"txnRef\":\"TXN-20260312-003\",\"type\":\"credit\",\"totalAmount\":600}', 'Sale TXN-20260312-003 Rs 600 — Salman credit', '2026-03-12 08:30:00'),
(20, 2, 'sale_recorded', 'transaction', 14, NULL, '{\"txnRef\":\"TXN-20260312-004\",\"type\":\"cash\",\"totalAmount\":500}', 'Sale TXN-20260312-004 Rs 500 — Fareeha cash', '2026-03-12 09:00:00'),
(21, 2, 'sale_recorded', 'transaction', 15, NULL, '{\"txnRef\":\"TXN-20260312-005\",\"type\":\"credit\",\"totalAmount\":480}', 'Sale TXN-20260312-005 Rs 480 — Imran credit', '2026-03-12 09:30:00'),
(22, 2, 'sale_recorded', 'transaction', 16, NULL, '{\"txnRef\":\"TXN-20260312-006\",\"type\":\"cash\",\"totalAmount\":320}', 'Sale TXN-20260312-006 Rs 320 — Walk-in cash', '2026-03-12 10:00:00'),
(23, 2, 'sale_recorded', 'transaction', 17, NULL, '{\"txnRef\":\"TXN-20260312-007\",\"type\":\"cash\",\"totalAmount\":250}', 'Sale TXN-20260312-007 Rs 250 — Walk-in cash', '2026-03-12 10:30:00'),
(24, 3, 'sale_recorded', 'transaction', 18, NULL, '{\"txnRef\":\"TXN-20260312-008\",\"type\":\"cash\",\"totalAmount\":280}', 'Sale TXN-20260312-008 Rs 280 — Nadia (Bilal)', '2026-03-12 08:15:00'),
(25, 3, 'sale_recorded', 'transaction', 19, NULL, '{\"txnRef\":\"TXN-20260312-009\",\"type\":\"credit\",\"totalAmount\":420}', 'Sale TXN-20260312-009 Rs 420 — Sobia credit', '2026-03-12 08:45:00'),
(26, 3, 'sale_recorded', 'transaction', 20, NULL, '{\"txnRef\":\"TXN-20260312-010\",\"type\":\"cash\",\"totalAmount\":180}', 'Sale TXN-20260312-010 Rs 180 — Walk-in (Bilal)', '2026-03-12 09:15:00'),
(27, 2, 'payment_received', 'payments', 8, NULL, '{\"amount\":400,\"balanceBefore\":400,\"balanceAfter\":0}', 'Payment Rs.400 received from Rashid', '2026-03-12 07:35:00'),
(28, 2, 'payment_received', 'payments', 9, NULL, '{\"amount\":350,\"balanceBefore\":350,\"balanceAfter\":0}', 'Payment Rs.350 received from Nadia', '2026-03-12 08:05:00'),
(29, 2, 'payment_received', 'payments', 11, NULL, '{\"amount\":500,\"balanceBefore\":500,\"balanceAfter\":0}', 'Payment Rs.500 received from Fareeha', '2026-03-12 09:05:00'),
(30, 3, 'payment_received', 'payments', 9, NULL, '{\"amount\":280,\"balanceBefore\":280,\"balanceAfter\":0}', 'Payment Rs.280 received from Nadia (Bilal)', '2026-03-12 08:20:00'),
(31, 2, 'return_processed', 'transaction', 11, NULL, '{\"refundTotal\":80,\"returnRef\":\"RTN-20260312-001\"}', 'Return RTN-20260312-001. Refund Rs.80', '2026-03-12 11:00:00'),
(32, 2, 'off_app_customer_added', 'off_app_customer', 1, NULL, '{\"fullName\":\"Haji Bashir\"}', 'Off-app customer Haji Bashir added', '2026-02-10 09:00:00'),
(33, 3, 'off_app_customer_added', 'off_app_customer', 3, NULL, '{\"fullName\":\"Farooq Traders\"}', 'Off-app customer Farooq Traders added', '2026-02-20 09:00:00'),
(34, 1, 'settings_updated', 'shop_settings', 1, NULL, '{\"shopName\":\"SabziDukan\"}', 'Shop settings updated by owner', '2026-01-01 08:00:00'),
(35, 1, 'salary_paid', 'users', 2, NULL, '{\"amount\":35000,\"type\":\"salary\"}', 'February salary Rs.35000 paid to Ahmed Ali', '2026-03-01 10:00:00'),
(36, 1, 'salary_paid', 'users', 3, NULL, '{\"amount\":32000,\"type\":\"salary\"}', 'February salary Rs.32000 paid to Bilal Hussain', '2026-03-01 10:00:00'),
(37, 2, 'payment_received', 'payment', 13, NULL, NULL, 'Payment Rs.1020 received from customer #13', '2026-03-12 19:32:03'),
(38, 2, 'sale_recorded', 'transaction', 22, NULL, '{\"txnRef\":\"TXN-20260312-011\",\"type\":\"cash\",\"totalAmount\":190}', 'Sale TXN-20260312-011 of Rs 190 recorded', '2026-03-12 19:32:31'),
(39, 2, 'payment_received', 'payment', 12, NULL, NULL, 'Payment Rs.480 received from customer #12', '2026-03-12 20:05:50'),
(40, 2, 'sale_recorded', 'transaction', 23, NULL, '{\"txnRef\":\"TXN-20260312-012\",\"type\":\"cash\",\"totalAmount\":105}', 'Sale TXN-20260312-012 of Rs 105 recorded', '2026-03-12 20:06:06'),
(41, 2, 'payment_received', 'payment', 10, NULL, NULL, 'Payment Rs.600 received from customer #10', '2026-03-12 20:08:58'),
(42, 2, 'sale_recorded', 'transaction', 24, NULL, '{\"txnRef\":\"TXN-20260312-013\",\"type\":\"cash\",\"totalAmount\":600}', 'Sale TXN-20260312-013 of Rs 600 recorded', '2026-03-12 20:09:15'),
(43, 2, 'sale_recorded', 'transaction', 25, NULL, '{\"txnRef\":\"TXN-20260312-014\",\"type\":\"cash\",\"totalAmount\":200}', 'Sale TXN-20260312-014 of Rs 200 recorded', '2026-03-12 20:15:44'),
(44, 2, 'sale_recorded', 'transaction', 26, NULL, '{\"txnRef\":\"TXN-20260312-015\",\"type\":\"credit\",\"totalAmount\":500}', 'Sale TXN-20260312-015 of Rs 500 recorded', '2026-03-12 20:16:14'),
(45, 2, 'return_processed', 'transaction', 11, NULL, NULL, 'Return processed. Refund: Rs.358', '2026-03-12 20:20:05');

-- --------------------------------------------------------

--
-- Table structure for table `commission_history`
--

CREATE TABLE `commission_history` (
  `id` int(10) UNSIGNED NOT NULL,
  `old_rate` decimal(5,2) NOT NULL DEFAULT 0.00,
  `new_rate` decimal(5,2) NOT NULL DEFAULT 0.00,
  `changed_by` int(10) UNSIGNED NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `commission_history`
--

INSERT INTO `commission_history` (`id`, `old_rate`, `new_rate`, `changed_by`, `changed_at`) VALUES
(1, 0.00, 5.00, 1, '2026-01-01 08:00:00'),
(2, 5.00, 7.00, 1, '2026-02-01 08:00:00'),
(3, 7.00, 5.00, 1, '2026-03-01 08:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` int(10) UNSIGNED NOT NULL,
  `recipient_id` int(10) UNSIGNED NOT NULL,
  `type` varchar(50) NOT NULL DEFAULT 'info',
  `title` varchar(150) DEFAULT NULL,
  `title_urdu` varchar(150) DEFAULT NULL,
  `body` text DEFAULT NULL,
  `body_urdu` text DEFAULT NULL,
  `related_record_type` varchar(50) DEFAULT NULL,
  `related_record_id` int(10) UNSIGNED DEFAULT NULL,
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `notifications`
--

INSERT INTO `notifications` (`id`, `recipient_id`, `type`, `title`, `title_urdu`, `body`, `body_urdu`, `related_record_type`, `related_record_id`, `is_read`, `created_at`) VALUES
(1, 8, 'payment_received', 'Payment Received', 'ادائیگی موصول', 'Rs.400 received. Balance: Rs.0', 'Rs.400 موصول۔ باقی: Rs.0', 'payments', 5, 0, '2026-03-12 07:35:00'),
(2, 10, 'due_date_reminder', 'Due Date Set', 'آخری تاریخ مقرر', 'Your credit Rs.600 due on 2026-04-12', 'آپ کی رقم 2026-04-12 تک ادا کریں', 'transaction', 13, 0, '2026-03-12 08:30:00'),
(3, 12, 'due_date_reminder', 'Due Date Set', 'آخری تاریخ مقرر', 'Your credit Rs.480 due on 2026-04-12', 'آپ کی رقم 2026-04-12 تک ادا کریں', 'transaction', 15, 0, '2026-03-12 09:30:00'),
(4, 13, 'due_date_reminder', 'Due Date Set', 'آخری تاریخ مقرر', 'Your credit Rs.420 due on 2026-04-12', 'آپ کی رقم 2026-04-12 تک ادا کریں', 'transaction', 19, 0, '2026-03-12 08:45:00'),
(5, 2, 'salary_credited', 'Salary Credited', 'تنخواہ جمع', 'Rs.35000 February salary credited', 'فروری کی تنخواہ Rs.35000', 'salary', NULL, 1, '2026-03-01 10:00:00'),
(6, 3, 'salary_credited', 'Salary Credited', 'تنخواہ جمع', 'Rs.32000 February salary credited', 'فروری کی تنخواہ Rs.32000', 'salary', NULL, 1, '2026-03-01 10:00:00'),
(7, 4, 'salary_credited', 'Salary Credited', 'تنخواہ جمع', 'Rs.20000 February salary credited', 'فروری کی تنخواہ Rs.20000', 'salary', NULL, 0, '2026-03-01 10:00:00'),
(8, 5, 'salary_credited', 'Salary Credited', 'تنخواہ جمع', 'Rs.18000 February salary credited', 'فروری کی تنخواہ Rs.18000', 'salary', NULL, 0, '2026-03-01 10:00:00'),
(9, 1, 'owner_alert', 'New Manager Added', 'نیا مینیجر', 'Manager Ahmed Ali (MGR-0001) has been added', 'مینیجر احمد علی شامل کیا گیا', 'users', 2, 1, '2026-01-05 09:00:00'),
(10, 1, 'owner_alert', 'Settings Updated', 'سیٹنگز اپڈیٹ', 'Shop settings updated successfully', 'شاپ کی سیٹنگز اپڈیٹ ہوئیں', 'shop_settings', 1, 1, '2026-01-01 08:00:00'),
(11, 16, 'payment_received', 'Payout Received', 'ادائیگی موصول', 'Rs.1500 payout received. Balance: Rs.700', 'Rs.1500 ادا ہوئے۔ باقی: Rs.700', 'vendor_payouts', 3, 1, '2026-03-09 16:00:00'),
(12, 13, 'payment_received', 'Payment Received', 'ادائیگی موصول', 'Rs.1020 received. Remaining: Rs.0', '1020 روپے موصول ہوئے۔ باقی: 0 روپے', NULL, NULL, 0, '2026-03-12 19:32:03'),
(13, 12, 'payment_received', 'Payment Received', 'ادائیگی موصول', 'Rs.480 received. Remaining: Rs.0', '480 روپے موصول ہوئے۔ باقی: 0 روپے', NULL, NULL, 0, '2026-03-12 20:05:50'),
(14, 10, 'payment_received', 'Payment Received', 'ادائیگی موصول', 'Rs.600 received. Remaining: Rs.0', '600 روپے موصول ہوئے۔ باقی: 0 روپے', NULL, NULL, 0, '2026-03-12 20:08:58');

-- --------------------------------------------------------

--
-- Table structure for table `off_app_customers`
--

CREATE TABLE `off_app_customers` (
  `id` int(10) UNSIGNED NOT NULL,
  `full_name` varchar(100) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `nickname` varchar(50) DEFAULT NULL,
  `area_reference` varchar(100) DEFAULT NULL,
  `total_credit` decimal(12,2) NOT NULL DEFAULT 0.00,
  `total_paid` decimal(12,2) NOT NULL DEFAULT 0.00,
  `balance_due` decimal(12,2) NOT NULL DEFAULT 0.00,
  `due_date` date DEFAULT NULL,
  `status` enum('active','settled','linked') NOT NULL DEFAULT 'active',
  `linked_user_id` int(10) UNSIGNED DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `recorded_by` int(10) UNSIGNED NOT NULL,
  `last_updated_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `off_app_customers`
--

INSERT INTO `off_app_customers` (`id`, `full_name`, `phone`, `nickname`, `area_reference`, `total_credit`, `total_paid`, `balance_due`, `due_date`, `status`, `linked_user_id`, `notes`, `recorded_by`, `last_updated_by`, `created_at`, `updated_at`) VALUES
(1, 'Haji Bashir', '03555551101', 'Haji Sahab', 'Ichhra Lahore', 2500.00, 2500.00, 0.00, '2026-04-15', 'settled', NULL, 'Regular, pays weekly', 2, 2, '2026-02-10 09:00:00', '2026-03-12 20:13:08'),
(2, 'Amna Khatoon', '03555551102', 'Amna Bibi', 'Gulberg Lahore', 800.00, 800.00, 0.00, NULL, 'settled', NULL, 'Account fully settled', 2, NULL, '2026-02-15 09:00:00', NULL),
(3, 'Farooq Traders', '03555551103', 'Farooq', 'Faisalabad Road', 3000.00, 1500.00, 1500.00, '2026-04-30', 'active', NULL, 'Bulk buyer, 30-day credit', 3, NULL, '2026-02-20 09:00:00', NULL),
(4, 'ahmad', '0300', 'ahmad', 'shorkot', 10000.00, 10000.00, 0.00, NULL, 'settled', NULL, NULL, 2, 2, '2026-03-12 20:17:12', '2026-03-12 20:17:30');

-- --------------------------------------------------------

--
-- Table structure for table `parked_transactions`
--

CREATE TABLE `parked_transactions` (
  `id` int(10) UNSIGNED NOT NULL,
  `manager_id` int(10) UNSIGNED NOT NULL,
  `customer_id` int(10) UNSIGNED DEFAULT NULL,
  `customer_name` varchar(100) DEFAULT NULL,
  `cart_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`cart_data`)),
  `payment_type` enum('cash','credit') NOT NULL DEFAULT 'cash',
  `due_date` date DEFAULT NULL,
  `parked_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `payments`
--

CREATE TABLE `payments` (
  `id` int(10) UNSIGNED NOT NULL,
  `customer_id` int(10) UNSIGNED DEFAULT NULL,
  `off_app_customer_id` int(10) UNSIGNED DEFAULT NULL,
  `amount` decimal(12,2) NOT NULL,
  `balance_before` decimal(12,2) NOT NULL DEFAULT 0.00,
  `balance_after` decimal(12,2) NOT NULL DEFAULT 0.00,
  `received_by` int(10) UNSIGNED NOT NULL,
  `notes` text DEFAULT NULL,
  `paid_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `payments`
--

INSERT INTO `payments` (`id`, `customer_id`, `off_app_customer_id`, `amount`, `balance_before`, `balance_after`, `received_by`, `notes`, `paid_at`) VALUES
(1, 8, NULL, 800.00, 800.00, 0.00, 2, 'Full payment TXN-20260210-001', '2026-03-10 11:00:00'),
(2, 9, NULL, 560.00, 560.00, 0.00, 2, 'Full payment TXN-20260301-001', '2026-03-08 11:00:00'),
(3, 10, NULL, 420.00, 420.00, 0.00, 3, 'Full payment TXN-20260305-001', '2026-03-09 11:00:00'),
(4, 13, NULL, 300.00, 900.00, 600.00, 2, 'Partial payment', '2026-03-10 11:00:00'),
(5, 8, NULL, 400.00, 400.00, 0.00, 2, 'Cash payment today', '2026-03-12 07:35:00'),
(6, 9, NULL, 350.00, 350.00, 0.00, 2, 'Cash payment today', '2026-03-12 08:05:00'),
(7, 11, NULL, 500.00, 500.00, 0.00, 2, 'Cash payment today', '2026-03-12 09:05:00'),
(8, 9, NULL, 280.00, 280.00, 0.00, 3, 'Cash by Bilal today', '2026-03-12 08:20:00'),
(9, 13, NULL, 1020.00, 1020.00, 0.00, 2, NULL, '2026-03-12 19:32:03'),
(10, 12, NULL, 480.00, 480.00, 0.00, 2, NULL, '2026-03-12 20:05:50'),
(11, 10, NULL, 600.00, 600.00, 0.00, 2, NULL, '2026-03-12 20:08:58'),
(12, NULL, 1, 1000.00, 1000.00, 0.00, 2, NULL, '2026-03-12 20:13:08'),
(13, NULL, 4, 10000.00, 10000.00, 0.00, 2, NULL, '2026-03-12 20:17:30');

-- --------------------------------------------------------

--
-- Table structure for table `salaries`
--

CREATE TABLE `salaries` (
  `id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `monthly_amount` decimal(12,2) NOT NULL DEFAULT 0.00,
  `effective_from` date NOT NULL,
  `set_by` int(10) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `salaries`
--

INSERT INTO `salaries` (`id`, `user_id`, `monthly_amount`, `effective_from`, `set_by`, `created_at`) VALUES
(1, 2, 35000.00, '2026-01-05', 1, '2026-01-05 09:00:00'),
(2, 3, 32000.00, '2026-01-10', 1, '2026-01-10 09:00:00'),
(3, 4, 20000.00, '2026-01-12', 2, '2026-01-12 10:00:00'),
(4, 5, 18000.00, '2026-01-12', 2, '2026-01-12 10:00:00'),
(5, 6, 19000.00, '2026-01-15', 3, '2026-01-15 10:00:00'),
(6, 7, 17000.00, '2026-01-15', 3, '2026-01-15 10:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `salary_payments`
--

CREATE TABLE `salary_payments` (
  `id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `type` enum('salary','advance','bonus','deduction') NOT NULL DEFAULT 'salary',
  `notes` text DEFAULT NULL,
  `paid_by` int(10) UNSIGNED NOT NULL,
  `paid_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `salary_payments`
--

INSERT INTO `salary_payments` (`id`, `user_id`, `amount`, `type`, `notes`, `paid_by`, `paid_at`) VALUES
(1, 2, 35000.00, 'salary', 'January 2026 salary', 1, '2026-02-01 10:00:00'),
(2, 2, 35000.00, 'salary', 'February 2026 salary', 1, '2026-03-01 10:00:00'),
(3, 2, 5000.00, 'bonus', 'Performance bonus', 1, '2026-03-05 10:00:00'),
(4, 3, 32000.00, 'salary', 'January 2026 salary', 1, '2026-02-01 10:00:00'),
(5, 3, 32000.00, 'salary', 'February 2026 salary', 1, '2026-03-01 10:00:00'),
(6, 4, 20000.00, 'salary', 'January 2026 salary', 2, '2026-02-01 10:00:00'),
(7, 4, 20000.00, 'salary', 'February 2026 salary', 2, '2026-03-01 10:00:00'),
(8, 4, 3000.00, 'advance', 'Advance payment', 2, '2026-03-10 10:00:00'),
(9, 5, 18000.00, 'salary', 'January 2026 salary', 2, '2026-02-01 10:00:00'),
(10, 5, 18000.00, 'salary', 'February 2026 salary', 2, '2026-03-01 10:00:00'),
(11, 6, 19000.00, 'salary', 'January 2026 salary', 3, '2026-02-01 10:00:00'),
(12, 6, 19000.00, 'salary', 'February 2026 salary', 3, '2026-03-01 10:00:00'),
(13, 7, 17000.00, 'salary', 'January 2026 salary', 3, '2026-02-01 10:00:00'),
(14, 7, 17000.00, 'salary', 'February 2026 salary', 3, '2026-03-01 10:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `settings`
--

CREATE TABLE `settings` (
  `id` int(10) UNSIGNED NOT NULL,
  `shop_name` varchar(100) NOT NULL DEFAULT 'SabziDukan',
  `shopPhone` varchar(20) DEFAULT NULL,
  `address` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `settings`
--

INSERT INTO `settings` (`id`, `shop_name`, `shopPhone`, `address`) VALUES
(1, 'SabziDukan', '03197630363', 'Lahore, Punjab, Pakistan');

-- --------------------------------------------------------

--
-- Table structure for table `shop_settings`
--

CREATE TABLE `shop_settings` (
  `id` int(10) UNSIGNED NOT NULL,
  `shop_name` varchar(100) NOT NULL DEFAULT 'SabziDukan',
  `phone` varchar(20) DEFAULT NULL,
  `address` varchar(255) DEFAULT NULL,
  `commission_rate` decimal(5,2) NOT NULL DEFAULT 5.00,
  `updated_by` int(10) UNSIGNED DEFAULT NULL,
  `updated_at` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `shop_settings`
--

INSERT INTO `shop_settings` (`id`, `shop_name`, `phone`, `address`, `commission_rate`, `updated_by`, `updated_at`) VALUES
(1, 'SabziDukan', '03197630363', 'Lahore, Punjab, Pakistan', 5.00, NULL, NULL);

-- --------------------------------------------------------

--
-- Table structure for table `transactions`
--

CREATE TABLE `transactions` (
  `id` int(10) UNSIGNED NOT NULL,
  `txn_ref` varchar(30) NOT NULL,
  `customer_id` int(10) UNSIGNED DEFAULT NULL,
  `off_app_customer_id` int(10) UNSIGNED DEFAULT NULL,
  `type` enum('cash','credit') NOT NULL,
  `total_amount` decimal(12,2) NOT NULL DEFAULT 0.00,
  `amount_paid` decimal(12,2) NOT NULL DEFAULT 0.00,
  `balance_due` decimal(12,2) NOT NULL DEFAULT 0.00,
  `status` enum('paid','unpaid','partial') NOT NULL DEFAULT 'unpaid',
  `due_date` date DEFAULT NULL,
  `is_return` tinyint(1) NOT NULL DEFAULT 0,
  `original_txn_id` int(10) UNSIGNED DEFAULT NULL,
  `recorded_by` int(10) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `transactions`
--

INSERT INTO `transactions` (`id`, `txn_ref`, `customer_id`, `off_app_customer_id`, `type`, `total_amount`, `amount_paid`, `balance_due`, `status`, `due_date`, `is_return`, `original_txn_id`, `recorded_by`, `created_at`, `updated_at`) VALUES
(1, 'TXN-20260201-001', 8, NULL, 'cash', 480.00, 480.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-02-01 09:00:00', NULL),
(2, 'TXN-20260201-002', 9, NULL, 'cash', 600.00, 600.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-02-01 10:00:00', NULL),
(3, 'TXN-20260202-001', 10, NULL, 'cash', 320.00, 320.00, 0.00, 'paid', NULL, 0, NULL, 3, '2026-02-02 09:00:00', NULL),
(4, 'TXN-20260210-001', 8, NULL, 'credit', 800.00, 800.00, 0.00, 'paid', '2026-03-10', 0, NULL, 2, '2026-02-10 10:00:00', NULL),
(5, 'TXN-20260215-001', 11, NULL, 'cash', 700.00, 700.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-02-15 10:00:00', NULL),
(6, 'TXN-20260220-001', 12, NULL, 'cash', 250.00, 250.00, 0.00, 'paid', NULL, 0, NULL, 3, '2026-02-20 09:00:00', NULL),
(7, 'TXN-20260301-001', 9, NULL, 'credit', 560.00, 560.00, 0.00, 'paid', '2026-03-31', 0, NULL, 2, '2026-03-01 10:00:00', NULL),
(8, 'TXN-20260305-001', 10, NULL, 'credit', 420.00, 420.00, 0.00, 'paid', '2026-03-25', 0, NULL, 3, '2026-03-05 10:00:00', NULL),
(9, 'TXN-20260308-001', 13, NULL, 'credit', 900.00, 900.00, 0.00, 'paid', '2026-04-08', 0, NULL, 2, '2026-03-08 10:00:00', '2026-03-12 19:32:03'),
(10, 'TXN-20260310-001', 8, NULL, 'cash', 160.00, 160.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-10 09:00:00', NULL),
(11, 'TXN-20260312-001', 8, NULL, 'cash', 400.00, 400.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 07:30:00', NULL),
(12, 'TXN-20260312-002', 9, NULL, 'cash', 350.00, 350.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 08:00:00', NULL),
(13, 'TXN-20260312-003', 10, NULL, 'credit', 600.00, 600.00, 0.00, 'paid', '2026-04-12', 0, NULL, 2, '2026-03-12 08:30:00', '2026-03-12 20:08:58'),
(14, 'TXN-20260312-004', 11, NULL, 'cash', 500.00, 500.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 09:00:00', NULL),
(15, 'TXN-20260312-005', 12, NULL, 'credit', 480.00, 480.00, 0.00, 'paid', '2026-04-12', 0, NULL, 2, '2026-03-12 09:30:00', '2026-03-12 20:05:50'),
(16, 'TXN-20260312-006', NULL, NULL, 'cash', 320.00, 320.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 10:00:00', NULL),
(17, 'TXN-20260312-007', NULL, NULL, 'cash', 250.00, 250.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 10:30:00', NULL),
(18, 'TXN-20260312-008', 9, NULL, 'cash', 280.00, 280.00, 0.00, 'paid', NULL, 0, NULL, 3, '2026-03-12 08:15:00', NULL),
(19, 'TXN-20260312-009', 13, NULL, 'credit', 420.00, 420.00, 0.00, 'paid', '2026-04-12', 0, NULL, 3, '2026-03-12 08:45:00', '2026-03-12 19:32:03'),
(20, 'TXN-20260312-010', NULL, NULL, 'cash', 180.00, 180.00, 0.00, 'paid', NULL, 0, NULL, 3, '2026-03-12 09:15:00', NULL),
(21, 'RTN-20260312-001', 8, NULL, 'cash', 80.00, 80.00, 0.00, 'paid', NULL, 1, 11, 2, '2026-03-12 11:00:00', NULL),
(22, 'TXN-20260312-011', NULL, NULL, 'cash', 190.00, 190.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 19:32:31', NULL),
(23, 'TXN-20260312-012', NULL, NULL, 'cash', 105.00, 105.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 20:06:06', NULL),
(24, 'TXN-20260312-013', NULL, NULL, 'cash', 600.00, 600.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 20:09:15', NULL),
(25, 'TXN-20260312-014', NULL, NULL, 'cash', 200.00, 200.00, 0.00, 'paid', NULL, 0, NULL, 2, '2026-03-12 20:15:44', NULL),
(26, 'TXN-20260312-015', NULL, NULL, 'credit', 500.00, 0.00, 500.00, 'unpaid', NULL, 0, NULL, 2, '2026-03-12 20:16:14', NULL),
(27, 'RTN-20260312-016', 8, NULL, 'cash', 358.00, 358.00, 0.00, 'paid', NULL, 1, 11, 2, '2026-03-12 20:20:05', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `transaction_items`
--

CREATE TABLE `transaction_items` (
  `id` int(10) UNSIGNED NOT NULL,
  `transaction_id` int(10) UNSIGNED NOT NULL,
  `vegetable_id` int(10) UNSIGNED DEFAULT NULL,
  `vegetable_name` varchar(100) NOT NULL,
  `quantity_kg` decimal(10,3) NOT NULL DEFAULT 0.000,
  `price_per_kg` decimal(10,2) NOT NULL DEFAULT 0.00,
  `line_total` decimal(12,2) NOT NULL DEFAULT 0.00,
  `vendor_id` int(10) UNSIGNED DEFAULT NULL,
  `vendor_name` varchar(100) DEFAULT NULL,
  `commission_rate` decimal(5,2) DEFAULT 0.00,
  `commission_amt` decimal(12,2) DEFAULT 0.00,
  `vendor_net` decimal(12,2) DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `transaction_items`
--

INSERT INTO `transaction_items` (`id`, `transaction_id`, `vegetable_id`, `vegetable_name`, `quantity_kg`, `price_per_kg`, `line_total`, `vendor_id`, `vendor_name`, `commission_rate`, `commission_amt`, `vendor_net`) VALUES
(1, 1, 1, 'Tomato', 4.000, 80.00, 320.00, 14, 'Arif Sabzi Farm', 5.00, 16.00, 304.00),
(2, 1, 2, 'Potato', 2.667, 60.00, 160.00, 14, 'Arif Sabzi Farm', 5.00, 8.00, 152.00),
(3, 2, 3, 'Onion', 5.000, 70.00, 350.00, 14, 'Arif Sabzi Farm', 5.00, 17.50, 332.50),
(4, 2, 4, 'Spinach', 5.000, 40.00, 200.00, 15, 'Mustafa Fresh Farms', 5.00, 10.00, 190.00),
(5, 2, 9, 'Garlic', 0.250, 200.00, 50.00, 16, 'Khalid Traders', 5.00, 2.50, 47.50),
(6, 3, 5, 'Carrot', 4.000, 50.00, 200.00, 15, 'Mustafa Fresh Farms', 5.00, 10.00, 190.00),
(7, 3, 6, 'Cauliflower', 2.000, 60.00, 120.00, 15, 'Mustafa Fresh Farms', 5.00, 6.00, 114.00),
(8, 4, 1, 'Tomato', 5.000, 80.00, 400.00, 14, 'Arif Sabzi Farm', 5.00, 20.00, 380.00),
(9, 4, 3, 'Onion', 4.286, 70.00, 300.00, 14, 'Arif Sabzi Farm', 5.00, 15.00, 285.00),
(10, 4, 2, 'Potato', 1.667, 60.00, 100.00, 14, 'Arif Sabzi Farm', 5.00, 5.00, 95.00),
(11, 5, 1, 'Tomato', 5.000, 80.00, 400.00, 14, 'Arif Sabzi Farm', 5.00, 20.00, 380.00),
(12, 5, 2, 'Potato', 3.333, 60.00, 200.00, 14, 'Arif Sabzi Farm', 5.00, 10.00, 190.00),
(13, 5, 3, 'Onion', 1.429, 70.00, 100.00, 14, 'Arif Sabzi Farm', 5.00, 5.00, 95.00),
(14, 6, 8, 'Cucumber', 3.000, 45.00, 135.00, NULL, NULL, 0.00, 0.00, 135.00),
(15, 6, 7, 'Eggplant', 2.091, 55.00, 115.00, NULL, NULL, 0.00, 0.00, 115.00),
(16, 7, 9, 'Garlic', 1.000, 200.00, 200.00, 16, 'Khalid Traders', 5.00, 10.00, 190.00),
(17, 7, 10, 'Ginger', 1.000, 180.00, 180.00, 16, 'Khalid Traders', 5.00, 9.00, 171.00),
(18, 7, 7, 'Eggplant', 3.273, 55.00, 180.00, NULL, NULL, 0.00, 0.00, 180.00),
(19, 8, 4, 'Spinach', 3.000, 40.00, 120.00, 15, 'Mustafa Fresh Farms', 5.00, 6.00, 114.00),
(20, 8, 5, 'Carrot', 6.000, 50.00, 300.00, 15, 'Mustafa Fresh Farms', 5.00, 15.00, 285.00),
(21, 9, 9, 'Garlic', 1.500, 200.00, 300.00, 16, 'Khalid Traders', 5.00, 15.00, 285.00),
(22, 9, 10, 'Ginger', 1.667, 180.00, 300.00, 16, 'Khalid Traders', 5.00, 15.00, 285.00),
(23, 9, 6, 'Cauliflower', 5.000, 60.00, 300.00, 15, 'Mustafa Fresh Farms', 5.00, 15.00, 285.00),
(24, 10, 4, 'Spinach', 2.000, 40.00, 80.00, 15, 'Mustafa Fresh Farms', 5.00, 4.00, 76.00),
(25, 10, 5, 'Carrot', 1.600, 50.00, 80.00, 15, 'Mustafa Fresh Farms', 5.00, 4.00, 76.00),
(26, 11, 1, 'Tomato', 3.000, 80.00, 240.00, 14, 'Arif Sabzi Farm', 5.00, 12.00, 228.00),
(27, 11, 3, 'Onion', 1.571, 70.00, 110.00, 14, 'Arif Sabzi Farm', 5.00, 5.50, 104.50),
(28, 11, 2, 'Potato', 0.833, 60.00, 50.00, 14, 'Arif Sabzi Farm', 5.00, 2.50, 47.50),
(29, 12, 5, 'Carrot', 3.000, 50.00, 150.00, 15, 'Mustafa Fresh Farms', 5.00, 7.50, 142.50),
(30, 12, 4, 'Spinach', 5.000, 40.00, 200.00, 15, 'Mustafa Fresh Farms', 5.00, 10.00, 190.00),
(31, 13, 1, 'Tomato', 4.000, 80.00, 320.00, 14, 'Arif Sabzi Farm', 5.00, 16.00, 304.00),
(32, 13, 3, 'Onion', 4.000, 70.00, 280.00, 14, 'Arif Sabzi Farm', 5.00, 14.00, 266.00),
(33, 14, 9, 'Garlic', 1.500, 200.00, 300.00, 16, 'Khalid Traders', 5.00, 15.00, 285.00),
(34, 14, 10, 'Ginger', 1.111, 180.00, 200.00, 16, 'Khalid Traders', 5.00, 10.00, 190.00),
(35, 15, 6, 'Cauliflower', 4.000, 60.00, 240.00, 15, 'Mustafa Fresh Farms', 5.00, 12.00, 228.00),
(36, 15, 5, 'Carrot', 4.800, 50.00, 240.00, 15, 'Mustafa Fresh Farms', 5.00, 12.00, 228.00),
(37, 16, 1, 'Tomato', 2.000, 80.00, 160.00, 14, 'Arif Sabzi Farm', 5.00, 8.00, 152.00),
(38, 16, 2, 'Potato', 2.667, 60.00, 160.00, 14, 'Arif Sabzi Farm', 5.00, 8.00, 152.00),
(39, 17, 3, 'Onion', 1.429, 70.00, 100.00, 14, 'Arif Sabzi Farm', 5.00, 5.00, 95.00),
(40, 17, 4, 'Spinach', 3.750, 40.00, 150.00, 15, 'Mustafa Fresh Farms', 5.00, 7.50, 142.50),
(41, 18, 7, 'Eggplant', 2.000, 55.00, 110.00, NULL, NULL, 0.00, 0.00, 110.00),
(42, 18, 8, 'Cucumber', 3.778, 45.00, 170.00, NULL, NULL, 0.00, 0.00, 170.00),
(43, 19, 9, 'Garlic', 1.000, 200.00, 200.00, 16, 'Khalid Traders', 5.00, 10.00, 190.00),
(44, 19, 10, 'Ginger', 1.222, 180.00, 220.00, 16, 'Khalid Traders', 5.00, 11.00, 209.00),
(45, 20, 1, 'Tomato', 1.000, 80.00, 80.00, 14, 'Arif Sabzi Farm', 5.00, 4.00, 76.00),
(46, 20, 3, 'Onion', 1.429, 70.00, 100.00, 14, 'Arif Sabzi Farm', 5.00, 5.00, 95.00),
(47, 21, 1, 'Tomato', 1.000, 80.00, 80.00, 14, 'Arif Sabzi Farm', 5.00, 4.00, 76.00),
(48, 22, NULL, 'potatoes', 9.500, 20.00, 190.00, NULL, 'Anonymous', 5.00, 0.00, 0.00),
(49, 23, NULL, 'potatoes', 3.500, 30.00, 105.00, NULL, 'Anonymous', 5.00, 0.00, 0.00),
(50, 24, NULL, 'potatoes', 2.000, 300.00, 600.00, NULL, 'Anonymous', 5.00, 0.00, 0.00),
(51, 25, NULL, 'potatoes', 1.000, 200.00, 200.00, NULL, 'Anonymous', 5.00, 0.00, 0.00),
(52, 26, NULL, 'potatoes', 2.500, 200.00, 500.00, 14, 'Muhammad Arif', 5.00, 25.00, 475.00);

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int(10) UNSIGNED NOT NULL,
  `unique_id` varchar(20) NOT NULL,
  `full_name` varchar(100) NOT NULL,
  `phone` varchar(20) NOT NULL,
  `nickname` varchar(50) DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `role` enum('owner','manager','employee','customer','vendor','customer_vendor') NOT NULL DEFAULT 'customer',
  `vendor_name` varchar(100) DEFAULT NULL,
  `manager_id` int(10) UNSIGNED DEFAULT NULL,
  `added_by` int(10) UNSIGNED DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `lang_pref` varchar(10) DEFAULT 'en',
  `last_login` datetime DEFAULT NULL,
  `removed_at` datetime DEFAULT NULL,
  `removed_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `unique_id`, `full_name`, `phone`, `nickname`, `password`, `role`, `vendor_name`, `manager_id`, `added_by`, `is_active`, `lang_pref`, `last_login`, `removed_at`, `removed_by`, `created_at`, `updated_at`) VALUES
(1, 'OWN-0001', 'Sabzi Dukan Owner', '03197630363', 'Malik', '$2b$10$SmlBKoBC3NdLWLBmYXwUD.r89280oXx4nq0Oa2/paZLDgwAy2mkh2', 'owner', NULL, NULL, NULL, 1, 'en', '2026-03-12 20:23:06', NULL, NULL, '2026-01-01 08:00:00', '2026-03-12 20:23:06'),
(2, 'MGR-0001', 'Ahmed Ali', '03111111101', 'Ahmed', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'manager', NULL, NULL, 1, 1, 'en', '2026-03-12 20:05:35', NULL, NULL, '2026-01-05 09:00:00', '2026-03-12 20:05:35'),
(3, 'MGR-0002', 'Bilal Hussain', '03111111102', 'Bilal', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'manager', NULL, NULL, 1, 1, 'en', NULL, NULL, NULL, '2026-01-10 09:00:00', NULL),
(4, 'EMP-0001', 'Usman Raza', '03222221101', 'Usman', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'employee', NULL, 2, 2, 1, 'en', NULL, NULL, NULL, '2026-01-12 10:00:00', NULL),
(5, 'EMP-0002', 'Kamran Shah', '03222221102', 'Kamran', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'employee', NULL, 2, 2, 1, 'en', NULL, NULL, NULL, '2026-01-12 10:00:00', NULL),
(6, 'EMP-0003', 'Tariq Mehmood', '03222221103', 'Tariq', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'employee', NULL, 3, 3, 1, 'en', NULL, NULL, NULL, '2026-01-15 10:00:00', NULL),
(7, 'EMP-0004', 'Zain Ul Abideen', '03222221104', 'Zain', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'employee', NULL, 3, 3, 1, 'en', NULL, NULL, NULL, '2026-01-15 10:00:00', NULL),
(8, 'CUS-0001', 'Rashid Mahmood', '03333331101', 'Rashid', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer', NULL, NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-01-20 11:00:00', NULL),
(9, 'CUS-0002', 'Nadia Bibi', '03333331102', 'Nadia', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer', NULL, NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-01-22 11:00:00', NULL),
(10, 'CUS-0003', 'Salman Khan', '03333331103', 'Salman', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer', NULL, NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-02-01 11:00:00', NULL),
(11, 'CUS-0004', 'Fareeha Iqbal', '03333331104', 'Fareeha', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer', NULL, NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-02-05 11:00:00', NULL),
(12, 'CUS-0005', 'Imran Nawaz', '03333331105', 'Imran', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer', NULL, NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-02-10 11:00:00', NULL),
(13, 'CUS-0006', 'Sobia Aslam', '03333331106', 'Sobia', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer', NULL, NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-02-15 11:00:00', NULL),
(14, 'VND-0001', 'Muhammad Arif', '03444441101', 'Arif Bhai', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'vendor', 'Arif Sabzi Farm', NULL, NULL, 1, 'en', '2026-03-12 20:20:48', NULL, NULL, '2026-01-08 08:00:00', '2026-03-12 20:20:48'),
(15, 'VND-0002', 'Ghulam Mustafa', '03444441102', 'Mustafa', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'vendor', 'Mustafa Fresh Farms', NULL, NULL, 1, 'en', NULL, NULL, NULL, '2026-01-08 08:00:00', NULL),
(16, 'CVN-0001', 'Khalid Rehman', '03444441103', 'Khalid', '$2b$10$hV39Tqy/xdtp9viPwpotpOzklNKjRGD6jLcV/G.pFJGNptaUUkt6C', 'customer_vendor', 'Khalid Traders', NULL, NULL, 1, 'en', '2026-03-12 20:21:57', NULL, NULL, '2026-01-09 08:00:00', '2026-03-12 20:21:57');

-- --------------------------------------------------------

--
-- Table structure for table `vegetables`
--

CREATE TABLE `vegetables` (
  `id` int(10) UNSIGNED NOT NULL,
  `name` varchar(100) NOT NULL,
  `name_urdu` varchar(100) DEFAULT NULL,
  `current_price` decimal(10,2) NOT NULL DEFAULT 0.00,
  `unit` varchar(20) NOT NULL DEFAULT 'kg',
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `vegetables`
--

INSERT INTO `vegetables` (`id`, `name`, `name_urdu`, `current_price`, `unit`, `is_active`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 'Tomato', 'ٹماٹر', 80.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(2, 'Potato', 'آلو', 60.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(3, 'Onion', 'پیاز', 70.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(4, 'Spinach', 'پالک', 40.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(5, 'Carrot', 'گاجر', 50.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(6, 'Cauliflower', 'پھول گوبھی', 60.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(7, 'Eggplant', 'بینگن', 55.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(8, 'Cucumber', 'کھیرا', 45.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(9, 'Garlic', 'لہسن', 200.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL),
(10, 'Ginger', 'ادرک', 180.00, 'kg', 1, 1, '2026-01-01 08:00:00', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `vegetable_price_history`
--

CREATE TABLE `vegetable_price_history` (
  `id` int(10) UNSIGNED NOT NULL,
  `vegetable_id` int(10) UNSIGNED NOT NULL,
  `old_price` decimal(10,2) NOT NULL DEFAULT 0.00,
  `new_price` decimal(10,2) NOT NULL DEFAULT 0.00,
  `changed_by` int(10) UNSIGNED NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `vegetable_price_history`
--

INSERT INTO `vegetable_price_history` (`id`, `vegetable_id`, `old_price`, `new_price`, `changed_by`, `changed_at`) VALUES
(1, 1, 60.00, 80.00, 1, '2026-02-15 10:00:00'),
(2, 3, 50.00, 70.00, 1, '2026-02-20 10:00:00'),
(3, 9, 150.00, 200.00, 1, '2026-03-01 10:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `vendor_payouts`
--

CREATE TABLE `vendor_payouts` (
  `id` int(10) UNSIGNED NOT NULL,
  `vendor_id` int(10) UNSIGNED NOT NULL,
  `gross_amount` decimal(12,2) NOT NULL DEFAULT 0.00,
  `commission_amt` decimal(12,2) NOT NULL DEFAULT 0.00,
  `net_amount` decimal(12,2) NOT NULL DEFAULT 0.00,
  `amount_paid` decimal(12,2) NOT NULL DEFAULT 0.00,
  `balance_before` decimal(12,2) NOT NULL DEFAULT 0.00,
  `balance_after` decimal(12,2) NOT NULL DEFAULT 0.00,
  `paid_by` int(10) UNSIGNED NOT NULL,
  `notes` text DEFAULT NULL,
  `paid_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `vendor_payouts`
--

INSERT INTO `vendor_payouts` (`id`, `vendor_id`, `gross_amount`, `commission_amt`, `net_amount`, `amount_paid`, `balance_before`, `balance_after`, `paid_by`, `notes`, `paid_at`) VALUES
(1, 14, 3000.00, 0.00, 3000.00, 3000.00, 4500.00, 1500.00, 2, 'Payout March week 1', '2026-03-08 16:00:00'),
(2, 15, 2000.00, 0.00, 2000.00, 2000.00, 3200.00, 1200.00, 3, 'Payout March week 1', '2026-03-08 16:00:00'),
(3, 16, 1500.00, 0.00, 1500.00, 1500.00, 2200.00, 700.00, 2, 'Payout garlic/ginger', '2026-03-09 16:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `vendor_stock`
--

CREATE TABLE `vendor_stock` (
  `id` int(10) UNSIGNED NOT NULL,
  `vendor_id` int(10) UNSIGNED NOT NULL,
  `vegetable_id` int(10) UNSIGNED DEFAULT NULL,
  `vegetable_name` varchar(100) NOT NULL,
  `quantity_kg` decimal(10,3) NOT NULL DEFAULT 0.000,
  `sold_kg` decimal(10,3) NOT NULL DEFAULT 0.000,
  `returned_kg` decimal(10,3) NOT NULL DEFAULT 0.000,
  `remaining_kg` decimal(10,3) GENERATED ALWAYS AS (`quantity_kg` - `sold_kg` - `returned_kg`) STORED,
  `selling_price` decimal(10,2) NOT NULL DEFAULT 0.00,
  `status` enum('active','sold','returned','partial') NOT NULL DEFAULT 'active',
  `intake_date` date NOT NULL DEFAULT curdate(),
  `notes` text DEFAULT NULL,
  `recorded_by` int(10) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `vendor_stock`
--

INSERT INTO `vendor_stock` (`id`, `vendor_id`, `vegetable_id`, `vegetable_name`, `quantity_kg`, `sold_kg`, `returned_kg`, `selling_price`, `status`, `intake_date`, `notes`, `recorded_by`, `created_at`, `updated_at`) VALUES
(1, 14, 1, 'Tomato', 500.000, 177.000, 0.000, 80.00, 'active', '2026-03-10', NULL, 2, '2026-03-10 07:00:00', '2026-03-12 20:20:05'),
(2, 14, 2, 'Potato', 400.000, 199.200, 0.000, 60.00, 'active', '2026-03-10', NULL, 2, '2026-03-10 07:00:00', '2026-03-12 20:20:05'),
(3, 14, 3, 'Onion', 300.000, 249.000, 0.000, 70.00, 'partial', '2026-03-08', NULL, 2, '2026-03-08 07:00:00', '2026-03-12 20:20:05'),
(4, 15, 4, 'Spinach', 200.000, 120.000, 0.000, 40.00, 'active', '2026-03-10', NULL, 3, '2026-03-10 07:00:00', NULL),
(5, 15, 5, 'Carrot', 300.000, 170.000, 0.000, 50.00, 'active', '2026-03-10', NULL, 3, '2026-03-10 07:00:00', NULL),
(6, 15, 6, 'Cauliflower', 150.000, 150.000, 0.000, 60.00, 'sold', '2026-03-08', NULL, 3, '2026-03-08 07:00:00', NULL),
(7, 16, 9, 'Garlic', 80.000, 45.000, 0.000, 200.00, 'active', '2026-03-09', NULL, 2, '2026-03-09 07:00:00', NULL),
(8, 16, 10, 'Ginger', 60.000, 35.000, 0.000, 180.00, 'active', '2026-03-09', NULL, 2, '2026-03-09 07:00:00', NULL);

--
-- Indexes for dumped tables
--

--
-- Indexes for table `activity_log`
--
ALTER TABLE `activity_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_al_performed_by` (`performed_by`),
  ADD KEY `idx_al_action_type` (`action_type`),
  ADD KEY `idx_al_record` (`record_type`,`record_id`),
  ADD KEY `idx_al_performed_at` (`performed_at`);

--
-- Indexes for table `commission_history`
--
ALTER TABLE `commission_history`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_ch_changed_by` (`changed_by`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_notif_recipient` (`recipient_id`),
  ADD KEY `idx_notif_is_read` (`is_read`),
  ADD KEY `idx_notif_created` (`created_at`);

--
-- Indexes for table `off_app_customers`
--
ALTER TABLE `off_app_customers`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_offapp_status` (`status`),
  ADD KEY `idx_offapp_balance` (`balance_due`),
  ADD KEY `fk_offapp_recorded_by` (`recorded_by`),
  ADD KEY `fk_offapp_last_updated_by` (`last_updated_by`),
  ADD KEY `fk_offapp_linked_user` (`linked_user_id`);

--
-- Indexes for table `parked_transactions`
--
ALTER TABLE `parked_transactions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_pt_manager` (`manager_id`),
  ADD KEY `fk_pt_customer` (`customer_id`);

--
-- Indexes for table `payments`
--
ALTER TABLE `payments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_pay_customer` (`customer_id`),
  ADD KEY `idx_pay_offapp` (`off_app_customer_id`),
  ADD KEY `idx_pay_received_by` (`received_by`),
  ADD KEY `idx_pay_paid_at` (`paid_at`);

--
-- Indexes for table `salaries`
--
ALTER TABLE `salaries`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_sal_user` (`user_id`),
  ADD KEY `idx_sal_eff_from` (`effective_from`),
  ADD KEY `fk_sal_set_by` (`set_by`);

--
-- Indexes for table `salary_payments`
--
ALTER TABLE `salary_payments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_sp_user` (`user_id`),
  ADD KEY `idx_sp_paid_by` (`paid_by`),
  ADD KEY `idx_sp_paid_at` (`paid_at`);

--
-- Indexes for table `settings`
--
ALTER TABLE `settings`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `shop_settings`
--
ALTER TABLE `shop_settings`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_shop_updated_by` (`updated_by`);

--
-- Indexes for table `transactions`
--
ALTER TABLE `transactions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_txn_ref` (`txn_ref`),
  ADD KEY `idx_txn_customer` (`customer_id`),
  ADD KEY `idx_txn_offapp` (`off_app_customer_id`),
  ADD KEY `idx_txn_recorded_by` (`recorded_by`),
  ADD KEY `idx_txn_status` (`status`),
  ADD KEY `idx_txn_type` (`type`),
  ADD KEY `idx_txn_is_return` (`is_return`),
  ADD KEY `idx_txn_due_date` (`due_date`),
  ADD KEY `idx_txn_created_at` (`created_at`),
  ADD KEY `fk_txn_original` (`original_txn_id`);

--
-- Indexes for table `transaction_items`
--
ALTER TABLE `transaction_items`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_ti_transaction` (`transaction_id`),
  ADD KEY `idx_ti_vegetable` (`vegetable_id`),
  ADD KEY `idx_ti_vendor` (`vendor_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_unique_id` (`unique_id`),
  ADD UNIQUE KEY `uq_phone` (`phone`),
  ADD KEY `idx_users_role` (`role`),
  ADD KEY `idx_users_manager` (`manager_id`);

--
-- Indexes for table `vegetables`
--
ALTER TABLE `vegetables`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_veg_active` (`is_active`),
  ADD KEY `fk_veg_created_by` (`created_by`);

--
-- Indexes for table `vegetable_price_history`
--
ALTER TABLE `vegetable_price_history`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_vph_vegetable` (`vegetable_id`),
  ADD KEY `fk_vph_changed_by` (`changed_by`);

--
-- Indexes for table `vendor_payouts`
--
ALTER TABLE `vendor_payouts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_vp_vendor` (`vendor_id`),
  ADD KEY `idx_vp_paid_by` (`paid_by`),
  ADD KEY `idx_vp_paid_at` (`paid_at`);

--
-- Indexes for table `vendor_stock`
--
ALTER TABLE `vendor_stock`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_vs_vendor` (`vendor_id`),
  ADD KEY `idx_vs_vegetable` (`vegetable_id`),
  ADD KEY `idx_vs_status` (`status`),
  ADD KEY `idx_vs_date` (`intake_date`),
  ADD KEY `fk_vs_recorded_by` (`recorded_by`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `activity_log`
--
ALTER TABLE `activity_log`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=46;

--
-- AUTO_INCREMENT for table `commission_history`
--
ALTER TABLE `commission_history`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=15;

--
-- AUTO_INCREMENT for table `off_app_customers`
--
ALTER TABLE `off_app_customers`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `parked_transactions`
--
ALTER TABLE `parked_transactions`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `payments`
--
ALTER TABLE `payments`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT for table `salaries`
--
ALTER TABLE `salaries`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `salary_payments`
--
ALTER TABLE `salary_payments`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=15;

--
-- AUTO_INCREMENT for table `settings`
--
ALTER TABLE `settings`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `shop_settings`
--
ALTER TABLE `shop_settings`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `transactions`
--
ALTER TABLE `transactions`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=28;

--
-- AUTO_INCREMENT for table `transaction_items`
--
ALTER TABLE `transaction_items`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=53;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- AUTO_INCREMENT for table `vegetables`
--
ALTER TABLE `vegetables`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `vegetable_price_history`
--
ALTER TABLE `vegetable_price_history`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `vendor_payouts`
--
ALTER TABLE `vendor_payouts`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `vendor_stock`
--
ALTER TABLE `vendor_stock`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `activity_log`
--
ALTER TABLE `activity_log`
  ADD CONSTRAINT `fk_al_performed_by` FOREIGN KEY (`performed_by`) REFERENCES `users` (`id`);

--
-- Constraints for table `commission_history`
--
ALTER TABLE `commission_history`
  ADD CONSTRAINT `fk_ch_changed_by` FOREIGN KEY (`changed_by`) REFERENCES `users` (`id`);

--
-- Constraints for table `notifications`
--
ALTER TABLE `notifications`
  ADD CONSTRAINT `fk_notif_recipient` FOREIGN KEY (`recipient_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `off_app_customers`
--
ALTER TABLE `off_app_customers`
  ADD CONSTRAINT `fk_offapp_last_updated_by` FOREIGN KEY (`last_updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_offapp_linked_user` FOREIGN KEY (`linked_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_offapp_recorded_by` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`);

--
-- Constraints for table `parked_transactions`
--
ALTER TABLE `parked_transactions`
  ADD CONSTRAINT `fk_pt_customer` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_pt_manager` FOREIGN KEY (`manager_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `payments`
--
ALTER TABLE `payments`
  ADD CONSTRAINT `fk_pay_customer` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_pay_offapp` FOREIGN KEY (`off_app_customer_id`) REFERENCES `off_app_customers` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_pay_received_by` FOREIGN KEY (`received_by`) REFERENCES `users` (`id`);

--
-- Constraints for table `salaries`
--
ALTER TABLE `salaries`
  ADD CONSTRAINT `fk_sal_set_by` FOREIGN KEY (`set_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_sal_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `salary_payments`
--
ALTER TABLE `salary_payments`
  ADD CONSTRAINT `fk_sp_paid_by` FOREIGN KEY (`paid_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_sp_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `shop_settings`
--
ALTER TABLE `shop_settings`
  ADD CONSTRAINT `fk_shop_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `transactions`
--
ALTER TABLE `transactions`
  ADD CONSTRAINT `fk_txn_customer` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_txn_offapp` FOREIGN KEY (`off_app_customer_id`) REFERENCES `off_app_customers` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_txn_original` FOREIGN KEY (`original_txn_id`) REFERENCES `transactions` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_txn_recorded_by` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`);

--
-- Constraints for table `transaction_items`
--
ALTER TABLE `transaction_items`
  ADD CONSTRAINT `fk_ti_transaction` FOREIGN KEY (`transaction_id`) REFERENCES `transactions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ti_vegetable` FOREIGN KEY (`vegetable_id`) REFERENCES `vegetables` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_ti_vendor` FOREIGN KEY (`vendor_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `users`
--
ALTER TABLE `users`
  ADD CONSTRAINT `fk_users_manager` FOREIGN KEY (`manager_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `vegetables`
--
ALTER TABLE `vegetables`
  ADD CONSTRAINT `fk_veg_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `vegetable_price_history`
--
ALTER TABLE `vegetable_price_history`
  ADD CONSTRAINT `fk_vph_changed_by` FOREIGN KEY (`changed_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_vph_vegetable` FOREIGN KEY (`vegetable_id`) REFERENCES `vegetables` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `vendor_payouts`
--
ALTER TABLE `vendor_payouts`
  ADD CONSTRAINT `fk_vp_paid_by` FOREIGN KEY (`paid_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_vp_vendor` FOREIGN KEY (`vendor_id`) REFERENCES `users` (`id`);

--
-- Constraints for table `vendor_stock`
--
ALTER TABLE `vendor_stock`
  ADD CONSTRAINT `fk_vs_recorded_by` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_vs_vegetable` FOREIGN KEY (`vegetable_id`) REFERENCES `vegetables` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_vs_vendor` FOREIGN KEY (`vendor_id`) REFERENCES `users` (`id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
