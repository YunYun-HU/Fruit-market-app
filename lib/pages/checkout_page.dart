import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CheckoutPage extends StatefulWidget {
  final List<QueryDocumentSnapshot> cartItems;
  final int totalPrice;

  const CheckoutPage({
    super.key,
    required this.cartItems,
    required this.totalPrice,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final TextEditingController receiverNameController =
  TextEditingController();
  final TextEditingController receiverPhoneController =
  TextEditingController();
  final TextEditingController receiverAddressController =
  TextEditingController();
  final TextEditingController noteController = TextEditingController();

  bool isSubmitting = false;

  @override
  void dispose() {
    receiverNameController.dispose();
    receiverPhoneController.dispose();
    receiverAddressController.dispose();
    noteController.dispose();
    super.dispose();
  }

  int parsePrice(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  int parseQuantity(dynamic value) {
    if (value == null) return 1;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 1;
  }

  Future<void> submitOrder() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('請先登入才能結帳'),
        ),
      );
      return;
    }

    final receiverName = receiverNameController.text.trim();
    final receiverPhone = receiverPhoneController.text.trim();
    final receiverAddress = receiverAddressController.text.trim();
    final note = noteController.text.trim();

    if (receiverName.isEmpty ||
        receiverPhone.isEmpty ||
        receiverAddress.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('請填寫收件人、電話與地址'),
        ),
      );
      return;
    }

    if (widget.cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('購物車是空的，無法結帳'),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final List<Map<String, dynamic>> orderItems = widget.cartItems.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        final int price = parsePrice(data['price']);
        final int quantity = parseQuantity(data['quantity']);

        return {
          'productId': data['productId'] ?? doc.id,
          'name': data['name'] ?? '',
          'price': price,
          'quantity': quantity,
          'subtotal': price * quantity,
          'imageUrl': data['imageUrl'] ?? '',
          'sellerId': data['sellerId'] ?? '',
          'sellerName': data['sellerName'] ?? '',
          'shippingStatus': 'pending',
        };
      }).toList();

      final List<String> sellerIds = orderItems
          .map((item) => item['sellerId'].toString())
          .where((sellerId) => sellerId.isNotEmpty)
          .toSet()
          .toList();

      final orderRef = FirebaseFirestore.instance.collection('orders').doc();

      final cartRef = FirebaseFirestore.instance
          .collection('carts')
          .doc(user.uid)
          .collection('items');

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // 1. 先檢查所有商品庫存
        for (final item in orderItems) {
          final String productId = item['productId'].toString();
          final int buyQuantity = item['quantity'] as int;

          final productRef =
          FirebaseFirestore.instance.collection('products').doc(productId);

          final productSnapshot = await transaction.get(productRef);

          if (!productSnapshot.exists) {
            throw Exception('商品不存在：${item['name']}');
          }

          final productData = productSnapshot.data() as Map<String, dynamic>;

          final int currentStock =
              int.tryParse(productData['stock']?.toString() ?? '0') ?? 0;

          if (currentStock < buyQuantity) {
            throw Exception(
              '商品「${item['name']}」庫存不足，目前只剩 $currentStock',
            );
          }
        }

        // 2. 扣除 products 庫存
        for (final item in orderItems) {
          final String productId = item['productId'].toString();
          final int buyQuantity = item['quantity'] as int;

          final productRef =
          FirebaseFirestore.instance.collection('products').doc(productId);

          transaction.update(productRef, {
            'stock': FieldValue.increment(-buyQuantity),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // 3. 建立訂單
        transaction.set(orderRef, {
          'buyerId': user.uid,
          'buyerEmail': user.email ?? '',
          'receiverName': receiverName,
          'receiverPhone': receiverPhone,
          'receiverAddress': receiverAddress,
          'note': note,
          'items': orderItems,
          'sellerIds': sellerIds,
          'totalPrice': widget.totalPrice,
          'status': 'pending',
          'shippingStatus': 'pending',
          'buyerReceived': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // 4. 清空購物車
        for (final item in widget.cartItems) {
          transaction.delete(cartRef.doc(item.id));
        }
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('訂單已送出，庫存已更新'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('結帳失敗：$e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final int itemCount = widget.cartItems.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFA8D5A2),
        title: const Text(
          '結帳',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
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
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : submitOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6FAF5F),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade400,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: isSubmitting
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
                  : const Text(
                '送出訂單',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '訂單摘要',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFD8D8D8),
                ),
              ),
              child: Column(
                children: [
                  buildSummaryRow('商品種類', '$itemCount 種'),
                  const SizedBox(height: 10),
                  buildSummaryRow('總金額', '\$ ${widget.totalPrice}'),
                  const SizedBox(height: 10),
                  buildSummaryRow('付款方式', '貨到付款'),
                  const SizedBox(height: 10),
                  buildSummaryRow('訂單狀態', '等待賣家發貨'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '收件資料',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 12),
            buildInputField(
              controller: receiverNameController,
              label: '收件人姓名',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 14),
            buildInputField(
              controller: receiverPhoneController,
              label: '聯絡電話',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 14),
            buildInputField(
              controller: receiverAddressController,
              label: '收件地址',
              icon: Icons.location_on_outlined,
            ),
            const SizedBox(height: 14),
            buildInputField(
              controller: noteController,
              label: '備註，可不填',
              icon: Icons.note_alt_outlined,
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            const Text(
              '商品明細',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.cartItems.length,
              itemBuilder: (context, index) {
                final data =
                widget.cartItems[index].data() as Map<String, dynamic>;

                final String name = data['name']?.toString() ?? '未命名商品';
                final int price = parsePrice(data['price']);
                final int quantity = parseQuantity(data['quantity']);
                final int subtotal = price * quantity;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFD8D8D8),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$quantity x \$ $price',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF666666),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '\$ $subtotal',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFE87522),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSummaryRow(String title, String value) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            color: Color(0xFF666666),
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
      ],
    );
  }

  Widget buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        prefixIcon: Icon(
          icon,
          color: const Color(0xFF6FAF5F),
        ),
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        alignLabelWithHint: maxLines > 1,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFD8D8D8),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFD8D8D8),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFF6FAF5F),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}