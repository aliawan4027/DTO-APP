import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = false;
  String? _errorMessage;

  static const _rememberMeKey = 'remember_me_enabled';
  static const _rememberedUsernameKey = 'remembered_username';

  @override
  void initState() {
    super.initState();
    _loadRememberedLogin();
    // Autofocus on username
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _usernameFocus.requestFocus();
    });
  }

  Future<void> _loadRememberedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? false;
    if (!mounted) return;
    setState(() {
      _rememberMe = rememberMe;
      if (rememberMe) {
        _usernameController.text =
            prefs.getString(_rememberedUsernameKey) ?? '';
      }
    });
  }

  Future<void> _setRememberMe(bool value) async {
    setState(() => _rememberMe = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, value);
    if (!value) await prefs.remove(_rememberedUsernameKey);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await ref
          .read(authControllerProvider)
          .signIn(
            username: _usernameController.text.trim(),
            password: _passwordController.text,
            rememberMe: _rememberMe,
          );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_rememberMeKey, _rememberMe);
      if (_rememberMe) {
        await prefs.setString(
          _rememberedUsernameKey,
          _usernameController.text.trim(),
        );
      } else {
        await prefs.remove(_rememberedUsernameKey);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final showPhotoPane = screenWidth >= 1000;

    return Scaffold(
      body: Row(
        children: [
          // Left pane - Construction photo (hidden below 1000px)
          if (showPhotoPane) Expanded(flex: 60, child: _buildPhotoPane()),

          // Right pane - Login form
          Expanded(flex: showPhotoPane ? 40 : 100, child: _buildLoginPane()),
        ],
      ),
    );
  }

  Widget _buildPhotoPane() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background photo
        Image.asset(
          'assets/Construction2.jpeg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(color: AppColors.sidebarDark);
          },
        ),

        // Caption at bottom-left
        Positioned(
          left: AppTheme.spacing32,
          bottom: AppTheme.spacing32,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Precise Way Engineering',
                style: AppTheme.heading2.copyWith(
                  color: const Color.fromARGB(255, 7, 48, 182),
                ),
              ),
              const SizedBox(height: AppTheme.spacing8),
              Text(
                'Tender estimation and project tracking',
                style: AppTheme.bodyMedium.copyWith(
                  color: const Color.fromARGB(
                    255,
                    245,
                    2,
                    2,
                  ).withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoginPane() {
    return Container(
      color: AppColors.pageBackground,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacing24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.all(AppTheme.spacing32),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14101828),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Logo
                    Center(
                      child: SizedBox(
                        height: 64,
                        child: Image.asset(
                          'assets/logo.png',
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.business,
                              size: 64,
                              color: AppColors.primaryBlue,
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing24),

                    // Title
                    Text(
                      'PW Tender Application',
                      style: AppTheme.heading2,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacing8),
                    Text(
                      'Sign in to continue',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacing32),

                    // Error banner
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacing12),
                        margin: const EdgeInsets.only(
                          bottom: AppTheme.spacing16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusInput,
                          ),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.danger,
                              size: 20,
                            ),
                            const SizedBox(width: AppTheme.spacing8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Username field
                    TextFormField(
                      controller: _usernameController,
                      focusNode: _usernameFocus,
                      decoration: InputDecoration(
                        labelText: 'Username',
                        hintText: 'Enter your username',
                        prefixIcon: const Icon(Icons.person_outline),
                        errorMaxLines: 2,
                      ),
                      enabled: !_isLoading,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Username is required';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) {
                        _passwordFocus.requestFocus();
                      },
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppTheme.spacing16),

                    // Password field
                    TextFormField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        hintText: 'Enter your password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        errorMaxLines: 2,
                      ),
                      enabled: !_isLoading,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password is required';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) {
                        _handleLogin();
                      },
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: AppTheme.spacing24),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: CheckboxListTile(
                        value: _rememberMe,
                        onChanged: _isLoading
                            ? null
                            : (value) {
                                if (value != null) _setRememberMe(value);
                              },
                        title: const Text('Remember me'),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing8),

                    // Login button
                    SizedBox(
                      height: AppTheme.buttonHeightLarge,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.surface,
                                  ),
                                ),
                              )
                            : const Text('LOGIN'),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacing24),

                    // Footer
                    Text(
                      '© Precise Way Engineering PTY LTD',
                      style: AppTheme.caption.copyWith(
                        color: const Color.fromARGB(255, 6, 29, 243),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
