import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keuangan/src/core/utils/config_util.dart';

class AuthController extends GetxController {
  // Observable variables
  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final RxBool rememberMe = false.obs;
  
  // SharedPreferences keys
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _rememberMeKey = 'remember_me';
  
  @override
  void onInit() {
    super.onInit();
    _checkLoginStatus();
  }
  
  // Check if user is already logged in
  Future<void> _checkLoginStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLoginStatus = prefs.getBool(_isLoggedInKey) ?? false;
      final savedRememberMe = prefs.getBool(_rememberMeKey) ?? false;
      
      if (savedLoginStatus && savedRememberMe) {
        isLoggedIn.value = true;
        rememberMe.value = true;
      } else {
        // Clear login status if remember me is false
        isLoggedIn.value = false;
        rememberMe.value = false;
        await _clearLoginData();
      }
    } catch (e) {
      isLoggedIn.value = false;
      rememberMe.value = false;
    }
  }
  
  // Login method
  Future<bool> login(String username, String password, bool remember) async {
    try {
      isLoading.value = true;
      
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Check credentials against config
      if (username == ConfigUtil.username && password == ConfigUtil.password) {
        isLoggedIn.value = true;
        rememberMe.value = remember;
        
        // Save login status to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_isLoggedInKey, true);
        await prefs.setBool(_rememberMeKey, remember);
        
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    } finally {
      isLoading.value = false;
    }
  }
  
  // Logout method
  Future<void> logout() async {
    try {
      isLoading.value = true;
      
      // Clear login status
      isLoggedIn.value = false;
      rememberMe.value = false;
      
      // Clear SharedPreferences
      await _clearLoginData();
      
    } catch (e) {
      // Handle error if needed
    } finally {
      isLoading.value = false;
    }
  }
  
  // Clear login data from SharedPreferences
  Future<void> _clearLoginData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_rememberMeKey);
    } catch (e) {
      // Handle error if needed
    }
  }
  
  // Check if user is authenticated
  bool get isAuthenticated => isLoggedIn.value;
}