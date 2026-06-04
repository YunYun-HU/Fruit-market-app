import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> addProduct({
    required String name,
    required int price,
    required int stock,
    required String description,
    required String imageUrl,
  }) async {
    final User? user = _auth.currentUser;

    if (user == null) {
      throw Exception('尚未登入，無法新增商品');
    }

    final DocumentSnapshot<Map<String, dynamic>> userDoc =
    await _firestore.collection('users').doc(user.uid).get();

    final Map<String, dynamic>? userData = userDoc.data();

    final String sellerName =
        userData?['name'] ?? user.displayName ?? '未命名使用者';

    await _firestore.collection('products').add({
      'name': name,
      'price': price,
      'stock': stock,
      'description': description,
      'imageUrl': imageUrl,
      'sellerId': user.uid,
      'sellerName': sellerName,
      'sellerEmail': user.email,
      'createdAt': FieldValue.serverTimestamp(),
      'isAvailable': true,
    });
  }
}