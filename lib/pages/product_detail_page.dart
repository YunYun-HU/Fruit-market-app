import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'cart_page.dart';

class ProductDetailPage extends StatelessWidget {
  final String productId;
  final Map<String, dynamic> productData;

  const ProductDetailPage({
    super.key,
    required this.productId,
    required this.productData,
  });

  Future<void> addToCart(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('請先登入才能加入購物車'),
        ),
      );
      return;
    }

    final int stock = int.tryParse(productData['stock']?.toString() ?? '0') ?? 0;

    if (stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('此商品目前沒有庫存'),
        ),
      );
      return;
    }

    final cartItemRef = FirebaseFirestore.instance
        .collection('carts')
        .doc(user.uid)
        .collection('items')
        .doc(productId);

    final cartItemSnapshot = await cartItemRef.get();

    if (cartItemSnapshot.exists) {
      await cartItemRef.update({
        'quantity': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await cartItemRef.set({
        'productId': productId,
        'name': productData['name'] ?? '',
        'price': productData['price'] ?? 0,
        'imageUrl': productData['imageUrl'] ?? '',
        'sellerId': productData['sellerId'] ?? '',
        'sellerName': productData['sellerName'] ?? '',
        'quantity': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已加入購物車'),
      ),
    );
  }

  Future<void> buyNow(BuildContext context) async {
    await addToCart(context);

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CartPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String name = productData['name']?.toString() ?? '未命名商品';
    final String price = productData['price']?.toString() ?? '0';
    final String imageUrl = productData['imageUrl']?.toString() ?? '';
    final String sellerName = productData['sellerName']?.toString() ?? '未知賣家';
    final String sellerEmail = productData['sellerEmail']?.toString() ?? '';
    final String stock = productData['stock']?.toString() ?? '0';
    final String description =
        productData['description']?.toString() ?? '這個賣家尚未填寫商品介紹。';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFA8D5A2),
        title: const Text(
          '商品介紹',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      // 底部固定按鈕
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Colors.grey.shade300,
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      addToCart(context);
                    },
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: const Text(
                      '加入購物車',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6FAF5F),
                      side: const BorderSide(
                        color: Color(0xFF6FAF5F),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      buyNow(context);
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text(
                      '立即購買',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6FAF5F),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 商品圖片
            SizedBox(
              width: double.infinity,
              height: 280,
              child: imageUrl.isNotEmpty
                  ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFFE5E5E5),
                    child: const Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 70,
                        color: Colors.grey,
                      ),
                    ),
                  );
                },
              )
                  : Container(
                color: const Color(0xFFE5E5E5),
                child: const Center(
                  child: Icon(
                    Icons.image_outlined,
                    size: 70,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 商品名稱
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 價格
                  Text(
                    '\$ $price',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE87522),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 商品資訊卡片
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFD0D0D0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildInfoRow(
                          icon: Icons.storefront_outlined,
                          title: '賣家',
                          value: sellerName,
                        ),

                        const SizedBox(height: 14),

                        buildInfoRow(
                          icon: Icons.inventory_2_outlined,
                          title: '庫存',
                          value: stock,
                        ),

                        if (sellerEmail.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          buildInfoRow(
                            icon: Icons.email_outlined,
                            title: '聯絡 Email',
                            value: sellerEmail,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    '商品介紹',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFD0D0D0),
                      ),
                    ),
                    child: Text(
                      description,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.6,
                        color: Color(0xFF555555),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 22,
          color: const Color(0xFF6FAF5F),
        ),

        const SizedBox(width: 10),

        Text(
          '$title：',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),

        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF555555),
            ),
          ),
        ),
      ],
    );
  }
}