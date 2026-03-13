// lib/services/api_service.dart
// ============================================================
// SabziDukan — Complete API Service (FULLY FIXED)
// ✅ FIX: getManagerCustomers — guards undefined/null/empty
// ✅ FIX: getManagerEmployeeDetail — includes paymentSummary
// ✅ FIX 1,2,3: Parked → /manager/parked
// ✅ FIX 4: Search return → /manager/transactions/search-return
// ✅ FIX 5: Return detail → /manager/transactions/:id/return-detail
// ✅ FIX 6: Stock intake → /manager/vendor-stock
// ✅ FIX 7: Payout → POST /manager/vendor-payouts with vendorId in body
// ✅ FIX 9: Off-app detail → /manager/off-app-customers/:id
// ✅ FIX 10: Off-app payment → /manager/off-app-customers/:id/payment
// ✅ FIX 11: Settle → PUT /manager/off-app-customers/:id/settle
// ✅ FIX 12: Link → POST /manager/off-app-customers/:id/link
// ✅ FIX 13: getManagerProfile → /manager/profile
// ✅ FIX 14: changePassword → /manager/change-password
// ✅ FIX 15: Removed duplicate vendor methods (were using wrong /api/ prefix)
// ✅ FIX 16: Owner getVendorStock(int) renamed → getOwnerVendorStock(int)
//            to avoid clash with vendor getVendorStock({String? status})
//            now match vendor_screens.dart calls
// ============================================================
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_storage.dart';

class ApiService {
static const String _base = 'https://sabzidukan-production.up.railway.app/api';
  // ── AUTH HEADER ───────────────────────────────────────────
  static Future<Map<String, String>> _headers() async {
    final token = await AuthStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── Generic request helpers ───────────────────────────────
  static Future<Map<String, dynamic>> _get(String path) async {
    try {
      final res = await http.get(
        Uri.parse('$_base$path'),
        headers: await _headers(),
      );
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection failed. Check your internet.'};
    }
  }

  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    try {
      final res = await http.post(
        Uri.parse('$_base$path'),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection failed. Check your internet.'};
    }
  }

  static Future<Map<String, dynamic>> _put(
      String path, Map<String, dynamic> body) async {
    try {
      final res = await http.put(
        Uri.parse('$_base$path'),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection failed. Check your internet.'};
    }
  }

  static Future<Map<String, dynamic>> _patch(String path,
      [Map<String, dynamic>? body]) async {
    try {
      final res = await http.patch(
        Uri.parse('$_base$path'),
        headers: await _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection failed. Check your internet.'};
    }
  }

  static Future<Map<String, dynamic>> _delete(String path) async {
    try {
      final res = await http.delete(
        Uri.parse('$_base$path'),
        headers: await _headers(),
      );
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection failed. Check your internet.'};
    }
  }

  // ══════════════════════════════════════════════════════════
  // AUTH  (Screens 02 — 06)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) =>
      _post('/auth/login', {'identifier': identifier, 'password': password});

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String phone,
    required String nickname,
    required String password,
    required bool isVendor,
    String? vendorName,
  }) =>
      _post('/auth/register', {
        'fullName': fullName,
        'phone': phone,
        'nickname': nickname,
        'password': password,
        'isVendor': isVendor,
        if (vendorName != null) 'vendorName': vendorName,
      });

  static Future<Map<String, dynamic>> forgotPassword({required String phone}) =>
      _post('/auth/forgot-password', {'phone': phone});

  static Future<Map<String, dynamic>> resetPassword({
    required String phone,
    required String newPassword,
    required String firebaseToken,
  }) =>
      _post('/auth/reset-password', {
        'phone': phone,
        'newPassword': newPassword,
        'firebaseToken': firebaseToken,
      });

  static Future<Map<String, dynamic>> setLanguagePreference(String lang) =>
      _put('/auth/language', {'language': lang});

  // ══════════════════════════════════════════════════════════
  // OWNER — DASHBOARD  (Screen 07)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getOwnerDashboard() =>
      _get('/owner/dashboard');

  // ══════════════════════════════════════════════════════════
  // OWNER — MANAGERS  (Screens 08, 09, 10)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagers() => _get('/owner/managers');

  static Future<Map<String, dynamic>> getManagerDetail(int id) =>
      _get('/owner/managers/$id');

  static Future<Map<String, dynamic>> getManagerActivityLog(int id,
      {String? actionType, String? from, String? to}) {
    final params = <String>[];
    if (actionType != null) params.add('actionType=$actionType');
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/owner/managers/$id/activity$query');
  }

  static Future<Map<String, dynamic>> addManager({
    required String fullName,
    required String phone,
    required String password,
    String? nickname,
    double? salary,
  }) =>
      _post('/owner/managers', {
        'fullName': fullName,
        'phone': phone,
        'password': password,
        if (nickname != null) 'nickname': nickname,
        if (salary != null) 'salary': salary,
      });

  static Future<Map<String, dynamic>> updateManager(
          int id, Map<String, dynamic> data) =>
      _put('/owner/managers/$id', data);

  static Future<Map<String, dynamic>> removeManager(int id) =>
      _delete('/owner/managers/$id');

  static Future<Map<String, dynamic>> toggleManagerActive(int id) =>
      _patch('/owner/managers/$id/toggle-active');

  static Future<Map<String, dynamic>> deactivateManager(int id) =>
      _patch('/owner/managers/$id/toggle-active');

  static Future<Map<String, dynamic>> recordManagerSalary({
    required int managerId,
    required double amount,
    String type = 'salary',
    String? notes,
  }) =>
      _post('/owner/salary/pay', {
        'userId': managerId,
        'amount': amount,
        'type': type,
        if (notes != null) 'notes': notes,
      });

  // ══════════════════════════════════════════════════════════
  // OWNER — EMPLOYEES  (Screens 11, 12)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getEmployees({int? managerId}) {
    final query = managerId != null ? '?managerId=$managerId' : '';
    return _get('/owner/employees$query');
  }

