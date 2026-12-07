// import 'package:garbage_collection_app/data/local_db.dart';
// import 'package:garbage_collection_app/data/local_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:garbage_collection_app/constants/app_colors.dart';
// import 'package:garbage_collection_app/services/pick_up_service.dart';
// import 'package:intl/intl.dart';
// import 'package:shimmer/shimmer.dart';

// class PickUpDayCard extends StatefulWidget {
//   const PickUpDayCard({super.key});

//   @override
//   State<PickUpDayCard> createState() => _PickUpDayCardState();
// }

// class _PickUpDayCardState extends State<PickUpDayCard> {
//   final LocalAuth _auth = LocalAuth.instance;
//   final LocalDatabase _firestore = LocalDatabase.instance;
//   late ScaffoldMessengerState _scaffoldMessenger;
//   bool _isLoading = false;
//   final pickupService = PickUpService();

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     _scaffoldMessenger = ScaffoldMessenger.of(context);
//   }

//   String _calculateDaysRemaining(DateTime pickupDate) {
//     final now = DateTime.now();
//     final difference = pickupDate.difference(now).inDays;
//     if (difference < 0) return 'Passed';
//     if (difference == 0) return 'Today';
//     if (difference == 1) return 'Tomorrow';
//     return '$difference days';
//   }

//   double _calculatePrice(String? wasteType, int? quantity) {
//     if (wasteType == null || quantity == null || quantity <= 0) return 0.0;
//     const pricePerBag = {'General': 5.0, 'Recyclable': 3.0, 'Organic': 7.0};
//     return (pricePerBag[wasteType] ?? 0.0) * quantity;
//   }

//   Future<void> _showScheduleDialog(BuildContext parentContext) async {
//     final user = _auth.currentUser;
//     if (user == null) {
//       _scaffoldMessenger.showSnackBar(
//         const SnackBar(content: Text('Please log in to schedule a pickup.')),
//       );
//       return;
//     }

//     await showDialog(
//       context: parentContext,
//       builder: (dialogContext) {
//         DateTime? selectedDate;
//         TimeOfDay? selectedTime;
//         String? address;
//         String? wasteType;
//         int? quantity;
//         String? notes;
//         bool dialogLoading = false;
//         final addressController = TextEditingController();
//         final quantityController = TextEditingController();
//         final notesController = TextEditingController();

//         return StatefulBuilder(
//           builder: (dialogContext, setDialogState) {
//             final price = _calculatePrice(wasteType, quantity);

