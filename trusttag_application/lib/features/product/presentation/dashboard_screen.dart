import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:trusttag_application/features/ownership/models/transfer_model.dart';
import 'package:trusttag_application/features/ownership/services/transfer_service.dart';
import 'package:trusttag_application/features/product/services/product_service.dart';
import 'package:trusttag_application/resource/resource.dart';
import 'package:trusttag_application/widgets/fade_in_slide.dart';
import 'package:trusttag_application/widgets/animated_pressable.dart';
import 'package:trusttag_application/features/product/presentation/register_product_screen.dart';
import 'package:trusttag_application/features/product/presentation/product_passport_screen.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onViewAllTap;
  final VoidCallback? onAlertsTap;
  final VoidCallback? onProfileTap;

  const DashboardScreen({
    super.key,
    this.onViewAllTap,
    this.onAlertsTap,
    this.onProfileTap,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkSurface : Colors.white;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppLayout.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Banner
          FadeInSlide(
            delay: 0.1,
            child: RepaintBoundary(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppColors.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppLayout.cardRadius + 4),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2962FF).withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${FirebaseAuth.instance.currentUser?.displayName?.split(' ').first ?? 'there'} 👋',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Manage and verify your digital\nproduct passports with ease.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Live Search Bar
          FadeInSlide(
            delay: 0.2,
            child: Container(
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(AppLayout.cardRadius - 4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  hintText: 'Search your products...',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.blueAccent,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            size: 20,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                ),
              ),
            ),
          ),
          // Dynamic Content: Live Search Results OR Quick Actions + Overview + Recent Activities
          StreamBuilder<List<Product>>(
            stream: ProductService().getMyProductsStream(),
            builder: (context, snapshot) {
              final products = snapshot.data ?? [];

              // If searching, display matching products directly
              if (_searchQuery.isNotEmpty) {
                final query = _searchQuery.toLowerCase();
                final filtered = products.where((p) {
                  return p.name.toLowerCase().contains(query) ||
                      p.model.toLowerCase().contains(query) ||
                      p.brand.toLowerCase().contains(query) ||
                      p.category.toLowerCase().contains(query) ||
                      p.serialNumber.toLowerCase().contains(query);
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    FadeInSlide(
                      delay: 0.3,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Search Results',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A237E),
                            ),
                          ),
                          Text(
                            '${filtered.length} found',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isNotEmpty)
                      ...filtered.map(
                        (product) => Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _buildActivityItem(context, product),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.05),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off,
                              size: 48,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No products match "$_searchQuery"',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Try searching by brand, model, or category.',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              }

              // Normal Dashboard View (Search query is empty)
              final registeredCount = products.length.toString();
              final verifiedCount = products
                  .where((p) => p.status.toLowerCase() == 'verified')
                  .length
                  .toString();

              return StreamBuilder<List<TransferRequest>>(
                stream: TransferService().getUserPendingTransfersStream(),
                builder: (context, transferSnapshot) {
                  final pendingTransfers = transferSnapshot.data ?? [];
                  final pendingCount = pendingTransfers.length.toString();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 28),
                      Text(
                        'Quick Actions',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1A237E),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeInSlide(
                        delay: 0.3,
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildActionCard(
                                context: context,
                                icon: Icons.add_circle_outline,
                                title: 'Add Product',
                                subtitle: 'Register New',
                                color: const Color(0xFFE3F2FD),
                                iconColor: Colors.blue,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const RegisterProductScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildActionCard(
                                context: context,
                                icon: Icons.inventory_2_outlined,
                                title: 'My Products',
                                subtitle: 'View All',
                                color: const Color(0xFFF3E5F5),
                                iconColor: Colors.purple,
                                onTap: widget.onViewAllTap,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'System Overview',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1A237E),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeInSlide(
                        delay: 0.4,
                        child: Row(
                          children: [
                            _buildOverviewCard(
                              context,
                              registeredCount,
                              'Registered',
                              Icons.inventory_2_outlined,
                              const Color(0xFFE8EAF6),
                              const Color(0xFF3F51B5),
                              onTap: widget.onViewAllTap,
                            ),
                            const SizedBox(width: 12),
                            _buildOverviewCard(
                              context,
                              verifiedCount,
                              'Verified',
                              Icons.verified_outlined,
                              const Color(0xFFE8F5E9),
                              const Color(0xFF4CAF50),
                              onTap: widget.onViewAllTap,
                            ),
                            const SizedBox(width: 12),
                            _buildOverviewCard(
                              context,
                              pendingCount,
                              'Requests',
                              Icons.swap_horiz_outlined,
                              const Color(0xFFFFFDE7),
                              const Color(0xFFFBC02D),
                              onTap: widget.onAlertsTap,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      FadeInSlide(
                        delay: 0.5,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Recent Activities',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1A237E),
                              ),
                            ),
                            if (products.isNotEmpty)
                              TextButton(
                                onPressed: widget.onViewAllTap,
                                child: const Text(
                                  'See All',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Recent Activities List (Real live Firestore products)
                      if (products.isNotEmpty)
                        ...products
                            .take(3)
                            .map(
                              (product) => Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildActivityItem(context, product),
                              ),
                            )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.05),
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 36,
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No products registered yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Register your devices to generate real verified digital passports.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const RegisterProductScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text(
                                  'Register Product',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentBlue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color iconColor,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(AppLayout.cardRadius),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? color.withValues(alpha: 0.1) : color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewCard(
    BuildContext context,
    String count,
    String label,
    IconData icon,
    Color bgColor,
    Color textColor, {
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: AnimatedPressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          decoration: BoxDecoration(
            color: isDark ? bgColor.withValues(alpha: 0.1) : bgColor,
            borderRadius: BorderRadius.circular(AppLayout.cardRadius),
            boxShadow: [
              BoxShadow(
                color: textColor.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? textColor.withValues(alpha: 0.2)
                      : textColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isDark ? Colors.white70 : textColor,
                  size: 20,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                count,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : textColor,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white70 : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(BuildContext context, Product product) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedPressable(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductPassportScreen(
              productName: product.name,
              model: product.model,
              assetPath: product.assetPath,
              product: product,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(AppLayout.cardRadius - 2),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        ),
        child: Row(
          children: [
            Hero(
              tag: 'product-${product.id ?? product.name}',
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.all(3.0),
                    child:
                        (product.imageBase64 != null &&
                            product.imageBase64!.isNotEmpty)
                        ? Image.memory(
                            base64Decode(product.imageBase64!),
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                Image.asset(product.assetPath, fit: BoxFit.contain),
                          )
                        : Image.asset(
                            product.assetPath,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: Colors.grey.shade100,
                                  child: const Icon(
                                    Icons.image,
                                    color: Colors.grey,
                                  ),
                                ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.model,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: product.statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                product.status,
                style: TextStyle(
                  color: product.statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