  static Future<Map<String, dynamic>> getEmployeeDetail(int id) =>
      _get('/owner/employees/$id');

  // ══════════════════════════════════════════════════════════
  // OWNER — CUSTOMERS  (Screens 13, 14)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getCustomers(
      {String? search, String? filter}) {
    final params = <String>[];
    if (search != null && search.isNotEmpty)
      params.add('search=${Uri.encodeComponent(search)}');
    if (filter != null && filter != 'All' && filter != 'Inactive')
      params.add('filter=$filter');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/owner/customers$query');
  }

  static Future<Map<String, dynamic>> getCustomerDetail(int id) =>
      _get('/owner/customers/$id');

  static Future<Map<String, dynamic>> getCustomerStats(int id) =>
      _get('/owner/customers/$id/stats');

  static Future<Map<String, dynamic>> updateCustomer(
          {required int id, required Map<String, dynamic> data}) =>
      _put('/owner/customers/$id', data);

  static Future<Map<String, dynamic>> toggleCustomerActive(int id) =>
      _patch('/owner/customers/$id/toggle-active');

  static Future<Map<String, dynamic>> recordCustomerPayment({
    required int customerId,
    required double amount,
    String? notes,
  }) =>
      _post('/owner/customers/$customerId/payment', {
        'amount': amount,
        if (notes != null) 'notes': notes,
      });

  static Future<Map<String, dynamic>> getCustomerReceipt(int id) =>
      _get('/owner/customers/$id/receipt');

  static Future<Map<String, dynamic>> getCustomerPayments(int id,
      {String? from, String? to}) {
    final params = <String>[];
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/owner/customers/$id/payments$query');
  }

  static Future<Map<String, dynamic>> getCustomerTransactions(int id,
      {String? type, String? status, String? from, String? to, bool? isReturn}) {
    final params = <String>[];
    if (type != null) params.add('type=$type');
    if (status != null) params.add('status=$status');
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    if (isReturn != null) params.add('isReturn=$isReturn');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/owner/customers/$id/transactions$query');
  }

  static Future<Map<String, dynamic>> searchCustomers(String q) =>
      _get('/owner/customers/search?q=${Uri.encodeComponent(q)}');

  // ══════════════════════════════════════════════════════════
  // OWNER — OFF-APP CREDIT CUSTOMERS  (Screens 15, 16)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getOffAppCustomers({String? search}) {
    final query = search != null && search.isNotEmpty
        ? '?search=${Uri.encodeComponent(search)}'
        : '';
    return _get('/owner/offapp$query');
  }

  static Future<Map<String, dynamic>> getOffAppDetail(int id) =>
      _get('/owner/offapp/$id');

  static Future<Map<String, dynamic>> updateOffAppCustomerOwner(
          int id, Map<String, dynamic> data) =>
      _put('/owner/offapp/$id', data);

  // ══════════════════════════════════════════════════════════
  // OWNER — ALL SALES RECORDS  (Screen 17)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getAllSales({
    String? from,
    String? to,
    String? type,
    int? managerId,
    String? search,
    bool? isReturn,
    String? vegetable,
    String? status,
  }) {
    final params = <String>[];
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    if (type != null) params.add('type=$type');
    if (managerId != null) params.add('managerId=$managerId');
    if (search != null) params.add('search=${Uri.encodeComponent(search)}');
    if (isReturn != null) params.add('isReturn=$isReturn');
    if (vegetable != null)
      params.add('vegetable=${Uri.encodeComponent(vegetable)}');
    if (status != null) params.add('status=$status');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/owner/sales$query');
  }

  static Future<Map<String, dynamic>> getSaleDetail(int id) =>
      _get('/owner/sales/$id');

  // ══════════════════════════════════════════════════════════
  // OWNER — VENDORS  (Screens 18, 19)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getVendors({String? search}) {
    final query = search != null && search.isNotEmpty
        ? '?search=${Uri.encodeComponent(search)}'
        : '';
    return _get('/owner/vendors$query');
  }

  static Future<Map<String, dynamic>> getVendorDetail(int id) =>
      _get('/owner/vendors/$id');

  static Future<Map<String, dynamic>> getOwnerVendorStock(int id) =>
      _get('/owner/vendors/$id/stock');

  static Future<Map<String, dynamic>> getVendorPayouts(int id) =>
      _get('/owner/vendors/$id/payouts');

  // ══════════════════════════════════════════════════════════
  // OWNER — DAILY REPORT  (Screen 20)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getDailyReport({String? date}) {
    final query = date != null ? '?date=$date' : '';
    return _get('/owner/reports/daily$query');
  }

  // ══════════════════════════════════════════════════════════
  // OWNER — ACTIVITY LOG  (Screen 21)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getActivityLog({
    int? managerId,
    String? actionType,
    String? from,
    String? to,
  }) {
    final params = <String>[];
    if (managerId != null) params.add('managerId=$managerId');
    if (actionType != null) params.add('actionType=$actionType');
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/owner/activity$query');
  }

  // ══════════════════════════════════════════════════════════
  // OWNER — COMMISSION  (Screen 22)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getCommission() =>
      _get('/owner/commission');

  static Future<Map<String, dynamic>> updateCommission(double newRate) =>
      _put('/owner/commission', {'newRate': newRate});

  static Future<Map<String, dynamic>> getCommissionHistory() =>
      _get('/owner/commission/history');

  // ══════════════════════════════════════════════════════════
  // OWNER — PROFILE & SETTINGS  (Screen 23)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getSettings() => _get('/owner/settings');

  static Future<Map<String, dynamic>> updateSettings(
          Map<String, dynamic> data) =>
      _put('/owner/settings', data);

  static Future<Map<String, dynamic>> changeOwnerPassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _put('/owner/settings/password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

  // ══════════════════════════════════════════════════════════
  // OWNER — NOTIFICATIONS  (Screen 24)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getOwnerNotifications() =>
      _get('/owner/notifications');

  static Future<Map<String, dynamic>> markNotificationRead(int id) =>
      _put('/owner/notifications/$id/read', {});

  static Future<Map<String, dynamic>> markAllNotificationsRead() =>
      _put('/owner/notifications/read-all', {});

  // ══════════════════════════════════════════════════════════
  // OWNER — SALARY
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getSalaryHistory(int userId) =>
      _get('/owner/salary/$userId');

  static Future<Map<String, dynamic>> setSalary(int userId, double amount) =>
      _post('/owner/salary', {'userId': userId, 'amount': amount});

  static Future<Map<String, dynamic>> paySalary({
    required int userId,
    required double amount,
    String type = 'salary',
    String? notes,
  }) =>
      _post('/owner/salary/pay', {
        'userId': userId,
        'amount': amount,
        'type': type,
        if (notes != null) 'notes': notes,
      });

  // ══════════════════════════════════════════════════════════
  // OWNER — VEGETABLES
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getVegetables() =>
      _get('/owner/vegetables');

  static Future<Map<String, dynamic>> addVegetable({
    required String name,
    String? nameUrdu,
    required double price,
  }) =>
      _post('/owner/vegetables', {
        'name': name,
        if (nameUrdu != null) 'nameUrdu': nameUrdu,
        'price': price,
      });

  static Future<Map<String, dynamic>> updateVegetable(
          int id, Map<String, dynamic> data) =>
      _put('/owner/vegetables/$id', data);

  static Future<Map<String, dynamic>> getVegetablePriceHistory(int id) =>
      _get('/owner/vegetables/$id/history');

  // ══════════════════════════════════════════════════════════
  // MANAGER — DASHBOARD  (Screen 25)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagerDashboard() =>
      _get('/manager/dashboard');

  // ══════════════════════════════════════════════════════════
  // MANAGER — SELLING / CART  (Screens 26 — 29)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> managerSearchCustomers(String q) =>
      _get('/manager/customers/search?q=${Uri.encodeComponent(q)}');

  static Future<Map<String, dynamic>> getManagerVegetables() =>
      _get('/manager/vegetables');

  static Future<Map<String, dynamic>> saveParkedTransaction(
      Map<String, dynamic> cartData) =>
      _post('/manager/parked', {
        'cart_data': cartData,
        'customer_id': cartData['customer'] != null ? cartData['customer']['id'] : null,
        'customer_name': cartData['customer'] != null ? cartData['customer']['full_name'] : null,
        'payment_type': cartData['paymentType'] ?? 'cash',
        'due_date': cartData['dueDate'],
      });

  static Future<Map<String, dynamic>> getParkedTransactions() =>
      _get('/manager/parked');

  static Future<Map<String, dynamic>> deleteParkedTransaction(String parkId) =>
      _delete('/manager/parked/$parkId');

  static Future<Map<String, dynamic>> submitTransaction(
          Map<String, dynamic> body) =>
      _post('/manager/transactions', body);

  static Future<Map<String, dynamic>> getTransactionReceipt(int txnId) =>
      _get('/manager/transactions/$txnId/receipt');

  // ══════════════════════════════════════════════════════════
  // MANAGER — CUSTOMERS  (Screens 30 — 34)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagerCustomers(
      {String? search, String? filter}) {
    final params = <String>[];

    final safeSearch = (search != null &&
            search.isNotEmpty &&
            search != 'undefined' &&
            search != 'null')
        ? search.trim()
        : null;

    final safeFilter = (filter != null &&
            filter.isNotEmpty &&
            filter != 'undefined' &&
            filter != 'null' &&
            filter != 'All')
        ? filter.trim()
        : null;

    if (safeSearch != null)
      params.add('search=${Uri.encodeComponent(safeSearch)}');
    if (safeFilter != null)
      params.add('filter=${Uri.encodeComponent(safeFilter)}');

    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/manager/customers$query');
  }

  static Future<Map<String, dynamic>> getManagerCustomerDetail(int id) =>
      _get('/manager/customers/$id');

  static Future<Map<String, dynamic>> managerRecordPayment({
    required int customerId,
    required double amount,
    String? notes,
    String? dueDate,
  }) =>
      _post('/manager/customers/$customerId/payment', {
        'amount': amount,
        if (notes != null) 'notes': notes,
        if (dueDate != null) 'dueDate': dueDate,
      });

  static Future<Map<String, dynamic>> getManagerCustomerReceipt(int id) =>
      _get('/manager/customers/$id/receipt');

  static Future<Map<String, dynamic>> addRegisteredCustomer({
    required String fullName,
    required String phone,
    String? nickname,
    String? referenceNote,
  }) =>
      _post('/manager/customers', {
        'fullName': fullName,
        'phone': phone,
        if (nickname != null) 'nickname': nickname,
        if (referenceNote != null) 'referenceNote': referenceNote,
      });

  static Future<Map<String, dynamic>> updateManagerCustomer(
          int id, Map<String, dynamic> data) =>
      _put('/manager/customers/$id', data);

  static Future<Map<String, dynamic>> setTransactionDueDate({
    required int txnId,
    required String dueDate,
  }) =>
      _put('/manager/transactions/$txnId/due-date', {'dueDate': dueDate});

  // ══════════════════════════════════════════════════════════
  // MANAGER — OFF-APP CREDIT CUSTOMERS  (Screens 35, 36, 37)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagerOffAppCustomers(
      {String? search}) {
    final query = search != null && search.isNotEmpty
        ? '?search=${Uri.encodeComponent(search)}'
        : '';
    return _get('/manager/offapp$query');
  }

  static Future<Map<String, dynamic>> addOffAppCustomer({
    required String fullName,
    String? phone,
    String? nickname,
    String? areaReference,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    String? dueDate,
    String? notes,
  }) =>
      _post('/manager/offapp', {
        'fullName': fullName,
        if (phone != null) 'phone': phone,
        if (nickname != null) 'nickname': nickname,
        if (areaReference != null) 'areaReference': areaReference,
        'items': items,
        'totalAmount': totalAmount,
        if (dueDate != null) 'dueDate': dueDate,
        if (notes != null) 'notes': notes,
      });

  static Future<Map<String, dynamic>> getOffAppCustomerDetail(int id) =>
      _get('/manager/off-app-customers/$id');

  static Future<Map<String, dynamic>> getManagerOffAppDetail(int id) =>
      _get('/manager/off-app-customers/$id');

  static Future<Map<String, dynamic>> updateOffAppCustomer(
          int id, Map<String, dynamic> data) =>
      _put('/manager/off-app-customers/$id', data);

  static Future<Map<String, dynamic>> addOffAppPayment({
    required int offAppId,
    required double amount,
  }) =>
      _post('/manager/off-app-customers/$offAppId/payment', {
        'amount': amount,
      });

  static Future<Map<String, dynamic>> getWalkinSales({String? search}) async {
  final q = (search != null && search.isNotEmpty) ? '?search=$search' : '';
  return await _get('/manager/walkin-sales$q');
}

  static Future<Map<String, dynamic>> recordOffAppPayment({
    required int customerId,
    required double amount,
    String? notes,
  }) =>
      _post('/manager/off-app-customers/$customerId/payment', {
        'amount': amount,
        if (notes != null) 'notes': notes,
      });

  static Future<Map<String, dynamic>> markOffAppSettled(int offAppId) =>
      _put('/manager/off-app-customers/$offAppId/settle', {});

  static Future<Map<String, dynamic>> searchRegisteredForLink(String q) =>
      _get('/manager/customers/search?q=${Uri.encodeComponent(q)}');

  static Future<Map<String, dynamic>> linkOffAppToRegistered({
    required int offAppId,
    required int registeredCustomerId,
  }) =>
      _post('/manager/off-app-customers/$offAppId/link', {
        'registeredCustomerId': registeredCustomerId,
      });

  // ══════════════════════════════════════════════════════════
  // MANAGER — RETURN PROCESSING  (Screen 38)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> searchTransactionForReturn(String q) =>
      _get('/manager/transactions/search-return?q=${Uri.encodeComponent(q)}');

  static Future<Map<String, dynamic>> getTransactionForReturn(int txnId) =>
      _get('/manager/transactions/$txnId/return-detail');

  static Future<Map<String, dynamic>> submitReturn(
          Map<String, dynamic> body) =>
      _post('/manager/returns', body);

  // ══════════════════════════════════════════════════════════
  // MANAGER — VENDORS  (Screens 39 — 42)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagerVendors({String? search}) {
    final query = search != null && search.isNotEmpty
        ? '?search=${Uri.encodeComponent(search)}'
        : '';
    return _get('/manager/vendors$query');
  }

  static Future<Map<String, dynamic>> searchVendors(String q) =>
      _get('/manager/vendors/search?q=${Uri.encodeComponent(q)}');

  static Future<Map<String, dynamic>> addVendorStockIntake(
          Map<String, dynamic> body) =>
      _post('/manager/vendor-stock', body);

  static Future<Map<String, dynamic>> getManagerVendorDetail(int id) =>
      _get('/manager/vendors/$id');

  static Future<Map<String, dynamic>> processVendorPayout({
    required int vendorId,
    required double amount,
    String? notes,
  }) =>
      _post('/manager/vendor-payouts', {
        'vendorId': vendorId,
        'amount': amount,
        if (notes != null) 'notes': notes,
      });

  static Future<Map<String, dynamic>> getVendorPayoutReceipt(int payoutId) =>
      _get('/manager/vendors/payouts/$payoutId/receipt');

  static Future<Map<String, dynamic>> recordVendorStockReturn({
    required int intakeId,
    required double returnQtyKg,
    String? notes,
  }) =>
      _post('/manager/vendors/intake/$intakeId/return', {
        'returnQtyKg': returnQtyKg,
        if (notes != null) 'notes': notes,
      });

  // ══════════════════════════════════════════════════════════
  // MANAGER — EMPLOYEES  (Screens 43, 44, 45)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getMyEmployees() =>
      _get('/manager/employees');

  static Future<Map<String, dynamic>> addEmployee({
    required String fullName,
    required String phone,
    required String password,
    String? nickname,
    double? salary,
    String? startDate,
  }) =>
      _post('/manager/employees', {
        'fullName': fullName,
        'phone': phone,
        'password': password,
        if (nickname != null) 'nickname': nickname,
        if (salary != null) 'salary': salary,
        if (startDate != null) 'startDate': startDate,
      });

  static Future<Map<String, dynamic>> updateEmployee(
          int id, Map<String, dynamic> data) =>
      _put('/manager/employees/$id', data);

  static Future<Map<String, dynamic>> getManagerEmployeeDetail(int id) =>
      _get('/manager/employees/$id');

  static Future<Map<String, dynamic>> managerPaySalary({
    required int employeeId,
    required double amount,
    String type = 'salary',
    String? notes,
  }) =>
      _post('/manager/employees/$employeeId/salary', {
        'amount': amount,
        'type': type,
        if (notes != null) 'notes': notes,
      });

  static Future<Map<String, dynamic>> removeEmployee(int id) =>
      _delete('/manager/employees/$id');

  // ══════════════════════════════════════════════════════════
  // MANAGER — VEGETABLE PRICE MANAGEMENT
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> updateVegetablePrice(
          int id, double newPrice) =>
      _put('/manager/vegetables/$id/price', {'price': newPrice});

  static Future<Map<String, dynamic>> addVegetableCategory({
    required String name,
    String? nameUrdu,
    required double price,
  }) =>
      _post('/manager/vegetables', {
        'name': name,
        if (nameUrdu != null) 'nameUrdu': nameUrdu,
        'price': price,
      });

  // ══════════════════════════════════════════════════════════
  // MANAGER — NOTIFICATIONS  (Screen 46)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagerNotifications() =>
      _get('/manager/notifications');

  static Future<Map<String, dynamic>> markManagerNotificationRead(int id) =>
      _put('/manager/notifications/$id/read', {});

  static Future<Map<String, dynamic>> markAllManagerNotificationsRead() =>
      _put('/manager/notifications/read-all', {});

  // ══════════════════════════════════════════════════════════
  // MANAGER — PROFILE  (Profile Screen)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getManagerProfile() =>
      _get('/manager/profile');

  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _put('/manager/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

  // ══════════════════════════════════════════════════════════
  // EMPLOYEE  (Screens 47 — 51)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getEmployeeDashboard() =>
      _get('/employee/dashboard');

  static Future<Map<String, dynamic>> getMyWorkRecords() =>
      _get('/employee/records');

  static Future<Map<String, dynamic>> getMySalary() =>
      _get('/employee/salary');

  static Future<Map<String, dynamic>> getEmployeeNotifications() =>
      _get('/employee/notifications');

  static Future<Map<String, dynamic>> markEmployeeNotificationRead(int id) =>
      _put('/employee/notifications/$id/read', {});

  static Future<Map<String, dynamic>> markAllEmployeeNotificationsRead() =>
      _put('/employee/notifications/read-all', {});

  static Future<Map<String, dynamic>> changeEmployeePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _put('/employee/profile/password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

  // ══════════════════════════════════════════════════════════
  // CUSTOMER SELF-SERVICE  (Screens 52 — 59)
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getCustomerDashboard() =>
      _get('/customer/dashboard');

  static Future<Map<String, dynamic>> getCustomerBalance() =>
      _get('/customer/balance');

  static Future<Map<String, dynamic>> getMyTransactions({
    String? type,
    String? status,
    String? from,
    String? to,
    bool? isReturn,
  }) {
    final params = <String>[];
    if (type != null) params.add('type=$type');
    if (status != null) params.add('status=$status');
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    if (isReturn != null) params.add('isReturn=$isReturn');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/customer/transactions$query');
  }

  static Future<Map<String, dynamic>> getMyTransactionDetail(int id) =>
      _get('/customer/transactions/$id');

  static Future<Map<String, dynamic>> getMyTransactionReceipt(int txnId) =>
      _get('/customer/transactions/$txnId/receipt');

  static Future<Map<String, dynamic>> getMyDues() => _get('/customer/dues');

  static Future<Map<String, dynamic>> getMyReceipt() =>
      _get('/customer/receipt');

  static Future<Map<String, dynamic>> getMyPayments(
      {String? from, String? to}) {
    final params = <String>[];
    if (from != null) params.add('from=$from');
    if (to != null) params.add('to=$to');
    final query = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _get('/customer/payments$query');
  }

  static Future<Map<String, dynamic>> getCustomerNotifications() =>
      _get('/customer/notifications');

  static Future<Map<String, dynamic>> markAllCustomerNotificationsRead() =>
      _put('/customer/notifications/read-all', {});

  static Future<Map<String, dynamic>> markCustomerNotificationRead(int id) =>
      _put('/customer/notifications/$id/read', {});

  static Future<Map<String, dynamic>> getCustomerProfile() =>
      _get('/customer/profile');

  static Future<Map<String, dynamic>> updateCustomerProfile({
    String? fullName,
    String? nickname,
  }) =>
      _put('/customer/profile', {
        if (fullName != null) 'fullName': fullName,
        if (nickname != null) 'nickname': nickname,
      });

  static Future<Map<String, dynamic>> changeCustomerPassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _put('/customer/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

  static Future<Map<String, dynamic>> getCustomerSummary() =>
      _get('/customer/summary');

  // ══════════════════════════════════════════════════════════
  // VENDOR SELF-SERVICE  (Screens 60 — 65)
  // ══════════════════════════════════════════════════════════
  // NOTE: These are the ONLY vendor methods. No duplicates.
  // vendor_screens.dart calls:
  //   ApiService.getVendorDashboard()   → /vendor/dashboard
  //   ApiService.getVendorStock()       → /vendor/stock  (list)
  //   ApiService.getVendorStockDetail() → /vendor/stock/:id
  //   ApiService.getVendorEarnings()    → /vendor/earnings
  //   ApiService.getVendorProfile()     → /vendor/profile
  // ══════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getVendorDashboard() =>
      _get('/vendor/dashboard');

  /// Stock list — used by _VendorStockTab in vendor_screens.dart
  /// Also aliases getMyStock() for any legacy calls.
  static Future<Map<String, dynamic>> getVendorStock({String? status}) {
    final q = (status != null && status != 'all') ? '?status=$status' : '';
    return _get('/vendor/stock$q');
  }

  /// Kept for backward compatibility inside api_service itself
  static Future<Map<String, dynamic>> getMyStock({String? status}) =>
      getVendorStock(status: status);

  /// Stock detail — used by VendorStockDetailScreen in vendor_screens.dart
  static Future<Map<String, dynamic>> getVendorStockDetail(int stockId) =>
      _get('/vendor/stock/$stockId');

  /// Kept for backward compatibility inside api_service itself
  static Future<Map<String, dynamic>> getMyStockDetail(int intakeId) =>
      getVendorStockDetail(intakeId);

  static Future<Map<String, dynamic>> getVendorEarnings() =>
      _get('/vendor/earnings');

  /// Alias used by _VendorEarningsTab
  static Future<Map<String, dynamic>> getMyEarnings() => getVendorEarnings();

  static Future<Map<String, dynamic>> getMyPayoutHistory() =>
      _get('/vendor/payouts');

  static Future<Map<String, dynamic>> getVendorProfile() =>
      _get('/vendor/profile');

  static Future<Map<String, dynamic>> updateVendorProfile(
          {String? vendorName}) =>
      _put('/vendor/profile', {
        if (vendorName != null) 'vendorName': vendorName,
      });

  static Future<Map<String, dynamic>> getVendorPayoutReceiptVendor(
          int payoutId) =>
      _get('/vendor/payout/$payoutId/receipt');
}