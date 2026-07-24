import 'package:cloud_firestore/cloud_firestore.dart';

class UserFace {
  final String id;
  final String name;
  final List<double> embedding;
  final String? imageUrl;
  final DateTime createdAt;

  UserFace({
    required this.id,
    required this.name,
    required this.embedding,
    this.imageUrl,
    required this.createdAt,
  });

  /// Factory constructor to create a UserFace from a Firestore document map
  factory UserFace.fromMap(String id, Map<String, dynamic> map) {
    // Safely cast the embedding list to List<double>
    final List<dynamic> rawEmbedding = map['embedding'] ?? [];
    final List<double> embeddingList = rawEmbedding.map((e) => (e as num).toDouble()).toList();

    return UserFace(
      id: id,
      name: map['name'] ?? 'Unknown User',
      embedding: embeddingList,
      imageUrl: map['imageUrl'],
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Convert UserFace object to a Map for Firestore storage
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'embedding': embedding,
      'imageUrl': imageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Create a copy of UserFace with some fields modified
  UserFace copyWith({
    String? id,
    String? name,
    List<double>? embedding,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return UserFace(
      id: id ?? this.id,
      name: name ?? this.name,
      embedding: embedding ?? this.embedding,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
