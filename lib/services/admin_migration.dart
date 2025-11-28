import 'package:matamuseo/services/auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminMigration {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Migrate all existing admin accounts to Firebase Auth
  Future<void> migrateAllAdmins() async {
    try {
      print('Starting migration of all admin accounts...');
      
      // Get all admin documents
      final querySnapshot = await _firestore.collection('museo_admin').get();
      
      int successCount = 0;
      int errorCount = 0;
      
      for (var doc in querySnapshot.docs) {
        final adminData = doc.data();
        final email = adminData['email'] as String?;
        final firebaseUid = adminData['firebaseUid'] as String?;
        
        // Skip if already migrated
        if (firebaseUid != null) {
          print('Admin ${doc.id} already migrated, skipping...');
          continue;
        }
        
        // Skip if no email
        if (email == null || email.isEmpty) {
          print('Admin ${doc.id} has no email, skipping...');
          continue;
        }
        
        try {
          final success = await _authService.migrateAdminToFirebaseAuth(doc.id);
          if (success) {
            successCount++;
            print('Successfully migrated admin ${doc.id}');
          } else {
            errorCount++;
            print('Failed to migrate admin ${doc.id}');
          }
        } catch (e) {
          errorCount++;
          print('Error migrating admin ${doc.id}: $e');
        }
        
        // Add a small delay to avoid overwhelming Firebase
        await Future.delayed(const Duration(milliseconds: 500));
      }
      
      print('Migration completed!');
      print('Successfully migrated: $successCount');
      print('Failed to migrate: $errorCount');
      
    } catch (e) {
      print('Error during migration: $e');
    }
  }

  // Check migration status
  Future<void> checkMigrationStatus() async {
    try {
      print('Checking migration status...');
      
      final querySnapshot = await _firestore.collection('museo_admin').get();
      
      int totalAdmins = querySnapshot.docs.length;
      int migratedAdmins = 0;
      int adminsWithoutEmail = 0;
      
      for (var doc in querySnapshot.docs) {
        final adminData = doc.data();
        final email = adminData['email'] as String?;
        final firebaseUid = adminData['firebaseUid'] as String?;
        
        if (firebaseUid != null) {
          migratedAdmins++;
        } else if (email == null || email.isEmpty) {
          adminsWithoutEmail++;
        }
      }
      
      print('Migration Status:');
      print('Total admins: $totalAdmins');
      print('Migrated: $migratedAdmins');
      print('Not migrated: ${totalAdmins - migratedAdmins}');
      print('Without email: $adminsWithoutEmail');
      
    } catch (e) {
      print('Error checking migration status: $e');
    }
  }
}
