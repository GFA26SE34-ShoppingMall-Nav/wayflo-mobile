import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, this.account});

  final UserAccount? account;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUpdatingAvatar = false;
  String? _loadError;
  UserAccount? _account;

  @override
  void initState() {
    super.initState();
    if (widget.account != null) {
      _populateAccount(widget.account!);
    }
    // Always refresh from GET /api/v1/accounts/me. The passed account only
    // prevents an empty form while the latest server state is loading.
    _fetchAccount(showLoading: widget.account == null);
  }

  void _populateAccount(UserAccount acc) {
    _account = acc;
    _fullNameController.text = acc.fullName;
    _emailController.text = acc.email;
    _phoneController.text = acc.phoneNumber ?? '';
    _addressController.text = acc.address ?? '';
  }

  Future<void> _fetchAccount({bool showLoading = true}) async {
    setState(() {
      _isLoading = showLoading;
      _loadError = null;
    });
    final res = await AppDependencies.getProfile();
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res case Success(:final data)) {
      setState(() => _populateAccount(data));
    } else if (res case ResultFailure(:final failure)) {
      setState(() => _loadError = failure.message);
      if (_account != null) {
        AppTopNotification.showError(context, failure.message);
      }
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _fullNameController.text.trim();

    setState(() => _isSaving = true);

    final res = await AppDependencies.updateProfile(
      fullName: name,
      phoneNumber: _phoneController.text.trim(),
      address: _addressController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res case Success(:final data)) {
      AppTopNotification.showInfo(context, 'Đã cập nhật thông tin cá nhân.');
      Navigator.of(context).pop(data);
    } else if (res case ResultFailure(:final failure)) {
      AppTopNotification.showError(context, failure.message);
    }
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (image == null || !mounted) return;

      setState(() => _isUpdatingAvatar = true);
      final res = await AppDependencies.uploadAvatar(image.path);
      if (!mounted) return;

      if (res case Success()) {
        await _fetchAccount(showLoading: false);
        if (!mounted) return;
        AppTopNotification.showInfo(context, 'Đã cập nhật ảnh đại diện.');
      } else if (res case ResultFailure(:final failure)) {
        AppTopNotification.showError(context, failure.message);
      }
    } on Object {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Không thể chọn ảnh. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingAvatar = false);
    }
  }

  Future<void> _deleteAvatar() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa ảnh đại diện?'),
        content: const Text('Ảnh hiện tại sẽ bị xóa khỏi tài khoản của bạn.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Huỷ'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Xóa ảnh'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isUpdatingAvatar = true);
    final res = await AppDependencies.deleteAvatar();
    if (!mounted) return;

    if (res case Success()) {
      await _fetchAccount(showLoading: false);
      if (!mounted) return;
      AppTopNotification.showInfo(context, 'Đã xóa ảnh đại diện.');
    } else if (res case ResultFailure(:final failure)) {
      AppTopNotification.showError(context, failure.message);
    }
    if (mounted) setState(() => _isUpdatingAvatar = false);
  }

  void _handleChangeAvatar() {
    if (_isUpdatingAvatar) return;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ảnh đại diện',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Chọn ảnh từ thư viện'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadAvatar(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Chụp ảnh mới'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadAvatar(ImageSource.camera);
                },
              ),
              if (_account?.avatarUrl?.isNotEmpty ?? false)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFDC2626),
                  ),
                  title: const Text(
                    'Xóa ảnh hiện tại',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _deleteAvatar();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String get _initials {
    final name = _fullNameController.text.trim();
    if (name.isEmpty) return 'MQ';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background, // Slate 50 off-white
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
            size: 22,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Chỉnh Sửa Thông Tin',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _loadError != null && _account == null
          ? _ProfileLoadError(
              message: _loadError!,
              onRetry: () => _fetchAccount(showLoading: true),
            )
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  30 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar Header (Centered)
                    Center(
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 96,
                                height: 96,
                                decoration: const BoxDecoration(
                                  color: Color(
                                    0xFFDCE6FF,
                                  ), // Soft light blue tint
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child:
                                    _account?.avatarUrl != null &&
                                        _account!.avatarUrl!.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(48),
                                        child: Image.network(
                                          _account!.avatarUrl!,
                                          width: 96,
                                          height: 96,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Text(
                                                    _initials,
                                                    style: const TextStyle(
                                                      color: Color(0xFF0F52BA),
                                                      fontSize: 32,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                        ),
                                      )
                                    : Text(
                                        _initials,
                                        style: const TextStyle(
                                          color: Color(0xFF0F52BA),
                                          fontSize: 32,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: GestureDetector(
                                  onTap: _handleChangeAvatar,
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F52BA),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.photo_camera_outlined,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              if (_isUpdatingAvatar)
                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: Color(0x660F172A),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 26,
                                        height: 26,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _handleChangeAvatar,
                            child: const Text(
                              'Đổi ảnh đại diện',
                              style: TextStyle(
                                color: Color(0xFF0F52BA),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Form Fields
                    _buildLabel('Họ và tên'),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _fullNameController,
                      icon: Icons.person_outline_rounded,
                      hint: 'Nguyễn Minh Quân',
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Vui lòng nhập họ và tên.';
                        if (text.length > 255) {
                          return 'Họ và tên không được quá 255 ký tự.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _buildLabel('Email'),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _emailController,
                      icon: Icons.mail_outline_rounded,
                      enabled: false,
                      hint: 'quan.nm@gmail.com',
                    ),

                    const SizedBox(height: 16),

                    _buildLabel('Số điện thoại'),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _phoneController,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      hint: '0903 224 118',
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final phone = value?.trim() ?? '';
                        if (phone.isEmpty) return null;
                        if (!RegExp(r'^\+?[0-9. ()-]{7,25}$').hasMatch(phone)) {
                          return 'Số điện thoại không đúng định dạng.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _buildLabel('Địa chỉ'),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _addressController,
                      icon: Icons.location_on_outlined,
                      hint: 'Quận 7, TP. Hồ Chí Minh',
                      textInputAction: TextInputAction.done,
                      validator: (value) => (value?.trim().length ?? 0) > 500
                          ? 'Địa chỉ không được quá 500 ký tự.'
                          : null,
                    ),

                    const SizedBox(height: 36),

                    // Action Buttons (Huỷ / Lưu thay đổi)
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: TextButton(
                              onPressed: _isSaving
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              style: TextButton.styleFrom(
                                backgroundColor: const Color(
                                  0xFFE8EEFF,
                                ), // Soft light blue tint
                                foregroundColor: const Color(0xFF1E293B),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                'Huỷ',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _handleSave,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(
                                  0xFF0F52BA,
                                ), // Primary blue
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Lưu thay đổi',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF475569), // Slate 600
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
    TextInputAction? textInputAction,
    FormFieldValidator<String>? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      maxLines: maxLines,
      style: TextStyle(
        color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(
          icon,
          color: enabled ? AppColors.textSecondary : const Color(0xFF94A3B8),
          size: 19,
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 42,
          minHeight: 42,
        ),
        filled: true,
        fillColor: enabled ? AppColors.background : AppColors.surfaceSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0F52BA), width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.surfaceSoft, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 44,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
