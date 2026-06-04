import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/product_service.dart';
import '../services/storage_service.dart';

class SellerHomePage extends StatefulWidget {
  const SellerHomePage({super.key});

  @override
  State<SellerHomePage> createState() => _SellerHomePageState();
}

class _SellerHomePageState extends State<SellerHomePage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  final ProductService productService = ProductService();
  final StorageService storageService = StorageService();
  final ImagePicker imagePicker = ImagePicker();

  File? selectedImage;
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    stockController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final XFile? pickedFile = await imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );

    if (pickedFile == null) {
      return;
    }

    setState(() {
      selectedImage = File(pickedFile.path);
    });
  }

  Future<void> submitProduct() async {
    final String name = nameController.text.trim();
    final String priceText = priceController.text.trim();
    final String stockText = stockController.text.trim();
    final String description = descriptionController.text.trim();

    if (name.isEmpty ||
        priceText.isEmpty ||
        stockText.isEmpty ||
        description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('請完整輸入商品資料'),
        ),
      );
      return;
    }

    if (selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('請選擇商品圖片'),
        ),
      );
      return;
    }

    final int? price = int.tryParse(priceText);
    final int? stock = int.tryParse(stockText);

    if (price == null || stock == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('商品價格和商品數量必須是數字'),
        ),
      );
      return;
    }

    final user = productService.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('尚未登入，無法新增商品'),
        ),
      );
      return;
    }

    try {
      setState(() {
        isLoading = true;
      });

      final String imageUrl = await storageService.uploadProductImage(
        imageFile: selectedImage!,
        sellerId: user.uid,
      );

      await productService.addProduct(
        name: name,
        price: price,
        stock: stock,
        description: description,
        imageUrl: imageUrl,
      );

      nameController.clear();
      priceController.clear();
      stockController.clear();
      descriptionController.clear();

      setState(() {
        selectedImage = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('商品新增成功'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('新增商品失敗：$e'),
        ),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFA8D5A2),
        title: const Text(
          '新增商品',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: isLoading ? null : pickImage,
              child: Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFBDBDBD),
                    width: 1.5,
                  ),
                ),
                child: selectedImage == null
                    ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 50,
                      color: Color(0xFF777777),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '點擊新增商品圖片',
                      style: TextStyle(
                        color: Color(0xFF777777),
                        fontSize: 16,
                      ),
                    ),
                  ],
                )
                    : ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.file(
                    selectedImage!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            buildTextField(
              controller: nameController,
              label: '商品名稱',
              hintText: '例如：蘋果',
              icon: Icons.shopping_bag_outlined,
            ),

            const SizedBox(height: 16),

            buildTextField(
              controller: priceController,
              label: '商品價格',
              hintText: '例如：50',
              icon: Icons.attach_money,
              keyboardType: TextInputType.number,
            ),

            const SizedBox(height: 16),

            buildTextField(
              controller: stockController,
              label: '商品數量',
              hintText: '例如：20',
              icon: Icons.inventory_2_outlined,
              keyboardType: TextInputType.number,
            ),

            const SizedBox(height: 16),

            buildTextField(
              controller: descriptionController,
              label: '商品描述',
              hintText: '例如：新鮮現採，香甜好吃',
              icon: Icons.description_outlined,
              maxLines: 4,
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : submitProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6FAF5F),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  isLoading ? '上傳中...' : '提交商品',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        labelText: label,
        hintText: hintText,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFD0D0D0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFF6FAF5F),
            width: 2,
          ),
        ),
      ),
    );
  }
}