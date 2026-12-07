import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

class GreetingWidget extends StatefulWidget {
  const GreetingWidget({super.key});

  @override
  State<GreetingWidget> createState() => _GreetingWidgetState();
}

class _GreetingWidgetState extends State<GreetingWidget> {
  @override
  void initState() {
    super.initState();
    getUserName();
  }

  //function to show the time,
  String getTimeOfDay() {
    final hour = DateTime.now().hour;
    //curremt hour in 24hrs format
    if (hour >= 6 && hour < 12) {
      return 'Morning';
    } else if (hour >= 12 && hour < 18) {
      return 'Afternoon';
    } else {
      return 'Evening';
    }
  }

  //name
  String userName = '';
  bool isLoading = true;

  //user name
 void getUserName() async {
    try {
      final uid = LocalAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final DocumentSnapshot snapshot = await LocalDatabase.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!mounted) return;

      setState(() {
        userName = snapshot.get('fname');
        isLoading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          isLoading = true;
        });
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          isLoading
              ? Shimmer.fromColors(
                  baseColor: Colors.grey[200]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(width: 90, height: 40, color: Colors.white),
                )
              : Text(
                  'Good ${getTimeOfDay()}, ',
                  style: GoogleFonts.nunito(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentGrey,
                  ),
                ),

          //name with shimmer when fetched
          isLoading
              ? Shimmer.fromColors(
                  baseColor: Colors.grey[200]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(width: 80, height: 40, color: Colors.white),
                )
              : Text(
                  userName.isEmpty
                      ? ''
                      : '${userName[0].toUpperCase()}${userName.substring(1)}',
                  style: GoogleFonts.nunito(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentGrey,
                  ),
                ),
        ],
      ),
    );
  }
}
