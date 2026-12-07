import 'dart:developer' as developer;
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/models/waste_issue_model.dart';

class WasteIssueService {
  final LocalDatabase _firestore = LocalDatabase.instance;
  final LocalAuth _auth = LocalAuth.instance;

  Stream<List<WasteIssue>> getUserIssues() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('waste_issues')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => WasteIssue.fromFirestore(doc.data(), doc.id))
              .toList();
        });
  }

  Stream<WasteIssue?> getIssueById(String issueId) {
    return _firestore
        .collection('waste_issues')
        .doc(issueId)
        .snapshots()
        .map((doc) {
          if (!doc.exists) return null;
          return WasteIssue.fromFirestore(doc.data()!, doc.id);
        });
  }

  Stream<List<WasteIssue>> getAllIssuesAdmin({
    String? statusFilter,
    String? typeFilter,
    String? priorityFilter,
  }) {
    var query = _firestore.collection('waste_issues').orderBy('createdAt', descending: true);

    return query.snapshots().map((snapshot) {
      var issues = snapshot.docs
          .map((doc) => WasteIssue.fromFirestore(doc.data(), doc.id))
          .toList();

      if (statusFilter != null) {
        issues = issues.where((i) => i.status == statusFilter).toList();
      }
      if (typeFilter != null) {
        issues = issues.where((i) => i.type == typeFilter).toList();
      }
      if (priorityFilter != null) {
        issues = issues.where((i) => i.priority == priorityFilter).toList();
      }

      return issues;
    });
  }

  Future<void> reportIssue({
    required String type,
    required String title,
    required String description,
    required Map<String, dynamic> location,
    required List<String> photoUrls,
    String priority = 'medium',
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      await _firestore.collection('waste_issues').add({
        'userId': user.uid,
        'type': type,
        'title': title,
        'description': description,
        'location': location,
        'photoUrls': photoUrls,
        'status': 'reported',
        'priority': priority,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'resolvedAt': null,
        'resolvedBy': null,
        'resolution': null,
      });
    } catch (error, stackTrace) {
      developer.log(
        'Error reporting waste issue',
        name: 'WasteIssueService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> updateIssue({
    required String issueId,
    required String title,
    required String description,
    required String type,
    required String priority,
    required Map<String, dynamic> location,
    required List<String> photoUrls,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      final doc = await _firestore.collection('waste_issues').doc(issueId).get();
      if (!doc.exists) throw Exception('Issue not found');

      final issue = WasteIssue.fromFirestore(doc.data()!, issueId);
      if (issue.userId != user.uid) {
        throw Exception('Unauthorized: can only edit your own issues');
      }
      if (!issue.isUserEditable) {
        throw Exception('Cannot edit issue after admin acknowledges it');
      }

      await _firestore.collection('waste_issues').doc(issueId).update({
        'title': title,
        'description': description,
        'type': type,
        'priority': priority,
        'location': location,
        'photoUrls': photoUrls,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error, stackTrace) {
      developer.log(
        'Error updating waste issue',
        name: 'WasteIssueService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> deleteIssue(String issueId) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      final doc = await _firestore.collection('waste_issues').doc(issueId).get();
      if (!doc.exists) throw Exception('Issue not found');

      final issue = WasteIssue.fromFirestore(doc.data()!, issueId);
      if (issue.userId != user.uid) {
        throw Exception('Unauthorized: can only delete your own issues');
      }
      if (issue.status != 'reported') {
        throw Exception('Can only delete issues in reported status');
      }

      await _firestore.collection('waste_issues').doc(issueId).delete();
    } catch (error, stackTrace) {
      developer.log(
        'Error deleting waste issue',
        name: 'WasteIssueService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> updateIssueStatusAdmin({
    required String issueId,
    required String newStatus,
    String? resolution,
    String? adminId,
  }) async {
    try {
      final updateData = {
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (newStatus == 'acknowledged' || newStatus == 'in_progress' || newStatus == 'resolved' || newStatus == 'rejected') {
        updateData['resolvedBy'] = adminId as Object;
        updateData['resolvedAt'] = FieldValue.serverTimestamp();
        if (resolution != null && resolution.isNotEmpty) {
          updateData['resolution'] = resolution;
        }
      }

      await _firestore.collection('waste_issues').doc(issueId).update(updateData);
    } catch (error, stackTrace) {
      developer.log(
        'Error updating issue status',
        name: 'WasteIssueService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
