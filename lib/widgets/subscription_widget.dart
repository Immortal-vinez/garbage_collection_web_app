import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/models/subscription_model.dart';
import 'package:garbage_collection_app/widgets/button_widget.dart';

class SubscriptionWidget extends StatefulWidget {
  const SubscriptionWidget({super.key});

  @override
  State<SubscriptionWidget> createState() => _SubscriptionWidgetState();
}

class _SubscriptionWidgetState extends State<SubscriptionWidget> {
  String? selectedSubId; // track selected subscription through the ids

  //detches the subscriptiion on ui build
  @override
  void initState() {
    super.initState();
    fetchSelectedSubscription();
  }

  // Fetch the currently selected subscription for the logged-in user
  Future<void> fetchSelectedSubscription() async {
    final userId = LocalAuth.instance.currentUser!.uid;

    try {
      final userDoc = await LocalDatabase.instance
          .collection('users')
          .doc(userId)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data != null && data['selectedSubscription'] != null) {
          setState(() {
            selectedSubId = data['selectedSubscription']['id'];
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching selected subscription: $e");
    }
  }

  // Save subscription to user's document
  Future<void> saveUserSubscription(SubscriptionModel subscription) async {
    final userId = LocalAuth.instance.currentUser!.uid;

    try {
      await LocalDatabase.instance.collection('users').doc(userId).update({
        'selectedSubscription': subscription.toMap()..['id'] = subscription.id,
        'subscriptionStartDate': FieldValue.serverTimestamp(),
      });
      setState(() {
        selectedSubId = subscription.id;
      });
    } catch (e) {
      debugPrint("Error saving subscription: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.03,
        vertical: 16,
      ),
      child: Container(
        width: double.infinity,
        height: screenHeight * 0.65,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream: LocalDatabase.instance
              .collection("subscriptions")
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text("No subscriptions available"));
            }

            final subsDocs = snapshot.data!.docs;

            return SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: 350,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: subsDocs.length,
                      itemBuilder: (context, index) {
                        final doc = subsDocs[index];
                        final subscription = SubscriptionModel.fromFirestore(
                          doc.data() as Map<String, dynamic>,
                          doc.id,
                        );

                        return GestureDetector(
                          onTap: () async {
                            await saveUserSubscription(subscription);
                          },
                          child: _subscriptionBuilder(
                            subscription: subscription,
                            isSelected: selectedSubId == subscription.id,
                          ),
                        );
                      },
                    ),
                  ),
                  //button
                  //Button for the ordering
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: ButtonWidget(
                      name: "Book",
                      onPressed: () {},
                      color: AppColors.darkGreyBackground,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // Subscription card builder
  Widget _subscriptionBuilder({
    required SubscriptionModel subscription,
    required bool isSelected,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isSelected ? AppColors.tealAccent : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Plan details
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subscription.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subscription.duration,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          // Price
          Text(
            "\$${subscription.price}",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}
