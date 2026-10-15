import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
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
  Widget build(BuildContext context) => SkyMobilePage(
    title: 'Chỉnh Sửa Thông Tin',
    bottom: _isLoading || (_loadError != null && _account == null)
        ? null
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: _isSaving || _isUpdatingAvatar
                        ? null
                        : _handleSave,
                    child: _isSaving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Lưu thay đổi'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Huỷ'),
                  ),
                ],
              ),
            ),
          ),
    child: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _loadError != null && _account == null
        ? _ProfileLoadError(
            message: _loadError!,
            onRetry: () => _fetchAccount(showLoading: true),
          )
        : Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SkyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            SkyAccountAvatar(
                              url: _account?.avatarUrl,
                              initials: _initials,
                              size: 94,
                              onEdit: _handleChangeAvatar,
                            ),
                            if (_isUpdatingAvatar)
                              const Positioned.fill(
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextButton(
                                onPressed: _isUpdatingAvatar
                                    ? null
                                    : _handleChangeAvatar,
                                child: const Text(
                                  'Đổi ảnh đại diện',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Text(
                                'Chọn ảnh từ thư viện hoặc máy ảnh',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: WfColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Chỉnh sửa thông tin',
                      style: WfType.sectionTitle,
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Họ và tên'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _fullNameController,
                      icon: Icons.person_outline_rounded,
                      hint: 'Nhập họ và tên',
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
                    const SizedBox(height: 20),
                    _buildLabel('Email'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _emailController,
                      icon: Icons.mail_outline_rounded,
                      enabled: false,
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Số điện thoại'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _phoneController,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      hint: 'Nhập số điện thoại',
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
                    const SizedBox(height: 20),
                    _buildLabel('Địa chỉ'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _addressController,
                      icon: Icons.location_on_outlined,
                      hint: 'Nhập địa chỉ',
                      textInputAction: TextInputAction.done,
                      validator: (v) => (v?.trim().length ?? 0) > 500
                          ? 'Địa chỉ không được quá 500 ký tự.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
  );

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
        fillColor: enabled ? Colors.white : WfColors.backgroundSubtle,
        suffixIcon: enabled
            ? null
            : const Icon(Icons.lock_outline_rounded, size: 19),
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