//             return AlertDialog(
//               title: const Text("Schedule a Pickup"),
//               content: SingleChildScrollView(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     ElevatedButton(
//                       onPressed: () async {
//                         final picked = await showDatePicker(
//                           context: dialogContext,
//                           initialDate: DateTime.now().add(
//                             const Duration(days: 1),
//                           ),
//                           firstDate: DateTime.now(),
//                           lastDate: DateTime.now().add(
//                             const Duration(days: 30),
//                           ),
//                         );
//                         if (picked != null) {
//                           setDialogState(() => selectedDate = picked);
//                         }
//                       },
//                       child: Text(
//                         selectedDate == null
//                             ? "Select Date"
//                             : "Date: ${DateFormat('MMM dd, yyyy').format(selectedDate!)}",
//                       ),
//                     ),
//                     const SizedBox(height: 10),
//                     ElevatedButton(
//                       onPressed: () async {
//                         final picked = await showTimePicker(
//                           context: dialogContext,
//                           initialTime: TimeOfDay.now(),
//                         );
//                         if (picked != null) {
//                           setDialogState(() => selectedTime = picked);
//                         }
//                       },
//                       child: Text(
//                         selectedTime == null
//                             ? "Select Time"
//                             : "Time: ${selectedTime!.format(dialogContext)}",
//                       ),
//                     ),
//                     const SizedBox(height: 10),
//                     TextField(
//                       controller: addressController,
//                       decoration: const InputDecoration(
//                         labelText: 'Address',
//                         border: OutlineInputBorder(),
//                       ),
//                       onChanged: (value) {
//                         setDialogState(
//                           () => address = value.trim().isEmpty ? null : value,
//                         );
//                       },
//                     ),
//                     const SizedBox(height: 10),
//                     DropdownButtonFormField<String>(
//                       value: wasteType,
//                       hint: const Text("Select Waste Type"),
//                       items: const [
//                         DropdownMenuItem(
//                           value: 'General',
//                           child: Text('General Waste'),
//                         ),
//                         DropdownMenuItem(
//                           value: 'Recyclable',
//                           child: Text('Recyclable'),
//                         ),
//                         DropdownMenuItem(
//                           value: 'Organic',
//                           child: Text('Organic Waste'),
//                         ),
//                       ],
//                       onChanged: (value) {
//                         setDialogState(() => wasteType = value);
//                       },
//                       decoration: const InputDecoration(
//                         border: OutlineInputBorder(),
//                       ),
//                     ),
//                     const SizedBox(height: 10),
//                     TextField(
//                       controller: quantityController,
//                       decoration: const InputDecoration(
//                         labelText: 'Quantity (bags)',
//                         border: OutlineInputBorder(),
//                       ),
//                       keyboardType: TextInputType.number,
//                       onChanged: (value) {
//                         setDialogState(
//                           () => quantity = int.tryParse(value) ?? 0,
//                         );
//                       },
//                     ),
//                     const SizedBox(height: 10),
//                     TextField(
//                       controller: notesController,
//                       decoration: const InputDecoration(
//                         labelText: 'Notes (optional)',
//                         border: OutlineInputBorder(),
//                       ),
//                       onChanged: (value) {
//                         setDialogState(
//                           () => notes = value.trim().isEmpty ? null : value,
//                         );
//                       },
//                     ),
//                     const SizedBox(height: 10),
//                     Text(
//                       'Estimated Price: \$${price.toStringAsFixed(2)}',
//                       style: const TextStyle(fontWeight: FontWeight.bold),
//                     ),
//                   ],
//                 ),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () => Navigator.pop(dialogContext),
//                   child: const Text("Cancel"),
//                 ),
//                 ElevatedButton(
//                   onPressed:
//                       selectedDate != null &&
//                           selectedTime != null &&
//                           address != null &&
//                           address!.isNotEmpty &&
//                           wasteType != null &&
//                           quantity != null &&
//                           quantity! > 0 &&
//                           !dialogLoading
//                       ? () async {
//                           setDialogState(() => dialogLoading = true);
//                           setState(() => _isLoading = true);
//                           try {
//                             final combinedDateTime = DateTime(
//                               selectedDate!.year,
//                               selectedDate!.month,
//                               selectedDate!.day,
//                               selectedTime!.hour,
//                               selectedTime!.minute,
//                             );

//                             await pickupService.schedulePickup(
//                               date: combinedDateTime,
//                               timeFrame: selectedTime!.format(dialogContext),
//                               address: address!,
//                               wasteType: wasteType!,
//                               quantity: quantity!,
//                               price: price,
//                               notes: notes,
//                             );

//                             if (mounted) {
//                               Navigator.pop(dialogContext);
//                               _scaffoldMessenger.showSnackBar(
//                                 const SnackBar(
//                                   content: Text(
//                                     'Pickup scheduled successfully!',
//                                   ),
//                                 ),
//                               );
//                             }
//                           } catch (e) {
//                             if (mounted) {
//                               _scaffoldMessenger.showSnackBar(
//                                 SnackBar(
//                                   content: Text('Error scheduling pickup: $e'),
//                                 ),
//                               );
//                             }
//                           }
//                           if (mounted) {
//                             setDialogState(() => dialogLoading = false);
//                             setState(() => _isLoading = false);
//                           }
//                         }
//                       : null,
//                   child: dialogLoading
//                       ? const SizedBox(
//                           width: 20,
//                           height: 20,
//                           child: CircularProgressIndicator(strokeWidth: 2),
//                         )
//                       : const Text("Confirm"),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final user = _auth.currentUser;
//     if (user == null) {
//       return const Center(
//         child: Text(
//           'Please log in to view pickups.',
//           style: TextStyle(fontSize: 16, color: Colors.black87),
//         ),
//       );
//     }

