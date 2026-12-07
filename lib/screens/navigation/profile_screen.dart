import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/models/user_model.dart';
import 'package:garbage_collection_app/providers/app_settings_provider.dart';
import 'package:garbage_collection_app/providers/local_profile_provider.dart';
import 'package:garbage_collection_app/providers/location_provider.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? currentUser;
  bool isLoading = true;
  bool isEditing = false;
  bool isLoadingSubscription = false;
  bool subscriptionUnavailable = false;
  String? loadError;
  final _formKey = GlobalKey<FormState>();

  // Controllers for editing
  late TextEditingController fnameController;
  late TextEditingController lnameController;
  late TextEditingController phoneController;
  late TextEditingController addressController;

  @override
  void initState() {
    super.initState();
    fnameController = TextEditingController();
    lnameController = TextEditingController();
    phoneController = TextEditingController();
    addressController = TextEditingController();
    getUserDetails();
  }

  @override
  void dispose() {
    fnameController.dispose();
    lnameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  Future<void> getUserDetails() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
      loadError = null;
    });

    try {
      final profile = context.read<LocalProfileProvider>();
      await profile.load();

      if (!mounted) return;

      final authUser = LocalAuth.instance.currentUser;
      setState(() {
        currentUser = UserModel(
          email: authUser?.email,
          fname: profile.firstName,
          lname: profile.lastName,
          phoneNumber: profile.phoneNumber,
          address: profile.address,
        );
        isLoading = false;
        isLoadingSubscription = authUser != null;
        fnameController.text = profile.firstName;
        lnameController.text = profile.lastName;
        phoneController.text = profile.phoneNumber;
        addressController.text = profile.address;
      });
      if (authUser != null) _loadSubscription(authUser.uid);
    } catch (error) {
      debugPrint('Error loading local profile: $error');
      if (!mounted) return;
      setState(() {
        isLoading = false;
        loadError = 'Unable to load profile information stored on this device.';
      });
    }
  }

  Future<void> _loadSubscription(String uid) async {
    try {
      final snapshot = await LocalDatabase.instance
          .collection('users')
          .doc(uid)
          .get();
      if (!mounted) return;

      final subscription = snapshot.data()?['selectedSubscription'];
      setState(() {
        currentUser = UserModel(
          email: currentUser?.email,
          fname: currentUser?.fname ?? '',
          lname: currentUser?.lname ?? '',
          phoneNumber: currentUser?.phoneNumber,
          address: currentUser?.address,
          selectedSubscription: subscription is Map
              ? Map<String, dynamic>.from(subscription)
              : null,
        );
        isLoadingSubscription = false;
      });
    } catch (error) {
      debugPrint('Unable to load subscription details: $error');
      if (!mounted) return;
      setState(() {
        isLoadingSubscription = false;
        subscriptionUnavailable = true;
      });
    }
  }

  Future<void> updateUserProfile() async {
    if (_formKey.currentState?.validate() != true || currentUser == null) {
      return;
    }

    final profileProvider = context.read<LocalProfileProvider>();
    final locationProvider = context.read<LocationProvider>();

    try {
      await profileProvider.save(
        firstName: fnameController.text,
        lastName: lnameController.text,
        phoneNumber: phoneController.text,
        address: addressController.text,
      );
      await locationProvider.setAddress(addressController.text);

      if (!mounted) return;

      setState(() {
        currentUser = UserModel(
          email: currentUser?.email,
          fname: fnameController.text.trim(),
          lname: lnameController.text.trim(),
          phoneNumber: phoneController.text.trim(),
          address: addressController.text.trim(),
          selectedSubscription: currentUser?.selectedSubscription,
        );
        isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: AppColors.orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;

    try {
      await AccountService().logout();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to log out: $error')));
    }
  }

  String getSubscriptionStatus() {
    if (currentUser?.selectedSubscription == null) {
      return 'No Active Subscription';
    }

    final sub = currentUser!.selectedSubscription!;
    final startDate = (sub['subscriptionStartDate'] as Timestamp?)?.toDate();
    final duration = sub['duration'] as String?;

    if (startDate == null || duration == null) return 'No Active Subscription';

    final days = int.tryParse(duration.split(' ').first) ?? 0;
    final expiryDate = startDate.add(Duration(days: days));

    if (DateTime.now().isAfter(expiryDate)) {
      return 'Expired';
    } else {
      final remainingDays = expiryDate.difference(DateTime.now()).inDays;
      return '$remainingDays days remaining';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          "Profile",
          style: GoogleFonts.nunito(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout_rounded, color: AppColors.orange),
          ),
          if (!isLoading && currentUser != null && !isEditing)
            IconButton(
              onPressed: () {
                setState(() {
                  isEditing = true;
                  fnameController.text = currentUser!.fname;
                  lnameController.text = currentUser!.lname;
                  phoneController.text = currentUser!.phoneNumber ?? '';
                  addressController.text = currentUser!.address ?? '';
                });
              },
              icon: Icon(Icons.edit_outlined, color: AppColors.orange),
            ),
          if (isEditing)
            TextButton(
              onPressed: () {
                setState(() {
                  isEditing = false;
                  fnameController.text = currentUser!.fname;
                  lnameController.text = currentUser!.lname;
                  phoneController.text = currentUser!.phoneNumber ?? '';
                  addressController.text = currentUser!.address ?? '';
                });
              },
              child: Text(
                'Cancel',
                style: GoogleFonts.nunito(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: isLoading
          ? _buildShimmerLoading()
          : currentUser == null
          ? _buildProfileLoadError()
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  _buildLocalStorageNotice(),
                  const SizedBox(height: 16),
                  _buildProfileHeader(),
                  const SizedBox(height: 24),
                  _buildContactInfo(),
                  const SizedBox(height: 20),
                  _buildSubscriptionCard(),
                  const SizedBox(height: 20),
                  _buildSettingsCard(),
                  const SizedBox(height: 16),
                  if (isEditing) _buildSaveButton(),
                ],
              ),
            ),
    );
  }

  Widget _buildLocalStorageNotice() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.phone_android, color: colors.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your name, phone number, and address are saved only on this device. They are not uploaded to your account.',
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_off_outlined, size: 48, color: Colors.grey[500]),
            const SizedBox(height: 16),
            Text(
              loadError ?? 'Unable to load your profile.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 16, color: Colors.grey[800]),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: getUserDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.orange, AppColors.orange.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 3),
              borderRadius: BorderRadius.circular(60),
            ),
            child: const CircleAvatar(
              radius: 45,
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 50, color: AppColors.orange),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isEditing)
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: fnameController,
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'First Name',
                                  hintStyle: TextStyle(color: Colors.white70),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white54,
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(color: Colors.white),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: lnameController,
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Last Name',
                                  hintStyle: TextStyle(color: Colors.white70),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white54,
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(color: Colors.white),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    '${currentUser!.fname} ${currentUser!.lname}',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Member',
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        currentUser?.selectedSubscription != null
                            ? 'Premium'
                            : 'Free',
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactInfo() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Contact Information',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
          const Divider(height: 1),
          _buildContactTile(
            icon: Icons.email_outlined,
            label: 'Email',
            value: currentUser?.email ?? 'No email',
            isEditing: false,
          ),
          const Divider(height: 1),
          _buildContactTile(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: currentUser?.phoneNumber ?? 'No phone',
            isEditing: isEditing,
            controller: phoneController,
          ),
          const Divider(height: 1),
          _buildContactTile(
            icon: Icons.location_on_outlined,
            label: 'Collection address',
            value: currentUser?.address?.isNotEmpty == true
                ? currentUser!.address!
                : 'No address added',
            isEditing: isEditing,
            controller: addressController,
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required String label,
    required String value,
    required bool isEditing,
    TextEditingController? controller,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                isEditing && controller != null
                    ? TextFormField(
                        controller: controller,
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                        ),
                      )
                    : Text(
                        value,
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard() {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Text(
                  'Subscription',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: currentUser?.selectedSubscription != null
                        ? AppColors.orange.withValues(alpha: 0.1)
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    subscriptionUnavailable
                        ? 'Unavailable'
                        : currentUser?.selectedSubscription != null
                        ? 'Active'
                        : 'Inactive',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: subscriptionUnavailable
                          ? Colors.grey[600]
                          : currentUser?.selectedSubscription != null
                          ? AppColors.orange
                          : Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (isLoadingSubscription)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (subscriptionUnavailable)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Subscription details require an online account connection.',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (currentUser?.selectedSubscription != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.star, size: 20, color: AppColors.orange),
                      const SizedBox(width: 10),
                      Text(
                        currentUser!.selectedSubscription!['name'] ??
                            'Premium Plan',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.attach_money,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ZMW ${currentUser!.selectedSubscription!['price']?.toString() ?? '0'}',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: getSubscriptionStatus().contains('days')
                              ? AppColors.orange.withValues(alpha: 0.1)
                              : Colors.red[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          getSubscriptionStatus(),
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: getSubscriptionStatus().contains('days')
                                ? AppColors.orange
                                : Colors.red[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.subscriptions_outlined,
                      size: 40,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No active subscription',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Subscribe to unlock premium features',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard() {
    final settings = context.watch<AppSettingsProvider>();
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Settings',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
          const Divider(height: 1),
          Material(
            color: colors.surface,
            child: SwitchListTile(
              secondary: Icon(
                settings.isDarkMode
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                color: AppColors.orange,
              ),
              title: const Text('Dark mode'),
              subtitle: Text(settings.isDarkMode ? 'On' : 'Off'),
              value: settings.isDarkMode,
              onChanged: (enabled) =>
                  _updateSetting(() => settings.setDarkMode(enabled)),
            ),
          ),
          const Divider(height: 1),
          Material(
            color: colors.surface,
            child: SwitchListTile(
              secondary: const Icon(
                Icons.notifications_outlined,
                color: AppColors.orange,
              ),
              title: const Text('Pickup notifications'),
              subtitle: const Text('Save your reminder preference'),
              value: settings.pickupNotificationsEnabled,
              onChanged: (enabled) => _updateSetting(
                () => settings.setPickupNotificationsEnabled(enabled),
              ),
            ),
          ),
        ],
      ),
    );
  }


  Future<void> _updateSetting(Future<void> Function() update) async {
    try {
      await update();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save setting: $error')));
    }
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: updateUserProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: Text(
          'Save Changes',
          style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey[200]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Shimmer.fromColors(
            baseColor: Colors.grey[200]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Shimmer.fromColors(
            baseColor: Colors.grey[200]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
