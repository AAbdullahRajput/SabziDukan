import 'owner_constants.dart';
import 'package:flutter/material.dart';
import 'Manager_List_Screen.dart';
import 'Customer_List_Screen.dart';
import 'Vendor_List_Screen.dart';
import 'Notification_Screen.dart';
import 'Owner_Profile_Screen.dart';
import 'All_Sales_Screen.dart';
import 'Activity_Log_Screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  static const Color greenDark = Color(0xFF1A3D2B);
  static const Color greenMid = Color(0xFF2D6A4F);
  static const Color greenAccent = Color(0xFF40C074);
  static const Color cream = Color(0xFFF8F5EE);
  static const Color textDark = Color(0xFF1A2E1F);
  static const Color textMuted = Color(0xFF7A9E85);

  bool _isUrdu = false;
  int _notificationCount = 5;
  int _selectedTab = 0;

  final Map<String, dynamic> data = {
    'totalSales': 45800,
    'cashCollected': 32500,
    'creditGiven': 13300,
    'outstandingDues': 87650,
    'commissionEarned': 2290,
    'overdueCustomers': 8,
  };

  final List<Map<String, dynamic>> activities = [
    {'icon': Icons.shopping_cart_rounded, 'color': Color(0xFF40C074), 'title': 'Sale by Ahmed (Manager)', 'urdu': 'Ø§Ø­Ù…Ø¯ Ù†Û’ ÙØ±ÙˆØ®Øª Ú©ÛŒ', 'amount': '+Rs 3,200', 'time': '2 min ago', 'urduTime': '2 Ù…Ù†Ù¹ Ù¾ÛÙ„Û’'},
    {'icon': Icons.person_add_rounded, 'color': Color(0xFF3B82F6), 'title': 'New customer: Tariq Store', 'urdu': 'Ù†ÛŒØ§ Ú¯Ø§ÛÚ©: Ø·Ø§Ø±Ù‚ Ø§Ø³Ù¹ÙˆØ±', 'amount': '', 'time': '15 min ago', 'urduTime': '15 Ù…Ù†Ù¹ Ù¾ÛÙ„Û’'},
    {'icon': Icons.warning_rounded, 'color': Color(0xFFEF4444), 'title': 'Overdue: Karim Store', 'urdu': 'Ú©Ø±ÛŒÙ… Ø§Ø³Ù¹ÙˆØ± ÙˆØ§Ø¬Ø¨ Ø§Ù„Ø§Ø¯Ø§', 'amount': 'Rs 8,500', 'time': '1 hr ago', 'urduTime': '1 Ú¯Ú¾Ù†Ù¹Û Ù¾ÛÙ„Û’'},
    {'icon': Icons.payments_rounded, 'color': Color(0xFFF59E0B), 'title': 'Credit given to Ali', 'urdu': 'Ø¹Ù„ÛŒ Ú©Ùˆ Ø§Ø¯Ú¾Ø§Ø± Ø¯ÛŒØ§', 'amount': 'Rs 1,800', 'time': '2 hr ago', 'urduTime': '2 Ú¯Ú¾Ù†Ù¹Û’ Ù¾ÛÙ„Û’'},
    {'icon': Icons.inventory_2_rounded, 'color': Color(0xFF8B5CF6), 'title': 'Stock updated by Bilal', 'urdu': 'Ø¨Ù„Ø§Ù„ Ù†Û’ Ø§Ø³Ù¹Ø§Ú© Ø§Ù¾ ÚˆÛŒÙ¹ Ú©ÛŒØ§', 'amount': '', 'time': '3 hr ago', 'urduTime': '3 Ú¯Ú¾Ù†Ù¹Û’ Ù¾ÛÙ„Û’'},
    {'icon': Icons.receipt_long_rounded, 'color': Color(0xFF40C074), 'title': 'Sale by Usman (Manager)', 'urdu': 'Ø¹Ø«Ù…Ø§Ù† Ù†Û’ ÙØ±ÙˆØ®Øª Ú©ÛŒ', 'amount': '+Rs 5,600', 'time': '4 hr ago', 'urduTime': '4 Ú¯Ú¾Ù†Ù¹Û’ Ù¾ÛÙ„Û’'},
  ];

  String _fmt(int amount) => 'Rs ${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: cream,
        body: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(child: _buildCards()),
            SliverToBoxAdapter(child: _buildActivityFeed()),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 145,
      floating: false,
      pinned: true,
      backgroundColor: greenDark,
      automaticallyImplyLeading: false,
      actions: [
        Stack(children: [
          IconButton(icon: const Icon(Icons.notifications_rounded, color: Colors.white), onPressed: () {}),
          if (_notificationCount > 0)
            Positioned(right: 8, top: 8, child: Container(
              width: 16, height: 16,
              decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
              child: Center(child: Text('$_notificationCount', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800))),
            )),
        ]),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: greenAccent.withOpacity(0.4), width: 1.5)),
                          child: const Center(child: Text('ðŸ¥¦', style: TextStyle(fontSize: 20))),
                        ),
                        const SizedBox(width: 10),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_isUrdu ? 'Ø³Ø¨Ø²ÛŒ Ø¯Ú©Ø§Ù†' : 'SabziDukan', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                          Text(_isUrdu ? 'Ù…Ø§Ù„Ú© ÚˆÛŒØ´ Ø¨ÙˆØ±Úˆ' : 'Owner Dashboard', style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ]),
                      GestureDetector(
                        onTap: () => setState(() => _isUrdu = !_isUrdu),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5)),
                          child: Text(_isUrdu ? 'EN' : 'Ø§Ø±Ø¯Ùˆ', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(_isUrdu ? 'Ø§Ù„Ø³Ù„Ø§Ù… Ø¹Ù„ÛŒÚ©Ù…ØŒ Ù…Ø§Ù„Ú© ØµØ§Ø­Ø¨ ðŸ‘‹' : 'Good Morning, Owner! ðŸ‘‹', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(_isUrdu ? 'Ø¢Ø¬ Ú©ÛŒ Ù…Ú©Ù…Ù„ Ø±Ù¾ÙˆØ±Ù¹ ÛŒÛØ§Úº ÛÛ’' : "Here's your complete report for today", style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
      title: Text(_isUrdu ? 'ÚˆÛŒØ´ Ø¨ÙˆØ±Úˆ' : 'Dashboard', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
    );
  }

  Widget _buildCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_isUrdu ? 'Ø¢Ø¬ Ú©Ø§ Ø®Ù„Ø§ØµÛ' : "Today's Summary", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textDark)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: greenAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: greenAccent.withOpacity(0.3), width: 1.5)),
                child: const Row(children: [
                  Icon(Icons.calendar_today_rounded, size: 12, color: greenAccent),
                  SizedBox(width: 5),
                  Text('10 Mar 2026', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: greenAccent)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Big sales card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [greenDark, greenMid]),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: greenDark.withOpacity(0.4), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Row(children: [
              Container(
                width: 54, height: 54,
                decoration: BoxDecoration(color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                child: const Center(child: Icon(Icons.trending_up_rounded, color: greenAccent, size: 28)),
              ),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_isUrdu ? 'Ø¢Ø¬ Ú©ÛŒ Ú©Ù„ ÙØ±ÙˆØ®Øª' : "Today's Total Sales", style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12, fontWeight: FontWeight.w600)),
                Text(_fmt(data['totalSales']), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                Text(_isUrdu ? 'Ú©Ù„ 24 Ø¢Ø±ÚˆØ±' : '24 orders completed', style: TextStyle(color: greenAccent.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
              Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: greenAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                  child: const Row(children: [
                    Icon(Icons.arrow_upward_rounded, color: greenAccent, size: 14),
                    SizedBox(width: 3),
                    Text('12%', style: TextStyle(color: greenAccent, fontSize: 12, fontWeight: FontWeight.w800)),
                  ]),
                ),
                const SizedBox(height: 4),
                Text(_isUrdu ? 'Ú¯Ø²Ø´ØªÛ Ú©Ù„ Ø³Û’' : 'vs yesterday', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10)),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _smallCard(Icons.payments_rounded, _isUrdu ? 'Ú©ÛŒØ´ ÙˆØµÙˆÙ„' : 'Cash Collected', _fmt(data['cashCollected']), const Color(0xFF3B82F6), const Color(0xFFEFF6FF))),
            const SizedBox(width: 12),
            Expanded(child: _smallCard(Icons.credit_card_rounded, _isUrdu ? 'Ø¢Ø¬ Ú©Ø§ Ø§Ø¯Ú¾Ø§Ø±' : 'Credit Given', _fmt(data['creditGiven']), const Color(0xFFF59E0B), const Color(0xFFFFFBEB))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _smallCard(Icons.account_balance_wallet_rounded, _isUrdu ? 'Ú©Ù„ ÙˆØ§Ø¬Ø¨Ø§Øª' : 'Outstanding Dues', _fmt(data['outstandingDues']), const Color(0xFFEF4444), const Color(0xFFFEF2F2))),
            const SizedBox(width: 12),
            Expanded(child: _smallCard(Icons.star_rounded, _isUrdu ? 'Ø¢Ø¬ Ú©Ø§ Ú©Ù…ÛŒØ´Ù†' : 'Commission Earned', _fmt(data['commissionEarned']), const Color(0xFF8B5CF6), const Color(0xFFF5F3FF))),
          ]),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3), width: 1.5)),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
                child: const Center(child: Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 24)),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_isUrdu ? 'Ù…ÛŒØ¹Ø§Ø¯ Ú¯Ø²Ø±Û’ Ú¯Ø§ÛÚ©' : 'Overdue Customers', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))),
                Text(
                  _isUrdu ? '${data['overdueCustomers']} Ú¯Ø§ÛÚ©ÙˆÚº Ú©ÛŒ Ø§Ø¯Ø§Ø¦ÛŒÚ¯ÛŒ Ø¨Ø§Ù‚ÛŒ' : '${data['overdueCustomers']} customers have pending payments',
                  style: TextStyle(fontSize: 11.5, color: const Color(0xFFEF4444).withOpacity(0.7), fontWeight: FontWeight.w600),
                ),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(20)),
                child: Text(_isUrdu ? 'Ø¯ÛŒÚ©Ú¾ÛŒÚº' : 'View', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _smallCard(IconData icon, String label, String value, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18), border: Border.all(color: color.withOpacity(0.2), width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          child: Center(child: Icon(icon, color: color, size: 20)),
        ),
        const SizedBox(height: 10),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color.withOpacity(0.8))),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
      ]),
    );
  }

  Widget _buildActivityFeed() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_isUrdu ? 'Ø­Ø§Ù„ÛŒÛ Ø³Ø±Ú¯Ø±Ù…ÛŒØ§Úº' : 'Recent Activity', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textDark)),
              Text(_isUrdu ? 'Ø³Ø¨ Ø¯ÛŒÚ©Ú¾ÛŒÚº' : 'See All', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: greenAccent)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(
              children: activities.asMap().entries.map((entry) {
                final i = entry.key;
                final a = entry.value;
                return Column(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: (a['color'] as Color).withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                        child: Center(child: Icon(a['icon'] as IconData, color: a['color'] as Color, size: 20)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_isUrdu ? a['urdu'] as String : a['title'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
                        Text(_isUrdu ? a['urduTime'] as String : a['time'] as String, style: const TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600)),
                      ])),
                      if ((a['amount'] as String).isNotEmpty)
                        Text(a['amount'] as String, style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800,
                          color: (a['amount'] as String).startsWith('+') ? greenAccent : const Color(0xFFEF4444),
                        )),
                    ]),
                  ),
                  if (i < activities.length - 1)
                    Divider(height: 1, color: const Color(0xFFE8EFE9), indent: 68, endIndent: 16),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final tabs = _isUrdu ? ['ÚˆÛŒØ´ Ø¨ÙˆØ±Úˆ', 'Ù„ÙˆÚ¯', 'Ø±Ù¾ÙˆØ±Ù¹', 'ÙˆÛŒÙ†ÚˆØ±Ø²', 'Ø³ÛŒÙ¹Ù†Ú¯Ø²'] : ['Dashboard', 'People', 'Reports', 'Vendors', 'Settings'];
    final icons = [Icons.dashboard_rounded, Icons.people_rounded, Icons.bar_chart_rounded, Icons.local_shipping_rounded, Icons.settings_rounded];
    return Container(
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, -4))]),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(5, (i) {
              final selected = _selectedTab == i;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 12, vertical: 8),
                  decoration: BoxDecoration(color: selected ? greenAccent.withOpacity(0.12) : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icons[i], color: selected ? greenAccent : textMuted, size: 22),
                    const SizedBox(height: 3),
                    Text(tabs[i], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: selected ? greenAccent : textMuted)),
                  ]),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