//     return StreamBuilder<QuerySnapshot>(
//       stream: _firestore
//           .collection('pickups')
//           .where('userId', isEqualTo: user.uid)
//           .where('status', isEqualTo: 'scheduled')
//           .limit(1)
//           .snapshots(),
//       builder: (context, snapshot) {
//         if (snapshot.hasError) {
//           return _buildErrorCard();
//         }

//         if (snapshot.connectionState == ConnectionState.waiting) {
//           return _buildShimmerCard();
//         }

//         if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//           return _buildEmptyCard(context);
//         }

//         final pickup = snapshot.data!.docs.first.data() as Map<String, dynamic>;
//         final pickupId = snapshot.data!.docs.first.id;
//         final pickupDate = (pickup['date'] as Timestamp?)?.toDate();
//         final address = pickup['address'] as String? ?? 'No address';
//         final timeFrame = pickup['timeFrame'] as String? ?? 'Not specified';
//         final wasteType = pickup['wasteType'] as String? ?? 'Not specified';
//         final quantity = (pickup['quantity'] as num?)?.toInt() ?? 0;
//         final price = (pickup['price'] as num?)?.toDouble() ?? 0.0;
//         final notes = pickup['notes'] as String? ?? 'No notes';

//         if (pickupDate == null) return _buildInvalidCard();

//         return _buildPickupCard(
//           pickupId,
//           pickupDate,
//           address,
//           timeFrame,
//           wasteType,
//           quantity,
//           notes,
//           price,
//         );
//       },
//     );
//   }

//   Widget _buildErrorCard() => Container(
//     width: double.infinity,
//     height: 250,
//     decoration: const BoxDecoration(
//       borderRadius: BorderRadius.all(Radius.circular(14)),
//       color: AppColors.green,
//     ),
//     child: const Center(
//       child: Text(
//         'Error loading pickup data. Please try again later.',
//         style: TextStyle(color: Colors.white, fontSize: 16),
//         textAlign: TextAlign.center,
//       ),
//     ),
//   );

//   Widget _buildShimmerCard() => Container(
//     width: double.infinity,
//     height: 250,
//     decoration: const BoxDecoration(
//       borderRadius: BorderRadius.all(Radius.circular(14)),
//       color: AppColors.green,
//     ),
//     child: Padding(
//       padding: const EdgeInsets.all(16.0),
//       child: Shimmer.fromColors(
//         baseColor: Colors.grey[300]!.withOpacity(0.3),
//         highlightColor: Colors.grey[100]!.withOpacity(0.1),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Container(width: 200, height: 20, color: Colors.white),
//             const SizedBox(height: 10),
//             Container(width: 150, height: 16, color: Colors.white),
//             const SizedBox(height: 8),
//             Container(width: 120, height: 16, color: Colors.white),
//             const SizedBox(height: 8),
//             Container(width: 180, height: 16, color: Colors.white),
//             const SizedBox(height: 8),
//             Container(width: 100, height: 16, color: Colors.white),
//             const Spacer(),
//             Align(
//               alignment: Alignment.bottomRight,
//               child: Container(width: 100, height: 36, color: Colors.white),
//             ),
//           ],
//         ),
//       ),
//     ),
//   );

