import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_face.dart';
import '../utils/constants.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Getter for Supabase storage bucket client
  StorageFileApi get _supabaseStorage {
    return Supabase.instance.client.storage.from(AppConstants.supabaseStorageBucket);
  }

  /// Fetches all registered users and their face embeddings from Firestore
  Future<List<UserFace>> getUsers() async {
    try {
      final QuerySnapshot snapshot = await _firestore.collection('users').orderBy('createdAt', descending: true).get();
      return snapshot.docs.map((doc) {
        return UserFace.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    } catch (e) {
      print('Error fetching users from Firestore: $e');
      rethrow;
    }
  }

  /// Registers a new user:
  /// 1. Uploads the cropped face photo to Supabase Storage
  /// 2. Saves the username, embedding, and photo URL to Firestore
  Future<UserFace> registerUser({
    required String name,
    required List<double> embedding,
    required File imageFile,
  }) async {
    try {
      // Create a unique user ID using Firestore's auto-generated document reference
      final DocumentReference userRef = _firestore.collection('users').doc();
      final String userId = userRef.id;

      // 1. Upload image to Supabase Storage
      final String fileExtension = imageFile.path.split('.').last;
      final String storagePath = 'profiles/$userId.$fileExtension';

      await _supabaseStorage.upload(
        storagePath,
        imageFile,
        fileOptions: FileOptions(
          contentType: 'image/$fileExtension',
          upsert: true,
        ),
      );

      // Get public URL of the uploaded image
      final String imageUrl = _supabaseStorage.getPublicUrl(storagePath);

      // 2. Save user details to Cloud Firestore
      final UserFace newUser = UserFace(
        id: userId,
        name: name,
        embedding: embedding,
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
      );

      await userRef.set(newUser.toMap());
      return newUser;
    } catch (e) {
      print('Error registering user: $e');
      rethrow;
    }
  }

  /// Deletes a registered user from both Firestore and Supabase Storage
  Future<void> deleteUser(String userId, String? imageUrl) async {
    try {
      // 1. Delete image from Supabase Storage if it exists
      if (imageUrl != null) {
        // Extract the relative path from the public URL
        // e.g. publicUrl = https://.../storage/v1/object/public/face-images/profiles/userId.png
        // Relative path we need is 'profiles/userId.png'
        final String searchString = '${AppConstants.supabaseStorageBucket}/';
        final int index = imageUrl.indexOf(searchString);
        if (index != -1) {
          final String relativePath = imageUrl.substring(index + searchString.length);
          await _supabaseStorage.remove([relativePath]);
          print('Deleted image from Supabase: $relativePath');
        }
      }

      // 2. Delete document from Firestore
      await _firestore.collection('users').doc(userId).delete();
      print('Deleted user doc from Firestore: $userId');
    } catch (e) {
      print('Error deleting user: $e');
      rethrow;
    }
  }
}
