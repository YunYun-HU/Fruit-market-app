import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadProductImage({
    required File imageFile,
    required String sellerId,
  }) async {
    final bool exists = await imageFile.exists();

    if (!exists) {
      throw Exception('找不到本機圖片，請重新選擇圖片');
    }

    final String fileName = '${DateTime.now().millisecondsSinceEpoch}.png';

    final Reference ref = _storage
        .ref()
        .child('product_images')
        .child(sellerId)
        .child(fileName);

    print('本機圖片路徑：${imageFile.path}');
    print('準備上傳到 Storage：${ref.fullPath}');
    print('Storage bucket：${_storage.bucket}');

    try {
      final TaskSnapshot snapshot = await ref.putFile(
        imageFile,
        SettableMetadata(
          contentType: 'image/png',
        ),
      );

      print('圖片上傳完成：${snapshot.ref.fullPath}');

      final String downloadUrl = await snapshot.ref.getDownloadURL();

      print('圖片下載網址：$downloadUrl');

      return downloadUrl;
    } on FirebaseException catch (e) {
      print('Firebase Storage 錯誤 code：${e.code}');
      print('Firebase Storage 錯誤 message：${e.message}');

      throw Exception('圖片上傳失敗：${e.code} ${e.message}');
    } catch (e) {
      print('圖片上傳失敗：$e');

      throw Exception('圖片上傳失敗：$e');
    }
  }
}