//   Widget _buildEmptyCard(BuildContext context) => Container(
//     width: double.infinity,
//     height: 250,
//     decoration: const BoxDecoration(
//       borderRadius: BorderRadius.all(Radius.circular(14)),
//       color: AppColors.green,
//     ),
//     child: Center(
//       child: ElevatedButton.icon(
//         onPressed: _isLoading ? null : () => _showScheduleDialog(context),
//         icon: const Icon(Icons.add),
//         label: _isLoading
//             ? SizedBox(
//                 width: 20,
//                 height: 20,
//                 child: Shimmer.fromColors(
//                   baseColor: Colors.grey[300]!,
//                   highlightColor: Colors.grey[100]!,
//                   child: Container(width: 100, height: 200),
//                 ),
//               )
//             : const Text("Schedule Pickup"),
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.white,
//           foregroundColor: AppColors.green,
//         ),
//       ),
//     ),
//   );

//   Widget _buildInvalidCard() => Container(
//     width: double.infinity,
//     height: 250,
//     decoration: const BoxDecoration(
//       borderRadius: BorderRadius.all(Radius.circular(14)),
//       color: AppColors.green,
//     ),
//     child: const Center(
//       child: Text(
//         'Invalid pickup data.',
//         style: TextStyle(color: Colors.white, fontSize: 16),
//       ),
//     ),
//   );

//   Widget _buildPickupCard(
//     String pickupId,
//     DateTime pickupDate,
//     String address,
//     String timeFrame,
//     String wasteType,
//     int quantity,
//     String notes,
//     double price,
//   ) => Container(
//     width: double.infinity,
//     height: 290,
//     decoration: const BoxDecoration(
//       borderRadius: BorderRadius.all(Radius.circular(14)),
//       color: AppColors.green,
//     ),
//     child: Padding(
//       padding: const EdgeInsets.all(16.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             "Next Scheduled Pickup",
//             style: TextStyle(
//               color: Colors.white,
//               fontSize: 20,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//           const SizedBox(height: 10),
//           Text(
//             "📅 Date: ${DateFormat('MMM dd, yyyy').format(pickupDate)}",
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//           ),
//           Text(
//             "🕓 Time: $timeFrame",
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//           ),
//           Text(
//             "📍 Address: $address",
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//           ),
//           Text(
//             "🗑️ Waste Type: $wasteType",
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//           ),
//           Text(
//             "📦 Quantity: $quantity bag${quantity == 1 ? '' : 's'}",
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//           ),
//           Text(
//             "📝 Notes: $notes",
//             style: const TextStyle(color: Colors.white, fontSize: 16),
//           ),
//           Text(
//             "⏳ ${_calculateDaysRemaining(pickupDate)}",
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 16,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//           Text(
//             "💰 Price: ZmW ${price.toStringAsFixed(2)}",
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 16,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//           const Spacer(),
//           Align(
//             alignment: Alignment.bottomRight,
//             child: ElevatedButton(
//               onPressed: _isLoading
//                   ? null
//                   : () async {
//                       setState(() => _isLoading = true);
//                       try {
//                         await _firestore
//                             .collection('pickups')
//                             .doc(pickupId)
//                             .update({'status': 'cancelled'});
//                         if (mounted) {
//                           _scaffoldMessenger.showSnackBar(
//                             const SnackBar(
//                               content: Text('Pickup cancelled successfully.'),
//                             ),
//                           );
//                         }
//                       } catch (e) {
//                         if (mounted) {
//                           _scaffoldMessenger.showSnackBar(
//                             SnackBar(
//                               content: Text('Error cancelling pickup: $e'),
//                             ),
//                           );
//                         }
//                       }
//                       if (mounted) setState(() => _isLoading = false);
//                     },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.white,
//                 foregroundColor: AppColors.green,
//               ),
//               child: _isLoading
//                   ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(strokeWidth: 2),
//                     )
//                   : const Text("Cancel Pickup"),
//             ),
//           ),
//         ],
//       ),
//     ),
//   );
// }
