import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import 'login_page.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  String getOrderStatusText(String shippingStatus, bool buyerReceived) {
    if (buyerReceived) {
      return '已完成，買家已確認收貨';
    }

    if (shippingStatus == 'shipped') {
      return '已發貨，等待買家確認收貨';
    }

    return '待賣家發貨';
  }

  Color getOrderStatusColor(String shippingStatus, bool buyerReceived) {
    if (buyerReceived) {
      return const Color(0xFF6FAF5F);
    }

    if (shippingStatus == 'shipped') {
      return const Color(0xFFE87522);
    }

    return Colors.redAccent;
  }

  int parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  Future<void> logout(BuildContext context, AuthService authService) async {
    await authService.logout();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
          (route) => false,
    );
  }

  Future<void> confirmShipment(String orderId) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'shippingStatus': 'shipped',
      'status': 'shipped',
      'shippedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> confirmReceived(String orderId) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'buyerReceived': true,
      'status': 'completed',
      'receivedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();
    final User? currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFA8D5A2),
        title: const Text(
          '帳號',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: authService.getCurrentUserData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                '讀取帳號資料失敗：${snapshot.error}',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.red,
                ),
              ),
            );
          }

          if (currentUser == null) {
            return const Center(
              child: Text(
                '目前沒有登入使用者',
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          final userData = snapshot.data;

          final String userName = userData?['name'] ?? '未命名使用者';
          final String userEmail = userData?['email'] ?? '未顯示 Email';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.account_circle_outlined,
                  size: 90,
                  color: Color(0xFF57575F),
                ),
                const SizedBox(height: 16),
                const Text(
                  '我的帳號',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                buildUserInfoCard(
                  userName: userName,
                  userEmail: userEmail,
                ),

                const SizedBox(height: 28),

                buildSectionTitle('我上傳的商品'),

                const SizedBox(height: 12),

                SizedBox(
                  height: 290,
                  child: buildMyProductsSection(currentUser.uid),
                ),

                const SizedBox(height: 28),

                buildSectionTitle('我收到的訂單'),

                const SizedBox(height: 12),

                SizedBox(
                  height: 390,
                  child: buildSellerOrdersSection(currentUser.uid),
                ),

                const SizedBox(height: 28),

                buildSectionTitle('我的購買訂單'),

                const SizedBox(height: 12),

                SizedBox(
                  height: 360,
                  child: buildBuyerOrdersSection(currentUser.uid),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      logout(context, authService);
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text(
                      '登出',
                      style: TextStyle(fontSize: 18),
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

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget buildUserInfoCard({
    required String userName,
    required String userEmail,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
          buildSmallLabel('姓名'),
          const SizedBox(height: 6),
          Text(
            userName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 20),
          buildSmallLabel('Email'),
          const SizedBox(height: 6),
          Text(
            userEmail,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSmallLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        color: Color(0xFF777777),
      ),
    );
  }

  Widget buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget buildMyProductsSection(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .where('sellerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, productSnapshot) {
        if (productSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (productSnapshot.hasError) {
          return Center(
            child: Text(
              '讀取商品失敗：${productSnapshot.error}',
              style: const TextStyle(
                color: Colors.red,
                fontSize: 16,
              ),
            ),
          );
        }

        final products = productSnapshot.data?.docs ?? [];

        if (products.isEmpty) {
          return buildEmptyBox('你目前還沒有上傳任何商品');
        }

        return ListView.builder(
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index].data() as Map<String, dynamic>;

            final String name = product['name']?.toString() ?? '未命名商品';
            final String price = product['price']?.toString() ?? '0';
            final String stock = product['stock']?.toString() ?? '0';
            final String description = product['description']?.toString() ?? '';
            final String imageUrl = product['imageUrl']?.toString() ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: buildCardDecoration(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildProductImage(imageUrl, 90, 90),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '價格：\$ $price',
                          style: const TextStyle(
                            fontSize: 15,
                            color: Color(0xFF555555),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '庫存：$stock',
                          style: const TextStyle(
                            fontSize: 15,
                            color: Color(0xFF555555),
                          ),
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF777777),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget buildSellerOrdersSection(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .snapshots(),
      builder: (context, orderSnapshot) {
        if (orderSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (orderSnapshot.hasError) {
          return Center(
            child: Text(
              '讀取收到的訂單失敗：${orderSnapshot.error}',
              style: const TextStyle(
                color: Colors.red,
                fontSize: 16,
              ),
            ),
          );
        }

        final allOrders = orderSnapshot.data?.docs ?? [];

        final sellerOrders = allOrders.where((doc) {
          final order = doc.data() as Map<String, dynamic>;
          final List items = order['items'] ?? [];

          return items.any((item) {
            if (item is! Map) return false;
            return item['sellerId'] == uid;
          });
        }).toList();

        if (sellerOrders.isEmpty) {
          return buildEmptyBox('目前沒有收到訂單');
        }

        return ListView.builder(
          itemCount: sellerOrders.length,
          itemBuilder: (context, index) {
            final orderDoc = sellerOrders[index];
            final order = orderDoc.data() as Map<String, dynamic>;

            final String buyerEmail =
                order['buyerEmail']?.toString() ?? '未知買家';

            final String receiverName =
                order['receiverName']?.toString() ?? '';

            final String receiverPhone =
                order['receiverPhone']?.toString() ?? '';

            final String receiverAddress =
                order['receiverAddress']?.toString() ?? '';

            final String note = order['note']?.toString() ?? '';

            final String shippingStatus =
                order['shippingStatus']?.toString() ?? 'pending';

            final bool buyerReceived = order['buyerReceived'] == true;

            final int totalPrice = parseInt(order['totalPrice']);

            final List items = order['items'] ?? [];

            final sellerItems = items.where((item) {
              if (item is! Map) return false;
              return item['sellerId'] == uid;
            }).toList();

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: buildCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '買家：$buyerEmail',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text('收件人：$receiverName'),
                  Text('電話：$receiverPhone'),
                  Text('地址：$receiverAddress'),

                  if (note.isNotEmpty) Text('備註：$note'),

                  const SizedBox(height: 8),

                  Text(
                    '訂單總額：\$ $totalPrice',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE87522),
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    '商品：',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  ...sellerItems.map((item) {
                    final String name = item['name']?.toString() ?? '';
                    final String quantity =
                        item['quantity']?.toString() ?? '0';
                    final String subtotal =
                        item['subtotal']?.toString() ?? '0';

                    return Text(
                      '$name × $quantity，小計 \$ $subtotal',
                      style: const TextStyle(fontSize: 14),
                    );
                  }),

                  const SizedBox(height: 10),

                  Text(
                    '狀態：${getOrderStatusText(shippingStatus, buyerReceived)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: getOrderStatusColor(
                        shippingStatus,
                        buyerReceived,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (shippingStatus == 'pending')
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton(
                        onPressed: () async {
                          await confirmShipment(orderDoc.id);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6FAF5F),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '確認發貨',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  else if (buyerReceived)
                    const Text(
                      '買家已確認收貨，訂單完成',
                      style: TextStyle(
                        color: Color(0xFF6FAF5F),
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    const Text(
                      '已發貨，等待買家收貨',
                      style: TextStyle(
                        color: Color(0xFFE87522),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget buildBuyerOrdersSection(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('buyerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, orderSnapshot) {
        if (orderSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (orderSnapshot.hasError) {
          return Center(
            child: Text(
              '讀取購買訂單失敗：${orderSnapshot.error}',
              style: const TextStyle(
                color: Colors.red,
                fontSize: 16,
              ),
            ),
          );
        }

        final orders = orderSnapshot.data?.docs ?? [];

        if (orders.isEmpty) {
          return buildEmptyBox('你目前沒有購買訂單');
        }

        return ListView.builder(
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final orderDoc = orders[index];
            final order = orderDoc.data() as Map<String, dynamic>;

            final String shippingStatus =
                order['shippingStatus']?.toString() ?? 'pending';

            final bool buyerReceived = order['buyerReceived'] == true;

            final int totalPrice = parseInt(order['totalPrice']);

            final List items = order['items'] ?? [];

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: buildCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '訂單金額：\$ $totalPrice',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE87522),
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    '商品：',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  ...items.map((item) {
                    if (item is! Map) return const SizedBox();

                    final String name = item['name']?.toString() ?? '';
                    final String quantity = item['quantity']?.toString() ?? '0';
                    final String subtotal = item['subtotal']?.toString() ?? '0';

                    return Text(
                      '$name × $quantity，小計 \$ $subtotal',
                      style: const TextStyle(fontSize: 14),
                    );
                  }),

                  const SizedBox(height: 10),

                  Text(
                    '狀態：${getOrderStatusText(shippingStatus, buyerReceived)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: getOrderStatusColor(
                        shippingStatus,
                        buyerReceived,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (shippingStatus == 'shipped' && buyerReceived == false)
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton(
                        onPressed: () async {
                          await confirmReceived(orderDoc.id);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE87522),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '確認收貨',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  else if (buyerReceived)
                    const Text(
                      '已完成訂單',
                      style: TextStyle(
                        color: Color(0xFF6FAF5F),
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    const Text(
                      '等待賣家發貨',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget buildEmptyBox(String text) {
    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      decoration: buildCardDecoration(),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          color: Color(0xFF777777),
        ),
      ),
    );
  }

  BoxDecoration buildCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: const Color(0xFFD0D0D0),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 5,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  Widget buildProductImage(String imageUrl, double width, double height) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageUrl.isNotEmpty
          ? Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return buildImagePlaceholder(width, height);
        },
      )
          : buildImagePlaceholder(width, height),
    );
  }

  Widget buildImagePlaceholder(double width, double height) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFE0E0E0),
      child: const Icon(
        Icons.image,
        color: Colors.grey,
      ),
    );
  }
}