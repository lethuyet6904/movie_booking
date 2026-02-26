import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      // 1. Tạo tài khoản Firebase Auth
      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        return {'success': false, 'message': 'Không thể tạo tài khoản'};
      }

      // 2. Cập nhật display name
      await user.updateDisplayName(name);

      // 3. Lưu thông tin user vào Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return {'success': true, 'message': 'Đăng ký thành công!'};
    } on FirebaseAuthException catch (e) {
      String message = 'Đăng ký thất bại';
      
      switch (e.code) {
        case 'weak-password':
          message = 'Mật khẩu quá yếu';
          break;
        case 'email-already-in-use':
          message = 'Email đã được sử dụng';
          break;
        case 'invalid-email':
          message = 'Email không hợp lệ';
          break;
        case 'operation-not-allowed':
          message = 'Chức năng đăng ký bị vô hiệu hóa';
          break;
        default:
          message = 'Lỗi: ${e.message}';
      }
      
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi không xác định: $e'};
    }
  }

  // Đăng nhập với Firebase
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return {'success': true, 'message': 'Đăng nhập thành công!'};
    } on FirebaseAuthException catch (e) {
      String message = 'Đăng nhập thất bại';
      
      switch (e.code) {
        case 'user-not-found':
          message = 'Email không tồn tại';
          break;
        case 'wrong-password':
          message = 'Sai mật khẩu';
          break;
        case 'invalid-email':
          message = 'Email không hợp lệ';
          break;
        case 'user-disabled':
          message = 'Tài khoản đã bị vô hiệu hóa';
          break;
        case 'invalid-credential':
          message = 'Email hoặc mật khẩu không đúng';
          break;
        default:
          message = 'Lỗi: ${e.message}';
      }
      
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi không xác định: $e'};
    }
  }

  // Đăng xuất
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Kiểm tra đăng nhập
  Future<bool> isLoggedIn() async {
    return _auth.currentUser != null;
  }

  // Lấy thông tin user từ Firestore
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      
      if (!doc.exists) return null;
      
      return doc.data();
    } catch (e) {
      print('Get user data error: $e');
      return null;
    }
  }

  // Cập nhật thông tin user
  Future<bool> updateUserData(Map<String, dynamic> updates) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Cập nhật display name nếu có
      if (updates.containsKey('name')) {
        await user.updateDisplayName(updates['name']);
      }

      // Cập nhật Firestore
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore.collection('users').doc(user.uid).update(updates);

      return true;
    } catch (e) {
      print('Update user error: $e');
      return false;
    }
  }

  // Reset mật khẩu
  Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return {
        'success': true,
        'message': 'Email đặt lại mật khẩu đã được gửi!'
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Không thể gửi email';
      
      switch (e.code) {
        case 'user-not-found':
          message = 'Email không tồn tại';
          break;
        case 'invalid-email':
          message = 'Email không hợp lệ';
          break;
        default:
          message = 'Lỗi: ${e.message}';
      }
      
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi không xác định: $e'};
    }
  }

  // Xóa tài khoản
  Future<Map<String, dynamic>> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return {'success': false, 'message': 'Không tìm thấy người dùng'};
      }

      // Xóa dữ liệu Firestore
      await _firestore.collection('users').doc(user.uid).delete();

      // Xóa tài khoản Firebase Auth
      await user.delete();

      return {'success': true, 'message': 'Tài khoản đã được xóa'};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi: $e'};
    }
  }
}