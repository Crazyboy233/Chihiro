import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../providers/account_provider.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true;
  final _usernameCtrl = TextEditingController();

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accountProvider = context.watch<AccountProvider>();
    final t = context.tokens;

    return AppPage(
      child: Stack(
        children: [
          if (Navigator.canPop(context))
            Positioned(
              top: 6,
              left: 16,
              child: AppIconBtn(
                icon: AppIcons.chevLeft,
                onTap: () => Navigator.pop(context),
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: t.fabColors.length >= 2
                              ? t.fabColors
                              : [t.primary, t.deep],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: t.fabShadow,
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIcons.navChart,
                          size: 27,
                          color: t.onPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Chihiro',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        height: 1.1,
                        color: t.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLogin ? '欢迎回来，输入用户名进入' : '创建一个本地账号',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: t.ink2,
                      ),
                    ),
                    const SizedBox(height: 26),
                    AppCard(
                      radius: 24,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '用户名',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              color: t.ink3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: t.surface2,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: t.line),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: t.soft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: AppIcon(
                                      AppIcons.navUser,
                                      size: 17,
                                      color: t.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _usernameCtrl,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) =>
                                        accountProvider.isLoading ? null : _submit(),
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: t.ink,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      disabledBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      hintText: '输入用户名',
                                      hintStyle: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: t.ink3,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          PrimaryButton(
                            label: _isLogin ? '登录' : '注册',
                            loading: accountProvider.isLoading,
                            onTap: _submit,
                          ),
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed: () => setState(() => _isLogin = !_isLogin),
                              child: Text(
                                _isLogin ? '还没有账号？去注册' : '已有账号？去登录',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: t.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        '数据仅保存在本机 · 本地免验证登录',
                        style: TextStyle(fontSize: 11.5, color: t.ink3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final username = _usernameCtrl.text.trim();
    if (username.isEmpty) {
      _showError('请输入用户名');
      return;
    }
    final provider = context.read<AccountProvider>();
    try {
      if (_isLogin) {
        await provider.login(username);
        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      } else {
        await provider.register(username);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('注册成功，请登录'),
              backgroundColor: context.tokens.income,
              behavior: SnackBarBehavior.floating,
            ),
          );
          setState(() => _isLogin = true);
        }
      }
    } catch (e) {
      if (mounted) _showError('$e'.replaceFirst('Exception: ', ''));
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: context.tokens.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
