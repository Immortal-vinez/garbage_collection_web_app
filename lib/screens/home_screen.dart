import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/providers/local_profile_provider.dart';
import 'package:garbage_collection_app/services/pick_up_service.dart';
import 'package:garbage_collection_app/widgets/history/pickup_history.dart';
import 'package:garbage_collection_app/widgets/location_widgets/user_location_widget.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pick_up_day_card.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pickup_schedule_dialog.dart';
import 'package:garbage_collection_app/screens/subscription/subscription_setup_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String userName = "User";
  bool isLoadingUserName = true;

  String nextPickupText = 'No pickup scheduled yet';
  String paymentDueText = 'Not tracked';
  String subscriptionText = 'Checking plan';
  Map<String, dynamic>? nextPickup;
  Map<String, dynamic>? subscription;
  String? subscriptionRequestStatus;
  DateTime? subscriptionStartDate;
  String? subscriptionLoadError;
  int totalPickups = 0;
  int completedPickups = 0;
  int scheduledPickups = 0;
  int cancelledPickups = 0;
  bool isLoadingSummary = true;
  final PickUpService _pickupService = PickUpService();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _fetchPickupSummary();
    _fetchSubscription();
  }

  Future<void> _fetchPickupSummary() async {
    final currentUser = LocalAuth.instance.currentUser;
    if (currentUser == null) {
      if (!mounted) return;
      setState(() {
        isLoadingSummary = false;
      });
      return;
    }

    try {
      final snapshot = await LocalDatabase.instance
          .collection('pickups')
          .where('userId', isEqualTo: currentUser.uid)
          .get();

      if (!mounted) return;

      final docs = snapshot.docs;
      final scheduledPickup = docs
          .where(
            (doc) => [
              'scheduled',
              'in_progress',
            ].contains(doc.data()['status'] ?? ''),
          )
          .toList();

      final completed = docs.where(
        (doc) => (doc.data()['status'] ?? '') == 'completed',
      );
      final cancelled = docs.where(
        (doc) => (doc.data()['status'] ?? '') == 'cancelled',
      );

      scheduledPickup.sort((a, b) {
        final aDate = a.data()['date'];
        final bDate = b.data()['date'];
        final aTime = aDate is Timestamp
            ? aDate.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = bDate is Timestamp
            ? bDate.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);
        return aTime.compareTo(bTime);
      });
      final upcomingDoc = scheduledPickup.isNotEmpty
          ? scheduledPickup.first
          : null;

      if (upcomingDoc != null) {
        final pickupData = upcomingDoc.data();
        final rawDate = pickupData['date'];
        final dateString = rawDate is Timestamp
            ? _formatDate(rawDate.toDate())
            : 'Awaiting date';

        final timeFrame = pickupData['timeFrame'] ?? 'Flexible time';
        nextPickupText = '$dateString • $timeFrame';
        nextPickup = {...pickupData, 'id': upcomingDoc.id};
      } else {
        nextPickupText = 'No pickup scheduled yet';
        nextPickup = null;
      }

      totalPickups = docs.length;
      completedPickups = completed.length;
      scheduledPickups = scheduledPickup.length;
      cancelledPickups = cancelled.length;

      setState(() {
        isLoadingSummary = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        nextPickupText = 'No pickup scheduled yet';
        paymentDueText = 'Not tracked';
        isLoadingSummary = false;
      });
    }
  }

  Future<void> _fetchSubscription() async {
    final user = LocalAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() => subscriptionText = 'Sign in to view');
      return;
    }

    try {
      final snapshot = await LocalDatabase.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!mounted) return;

      final data = snapshot.data();
      final rawSubscription = data?['selectedSubscription'];
      final rawStartDate = data?['subscriptionStartDate'];
      final requests = await LocalDatabase.instance
          .collection('subscription_requests')
          .where('userId', isEqualTo: user.uid)
          .orderBy('submittedAt', descending: true)
          .limit(1)
          .get();
      final latestRequest = requests.docs.isEmpty
          ? null
          : requests.docs.first.data();
      subscription = rawSubscription is Map
          ? Map<String, dynamic>.from(rawSubscription)
          : null;
      subscriptionRequestStatus = latestRequest?['status'] as String?;
      subscriptionStartDate = rawStartDate is Timestamp
          ? rawStartDate.toDate()
          : null;
      subscriptionText = subscription != null
          ? subscription!['name'] as String? ?? 'Active plan'
          : subscriptionRequestStatus == 'pending'
          ? 'Approval pending'
          : subscriptionRequestStatus == 'rejected'
          ? 'Request declined'
          : 'No active subscription';
      setState(() {});
    } catch (error) {
      debugPrint('Unable to load subscription summary: $error');
      if (!mounted) return;
      subscriptionLoadError =
          'Subscription details could not be loaded. Check your connection or account access.';
      setState(() => subscriptionText = 'Unavailable');
    }
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

  double? _asAmount(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value');

  void _showSummaryDetails({
    required String title,
    required IconData icon,
    required String description,
    required List<(String, String)> details,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: AppColors.primaryGreen, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.nunito(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: GoogleFonts.nunito(
                    color: colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                ...details.map(
                  (detail) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 115,
                          child: Text(
                            detail.$1,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            detail.$2,
                            style: GoogleFonts.nunito(color: colors.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showNextPickupDetails() {
    final pickup = nextPickup;
    if (pickup == null) {
      _showSummaryDetails(
        title: 'Next Pickup',
        icon: Icons.calendar_today_rounded,
        description: 'There is no scheduled pickup on your account.',
        details: const [],
      );
      return;
    }

    final rawDate = pickup['date'];
    final date = rawDate is Timestamp ? rawDate.toDate() : null;
    _showSummaryDetails(
      title: 'Next Pickup',
      icon: Icons.calendar_today_rounded,
      description: 'Details for your next scheduled collection.',
      details: [
        ('Date', date == null ? 'Awaiting confirmation' : _formatDate(date)),
        ('Time', '${pickup['timeFrame'] ?? 'Not specified'}'),
        ('Waste type', '${pickup['wasteType'] ?? 'Not specified'}'),
        ('Quantity', '${pickup['quantity'] ?? 'Not specified'}'),
        ('Address', '${pickup['address'] ?? 'Not specified'}'),
        if (pickup['price'] != null)
          (
            'Estimated cost',
            'ZMW ${_asAmount(pickup['price'])?.toStringAsFixed(2) ?? pickup['price']}',
          ),
        if (pickup['notes'] is String &&
            (pickup['notes'] as String).trim().isNotEmpty)
          ('Notes', pickup['notes'] as String),
        ('Status', '${pickup['status'] ?? 'scheduled'}'),
      ],
    );
  }

  void _showSubscriptionDetails() {
    final activeSubscription = subscription;
    if (subscriptionLoadError != null) {
      _showSummaryDetails(
        title: 'Subscription',
        icon: Icons.subscriptions_rounded,
        description: subscriptionLoadError!,
        details: const [],
      );
      return;
    }

    if (activeSubscription == null) {
      _showSummaryDetails(
        title: 'Subscription',
        icon: Icons.subscriptions_rounded,
        description: subscriptionRequestStatus == 'pending'
            ? 'Your subscription request is awaiting administrator approval. A collection schedule will be assigned based on your service area.'
            : subscriptionRequestStatus == 'rejected'
            ? 'Your last subscription request was declined. You can submit a new request.'
            : 'No active subscription is linked to your account.',
        details: const [],
      );
      return;
    }

    final price = _asAmount(activeSubscription['price']);
    final duration = activeSubscription['duration'];
    _showSummaryDetails(
      title: 'Subscription',
      icon: Icons.subscriptions_rounded,
      description: 'Your current subscription plan.',
      details: [
        ('Plan', '${activeSubscription['name'] ?? 'Active plan'}'),
        if (price != null) ('Price', 'ZMW ${price.toStringAsFixed(2)}'),
        if (duration != null) ('Duration', '$duration'),
        (
          'Start date',
          subscriptionStartDate == null
              ? 'Not recorded'
              : _formatDate(subscriptionStartDate!),
        ),
      ],
    );
  }

  void _showPaymentDetails() {
    _showSummaryDetails(
      title: 'Payment Due',
      icon: Icons.payment_rounded,
      description:
          'Payment status is not tracked in the app yet. Pickup prices are estimates and do not confirm whether a payment is due or has been paid.',
      details: [
        ('Status', 'Not available'),
        if (nextPickup != null && _asAmount(nextPickup!['price']) != null)
          (
            'Next pickup estimate',
            'ZMW ${_asAmount(nextPickup!['price'])!.toStringAsFixed(2)}',
          ),
      ],
    );
  }

  void _showTotalPickupsDetails() {
    _showSummaryDetails(
      title: 'Total Pickups',
      icon: Icons.recycling_rounded,
      description: 'Pickup requests recorded on your account.',
      details: [
        ('All requests', '$totalPickups'),
        ('Completed', '$completedPickups'),
        ('Scheduled', '$scheduledPickups'),
        ('Cancelled', '$cancelledPickups'),
      ],
    );
  }

  Future<void> _fetchUserData() async {
    final currentUserAuth = LocalAuth.instance.currentUser;

    if (currentUserAuth == null) {
      if (!mounted) return;
      setState(() {
        userName = "User";
        isLoadingUserName = false;
      });
      return;
    }

    try {
      final userDoc = await LocalDatabase.instance
          .collection('users')
          .doc(currentUserAuth.uid)
          .get();

      if (!mounted) return;

      // ignore: unnecessary_cast
      final data = userDoc.data() as Map<String, dynamic>?;
      final firstName = data?['fname'];

      setState(() {
        userName = firstName is String && firstName.trim().isNotEmpty
            ? firstName.trim()
            : 'User';
        isLoadingUserName = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        userName = "User";
        isLoadingUserName = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final colors = Theme.of(context).colorScheme;
    final localProfile = context.watch<LocalProfileProvider>();

    final profileName = localProfile.firstName.trim();
    final greetingName = profileName.isNotEmpty ? profileName : userName.trim();
    final displayName = greetingName.isEmpty
        ? 'User'
        : '${greetingName[0].toUpperCase()}${greetingName.substring(1)}';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 600 ? 24.0 : 16.0;

            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: horizontalPadding,
                right: horizontalPadding,
                top: 16,
                bottom: 32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopHeader(),
                      const SizedBox(height: 18),

                      isLoadingUserName
                          ? Shimmer.fromColors(
                              baseColor: Colors.grey[200]!,
                              highlightColor: Colors.grey[100]!,
                              child: Container(
                                width: 220,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            )
                          : Text(
                              'Hello, $displayName 👋',
                              style: GoogleFonts.nunito(
                                fontSize: isWide ? 30 : 26,
                                fontWeight: FontWeight.w800,
                                color: colors.onSurface,
                              ),
                            ),
                      const SizedBox(height: 4),
                      Text(
                        'Welcome to Cabbage Recycle Services',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Together, we keep Ndola clean, green and healthy.',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 22),

                      _buildSummaryCards(isWide: isWide),
                      const SizedBox(height: 24),

                      _buildRequestPickupCard(),
                      const SizedBox(height: 24),

                      _buildLocationCard(),
                      const SizedBox(height: 24),

                      _buildSubscriptionCard(),
                      const SizedBox(height: 24),

                      _buildUpcomingPickupSection(),
                      const SizedBox(height: 24),

                      _buildRecentHistorySection(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primaryGreen,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cabbage Recycle Services',
                style: GoogleFonts.nunito(
                  color: AppColors.darkGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              Text(
                'Customer Portal',
                style: GoogleFonts.nunito(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.darkGreen,
              ),
            ),
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.accentOrange,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text(
                    '2',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCards({required bool isWide}) {
    final cards = [
      _SummaryCard(
        title: 'Next Pickup',
        primaryValue: nextPickupText,
        subtitle: 'Scheduled pickup',
        icon: Icons.calendar_today_rounded,
        accent: AppColors.softGreen,
        tint: AppColors.primaryGreen,
        onTap: _showNextPickupDetails,
      ),
      _SummaryCard(
        title: 'Payment Due',
        primaryValue: paymentDueText,
        subtitle: 'Balance status',
        icon: Icons.payment_rounded,
        accent: AppColors.softOrange,
        tint: AppColors.accentOrange,
        onTap: _showPaymentDetails,
      ),
      _SummaryCard(
        title: 'Subscription',
        primaryValue: subscriptionText,
        subtitle: 'Active plan',
        icon: Icons.subscriptions_rounded,
        accent: AppColors.softGreen,
        tint: AppColors.darkGreen,
        onTap: _showSubscriptionDetails,
      ),
      _SummaryCard(
        title: 'Total Pickups',
        primaryValue: totalPickups.toString(),
        subtitle: 'All pickup requests',
        icon: Icons.recycling_rounded,
        accent: AppColors.softGreen,
        tint: AppColors.primaryGreen,
        onTap: _showTotalPickupsDetails,
      ),
    ];

    if (isWide) {
      return GridView.count(
        shrinkWrap: true,
        crossAxisCount: 4,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.7,
        children: cards,
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: cards.map((card) => SizedBox(width: 160, child: card)).toList(),
    );
  }

  Widget _buildRequestPickupCard() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.softGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.local_shipping_rounded,
              color: AppColors.primaryGreen,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Request a Pickup',
                  style: GoogleFonts.nunito(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Schedule a new waste collection at your convenience.',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: _openPickupScheduleDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Request a Pickup',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPickupScheduleDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => PickUpScheduleDialog(
        pickupService: _pickupService,
        onSuccess: () {
          _fetchPickupSummary();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pickup scheduled successfully!')),
          );
        },
      ),
    );
  }

  Widget _buildLocationCard() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.softGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: AppColors.primaryGreen,
              size: 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Collection Location',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                const UserLocationWidget(),
                const SizedBox(height: 8),
                Text(
                  'Ndola • Waste collection service area',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {},
            child: Text(
              'Change',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AppColors.darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard() {
    final colors = Theme.of(context).colorScheme;
    final hasActiveSubscription = subscription != null;
    final isRequestPending = subscriptionRequestStatus == 'pending';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.softGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.primaryGreen,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasActiveSubscription
                      ? 'Collection schedule assigned'
                      : isRequestPending
                      ? 'Subscription request pending'
                      : 'Request a subscription',
                  style: GoogleFonts.nunito(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasActiveSubscription
                      ? subscriptionText
                      : isRequestPending
                      ? 'An administrator will review your request and assign your area schedule.'
                      : 'Choose a plan. The administrator will assign your collection day based on your service area.',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: () async {
              if (hasActiveSubscription || isRequestPending) return;
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => const SubscriptionSetupScreen(),
                ),
              );
              if (result == true) {
                await _fetchSubscription();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Subscription request sent for approval.'),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              hasActiveSubscription
                  ? 'Active'
                  : isRequestPending
                  ? 'Pending'
                  : 'Request',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingPickupSection() {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upcoming Pickup',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const PickUpDayCard(),
        ),
      ],
    );
  }

  Widget _buildRecentHistorySection() {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Pickup History',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: colors.onSurface,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                'View All',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(height: 280, child: PickupHistory()),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String primaryValue;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color tint;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: tint, size: 18),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AppColors.mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                primaryValue,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
