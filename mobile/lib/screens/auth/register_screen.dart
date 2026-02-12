import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'widgets/gradient_background.dart';
import 'widgets/gradient_text_field.dart';
import 'widgets/arrow_button.dart';
import 'widgets/logo_widget.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _unameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isFormValid = false;

  @override
  void dispose() {
    _unameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _validateForm() {
    setState(() {
      _isFormValid = _unameController.text.isNotEmpty &&
                     _emailController.text.isNotEmpty &&
                     _passwordController.text.isNotEmpty &&
                     _confirmPasswordController.text == _passwordController.text;
    });
  }

  Future<void> _handleRegister() async {
    if (!_isFormValid) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final success = await authProvider.register(
      _unameController.text,
      _emailController.text,
      _passwordController.text,
      _phoneController.text.isEmpty ? null : _phoneController.text,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('注册成功并已登录！')),
      );
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage ?? '注册失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final screenHeight = MediaQuery.of(context).size.height;
    
    // 重新计算顶部间距
    // 登录页: 0.15H + 64(Logo) + 48(Gap) = 0.15H + 112
    // 注册页: Top + 64(Logo) + 32(Gap) + 60(User) + 16(Gap) = Top + 172
    // Top = 0.15H + 112 - 172 = 0.15H - 60
    final topPadding = (screenHeight * 0.15 - 60).clamp(20.0, 200.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                SizedBox(height: topPadding),
                const LogoWidget(fontSize: 64), // 统一大小
                const SizedBox(height: 32),
                
                GradientTextField(
                  controller: _unameController,
                  label: "用户名",
                  onChanged: (_) => _validateForm(),
                ),
                const SizedBox(height: 16),
                GradientTextField(
                  controller: _emailController,
                  label: "邮箱",
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) => _validateForm(),
                ),
                const SizedBox(height: 16),
                GradientTextField(
                  controller: _phoneController,
                  label: "手机号 (可选)",
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => _validateForm(),
                ),
                const SizedBox(height: 16),
                GradientTextField(
                  controller: _passwordController,
                  label: "密码",
                  obscureText: true,
                  onChanged: (_) => _validateForm(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GradientTextField(
                        controller: _confirmPasswordController,
                        label: "确认密码",
                        obscureText: true,
                        onChanged: (_) => _validateForm(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    ArrowButton(
                      isEnabled: _isFormValid,
                      isLoading: authProvider.isLoading,
                      onPressed: _handleRegister,
                    ),
                  ],
                ),
                SizedBox(height: screenHeight * 0.1),
              ],
            ),
          ),
        ),
      ),
    );
  }
}