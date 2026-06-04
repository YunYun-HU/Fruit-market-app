import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'seller_home_page.dart';
import 'cart_page.dart';
import 'account_page.dart';
import 'product_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String searchText = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 背景圖片
          Positioned.fill(
            child: Image.asset(
              'assets/images/home_pg.png',
              fit: BoxFit.cover,
            ),
          ),

          // 半透明遮罩
          Positioned.fill(
            child: Container(
              color: Colors.white.withOpacity(0.25),
            ),
          ),

          // 主要內容：搜尋框 + 商品瀑布流
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
                child: Column(
                  children: [
                    // 搜尋框
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFFD0D0D0),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            searchText = value.trim();
                          });
                        },
                        decoration: const InputDecoration(
                          icon: Icon(
                            Icons.search,
                            color: Color(0xFF555555),
                          ),
                          hintText: '搜尋蔬果商品',
                          hintStyle: TextStyle(
                            color: Color(0xFF888888),
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 商品列表
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('products')
                            .where('isAvailable', isEqualTo: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                '讀取商品失敗：${snapshot.error}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 16,
                                ),
                              ),
                            );
                          }

                          final docs = snapshot.data?.docs ?? [];

                          final filteredDocs = docs.where((doc) {
                            final data =
                            doc.data() as Map<String, dynamic>;

                            final String name =
                                data['name']?.toString() ?? '';

                            final String sellerName =
                                data['sellerName']?.toString() ?? '';

                            if (searchText.isEmpty) {
                              return true;
                            }

                            return name.contains(searchText) ||
                                sellerName.contains(searchText);
                          }).toList();

                          if (filteredDocs.isEmpty) {
                            return const Center(
                              child: Text(
                                '找不到符合的商品',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Color(0xFF555555),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.only(bottom: 12),
                            itemCount: filteredDocs.length,
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,

                              // 數字越小，格子越高
                              childAspectRatio: 0.65,
                            ),
                            itemBuilder: (context, index) {
                              final data = filteredDocs[index].data()
                              as Map<String, dynamic>;

                              return ProductCard(
                                productId: filteredDocs[index].id,
                                data: data,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 底部上方黑線
          Positioned(
            left: 0,
            right: 0,
            bottom: 100,
            child: Container(
              height: 1.5,
              color: Colors.black,
            ),
          ),

          // 底部功能列
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                buildBottomItem(
                  icon: Icons.add_box_outlined,
                  label: '新增商品',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SellerHomePage(),
                      ),
                    );
                  },
                ),

                buildBottomItem(
                  icon: Icons.shopping_cart_outlined,
                  label: '我的菜籃',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CartPage(),
                      ),
                    );
                  },
                ),

                buildBottomItem(
                  icon: Icons.person_outline,
                  label: '帳號',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AccountPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBottomItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 90,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 34,
              color: Color(0xFF333333),
            ),
            SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: Color(0xFF333333),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final String productId;
  final Map<String, dynamic> data;

  const ProductCard({
    super.key,
    required this.productId,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final String name = data['name']?.toString() ?? '未命名商品';
    final String price = data['price']?.toString() ?? '0';
    final String imageUrl = data['imageUrl']?.toString() ?? '';
    final String sellerName = data['sellerName']?.toString() ?? '未知賣家';
    final String stock = data['stock']?.toString() ?? '0';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailPage(
              productId: productId,
              productData: data,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.96),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFD8D8D8),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 商品圖片
              Expanded(
                flex: 5,
                child: SizedBox(
                  width: double.infinity,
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
                            size: 42,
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
                        size: 42,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),

              // 商品資料
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        '\$ $price',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFE87522),
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        '賣家：$sellerName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF666666),
                        ),
                      ),

                      const SizedBox(height: 3),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '庫存：$stock',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF666666),
                            ),
                          ),
                          const Icon(
                            Icons.shopping_basket_outlined,
                            size: 20,
                            color: Color(0xFF6FAF5F),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}