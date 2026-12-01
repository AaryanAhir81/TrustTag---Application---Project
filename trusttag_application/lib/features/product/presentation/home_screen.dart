import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:trusttag_application/features/ownership/models/transfer_model.dart';
import 'package:trusttag_application/features/ownership/services/transfer_service.dart';
import 'package:trusttag_application/features/product/presentation/explore_products_screen.dart';
import 'package:trusttag_application/resource/resource.dart';
import 'package:trusttag_application/features/product/presentation/dashboard_screen.dart';
import 'package:trusttag_application/features/product/presentation/products_screen.dart';
import 'package:trusttag_application/features/services/presentation/alerts_screen.dart';
import 'package:trusttag_application/features/auth/presentation/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  void _changeTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      DashboardScreen(
        onViewAllTap: () => _changeTab(1),
        onAlertsTap: () => _changeTab(3),
        onProfileTap: () => _changeTab(4),
      ),
      const ProductsScreen(),
      const ExploreProductsScreen(),
      const AlertsScreen(isTab: true),
      ProfileScreen(onTabChange: _changeTab),
    ];

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _currentIndex == 0 
        ? AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            elevation: 0,
            title: const Text(
              'TrustTag',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              StreamBuilder<List<TransferRequest>>(
                stream: TransferService().getUserPendingTransfersStream(),
                builder: (context, transferSnap) {
                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  final email = FirebaseAuth.instance.currentUser?.email?.trim().toLowerCase();
                  final pendingTransfers = (transferSnap.data ?? []).where((t) {
                    // Initiator cannot accept/reject their own transfer
                    if (t.initiatorId != null && t.initiatorId == uid) {
                      return false;
                    }
                    final isRecipient = (t.toUserId != null && t.toUserId == uid) ||
                        (email != null && email.isNotEmpty && t.toUserEmail.trim().toLowerCase() == email);
                    if (t.initiatorId != null && t.initiatorId == t.toUserId) {
                      return t.fromUserId == uid;
                    }
                    return isRecipient;
                  }).length;

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseAuth.instance.currentUser != null
                        ? FirebaseFirestore.instance
                            .collection('notifications')
                            .where(
                              Filter.or(
                                Filter('userId', isEqualTo: FirebaseAuth.instance.currentUser!.uid),
                                Filter('userEmail', isEqualTo: FirebaseAuth.instance.currentUser!.email?.toLowerCase() ?? ''),
                              ),
                            )
                            .snapshots()
                        : const Stream.empty(),
                    builder: (context, notifSnap) {
                      final unreadCount = (notifSnap.data?.docs
                                  .where((d) => d.data()['isUnread'] == true)
                                  .length ??
                              0) +
                          pendingTransfers;

                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.notifications_none, color: Colors.amber),
                            onPressed: () => _changeTab(3),
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  unreadCount > 9 ? '9+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
              IconButton(
                icon: Icon(Icons.account_circle_outlined, color: isDark ? Colors.white : Colors.black),
                onPressed: () => _changeTab(4),
              ),
              const SizedBox(width: 8),
            ],
          )
        : null,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          selectedItemColor: AppColors.accentBlue,
          unselectedItemColor: Colors.grey,
          currentIndex: _currentIndex,
          onTap: _changeTab,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'My Products'),
            BottomNavigationBarItem(icon: Icon(Icons.travel_explore_outlined), label: 'Explore'),
            BottomNavigationBarItem(icon: Icon(Icons.notifications_none), label: 'Alerts'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
